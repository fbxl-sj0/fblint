' Project: fb-linter
' File: fb_linter_string_length_rules.bi
' Purpose: Review dynamic String emptiness comparisons from original queries.
' Responsibilities: Parsed LEN inputs, exact zero values and comparison sites.
' This file intentionally does NOT recognize LEN from source spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_LENGTH_RULES_BI
#Define FB_LINTER_STRING_LENGTH_RULES_BI

' Parser predecessors preserve the LEN receipt after runtime lowering.
' Grouping preserves that operation; arithmetic around LEN changes it.
Function StringLengthDynamicQuery(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Depth
    Do While ExpressionRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
        If ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Value(Schema27Find("K", "expression", IdentityText, "size-query-kind"), 4) = "len" Then
            Return (Schema27Number(Schema27Find("K", "expression", IdentityText, "size-query-dtype"), 4) = 17 AndAlso _
                Schema27Value(Schema27Find("K", "expression", IdentityText, "size-query-input"), 4) = "expression")
        End If
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        If Schema27Value(OperandRow, 2) <> "group" Then Return 0
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Loop
    Return 0
End Function

Sub RunStringLengthChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       RuleIsEnabled("FBL-STR-017", "str") = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "size-query-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original string length inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt MaxExpressionId, WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As UByte Unevaluated(), Pending()
    Dim As LongInt OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To MaxExpressionId)
    Dim As LongInt OperandRow = Schema27First("EX")
    Do While OperandRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(OperandRow, 1)
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
        Dim As String OperationText = Schema27Value(OperandRow, 3)
        If Unevaluated(ExpressionId) = 0 AndAlso Schema27Value(OperandRow, 2) = "binary" AndAlso _
           (OperationText = "equal" OrElse OperationText = "not-equal") AndAlso _
           Schema27Value(ExpressionRow, 11) <> "overloaded" Then
            Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
            Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
            If (NumericPolicyZero(RightRow) AndAlso StringLengthDynamicQuery(LeftRow, OriginHeads(), NextOrigins(), WorkLeft)) OrElse _
               (NumericPolicyZero(LeftRow) AndAlso StringLengthDynamicQuery(RightRow, OriginHeads(), NextOrigins(), WorkLeft)) Then Pending(ExpressionId) = 1
        End If
        OperandRow = Schema27Rows(OperandRow).NextTag
    Loop
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: string length traversal budget exhausted for " + RootPath
        Exit Sub
    End If
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Pending(ExpressionId) Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), -1, _
            "FBL-STR-017", "compiler-confirmed dynamic String length is compared with zero; compare the value directly with an empty string for clarity.", "str"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_string_length_rules.bi
