' Project: fb-linter compiler integration
' File: fb_linter_semantic_query_inputs.bi
' Purpose: Validate compiler-owned unevaluated query operand intervals.
' Responsibilities: Complete markers, expression identities and module ownership.
' This file intentionally does NOT recover TYPEOF or SIZEOF roles from source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_QUERY_INPUTS_BI
#Define FB_LINTER_SEMANTIC_QUERY_INPUTS_BI

' Expression IDs are issued consecutively within each compiler transaction.
' A range covers every parsed operand, including folded calls and casts.
' Nested queries can repeat an immutable input marker but retain distinct ranges.
Const QUERY_INPUT_EXPRESSION_LIMIT As LongInt = 1000000
' K rows are scanned twice and E rows once. Scale that work with the accepted
' record ceiling, while keeping repeated query-range expansion independently
' bounded against malformed or overlapping intervals.
Const QUERY_INPUT_RANGE_EXPANSION_WORK_LIMIT As LongInt = 8000000
Const QUERY_INPUT_NAMESPACE_CLASS As LongInt = 8

Private Function Schema27QueryInputRange(ByVal PropertyRow As LongInt, Marked() As UByte, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String PropertyText = Schema27Value(PropertyRow, 3)
    Dim As String Payload = Schema27Value(PropertyRow, 4)
    Dim As LongInt RangeId
    Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(PropertyRow, 2))
    Dim As LongInt ModuleOrdinal = Schema27Rows(PropertyRow).ModuleOrdinal
    If Schema27Value(PropertyRow, 1) <> "symbol" OrElse OwnerRow = 0 OrElse _
       Schema27Rows(PropertyRow).AliasIndex <> 0 OrElse Schema20Decimal(Mid(PropertyText, 25), 0) = 0 OrElse _
       FblintParseSemanticInteger(Mid(PropertyText, 25), RangeId) = 0 OrElse RangeId < 1 OrElse _
       Schema27Number(OwnerRow, 3) <> QUERY_INPUT_NAMESPACE_CLASS OrElse _
       Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse FblintTsvFieldCount(Payload) <> 3 Then Return 0
    Dim As String FirstText = FblintTsvField(Payload, 0)
    Dim As String LastText = FblintTsvField(Payload, 1)
    Dim As LongInt FirstId, LastId
    If Schema20Decimal(FirstText, 0) = 0 OrElse Schema20Decimal(LastText, 0) = 0 OrElse _
       FblintParseSemanticInteger(FirstText, FirstId) = 0 OrElse FblintParseSemanticInteger(LastText, LastId) = 0 OrElse _
       Schema20Choice(FblintTsvField(Payload, 2), "|typeof|sizeof|") = 0 Then Return 0
    If FirstId < 1 OrElse LastId < FirstId OrElse LastId > QUERY_INPUT_EXPRESSION_LIMIT Then Return 0
    WorkLeft -= LastId - FirstId + 1
    If WorkLeft < 0 Then Return 0
    For ExpressionId As LongInt = FirstId To LastId
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           (Marked(ExpressionRow) And 1) = 0 Then Return 0
        Marked(ExpressionRow) Or= 2
    Next ExpressionId
    Return -1
End Function

Function Schema27ValidateQueryInputs() As Integer
    Dim As LongInt WorkLeft = Schema27RowCount * 2 + _
        QUERY_INPUT_RANGE_EXPANSION_WORK_LIMIT
    Dim As UByte Marked()
    ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, 18) = "unevaluated-query-" Then
            Dim As String ModuleText = LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleText, "unevaluated-query-inputs"), 3) <> "available" Then Return 0
            If PropertyText = "unevaluated-query-input" Then
                Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
                If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 4) <> "1" OrElse _
                   ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                Marked(ExpressionRow) Or= 1
            ElseIf Left(PropertyText, 24) <> "unevaluated-query-range-" Then
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Left(Schema27Value(RowIndex, 3), 24) = "unevaluated-query-range-" Then
            If Schema27QueryInputRange(RowIndex, Marked(), WorkLeft) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Marked(RowIndex) = 1 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return WorkLeft >= 0
End Function

#EndIf
' end of fb_linter_semantic_query_inputs.bi
