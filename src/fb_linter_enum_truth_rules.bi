' Project: fb-linter
' File: fb_linter_enum_truth_rules.bi
' Purpose: Review nonconstant enum values normalized to Boolean or used as predicates.
' Responsibilities: Native roles, exact member sets and atomic physical advice.
' This file intentionally does NOT parse conditions, casts or assignment text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ENUM_TRUTH_RULES_BI
#Define FB_LINTER_ENUM_TRUTH_RULES_BI

' Enums allow unnamed values, including zero. The member set describes declared
' states, not a closed runtime range. A comparison produces its own Boolean
' value and must not be confused with normalization of an enum operand.
Private Function EnumTruthInput(ByVal ExpressionRow As LongInt, Unevaluated() As UByte, _
    ByRef FailureText As String) As LongInt
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount Then
        FailureText = "enum truth input is missing": Return 0
    End If
    Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
    If ExpressionId < 1 OrElse ExpressionId > UBound(Unevaluated) Then
        FailureText = "enum truth input exceeds the expression index": Return 0
    End If
    If Unevaluated(ExpressionId) OrElse Schema27Value(ExpressionRow, 11) = "overloaded" OrElse _
       EnumIsScalarType(Schema27Number(ExpressionRow, 12), FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) = 0 OrElse _
       Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
       NumericSemanticValue(ExpressionRow) > 0 Then Return 0
    Dim As LongInt EnumId = EnumCanonicalSymbolId(Schema27Number(ExpressionRow, 14))
    If EnumId < 1 OrElse EnumId > UBound(EnumSummaries) Then
        FailureText = "enum truth subtype is unavailable": Return 0
    End If
    If EnumSummaries(EnumId).Complete = 0 Then
        FailureText = "enum truth member set is incomplete": Return 0
    End If
    If EnumSummaries(EnumId).HasZero Then Return 0
    Return EnumId
End Function

' Preserve the existing physical-expression policy. Generated operands and
' remapped expressions have no physical edit site here, even when their native
' condition role is known. Locations are used only to present a proven result.
Private Function EnumTruthStage(ByRef RootPath As String, ByVal InputRow As LongInt, _
    ByVal SiteRow As LongInt, Unevaluated() As UByte, Reported() As UByte, _
    Pending() As FormalSpanFinding, Messages() As String, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "enum truth review exceeds work budget": Return 0
    Dim As LongInt EnumId = EnumTruthInput(InputRow, Unevaluated(), FailureText)
    If Len(FailureText) Then Return 0
    If EnumId = 0 Then Return -1
    If SiteRow < 1 OrElse SiteRow > UBound(Reported) Then
        FailureText = "enum truth reporting expression is missing": Return 0
    End If
    If Reported(SiteRow) OrElse Schema27Number(SiteRow, 2) <> 1 Then Return -1
    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(SiteRow, 1), "range")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "enum truth physical reporting range is unavailable": Return 0
    End If
    Dim As FormalSpanFinding Site
    BooleanExpressionSite RootPath, SiteRow, 0, Site.Path, Site.LineNumber, Site.ColumnNumber
    If Site.LineNumber < 1 Then FailureText = "enum truth reporting coordinates are invalid": Return 0
    Dim As String MessageText = "Every declared state of " + EnumQualifiedName(EnumId) + _
        " is nonzero and becomes TRUE in this Boolean conversion or truth test; compare to the intended state when distinguishing outcomes. Unnamed zero values remain legal in FreeBASIC."
    WorkLeft -= Len(MessageText) + Len(Site.Path) + SizeOf(FormalSpanFinding)
    If WorkLeft < 0 Then FailureText = "enum truth finding storage exceeds work budget": Return 0
    If PendingCount > UBound(Pending) Then
        Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
        ReDim Preserve Pending(0 To Capacity - 1): ReDim Preserve Messages(0 To Capacity - 1)
    End If
    Pending(PendingCount) = Site: Messages(PendingCount) = MessageText: PendingCount += 1
    Reported(SiteRow) = 1
    Return -1
End Function

