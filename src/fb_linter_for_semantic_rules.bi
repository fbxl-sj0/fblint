' Project: fb-linter
' File: fb_linter_for_semantic_rules.bi
' Purpose: Review selected scalar FOR counters, steps and compiler warnings.
' Responsibilities: Exact values, clause sites and target-independent bindings.
' This file intentionally does NOT parse FOR headers or infer bounds from names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FOR_SEMANTIC_RULES_BI
#Define FB_LINTER_FOR_SEMANTIC_RULES_BI

' FBC 1.20.4 diagnostics/error.bi, FB_WARNINGMSG_FORENDTOOBIG.
Const FOR_SEMANTIC_END_WARNING As LongInt = 45

' These shared providers are defined by later includes in the main build.
' Keep their implementation centralized rather than copying native ancestry
' or complete counter-ownership logic into the step-style policy.
Declare Function SemanticForCounterBuild(Counters() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByRef MissingCapabilities As Integer) As Integer
Declare Function DeniedApiMacroSite(ByVal ExpansionId As LongInt, ByRef LocationRow As LongInt, _
    ByRef NameText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal AllowEvaluation As Integer = 0) As Integer

Type ForStepStyleFinding
    Path As String
    LineNumber As Integer
    ColumnNumber As Integer
    RuleId As String
    MessageText As String
End Type

Private Function ForStepStyleEnabled() As Integer
    Return (((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-LOOP-014", "loop")) OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-015", "loop-step-style")))
End Function

Private Function ForStepStyleQueue(ByVal StatementRow As LongInt, ByVal AtStep As Integer, _
    ByRef RuleId As String, ByRef MessageText As String, Sites() As ForStepStyleFinding, _
    ByRef SiteCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String CategoryText = "loop"
    If RuleId = "FBL-LOOP-015" Then CategoryText = "loop-step-style"
    If RuleIsEnabled(RuleId, CategoryText) = 0 Then Return -1
    WorkLeft -= 1
    If WorkLeft < 0 OrElse SiteCount >= EMPTY_BODY_STATEMENT_LIMIT Then
        FailureText = "FOR step-style site budget exceeded": Return 0
    End If
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    Dim As String LocationKind = IIf(AtStep, "for-step", "opening-token")
    Dim As String OriginKind = IIf(AtStep, "for-step", "start")
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, LocationKind)
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementText, OriginKind)
        Dim As String MacroName
        If OriginRow = 0 OrElse DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, _
            MacroName, WorkLeft, FailureText, 0) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "FOR step-style physical origin is unavailable"
            Return 0
        End If
    End If
    ' LOC contains decoded physical columns. MI's nominal path/columns may be
    ' logical after #LINE or host-dependent for encoded source.
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 OrElse _
       LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "FOR step-style physical coordinates are unavailable": Return 0
    End If
    If SiteCount > UBound(Sites) Then ReDim Preserve Sites(0 To (UBound(Sites) + 1) * 2 - 1)
    With Sites(SiteCount)
        .Path = Schema27Value(FileRow, 2): .LineNumber = CInt(LineValue): .ColumnNumber = CInt(ColumnValue + 1)
        .RuleId = RuleId: .MessageText = MessageText
    End With
    SiteCount += 1
    Return -1
End Function

Function ForSemanticRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-LOOP-001", "loop") OrElse RuleIsEnabled("FBL-LOOP-002", "loop") OrElse _
        RuleIsEnabled("FBL-LOOP-010", "loop") OrElse RuleIsEnabled("FBL-LOOP-014", "loop") OrElse _
        RuleIsEnabled("FBL-LOOP-015", "loop-step-style"))
End Function

Function ForSemanticOne(ByVal ExpressionRow As LongInt) As Integer
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then Return (Magnitude = 1 AndAlso NegativeValue = 0)
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Dim As ConversionFloat64 Value
    If Schema27Value(ValueRow, 3) <> "float64-bits" OrElse ConversionFloatBits(Schema27Value(ValueRow, 4), Value.Bits) = 0 Then Return 0
    Return (Value.Value = 1)
End Function

