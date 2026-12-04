' Project: fb-linter semantic model reader
' File: fb_linter_semantic_expression_coverage.bi
' Purpose: Verify compiler receipts for complete original expression inputs.
' Responsibilities: Statement ownership, exact EX counts and unavailable inputs.
' This file intentionally does NOT infer operands or validate replacement text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_EXPRESSION_COVERAGE_BI
#Define FB_LINTER_SEMANTIC_EXPRESSION_COVERAGE_BI

Function Schema27ParsedExpressionInputs(ByVal StatementRow As LongInt) As Integer
    If StatementRow = 0 Then Return 0
    If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal)), _
        "parsed-expression-input-coverage"), 3) <> "available" Then Return 0
    ' IIf owns separate H/K inputs rather than an EX operation. Older EX-only
    ' receipts cannot certify that an IIf pair was not omitted from the model.
    If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal)), _
        "parsed-iif-input-counts"), 3) <> "available" Then Return 0
    If Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), _
        "parsed-iif-count:" + Schema27Value(StatementRow, 1)) = 0 Then Return 0
    Return (Schema27Value(Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), _
        "parsed-expression-inputs:" + Schema27Value(StatementRow, 1)), 4) = "available")
End Function

Function Schema27ValidateParsedExpressionInputs() As Integer
    Dim As LongInt RowIndex = Schema27First("K"), StatementRow, CountRow
    Dim As String PropertyText, PrefixText
    Do While RowIndex > 0
        PropertyText = Schema27Value(RowIndex, 3)
        PrefixText = ""
        If Left(PropertyText, Len("parsed-operand-count:")) = "parsed-operand-count:" Then PrefixText = "parsed-operand-count:"
        If Left(PropertyText, Len("parsed-expression-inputs:")) = "parsed-expression-inputs:" Then PrefixText = "parsed-expression-inputs:"
        If Left(PropertyText, Len("parsed-iif-count:")) = "parsed-iif-count:" Then PrefixText = "parsed-iif-count:"
        If Len(PrefixText) > 0 Then
            Dim As String StatementId = Mid(PropertyText, Len(PrefixText) + 1)
            StatementRow = Schema27Find("ST", StatementId)
            If StatementRow = 0 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Value(RowIndex, 2) <> Schema27Value(StatementRow, 4) OrElse _
               Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), PropertyText) <> RowIndex Then Return 0
            Dim As String FeatureText = "parsed-expression-input-coverage"
            If PrefixText = "parsed-iif-count:" Then FeatureText = "parsed-iif-input-counts"
            If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal)), _
                FeatureText), 3) <> "available" Then Return 0
            Schema27Rows(RowIndex).WorkCount = 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1)), 3))
        If StatementRow > 0 Then
            CountRow = Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), _
                "parsed-operand-count:" + Schema27Value(StatementRow, 1))
            If CountRow > 0 Then
                Schema27Rows(CountRow).WorkCount += 1
                If Schema27Value(Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), _
                    "parsed-expression-inputs:" + Schema27Value(StatementRow, 1)), 4) = "available" Then
                    If Schema27Value(RowIndex, 4) = "0" Then Return 0
                    If Schema20Choice(Schema27Value(RowIndex, 2), "|binary|intrinsic-binary|") AndAlso _
                       Schema27Value(RowIndex, 5) = "0" Then Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "parsed-iif" Then
            StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 4)), 3))
            If StatementRow > 0 Then
                CountRow = Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), _
                    "parsed-iif-count:" + Schema27Value(StatementRow, 1))
                If CountRow > 0 Then Schema27Rows(CountRow).WorkCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), _
            "parsed-iif-input-counts"), 3) = "available" Then
            CountRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 4), _
                "parsed-iif-count:" + Schema27Value(RowIndex, 1))
            Dim As LongInt IifCount
            If CountRow = 0 OrElse FblintParseSemanticInteger(Schema27Value(CountRow, 4), IifCount) = 0 OrElse _
               IifCount <> Schema27Rows(CountRow).WorkCount Then Return 0
        End If
        If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), _
            "parsed-expression-input-coverage"), 3) = "available" Then
            Dim As String StatementId = Schema27Value(RowIndex, 1)
            CountRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 4), "parsed-operand-count:" + StatementId)
            Dim As LongInt ExpectedCount
            Dim As String Coverage = Schema27Value(Schema27Find("K", "symbol", Schema27Value(RowIndex, 4), _
                "parsed-expression-inputs:" + StatementId), 4)
            If CountRow = 0 OrElse FblintParseSemanticInteger(Schema27Value(CountRow, 4), ExpectedCount) = 0 OrElse _
               ExpectedCount <> Schema27Rows(CountRow).WorkCount OrElse _
               (Coverage <> "available" AndAlso Coverage <> "unavailable") Then Return 0
            If Coverage = "available" AndAlso Schema27Value(Schema27Find("STE", StatementId), 3) <> "parsed" Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_expression_coverage.bi
