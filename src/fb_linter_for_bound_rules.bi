' Project: fb-linter
' File: fb_linter_for_bound_rules.bi
' Purpose: Review selected scalar FOR entry tests and original dynamic limits.
' Responsibilities: Empty ranges, narrow-counter advice and physical reporting.
' This file intentionally does NOT repeat compiler conversions or predict inputs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FOR_BOUND_RULES_BI
#Define FB_LINTER_FOR_BOUND_RULES_BI

Private Function ForBoundFinding(ByVal PropertyRow As LongInt) As UByte
    Dim As LongInt CounterId = Schema27Number(PropertyRow, 2)
    Dim As String StatementText = Mid(Schema27Value(PropertyRow, 3), 22)
    If CounterId < 1 OrElse CounterId > UBound(ContractSymbols) Then Return 0
    Dim As ConversionNumericType CounterType, LimitType
    If ForSemanticCounterType(CounterId, Schema27Rows(PropertyRow).ModuleOrdinal, CounterType) = 0 Then Return 0
    Dim As UByte Findings
    If RuleIsEnabled("FBL-LOOP-003", "loop") Then
        Dim As LongInt EntryRow = Schema27Find("K", "symbol", Schema27Value(PropertyRow, 2), "for-entry-result:" + StatementText)
        If Schema27Value(EntryRow, 4) = "skip" Then Findings Or= 1
    End If
    If RuleIsEnabled("FBL-LOOP-011", "loop") AndAlso CounterType.IsFloating = 0 AndAlso CounterType.BitWidth <= 16 Then
        Dim As LongInt LimitRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", _
            Schema27Value(PropertyRow, 2), "for-limit-expression:" + StatementText), 4))
        If NumericSemanticValue(LimitRow) = 0 AndAlso NumericSemanticExpressionType(LimitRow, LimitType) Then
            ' NEXT advances before testing the inclusive limit. A matching
            ' full-range dynamic bound can also select the counter's endpoint.
            If ConversionTypeLoss(LimitType, CounterType) <> 0 OrElse _
               (LimitType.IsFloating = 0 AndAlso LimitType.BitWidth = CounterType.BitWidth AndAlso _
                LimitType.IsSigned = CounterType.IsSigned) Then Findings Or= 2
        End If
    End If
    Return Findings
End Function

' The ST coordinates can be changed by #LINE. The checked opening LOC owns
' the physical diagnostic and suppression site. Expanded headers use the
' outer invocation, including when that invocation itself follows #LINE.
Private Function ForBoundLocation(ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "statement", StatementText, "start"), 3))
    Dim As Integer Depth
    Do While MacroRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Loop
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow < 1 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    Return LocationRow
End Function

Sub RunForBoundChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-LOOP-003", "loop") = 0 AndAlso RuleIsEnabled("FBL-LOOP-011", "loop") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-bound-inputs"), 3) <> "available" OrElse _
           (RuleIsEnabled("FBL-LOOP-003", "loop") AndAlso _
            Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-entry-results"), 3) <> "available") Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: scalar FOR bound or entry facts are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27Count("K") > NUMERIC_SEMANTIC_WORK_LIMIT OrElse UBound(Schema27Rows) > NUMERIC_SEMANTIC_WORK_LIMIT Then _
        RecordAnalysisFailure "fb-linter: scalar FOR bound work budget exceeded for " + RootPath: Exit Sub
    Dim As UByte Pending(0 To UBound(Schema27Rows))
    Dim As LongInt Locations(0 To UBound(Schema27Rows))
    Dim As LongInt RowIndex = Schema27First("K"), WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 21) = "for-start-expression:" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Mid(Schema27Value(RowIndex, 3), 22))
            Pending(StatementRow) Or= ForBoundFinding(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Complete source validation precedes publication. Missing locations must
    ' never leave a plausible partial list of empty-loop findings.
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Pending(RowIndex) Then
            Locations(RowIndex) = ForBoundLocation(RowIndex, WorkLeft)
            If Locations(RowIndex) = 0 Then
                RecordAnalysisFailure "fb-linter: scalar FOR physical report site is unavailable for " + RootPath
                Exit Sub
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Pending(RowIndex) Then
            Dim As LongInt LocationRow = Locations(RowIndex)
            Dim As String SitePath = Schema27Value(Schema27Find("FILE", Schema27Value(Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3)), 2)
            Dim As Integer SiteLine = CInt(Schema27Number(LocationRow, 5)), SiteColumn = CInt(Schema27Number(LocationRow, 6) + 1)
            If Pending(RowIndex) And 1 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-LOOP-003", _
                "compiler-selected FOR entry test skips the body after converting its bounds and step.", "loop"
            If Pending(RowIndex) And 2 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-LOOP-011", _
                "compiler-selected narrow FOR counter can truncate its original dynamic limit or wrap at an inclusive type endpoint.", "loop"
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

#EndIf
' end of fb_linter_for_bound_rules.bi
