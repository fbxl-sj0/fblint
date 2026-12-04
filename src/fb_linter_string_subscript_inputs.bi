' Project: fb-linter compiler integration
' File: fb_linter_string_subscript_inputs.bi
' Purpose: Validate original string storage and index inputs before lowering.
' Responsibilities: Independent groups, module counts and exact statement owners.
' This file intentionally does NOT infer an index from the resulting address.
#Ifndef FB_LINTER_STRING_SUBSCRIPT_INPUTS_BI
#Define FB_LINTER_STRING_SUBSCRIPT_INPUTS_BI

Private Function SignedByteStringInputs(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As UByte Marked()
    Dim As Long Counts(), Closures()
    ReDim Marked(0 To Schema27RowCount)
    ReDim Counts(0 To Schema27Count("M")), Closures(0 To Schema27Count("M"))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "string-index-input" Then
            Dim As LongInt ResultRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            Dim As LongInt StorageRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            Dim As LongInt IndexRow = Schema27Find("E", Schema27Value(RowIndex, 6))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String ResultText = Schema27Value(RowIndex, 2)
            Dim As LongInt StorageProperty = Schema27Find("K", "expression", ResultText, "string-index-operand")
            Dim As LongInt IndexProperty = Schema27Find("K", "expression", ResultText, "string-index-index")
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               ResultRow = 0 OrElse StorageRow = 0 OrElse IndexRow = 0 OrElse StorageProperty = 0 OrElse IndexProperty = 0 Then Exit Do
            If Marked(ResultRow) OrElse Schema27Rows(ResultRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(StorageRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(IndexRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(StorageProperty).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(IndexProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(StorageProperty, 4) <> Schema27Value(RowIndex, 4) OrElse _
               Schema27Value(IndexProperty, 4) <> Schema27Value(RowIndex, 6) OrElse _
               Schema27Number(StorageRow, 1) >= Schema27Number(ResultRow, 1) OrElse _
               Schema27Number(IndexRow, 1) >= Schema27Number(ResultRow, 1) Then Exit Do
            Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", ResultText), 3)
            If Len(StatementText) = 0 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" OrElse _
               Schema27Value(Schema27Find("OWN", "expression", Schema27Value(StorageRow, 1)), 3) <> StatementText OrElse _
               Schema27Value(Schema27Find("OWN", "expression", Schema27Value(IndexRow, 1)), 3) <> StatementText Then Exit Do
            Dim As LongInt DataTypeId = Schema27Number(StorageRow, 12)
            Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(DataTypeId And 31)))
            If (DataTypeId And &H1E0) <> 0 OrElse Schema27Number(StorageRow, 14) <> 0 OrElse _
               (Schema27Value(TypeRow, 3) <> "string" AndAlso (DataTypeId And 31) <> 4 AndAlso (DataTypeId And 31) <> 7) Then Exit Do
            Marked(ResultRow) = 1: Counts(ModuleOrdinal) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "string subscript original inputs are inconsistent": Return 0
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If KeyText = "string-index-operand" OrElse KeyText = "string-index-index" Then
            Dim As LongInt ResultRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ResultRow = 0 OrElse Marked(ResultRow) = 0 Then Exit Do
        ElseIf Left(KeyText, 19) = "string-index-count:" Then
            Dim As String CountText = Schema27Value(RowIndex, 4)
            Dim As LongInt ValueCount
            Dim As LongInt NamespaceRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse NamespaceRow = 0 OrElse _
               Schema27Number(NamespaceRow, 3) <> 8 OrElse Schema27Rows(NamespaceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Closures(ModuleOrdinal) OrElse Mid(KeyText, 20) <> LTrim(Str(ModuleOrdinal)) OrElse _
               FblintParseSemanticInteger(CountText, ValueCount) = 0 OrElse ValueCount < 0 OrElse _
               CountText <> LTrim(Str(ValueCount)) OrElse ValueCount <> Counts(ModuleOrdinal) Then Exit Do
            Closures(ModuleOrdinal) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "string subscript coverage closure is inconsistent": Return 0
    For ModuleOrdinal As LongInt = 1 To UBound(Closures)
        If Closures(ModuleOrdinal) = 0 Then FailureText = "string subscript coverage closure is unavailable": Return 0
    Next ModuleOrdinal
    Return -1
End Function

#EndIf
' end of fb_linter_string_subscript_inputs.bi