Function ForSemanticCounterType(ByVal CounterId As LongInt, ByVal ModuleOrdinal As LongInt, ByRef CounterType As ConversionNumericType) As Integer
    Dim As LongInt CounterRow = Schema27Find("S", LTrim(Str(CounterId)))
    If CounterRow = 0 Then Return 0
    Dim As LongInt DataTypeId = Schema27Number(CounterRow, 4), SubTypeId = Schema27Number(CounterRow, 5)
    If (DataTypeId And &H1FF) = 10 AndAlso SubTypeId > 0 Then
        If Schema27Number(Schema27Find("S", LTrim(Str(SubTypeId))), 3) <> SCHEMA27_FOR_ENUM_CLASS Then Return 0
        ' FBC selects its enum storage through Y just as for integer
        ' primitives. An enum counter uses built-in scalar iteration.
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "10")
        Dim As LongInt ByteWidth = Schema27Number(TypeRow, 4)
        If ByteWidth < 1 OrElse ByteWidth > 8 Then Return 0
        CounterType.IsFloating = 0: CounterType.IsBoolean = 0
        CounterType.IsSigned = (Schema27Number(TypeRow, 6) <> 0)
        CounterType.BitWidth = CInt(ByteWidth * 8)
        Return ConversionTypeValid(CounterType)
    End If
    Return NumericSemanticType(DataTypeId, SubTypeId, CounterType, ModuleOrdinal)
End Function

Sub ForSemanticReport(ByRef RootPath As String, ByVal StatementRow As LongInt, ByVal AtStep As Integer, _
    ByRef RuleId As String, ByRef MessageText As String)
    Dim As String CategoryText = "loop"
    If RuleId = "FBL-LOOP-015" Then CategoryText = "loop-step-style"
    If RuleIsEnabled(RuleId, CategoryText) = 0 Then Exit Sub
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
    If AtStep Then
        Dim As String StatementText = Schema27Value(StatementRow, 1)
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "for-step")
        If Schema27Value(LocationRow, 11) = "mapped" Then
            Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
            Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
            If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
               ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
            SitePath = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
            If Len(SitePath) = 0 Then Exit Sub
            SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
        Else
            ' A STEP introduced by expansion belongs to its observed physical
            ' invocation. Do not manufacture a column in the macro definition.
            Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "statement", StatementText, "for-step"), 3))
            Dim As LongInt WorkLeft = Schema27Count("MI")
            Do While MacroRow > 0 AndAlso WorkLeft > 0
                WorkLeft -= 1
                If Schema27Number(MacroRow, 9) = 1 Then
                    Dim As LongInt LineValue = Schema27Number(MacroRow, 11)
                    Dim As LongInt ColumnValue = Schema27Number(MacroRow, 12)
                    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
                       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
                    SitePath = Schema27Value(MacroRow, 10)
                    SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
                    Exit Do
                End If
                MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
            Loop
        End If
    End If
    If SiteLine > 0 Then ConstantReportAt SitePath, SiteLine, SiteColumn, RuleId, MessageText, "loop"
End Sub

