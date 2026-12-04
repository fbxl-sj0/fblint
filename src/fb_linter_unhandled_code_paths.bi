' Project: fb-linter unhandled code-path policy
' File: fb_linter_unhandled_code_paths.bi
' Purpose: Report compiler-proved missing final SELECT and IF alternatives.
' Responsibilities: Preserve upstream default and missing-ELSE option separately.
' This file intentionally does NOT solve predicates or infer macro structure.
'
' Clang-tidy's bugprone-unhandled-code-paths check reports non-enum integer
' switches whose explicit labels do not cover the domain and have no default.
' Its WarnOnMissingElse option also reports IF/ELSEIF chains without a final
' ELSE. FreeBASIC ranges can cover more than one value, so this implementation
' uses the compiler-selected comparison domains instead of counting source
' labels and incorrectly assuming C switch syntax.
#Ifndef FB_LINTER_UNHANDLED_CODE_PATHS_BI
#Define FB_LINTER_UNHANDLED_CODE_PATHS_BI

Const UNHANDLED_SELECT_RULE_ID As String = "FBL-CASE-015"
Const UNHANDLED_IF_RULE_ID As String = "FBL-CF-016"
Const UNHANDLED_PATH_WORK_LIMIT As LongInt = 16 * SCHEMA27_ROW_LIMIT

Type UnhandledPathFinding
    StatementRow As LongInt
    RuleId As String
    CategoryText As String
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Bounded finding staging
' -------------------------------------------------------------------------

Private Function UnhandledPathStage(Pending() As UnhandledPathFinding, _
    ByRef PendingCount As LongInt, ByVal StatementRow As LongInt, _
    ByRef RuleId As String, ByRef CategoryText As String, _
    ByRef MessageText As String, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse StatementRow = 0 OrElse _
       PendingCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Return 0
    PendingCount += 1
    If PendingCount > UBound(Pending) Then
        Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
        If Capacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS + 1 Then _
            Capacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS + 1
        ReDim Preserve Pending(0 To Capacity - 1)
    End If
    With Pending(PendingCount)
        .StatementRow = StatementRow
        .RuleId = RuleId
        .CategoryText = CategoryText
        .MessageText = MessageText
    End With
    Return -1
End Function

' -------------------------------------------------------------------------
' SELECT domain coverage
' -------------------------------------------------------------------------

Private Function UnhandledPathDirectIntegerSelector(ByRef Group As SelectInputGroup, _
    ByRef Frame As CaseFrame) As Integer
    If Group.SelectorRow = 0 OrElse Frame.Valid = 0 OrElse Frame.EnumId <> 0 OrElse _
       CaseIntegerBits(Frame.SelectorType) = 0 Then Return 0
    If Schema27Number(Group.SelectorRow, 2) <> 1 OrElse _
       Schema27Value(Group.SelectorRow, 11) <> "none" Then Return 0
    Dim As String ExpressionText = Schema27Value(Group.SelectorRow, 1)
    Dim As LongInt BindingRow = Schema27Find("K", "expression", ExpressionText, _
        "bound-value-symbol")
    Dim As LongInt SymbolId = Schema27Number(BindingRow, 4)
    Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(SymbolId)))
    If BindingRow = 0 OrElse SymbolRow = 0 OrElse _
       Schema27Rows(BindingRow).ModuleOrdinal <> Group.ModuleOrdinal OrElse _
       Schema27Value(SymbolRow, 3) <> "variable" Then Return 0
    Return -1
End Function

Private Function UnhandledPathDomainCovered(ByRef Frame As CaseFrame) As Integer
    If Frame.Valid = 0 OrElse Frame.MembersKnown = 0 OrElse _
       CaseCoverageComplete = 0 Then Return -1
    Dim As CaseInterval Domain(0 To 0)
    Domain(0).LowKey = Hex(Frame.DomainLow, 16)
    Domain(0).HighKey = Hex(Frame.DomainHigh, 16)
    Dim As Integer Overlaps
    If CaseSetCovered(Frame, Domain(), 1, Overlaps) Then Return 1
    Return 0
End Function

