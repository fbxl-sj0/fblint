' Project: fb-linter compiler integration
' File: fb_linter_semantic_array_initializers.bi
' Purpose: Validate original array elements before TYPEINI lowering.
' Responsibilities: Source arrays, dimensions, accepted inputs and capabilities.
' This file intentionally does NOT infer initializer roles from delimiters.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_ARRAY_INITIALIZERS_BI
#Define FB_LINTER_SEMANTIC_ARRAY_INITIALIZERS_BI

Function Schema27ValidateArrayInitializer(ByVal RowIndex As LongInt, Fields() As String, _
    Ranks() As LongInt, Modules() As LongInt) As Integer
    If Fields(1) <> "expression" OrElse Schema20Choice(Fields(3), _
       "|array-initializer-symbol|array-initializer-dimension|array-initializer-kind|") = 0 Then Return 0
    Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(2))
    Dim As LongInt SymbolProperty = Schema27Find("K", "expression", Fields(2), "array-initializer-symbol")
    Dim As LongInt DimensionProperty = Schema27Find("K", "expression", Fields(2), "array-initializer-dimension")
    Dim As LongInt KindProperty = Schema27Find("K", "expression", Fields(2), "array-initializer-kind")
    If ExpressionRow = 0 OrElse SymbolProperty = 0 OrElse DimensionProperty = 0 OrElse KindProperty = 0 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(SymbolProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(DimensionProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(KindProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "original-array-initializer-inputs"), 3) <> "available" Then Return 0
    Dim As String SymbolText = Schema27Value(SymbolProperty, 4)
    Dim As String DimensionText = Schema27Value(DimensionProperty, 4)
    If Schema20Decimal(SymbolText, 0) = 0 OrElse Schema20Decimal(DimensionText, 0) = 0 Then Return 0
    Dim As LongInt SymbolId = Schema27Number(SymbolProperty, 4)
    Dim As LongInt DimensionValue = Schema27Number(DimensionProperty, 4)
    If SymbolId < 1 OrElse SymbolId > UBound(Ranks) OrElse _
       DimensionValue < 1 OrElse DimensionValue > 8 Then Return 0
    If Modules(SymbolId) <> ModuleOrdinal OrElse Ranks(SymbolId) <> DimensionValue Then Return 0
    Dim As LongInt SymbolRow = Schema27Subject("symbol", SymbolText)
    Dim As LongInt TypeRow = Schema27Find("T", SymbolText)
    If SymbolRow = 0 OrElse TypeRow = 0 OrElse _
       Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(TypeRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(TypeRow, 18) <> "source" Then Return 0
    If Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
       Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
    If Schema20Choice(Schema27Value(KindProperty, 4), "|assignment|constructor|") = 0 Then Return 0
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", Fields(2)), 3)
    If Len(StatementText) = 0 OrElse _
       Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_array_initializers.bi