Sub ForSemanticStepFinding(ByVal PropertyRow As LongInt, Pending() As UByte)
    Dim As LongInt CounterId = Schema27Number(PropertyRow, 2)
    Dim As String StatementText = Mid(Schema27Value(PropertyRow, 3), 21)
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    Dim As ConversionNumericType CounterType
    If CounterId < 1 OrElse CounterId > UBound(ContractSymbols) Then Exit Sub
    If ForSemanticCounterType(CounterId, Schema27Rows(PropertyRow).ModuleOrdinal, CounterType) = 0 Then Exit Sub
    If CounterType.IsFloating Then Pending(StatementRow) Or= 4
    Dim As LongInt SelectedExpressionRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", _
        Schema27Value(PropertyRow, 2), "for-step-selected-expression:" + StatementText), 4))
    If Schema27Value(Schema27Find("K", "symbol", Schema27Value(PropertyRow, 2), "for-step-explicit:" + StatementText), 4) = "0" Then
        If SelectedRuleCount > 0 Then Pending(StatementRow) Or= 16
    Else
        If NumericPolicyZero(SelectedExpressionRow) Then Pending(StatementRow) Or= 2
        If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
           (SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-LOOP-015", "loop-step-style") = 0) AndAlso ForSemanticOne(SelectedExpressionRow) Then Pending(StatementRow) Or= 8
    End If
End Sub

' Header explicitness is shared by every native FOR family. Pointer steps use
' the compiler's selected pre-scaling unit observation, not the pointed-to type
' width or a guessed value from the original spelling. Overloaded counters only
' participate in the explicitness preference; STEP 1 equivalence is not assumed.
Private Function ForStepStyleHeaders(Counters() As LongInt, Pending() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
            "for-step-style-inputs"), 3) <> "available" Then
            FailureText = "complete native FOR step-style inputs are unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "FOR step-style header budget exceeded": Return 0
        If Counters(StatementRow) > 0 Then
            Dim As String StatementText = Schema27Value(StatementRow, 1)
            Dim As LongInt CounterId = Counters(StatementRow)
            Dim As LongInt CounterRow = Schema27Find("S", LTrim(Str(CounterId)))
            Dim As LongInt HeaderRow = Schema27Find("K", "symbol", LTrim(Str(CounterId)), "for-header-step-explicit:" + StatementText)
            Dim As String ExplicitText = Schema27Value(HeaderRow, 4)
            If HeaderRow = 0 OrElse (ExplicitText <> "0" AndAlso ExplicitText <> "1") Then
                FailureText = "accepted FOR lacks complete header explicitness": Return 0
            End If
            Dim As LongInt StepLocation = Schema27Find("LOC", "statement", StatementText, "for-step")
            Dim As LongInt StepOrigin = Schema27Find("MR", "statement", StatementText, "for-step")
            If (ExplicitText = "1" AndAlso StepLocation = 0 AndAlso StepOrigin = 0) OrElse _
               (ExplicitText = "0" AndAlso (StepLocation > 0 OrElse StepOrigin > 0)) Then
                FailureText = "FOR header explicitness disagrees with its clause origin": Return 0
            End If
            Dim As LongInt PointerRow = Schema27Find("K", "symbol", LTrim(Str(CounterId)), "for-pointer-step-unit:" + StatementText)
            If (Schema27Number(CounterRow, 4) And &H1E0) <> 0 Then
                Dim As String UnitText = Schema27Value(PointerRow, 4)
                If PointerRow = 0 OrElse (UnitText <> "0" AndAlso UnitText <> "1" AndAlso UnitText <> "unknown") OrElse _
                   (ExplicitText = "0" AndAlso UnitText <> "1") Then
                    FailureText = "pointer FOR lacks its selected step observation": Return 0
                End If
                If ExplicitText = "1" AndAlso UnitText = "1" AndAlso _
                   (SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-LOOP-015", "loop-step-style") = 0) Then _
                    Pending(StatementRow) Or= 8
            Else
                If PointerRow > 0 Then FailureText = "pointer FOR observation has a nonpointer counter": Return 0
                Dim As LongInt ScalarRow = Schema27Find("K", "symbol", LTrim(Str(CounterId)), _
                    "for-step-explicit:" + StatementText)
                Dim As ConversionNumericType CounterType
                If ForSemanticCounterType(CounterId, Schema27Rows(StatementRow).ModuleOrdinal, CounterType) Then
                    If ScalarRow = 0 OrElse Schema27Value(ScalarRow, 4) <> ExplicitText Then
                        FailureText = "numeric FOR and header explicitness disagree": Return 0
                    End If
                End If
            End If
            If ExplicitText = "0" AndAlso SelectedRuleCount > 0 Then Pending(StatementRow) Or= 16
        End If
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    ' Extra style groups cannot manufacture a second, unowned loop observation.
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "FOR step-style ownership budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As String OwnerText
        If Left(KeyText, 25) = "for-header-step-explicit:" Then OwnerText = Mid(KeyText, 26)
        If Left(KeyText, 22) = "for-pointer-step-unit:" Then OwnerText = Mid(KeyText, 23)
        If Len(OwnerText) Then
            Dim As LongInt OwnerRow = Schema27Find("ST", OwnerText)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse _
               Counters(OwnerRow) <> Schema27Number(RowIndex, 2) OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(OwnerRow).ModuleOrdinal Then
                FailureText = "FOR step-style observation has no accepted counter owner": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunForSemanticChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse ForSemanticRulesEnabled() = 0 Then Exit Sub
    Dim As Integer StyleEnabled = ForStepStyleEnabled()
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If StyleEnabled AndAlso (SelectedRuleCount > 0 OrElse Options.RequireSemantic) Then _
            RecordAnalysisFailure "fb-linter: FOR step style requires complete compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As Integer NeedsSteps = (RuleIsEnabled("FBL-LOOP-002", "loop") OrElse RuleIsEnabled("FBL-LOOP-010", "loop") OrElse _
        RuleIsEnabled("FBL-LOOP-014", "loop") OrElse RuleIsEnabled("FBL-LOOP-015", "loop-step-style"))
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If NeedsSteps AndAlso (Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-step-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-step-sites"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "enum-for-step-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-selected-steps"), 3) <> "available") Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected scalar FOR steps are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt Counters()
    If StyleEnabled Then
        Dim As String FailureText
        Dim As Integer MissingCapabilities
        If SemanticForCounterBuild(Counters(), WorkLeft, FailureText, MissingCapabilities) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    Dim As UByte Pending()
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If NeedsSteps AndAlso Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 20) = "for-step-expression:" Then _
            ForSemanticStepFinding RowIndex, Pending()
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("DI")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "warning" AndAlso Schema27Number(RowIndex, 3) = FOR_SEMANTIC_END_WARNING Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 10))
            If Schema27Number(StatementRow, 9) = 281 Then Pending(StatementRow) Or= 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: scalar FOR work budget exceeded for " + RootPath: Exit Sub
    ' Preflight every style site before any style finding is published. A lost
    ' late macro origin must not leave an apparently successful early subset.
    Dim As ForStepStyleFinding StyleSites()
    ReDim StyleSites(0 To 31)
    Dim As Integer StyleSiteCount
    Dim As String StyleFailure
    If StyleEnabled Then
        If ForStepStyleHeaders(Counters(), Pending(), WorkLeft, StyleFailure) = 0 Then
            RecordAnalysisFailure "fb-linter: " + StyleFailure + " for " + RootPath: Exit Sub
        End If
        RowIndex = Schema27First("ST")
        Do While RowIndex > 0 AndAlso Len(StyleFailure) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then StyleFailure = "FOR step-style collection budget exceeded": Exit Do
            If Pending(RowIndex) And 8 Then ForStepStyleQueue RowIndex, -1, "FBL-LOOP-014", _
                "compiler-selected STEP is one, the default for this built-in FOR counter; remove it only when redundant-step style is preferred.", _
                StyleSites(), StyleSiteCount, WorkLeft, StyleFailure
            If Pending(RowIndex) And 16 Then ForStepStyleQueue RowIndex, 0, "FBL-LOOP-015", _
                "FOR counter omits an explicit STEP clause; review its iteration contract when explicit-step style is preferred.", _
                StyleSites(), StyleSiteCount, WorkLeft, StyleFailure
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If Len(StyleFailure) Then RecordAnalysisFailure "fb-linter: " + StyleFailure + " for " + RootPath: Exit Sub
        If StyleSiteCount > 0 Then
            BeginFindingPublicationPlan WorkLeft
            For Slot As Integer = 0 To StyleSiteCount - 1
                With StyleSites(Slot)
                    If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
                End With
            Next Slot
            If FinishFindingPublicationPlan() = 0 Then
                RecordAnalysisFailure "fb-linter: FOR step-style publication budget exceeded for " + RootPath: Exit Sub
            End If
        End If
    End If
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Pending(RowIndex) And 1 Then ForSemanticReport RootPath, RowIndex, 0, "FBL-LOOP-001", _
            "compiler reports that the FOR counter cannot exceed its selected limit; review overflow at the counter boundary."
        If Pending(RowIndex) And 2 Then ForSemanticReport RootPath, RowIndex, -1, "FBL-LOOP-002", _
            "compiler-valued STEP is zero on a built-in numeric FOR counter and cannot advance it; review deliberate early exits separately."
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 0 To StyleSiteCount - 1
        With StyleSites(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, .RuleId, .MessageText, "loop"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_for_semantic_rules.bi
