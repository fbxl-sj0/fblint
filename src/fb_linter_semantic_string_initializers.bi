' Project: fb-linter compiler integration
' File: fb_linter_semantic_string_initializers.bi
' Purpose: Validate accepted fixed-character initializer destinations.
' Responsibilities: Complete receipts, storage widths and declaration ownership.
' This file intentionally does NOT infer an initializer from nearby source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_STRING_INITIALIZERS_BI
#Define FB_LINTER_SEMANTIC_STRING_INITIALIZERS_BI

Function Schema27ValidateStringInitializer(ByVal RowIndex As LongInt, Fields() As String) As Integer
    If Fields(1) <> "expression" OrElse Schema20Choice(Fields(3), _
        "|string-initializer-symbol|string-initializer-dtype|string-initializer-bytes|string-initializer-copy|") = 0 Then Return 0
    Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(2))
    Dim As LongInt SymbolProperty = Schema27Find("K", "expression", Fields(2), "string-initializer-symbol")
    Dim As LongInt TypeProperty = Schema27Find("K", "expression", Fields(2), "string-initializer-dtype")
    Dim As LongInt BytesProperty = Schema27Find("K", "expression", Fields(2), "string-initializer-bytes")
    If ExpressionRow = 0 OrElse SymbolProperty = 0 OrElse TypeProperty = 0 OrElse BytesProperty = 0 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Dim As LongInt CopyProperty = Schema27Find("K", "expression", Fields(2), "string-initializer-copy")
    Dim As String CopyCoverage = Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "string-initializer-copy-contracts"), 3)
    If CopyCoverage = "available" Then
        If CopyProperty = 0 OrElse Schema27Rows(CopyProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema20Choice(Schema27Value(CopyProperty, 4), "|unselected|ambiguous|runtime-terminated|runtime-counted|runtime-wide|static-bytes|static-wide|") = 0 Then Return 0
    ElseIf CopyProperty > 0 Then
        Return 0
    End If
    For PropertyRow As LongInt = 0 To 2
        Dim As LongInt PropertyIndex = IIf(PropertyRow = 0, SymbolProperty, IIf(PropertyRow = 1, TypeProperty, BytesProperty))
        Dim As String ValueText = Schema27Value(PropertyIndex, 4)
        If Schema20Decimal(ValueText, 0) = 0 OrElse Schema27Rows(PropertyIndex).ModuleOrdinal <> ModuleOrdinal Then Return 0
    Next PropertyRow
    If Schema27Value(Schema27Find("K", "expression", Fields(2), Fields(3)), 4) <> Fields(4) OrElse _
       Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "string-initializer-targets"), 3) <> "available" Then Return 0
    Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(SymbolProperty, 4))
    If SymbolRow = 0 OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    Select Case Schema27Number(SymbolRow, 3)
    Case 1, 12 ' Compiler variable or field, never a type-name or procedure.
    Case Else: Return 0
    End Select
    Dim As LongInt DataTypeId = Schema27Number(TypeProperty, 4)
    If DataTypeId <> Schema27Number(SymbolRow, 4) OrElse _
       Schema27Value(BytesProperty, 4) <> Schema27Value(SymbolRow, 9) OrElse _
       (Schema27Number(SymbolRow, 7) And &H40000) <> 0 Then Return 0
    If DataTypeId < 0 OrElse (DataTypeId And &H1E0) <> 0 Then Return 0
    Select Case Schema27PrimitiveName(DataTypeId, ModuleOrdinal)
    Case "zstring", "wstring", "fixed-string"
    Case Else: Return 0
    End Select
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", Fields(2)), 3)
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
    Return -1
End Function

Function Schema27ValidateStringInitializerCoverage() As Integer
    Dim As UByte Marked()
    ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "string-initializer" Then
            Dim As LongInt ExpressionRow = Schema27Subject("expression", Schema27Value(RowIndex, 4))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               Schema27Value(RowIndex, 6) <> "0" OrElse ExpressionRow = 0 OrElse Marked(ExpressionRow) Then Return 0
            Dim As LongInt SymbolProperty = Schema27Find("K", "expression", Schema27Value(RowIndex, 4), "string-initializer-symbol")
            If SymbolProperty = 0 OrElse Schema27Value(SymbolProperty, 4) <> Schema27Value(RowIndex, 2) OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            Marked(ExpressionRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "string-initializer-symbol" Then
            If Marked(Schema27Subject("expression", Schema27Value(RowIndex, 2))) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_string_initializers.bi
