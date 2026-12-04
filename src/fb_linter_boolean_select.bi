' Project: fb-linter Boolean readability policy
' File: fb_linter_boolean_select.bi
' Purpose: Review two-clause SELECT CASE on an original Boolean expression.
' Responsibilities: Native selector type, complete clause ownership and fresh sites.
' This file intentionally does NOT rewrite CASE tests, arm scopes or transfers.
#Ifndef FB_LINTER_BOOLEAN_SELECT_BI
#Define FB_LINTER_BOOLEAN_SELECT_BI

' Clippy's predicate is Boolean selector plus two arms, not a purity or branch
' equivalence proof. FreeBASIC also permits dynamic CASE tests and EXIT SELECT.
' Keep those distinctions explicit in the advice rather than suggesting that
' replacing every such construct with a bare IF is automatically equivalent.
' Scratch state belongs to this synchronous root pass; accepted facts are read-only.
Sub RunBooleanSelectChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-BOOL-038", "boolean") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: Boolean SELECT requires complete native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"parsed-expression-origins", "parsed-macro-expressions", _
            "select-case-inputs", "select-case-lowering-inputs"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: Boolean SELECT requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SELECT_INPUT_WORK_LIMIT, GroupCount = 0, ClauseCount = 0, AlternativeCount = 0
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: Boolean SELECT input index is incomplete for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount = 0
    Dim As String FailureText
    For Slot As LongInt = 1 To GroupCount
        If SemanticValueSpendWork(WorkLeft, "Boolean SELECT traversal budget exceeded", FailureText) = 0 Then Exit For
        If Groups(Slot).ClauseCount <> 2 Then Continue For
        Dim As SemanticExpressionFact Selector
        If SemanticExpressionRead(Schema27Number(Groups(Slot).SelectorRow, 1), Selector) = 0 Then
            FailureText = "Boolean SELECT original selector type is unavailable": Exit For
        End If
        ' Use the original expression, not the promoted integer storage used by
        ' native SELECT lowering. Numeric truthiness is a different policy.
        If Selector.Primitive <> "boolean" OrElse Selector.PointerDepth <> 0 Then Continue For
        Dim As String StatementText = Schema27Value(Groups(Slot).HeaderRow, 1)
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
        Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", StatementText, "start"), 3)
        Dim As String MacroName
        If MacroId > 0 Then
            If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit For
        End If
        If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "Boolean SELECT physical site is unavailable": Exit For
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
        If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "Boolean SELECT physical position is invalid": Exit For
        End If
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            .Path = Schema27Value(FileRow, 2): .LineNumber = CInt(LineValue): .ColumnNumber = CInt(ColumnValue + 1)
            WorkLeft -= Len(.Path) + SizeOf(FormalSpanFinding)
        End With
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "Boolean SELECT work budget exceeded"
    If Len(FailureText) = 0 Then SemanticVerifySourceInputs WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-BOOL-038"
    Dim As String MessageText = "Two CASE clauses dispatch on a Boolean expression. Consider IF/ELSE, preserving one selector evaluation, CASE tests, arm scopes and EXIT SELECT behavior; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: Boolean SELECT publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "boolean", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_boolean_select.bi
