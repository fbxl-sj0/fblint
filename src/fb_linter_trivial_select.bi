' Project: fb-linter SELECT readability policy
' File: fb_linter_trivial_select.bi
' Purpose: Review native selections with a trivial label/default structure.
' Responsibilities: Complete label counts, macro policy and fresh physical sites.
' This file intentionally does NOT rewrite expressions, scopes or EXIT targets.
#Ifndef FB_LINTER_TRIVIAL_SELECT_BI
#Define FB_LINTER_TRIVIAL_SELECT_BI

Enum TrivialSelectKind
    TRIVIAL_SELECT_NONE = 0
    TRIVIAL_SELECT_DEFAULT_ONLY
    TRIVIAL_SELECT_SINGLE_LABEL
    TRIVIAL_SELECT_ELSE_PAIR
End Enum

Type TrivialSelectFinding
    Site As FormalSpanFinding
    Kind As TrivialSelectKind
End Type

Const TRIVIAL_SELECT_FINDING_LIMIT As LongInt = 100000

Private Function TrivialSelectMessage(ByVal Kind As TrivialSelectKind) As String
    Dim As String PrefixText
    Select Case Kind
    Case TRIVIAL_SELECT_DEFAULT_ONLY
        PrefixText = "SELECT CASE has only CASE ELSE. Review whether a scoped body would be clearer. "
    Case TRIVIAL_SELECT_SINGLE_LABEL
        PrefixText = "SELECT CASE has only one case label. Consider IF. "
    Case TRIVIAL_SELECT_ELSE_PAIR
        PrefixText = "SELECT CASE has one case label and CASE ELSE. Consider IF/ELSE. "
    End Select
    Return PrefixText + "Preserve selector/CASE evaluation, comparisons, arm scopes, labels, cleanup and EXIT SELECT behavior; no automatic rewrite."
End Function

' Source CASE clauses and switch labels are different counts. Each comma
' alternative is a label; a range is one label, not one label per value.
' LLVM offers diagnostics rather than a fix-it for these cases. Native FB
' CASE tests may execute work and branch scopes can own cleanup, so this pass
' makes no automatic-equivalence or no-effects claim, even for CASE ELSE only.
' All scratch belongs to this synchronous root pass; shared facts are read-only.
Sub RunTrivialSelectChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-CF-015", "cf") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: trivial SELECT requires complete native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"parsed-expression-origins", "parsed-macro-expressions", _
            "select-case-inputs", "select-case-lowering-inputs"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: trivial SELECT requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SELECT_INPUT_WORK_LIMIT, GroupCount = 0, ClauseCount = 0, AlternativeCount = 0
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: trivial SELECT input index is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt LabelCounts()
    ReDim LabelCounts(0 To GroupCount)
    Dim As String FailureText
    For Slot As LongInt = 1 To ClauseCount
        If SemanticValueSpendWork(WorkLeft, "trivial SELECT label budget exceeded", FailureText) = 0 Then Exit For
        With Clauses(Slot)
            If .IsElse Then
                LabelCounts(.GroupSlot) += 1
            Else
                LabelCounts(.GroupSlot) += .AlternativeCount
            End If
        End With
    Next Slot
    Dim As TrivialSelectFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount = 0
    For Slot As LongInt = 1 To GroupCount
        If Len(FailureText) Then Exit For
        If SemanticValueSpendWork(WorkLeft, "trivial SELECT traversal budget exceeded", FailureText) = 0 Then Exit For
        Dim As TrivialSelectKind Kind = TRIVIAL_SELECT_NONE
        Select Case LabelCounts(Slot)
        Case 1
            Kind = IIf(Groups(Slot).HasElse, TRIVIAL_SELECT_DEFAULT_ONLY, TRIVIAL_SELECT_SINGLE_LABEL)
        Case 2
            If Groups(Slot).HasElse Then Kind = TRIVIAL_SELECT_ELSE_PAIR
        End Select
        If Kind = TRIVIAL_SELECT_NONE Then Continue For
        Dim As String StatementText = Schema27Value(Groups(Slot).HeaderRow, 1)
        Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", StatementText, "start"), 3)
        ' IgnoreMacros concerns only the SELECT opening, not a macro used in
        ' its selector, CASE label, body or closing statement.
        If Options.TrivialSelectIgnoreMacros AndAlso MacroId > 0 Then Continue For
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
        Dim As String MacroName
        If MacroId > 0 Then
            If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit For
        End If
        If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "trivial SELECT physical site is unavailable": Exit For
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
        If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "trivial SELECT physical position is invalid": Exit For
        End If
        If PendingCount >= TRIVIAL_SELECT_FINDING_LIMIT Then FailureText = "trivial SELECT finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            Dim As LongInt NewCapacity = (UBound(Pending) + 1) * 2
            If NewCapacity > TRIVIAL_SELECT_FINDING_LIMIT Then NewCapacity = TRIVIAL_SELECT_FINDING_LIMIT
            ReDim Preserve Pending(0 To NewCapacity - 1)
        End If
        With Pending(PendingCount)
            .Site.Path = Schema27Value(FileRow, 2): .Site.LineNumber = CInt(LineValue): .Site.ColumnNumber = CInt(ColumnValue + 1)
            .Kind = Kind
            WorkLeft -= Len(.Site.Path) + SizeOf(TrivialSelectFinding)
        End With
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "trivial SELECT work budget exceeded"
    If Len(FailureText) = 0 Then SemanticVerifySourceInputs WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-CF-015"
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, TrivialSelectMessage(.Kind)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: trivial SELECT publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, TrivialSelectMessage(.Kind), "cf", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_trivial_select.bi
