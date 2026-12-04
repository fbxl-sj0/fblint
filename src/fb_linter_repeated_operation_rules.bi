' Project: fb-linter
' File: fb_linter_repeated_operation_rules.bi
' Purpose: Review built-in operations that repeat a stable operand value.
' Responsibilities: Original operands, selected domains and atomic review advice.
' This file intentionally does NOT remove evaluation or assume a nonzero divisor.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_REPEATED_OPERATION_RULES_BI
#Define FB_LINTER_REPEATED_OPERATION_RULES_BI

Sub RunRepeatedOperationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-NUM-048", "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-numeric-operands"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-string-format-inputs"), 3) <> "available" OrElse _
           IifExpressionInputsAvailable(ModuleOrdinal) = 0 Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: repeated operation operands are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As RepeatedValueContext Context
    RepeatedValueIndex Context, WorkLeft
    Dim As UByte Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 3), "|subtract|divide|integer-divide|and|or|xor|logical-and|logical-or|") Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            If ExpressionRow > 0 AndAlso Context.Unevaluated(Schema27Number(ExpressionRow, 1)) = 0 Then
                Dim As Integer Floating
                If RepeatedPair(ExpressionRow, Context, Floating, WorkLeft) Then Pending(ExpressionRow) = IIf(Floating, 2, 1)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: repeated operation work budget exceeded for " + RootPath: Exit Sub
    End If
    If Context.StorageOriginsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: original indexed storage links are unavailable for " + RootPath: Exit Sub
    End If
    Dim As RepeatedOperationSite Sites()
    Dim As LongInt SiteCount
    Dim As String FailureText
    CollectRepeatedOperationSites Pending(), Sites(), SiteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    For Slot As LongInt = 1 To SiteCount
        Dim As LongInt ExpressionRow = Sites(Slot).ExpressionRow
        Dim As String MessageText = "built-in operation repeats the same stable operand value; review whether a different operand was intended. Preserve evaluation and check zero divisors before simplifying."
        If Pending(ExpressionRow) = 2 Then MessageText = "floating operation repeats the same stable operand value; review the intent while preserving NaN, infinity, signed-zero and divisor behavior."
        ConstantReportAt Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, "FBL-NUM-048", MessageText, "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_repeated_operation_rules.bi