Private Function EnumTruthConversions(ByRef RootPath As String, Unevaluated() As UByte, _
    Reported() As UByte, Pending() As FormalSpanFinding, Messages() As String, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum Boolean casts exceed work budget": Return 0
        If Schema27Value(RowIndex, 2) = "cast" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            If EnumIsScalarType(Schema27Number(ExpressionRow, 12), FBLINT_SEMANTIC_FBC_DATATYPE_BOOLEAN) AndAlso _
               Schema27Value(ExpressionRow, 11) <> "overloaded" Then
                Dim As LongInt InputRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                If EnumTruthStage(RootPath, InputRow, ExpressionRow, Unevaluated(), Reported(), _
                    Pending(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum Boolean assignments exceed work budget": Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "assignment-target-dtype" AndAlso _
           EnumIsScalarType(Schema27Number(RowIndex, 4), FBLINT_SEMANTIC_FBC_DATATYPE_BOOLEAN) Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
            Dim As String KindText = Schema27Value(Schema27Find("K", "expression", IdentityText, "assignment-kind"), 4)
            If Schema27Find("K", "expression", IdentityText, "assignment-target-dtype") <> RowIndex OrElse _
               Schema20Choice(KindText, "|assignment|initializer|") = 0 Then
                FailureText = "enum Boolean assignment destination is incomplete": Return 0
            End If
            If EnumTruthStage(RootPath, ExpressionRow, ExpressionRow, Unevaluated(), Reported(), _
                Pending(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function EnumTruthConditions(ByRef RootPath As String, Unevaluated() As UByte, _
    Reported() As UByte, Pending() As FormalSpanFinding, Messages() As String, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As IfConditionInput IfInputs()
    Dim As IifExpressionInput IifInputs()
    Dim As LongInt IfCount, IifCount
    WorkLeft -= 3 * (Schema27Count("K") + Schema27Count("H") + Schema27Count("ST"))
    If WorkLeft < 0 Then FailureText = "enum condition indexing exceeds work budget": Return 0
    If IndexIfConditionInputs(IfInputs(), IfCount) = 0 OrElse IndexIifExpressionInputs(IifInputs(), IifCount) = 0 OrElse _
       Schema27ValidateLoopConditionCoverage() = 0 Then
        FailureText = "enum condition roles are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To IfCount
        Dim As LongInt ExpressionRow = IfInputs(Slot).ExpressionRow
        If EnumTruthStage(RootPath, ExpressionRow, ExpressionRow, Unevaluated(), Reported(), _
            Pending(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Return 0
    Next Slot
    For Slot As LongInt = 1 To IifCount
        Dim As LongInt ExpressionRow = IifInputs(Slot).ConditionRow
        If EnumTruthStage(RootPath, ExpressionRow, ExpressionRow, Unevaluated(), Reported(), _
            Pending(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Return 0
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum loop conditions exceed work budget": Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 26) = "loop-condition-expression:" AndAlso _
           Schema27Value(RowIndex, 4) <> "0" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If EnumTruthStage(RootPath, ExpressionRow, ExpressionRow, Unevaluated(), Reported(), _
                Pending(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunEnumTruthChecks(ByRef RootPath As String)
    ' Rejected or unsupported models already have a semantic availability
    ' outcome. Ownership checks apply only to an accepted native model.
    If FblintCompilerIsAuthoritative() = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    If Options.SemanticAnalysis = 0 OrElse (Options.Profile <> "strict" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-ENUM-005", "enum") = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "enum truth tests require complete compiler ownership"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If EnumDeclarationInputsAvailable(ModuleOrdinal) = 0 OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "explicit-cast-inputs"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "numeric-assignment-targets"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "numeric-function-result-inputs"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "if-condition-inputs"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "loop-condition-inputs"), 3) <> "available" OrElse _
               IifExpressionInputsAvailable(ModuleOrdinal) = 0 OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "unevaluated-query-inputs"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "size-query-inputs"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-expression-origins"), 3) <> "available" Then
                FailureText = "enum truth inputs are unavailable in this compiler export": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput Inputs()
    Dim As LongInt GroupCount, InputCount, WorkLeft = FormalSpanWorkBudget(), PendingCount, MaxExpressionId
    If IndexEnumDeclarations(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: enum truth member groups are incomplete for " + RootPath: Exit Sub
    End If
    Dim As UByte Unevaluated(), Reported()
    Dim As LongInt OriginHeads(), NextOrigins()
    If EnumBuildValueIndex(Groups(), GroupCount, Inputs(), InputCount, WorkLeft) = 0 Then
        FailureText = "enum truth member values are incomplete or exceed work budget"
    Else
        ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
        If WorkLeft < 0 Then FailureText = "enum truth provenance exceeds work budget"
    End If
    ReDim Reported(0 To Schema27RowCount)
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    If Len(FailureText) = 0 Then _
        EnumTruthConversions RootPath, Unevaluated(), Reported(), Pending(), Messages(), PendingCount, WorkLeft, FailureText
    If Len(FailureText) = 0 Then _
        EnumTruthConditions RootPath, Unevaluated(), Reported(), Pending(), Messages(), PendingCount, WorkLeft, FailureText
    EnumValueCount = 0: Erase EnumValues: Erase EnumSummaries: Erase EnumValueOrder
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                "FBL-ENUM-005", Messages(Slot)) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: enum truth finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-ENUM-005", Messages(Slot), "enum"
    Next Slot
End Sub

#EndIf
' end of fb_linter_enum_truth_rules.bi
