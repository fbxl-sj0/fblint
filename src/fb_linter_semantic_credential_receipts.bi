' Project: fb-linter compiler model reader
' File: fb_linter_semantic_credential_receipts.bi
' Purpose: Validate source assignment destinations and formal default inputs.
' Responsibilities: Complete receipt groups, ownership and default relations.
' This file intentionally does NOT classify credential names or string values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_CREDENTIAL_RECEIPTS_BI
#Define FB_LINTER_SEMANTIC_CREDENTIAL_RECEIPTS_BI

Declare Function ExpressionReceiptOriginalFormal(ByRef IdentityText As String, _
    ByVal ModuleOrdinal As LongInt) As Integer

Function Schema27CredentialCapability(ByVal ModuleOrdinal As LongInt, _
    ByVal FeatureText As String) As Integer
    Return (Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
        FeatureText), 3) = "available")
End Function

Function Schema27ValidateCredentialReceipt(ByVal RowIndex As LongInt, _
    Fields() As String) As Integer
    Dim As String PropertyText = Fields(3)
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If PropertyText = "source-assignment-symbol" OrElse _
       PropertyText = "source-assignment-kind" Then
        Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(2))
        Dim As LongInt SymbolProperty = Schema27Find( _
            "K", "expression", Fields(2), "source-assignment-symbol")
        Dim As LongInt KindProperty = Schema27Find( _
            "K", "expression", Fields(2), "source-assignment-kind")
        If Fields(1) <> "expression" OrElse ExpressionRow = 0 OrElse _
           SymbolProperty = 0 OrElse KindProperty = 0 OrElse _
           Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Rows(SymbolProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Rows(KindProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27CredentialCapability(ModuleOrdinal, _
               "source-assignment-targets") = 0 Then Return 0
        Dim As LongInt SymbolId = Schema27Number(SymbolProperty, 4)
        Dim As LongInt SymbolRow = Schema27Subject("symbol", LTrim(Str(SymbolId)))
        Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SymbolId)))
        If SymbolId < 1 OrElse SymbolRow = 0 OrElse TypeRow = 0 OrElse _
           Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Rows(TypeRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        Select Case Schema27Number(SymbolRow, 3)
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR, FBLINT_SEMANTIC_SYMBOL_CLASS_CONST, _
             FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM, FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD
        Case Else: Return 0
        End Select
        If Schema20Choice(Schema27Value(KindProperty, 4), _
            "|assignment|initializer|") = 0 Then Return 0
        Return -1
    End If
    If PropertyText = "formal-default-expression" Then
        Dim As LongInt ParameterRow = Schema27Subject("symbol", Fields(2))
        Dim As LongInt ParameterType = Schema27Find("T", Fields(2))
        Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(4))
        If Fields(1) <> "symbol" OrElse ParameterRow = 0 OrElse _
           ParameterType = 0 OrElse ExpressionRow = 0 OrElse _
           Schema27Number(ParameterRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
           ExpressionReceiptOriginalFormal(Fields(2), ModuleOrdinal) = 0 OrElse _
           Schema27Rows(ParameterRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Rows(ParameterType).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27CredentialCapability(ModuleOrdinal, _
               "formal-default-inputs") = 0 Then Return 0
        Return -1
    End If
    Return 0
End Function

Function Schema27ValidateCredentialDefaultRelation(ByVal RowIndex As LongInt, _
    Fields() As String) As Integer
    If Fields(5) <> "default-initializer" Then Return -1
    Dim As LongInt ParameterRow = Schema27Subject("symbol", Fields(2))
    Dim As LongInt ParameterType = Schema27Find("T", Fields(2))
    Dim As LongInt InitializerRow = Schema27Subject("node", Fields(4))
    If Fields(1) <> "symbol" OrElse Fields(3) <> "node" OrElse _
       Fields(6) <> "0" OrElse ParameterRow = 0 OrElse _
       InitializerRow = 0 OrElse _
       Schema27Number(ParameterRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    ' Unnamed generated formals are compiler-owned in T, but their parser
    ' role/type/mode receipts still prove an original declaration and default.
    If ParameterType = 0 OrElse ExpressionReceiptOriginalFormal(Fields(2), ModuleOrdinal) = 0 Then Return -1
    If Schema27Rows(ParameterRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(InitializerRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    If Schema27CredentialCapability(ModuleOrdinal, "formal-default-inputs") Then
        Dim As LongInt PropertyRow = Schema27Find( _
            "K", "symbol", Fields(2), "formal-default-expression")
        If PropertyRow = 0 OrElse _
           Schema27Rows(PropertyRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        ' This work field belongs only to the new K record and proves that the
        ' property has the compiler's accepted default-initializer relation.
        Schema27Rows(PropertyRow).WorkCount = -1
    End If
    Return -1
End Function

Function Schema27ValidateCredentialCoverage() As Integer
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Value(RowIndex, 3) = "formal-default-expression" AndAlso _
           Schema27Rows(RowIndex).WorkCount = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_credential_receipts.bi