Private Function UnhandledPathCheckSelects(Pending() As UnhandledPathFinding, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    Dim As LongInt GroupCount, ClauseCount, AlternativeCount
    If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, _
       Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        FailureText = "unhandled-path SELECT input index failed"
        Return 0
    End If

    Dim As LongInt ClauseOffsets(), AlternativeOffsets(), Offset
    Dim As Long ClauseOrder(), AlternativeOrder()
    ReDim ClauseOffsets(0 To GroupCount)
    ReDim AlternativeOffsets(0 To ClauseCount)
    ReDim ClauseOrder(0 To ClauseCount)
    ReDim AlternativeOrder(0 To AlternativeCount)
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        ClauseOffsets(Slot) = Offset
        Offset += Groups(Slot).ClauseCount
    Next Slot
    Offset = 0
    For Slot As LongInt = 1 To ClauseCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With Clauses(Slot)
            ClauseOrder(ClauseOffsets(.GroupSlot) + .Ordinal - 1) = CLng(Slot)
            AlternativeOffsets(Slot) = Offset
            Offset += .AlternativeCount
        End With
    Next Slot
    For Slot As LongInt = 1 To AlternativeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With Alternatives(Slot)
            AlternativeOrder(AlternativeOffsets(.ClauseSlot) + .Ordinal - 1) = _
                CLng(Slot)
        End With
    Next Slot
    If WorkLeft < 0 Then
        FailureText = "unhandled-path SELECT ordering budget exceeded"
        Return 0
    End If

    ' Reuse the selected-comparison interval engine. It understands native
    ' CASE ranges, IS relations, signed promotion and Boolean all-one values,
    ' which a label count cannot model correctly for FreeBASIC.
    Dim As CasePendingFinding DisabledFindings()
    Dim As LongInt DisabledFindingCount
    ReDim DisabledFindings(0 To INITIAL_ARRAY_CAPACITY - 1)
    CaseInitializePass
    For GroupSlot As LongInt = 1 To GroupCount
        WorkLeft -= 1
        If WorkLeft < 0 OrElse CaseCoverageComplete = 0 Then Exit For
        Dim As CaseFrame Frame
        CasePrepareFrame Groups(GroupSlot), GroupSlot, Frame
        Dim As LongInt ExplicitAlternativeCount
        For Ordinal As LongInt = 0 To Groups(GroupSlot).ClauseCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 OrElse CaseCoverageComplete = 0 Then Exit For
            Dim As LongInt ClauseSlot = _
                ClauseOrder(ClauseOffsets(GroupSlot) + Ordinal)
            If Clauses(ClauseSlot).IsElse Then Continue For
            ExplicitAlternativeCount += Clauses(ClauseSlot).AlternativeCount
            For AlternativeOrdinal As LongInt = 0 To _
                Clauses(ClauseSlot).AlternativeCount - 1
                WorkLeft -= 1
                If WorkLeft < 0 OrElse CaseCoverageComplete = 0 Then Exit For
                Dim As LongInt AlternativeSlot = _
                    AlternativeOrder(AlternativeOffsets(ClauseSlot) + _
                    AlternativeOrdinal)
                CaseCheckSelectedAlternative Groups(GroupSlot), _
                    Clauses(ClauseSlot), Alternatives(AlternativeSlot), Frame, _
                    DisabledFindings(), DisabledFindingCount
            Next AlternativeOrdinal
        Next Ordinal
        Dim As Integer DirectSelector = _
            UnhandledPathDirectIntegerSelector(Groups(GroupSlot), Frame)
        If TraceEnabled() Then TraceLog "unhandled SELECT group=" + _
            LTrim(Str(GroupSlot)) + " alternatives=" + _
            LTrim(Str(ExplicitAlternativeCount)) + " else=" + _
            LTrim(Str(Groups(GroupSlot).HasElse)) + " direct=" + _
            LTrim(Str(DirectSelector)) + " valid=" + LTrim(Str(Frame.Valid)) + _
            " known=" + LTrim(Str(Frame.MembersKnown))
        If Groups(GroupSlot).HasElse OrElse ExplicitAlternativeCount <= 1 OrElse _
           DirectSelector = 0 Then Continue For
        Dim As Integer Covered = UnhandledPathDomainCovered(Frame)
        If TraceEnabled() Then TraceLog "unhandled SELECT coverage=" + _
            LTrim(Str(Covered))
        If Covered < 0 Then Continue For
        If Covered = 0 Then
            Dim As String RuleId = UNHANDLED_SELECT_RULE_ID
            Dim As String CategoryText = "case"
            Dim As String MessageText = _
                "Integer Select Case leaves compiler-proved selector values " + _
                "uncovered; add an explicit Case Else fallback."
            If UnhandledPathStage(Pending(), PendingCount, _
               Groups(GroupSlot).HeaderRow, RuleId, CategoryText, MessageText, _
               WorkLeft) = 0 Then Exit For
        End If
    Next GroupSlot
    CaseFinishPass
    If WorkLeft < 0 OrElse CaseCoverageComplete = 0 Then
        FailureText = "unhandled-path SELECT coverage budget exceeded"
        Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' IF and ELSEIF chain completeness
' -------------------------------------------------------------------------

Private Function UnhandledPathCheckIfChains(Pending() As UnhandledPathFinding, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As IfArmInput Arms()
    Dim As LongInt ArmCount
    If IndexIfArmInputs(Arms(), ArmCount, 8 * SCHEMA27_ROW_LIMIT) = 0 Then
        FailureText = "unhandled-path IF arm index failed"
        Return 0
    End If
    Dim As Long ArmCounts(), LastArmSlots()
    Dim As UByte HasElse()
    ReDim ArmCounts(0 To Schema27RowCount)
    ReDim LastArmSlots(0 To Schema27RowCount)
    ReDim HasElse(0 To Schema27RowCount)
    For Slot As LongInt = 1 To ArmCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With Arms(Slot)
            If .ConstructRow < 1 OrElse .ConstructRow > Schema27RowCount Then
                FailureText = "unhandled-path IF construct identity is invalid"
                Return 0
            End If
            ArmCounts(.ConstructRow) += 1
            If LastArmSlots(.ConstructRow) = 0 OrElse _
               .Ordinal > Arms(LastArmSlots(.ConstructRow)).Ordinal Then _
                LastArmSlots(.ConstructRow) = CLng(Slot)
            Dim As String RoleText = _
                FblintTsvField(Schema27Value(.PropertyRow, 4), 0)
            If RoleText = "else" Then HasElse(.ConstructRow) = 1
        End With
    Next Slot
    If WorkLeft < 0 Then
        FailureText = "unhandled-path IF grouping budget exceeded"
        Return 0
    End If
    For ConstructRow As LongInt = 1 To Schema27RowCount
        If LastArmSlots(ConstructRow) = 0 OrElse ArmCounts(ConstructRow) < 2 OrElse _
           HasElse(ConstructRow) Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt LastSlot = LastArmSlots(ConstructRow)
        With Arms(LastSlot)
            Dim As String ModeText = _
                FblintTsvField(Schema27Value(.ModeRow, 4), 1)
            Dim As String RoleText = _
                FblintTsvField(Schema27Value(.PropertyRow, 4), 0)
            If ModeText <> "block" OrElse RoleText <> "elseif" OrElse _
               .HeaderRow = 0 OrElse .LocationRow = 0 OrElse _
               .MacroOriginRow <> 0 Then Continue For
            Dim As String RuleId = UNHANDLED_IF_RULE_ID
            Dim As String CategoryText = "control-flow"
            Dim As String MessageText = _
                "If/ElseIf chain has no final Else path; add an explicit Else " + _
                "branch, which may be empty with an intent comment."
            If UnhandledPathStage(Pending(), PendingCount, .HeaderRow, RuleId, _
               CategoryText, MessageText, WorkLeft) = 0 Then Exit For
        End With
    Next ConstructRow
    If WorkLeft < 0 Then
        FailureText = "unhandled-path IF traversal budget exceeded"
        Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Per-root atomic analysis and publication
' -------------------------------------------------------------------------

Sub RunUnhandledCodePathChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    Dim As Integer CheckSelect = _
        RuleIsEnabled(UNHANDLED_SELECT_RULE_ID, "case")
    Dim As Integer CheckIf = _
        RuleIsEnabled(UNHANDLED_IF_RULE_ID, "control-flow")
    If CheckSelect = 0 AndAlso CheckIf = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then
        RecordAnalysisFailure _
            "fb-linter: unhandled-path policies require complete compiler facts for " + _
            RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If CheckSelect AndAlso _
           (Schema27Value(Schema27Find("CAP", ModuleText, _
            "select-case-inputs"), 3) <> "available" OrElse _
            Schema27Value(Schema27Find("CAP", ModuleText, _
            "select-case-lowering-inputs"), 3) <> "available" OrElse _
            Schema27Value(Schema27Find("CAP", ModuleText, _
            "bound-expression-symbols"), 3) <> "available") Then
            RecordAnalysisFailure _
                "fb-linter: unhandled SELECT path inputs are unavailable for " + _
                RootPath
            Exit Sub
        End If
        If CheckIf AndAlso _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "if-arm-inputs"), 3) <> "available" Then
            RecordAnalysisFailure _
                "fb-linter: unhandled IF path inputs are unavailable for " + _
                RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As UnhandledPathFinding Pending()
    Dim As LongInt PendingCount, WorkLeft = UNHANDLED_PATH_WORK_LIMIT
    Dim As String FailureText
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    If CheckSelect Then
        If UnhandledPathCheckSelects(Pending(), PendingCount, WorkLeft, _
           FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + _
                RootPath
            Exit Sub
        End If
    End If
    If CheckIf Then
        If UnhandledPathCheckIfChains(Pending(), PendingCount, WorkLeft, _
           FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + _
                RootPath
            Exit Sub
        End If
    End If
    If TraceEnabled() Then TraceLog "unhandled-path findings=" + _
        LTrim(Str(PendingCount))

    ' Resolve every physical report site before publication planning. A
    ' missing location is a damaged semantic contract, not permission to
    ' publish a partial batch or silently drop one of the findings.
    For Slot As LongInt = 1 To PendingCount
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        EmptyBodyReportSite RootPath, Pending(Slot).StatementRow, SitePath, _
            SiteLine, SiteColumn
        If SiteLine < 1 Then
            RecordAnalysisFailure _
                "fb-linter: unhandled-path report site is unavailable for " + _
                RootPath
            Exit Sub
        End If
    Next Slot

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To PendingCount
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        With Pending(Slot)
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, _
                SiteColumn
            If PlanFindingPublication(SitePath, SiteLine, SiteColumn, .RuleId, _
               .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure _
            "fb-linter: unhandled-path finding publication failed for " + _
            RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 1 To PendingCount
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        With Pending(Slot)
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, _
                SiteColumn
            ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, _
                .MessageText, .CategoryText, SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_unhandled_code_paths.bi
