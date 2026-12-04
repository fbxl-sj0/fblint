' Project: fb-linter compiler integration
' File: fb_linter_semantic_array_bounds.bi
' Purpose: Validate array bound queries retained before constant folding.
' Responsibilities: Query kind, resolved storage and original/selected dimensions.
' This file intentionally does NOT infer allocation or emptiness from a query.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_ARRAY_BOUNDS_BI
#Define FB_LINTER_SEMANTIC_ARRAY_BOUNDS_BI

Function Schema27ValidateArrayBound(ByVal RowIndex As LongInt, Fields() As String, _
    ArrayModules() As LongInt) As Integer
    If Fields(1) <> "expression" OrElse Schema20Choice(Fields(3), _
        "|array-bound-kind|array-bound-symbol|array-bound-dimension|array-bound-dimension-explicit|array-bound-selected-dimension|") = 0 Then Return 0
    Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(2))
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       (Schema27Number(ExpressionRow, 12) And &H1FF) <> 8 OrElse Schema27Number(ExpressionRow, 14) <> 0 OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "array-bound-query-inputs"), 3) <> "available" Then Return 0
    Dim As String RequiredKeys(0 To 3) = {"array-bound-kind", "array-bound-symbol", "array-bound-dimension", "array-bound-selected-dimension"}
    For KeyIndex As Integer = 0 To 3
        Dim As LongInt PropertyRow = Schema27Find("K", "expression", Fields(2), RequiredKeys(KeyIndex))
        If PropertyRow = 0 OrElse Schema27Rows(PropertyRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    Next KeyIndex
    Dim As String KindText = Schema27Value(Schema27Find("K", "expression", Fields(2), "array-bound-kind"), 4)
    If Schema20Choice(KindText, "|lower|upper|") = 0 Then Return 0
    Dim As String SymbolText = Schema27Value(Schema27Find("K", "expression", Fields(2), "array-bound-symbol"), 4)
    If Schema20Decimal(SymbolText, 0) = 0 Then Return 0
    Dim As LongInt SymbolId = ValLng(SymbolText)
    Dim As LongInt SymbolRow = Schema27Subject("symbol", SymbolText)
    If SymbolId < 1 OrElse SymbolId > UBound(ArrayModules) OrElse SymbolRow = 0 OrElse _
       ArrayModules(SymbolId) <> ModuleOrdinal OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       (Schema27Number(SymbolRow, 3) <> 1 AndAlso Schema27Number(SymbolRow, 3) <> 12) Then Return 0
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", Fields(2)), 3)
    If Len(StatementText) = 0 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
    Dim As String DimensionText = Schema27Value(Schema27Find("K", "expression", Fields(2), "array-bound-dimension"), 4)
    Dim As LongInt ExplicitProperty = Schema27Find("K", "expression", Fields(2), "array-bound-dimension-explicit")
    Dim As String ExplicitText = Schema27Value(ExplicitProperty, 4)
    If ExplicitProperty = 0 Then
        ' Earlier schema-27 producers emitted only explicit dimensions.
        If DimensionText = "0" Then Return 0
        ExplicitText = "1"
    ElseIf Schema20Choice(ExplicitText, "|0|1|") = 0 Then
        Return 0
    End If
    If (ExplicitText = "1" AndAlso Schema20Decimal(DimensionText, 0) = 0) OrElse _
       (ExplicitText = "0" AndAlso DimensionText <> "0") Then Return 0
    Dim As LongInt OriginalId = 0
    For KeyIndex As Integer = 2 To 3
        Dim As String InputText = Schema27Value(Schema27Find("K", "expression", Fields(2), RequiredKeys(KeyIndex)), 4)
        If KeyIndex = 2 AndAlso ExplicitText = "0" Then
            If InputText <> "0" Then Return 0
            Continue For
        End If
        If Schema20Decimal(InputText, 0) = 0 Then Return 0
        Dim As LongInt InputRow = Schema27Subject("expression", InputText)
        If InputRow = 0 OrElse Schema27Number(InputRow, 1) >= Schema27Number(ExpressionRow, 1) OrElse _
           Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Value(Schema27Find("OWN", "expression", InputText), 3) <> StatementText Then Return 0
        If KeyIndex = 2 Then
            OriginalId = Schema27Number(InputRow, 1)
        ElseIf (ExplicitText = "1" AndAlso Schema27Number(InputRow, 1) < OriginalId) OrElse _
               (Schema27Number(InputRow, 12) And &H1FF) <> 8 OrElse _
               Schema27Number(InputRow, 14) <> 0 Then
            Return 0
        End If
    Next KeyIndex
    Return -1
End Function

Function Schema27ValidateArrayBoundCoverage() As Integer
    Dim As UByte Marked()
    ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "array-bound-query" Then
            Dim As LongInt ExpressionRow = Schema27Subject("expression", Schema27Value(RowIndex, 4))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               Schema27Value(RowIndex, 6) <> "0" OrElse ExpressionRow = 0 OrElse Marked(ExpressionRow) Then Return 0
            Dim As LongInt SymbolProperty = Schema27Find("K", "expression", Schema27Value(RowIndex, 4), "array-bound-symbol")
            If SymbolProperty = 0 OrElse Schema27Value(SymbolProperty, 4) <> Schema27Value(RowIndex, 2) OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Find("K", "expression", Schema27Value(RowIndex, 4), "array-bound-kind") = 0 Then Return 0
            Marked(ExpressionRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "array-bound-symbol" Then
            If Marked(Schema27Subject("expression", Schema27Value(RowIndex, 2))) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_array_bounds.bi
