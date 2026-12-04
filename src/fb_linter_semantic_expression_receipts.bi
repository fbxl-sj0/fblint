' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_expression_receipts.bi
' Purpose: Validate additive parser receipts before rules consume them.
' Responsibilities: Complete groups, original identities, types and ownership.
' This file intentionally does NOT parse BASIC or infer equivalence from folding.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_EXPRESSION_RECEIPTS_BI
#Define FB_LINTER_SEMANTIC_EXPRESSION_RECEIPTS_BI

' -------------------------------------------------------------------------
' Receipt vocabulary and shared identity checks
' -------------------------------------------------------------------------

Const EXPRESSION_RECEIPT_WORK_LIMIT As LongInt = 64000000
Const EXPRESSION_RECEIPT_ARGUMENT_LIMIT As Integer = 32
' Three decimal LongInt identities and two tabs fit within this payload bound.
Const EXPRESSION_RECEIPT_ROLE_PAYLOAD_LIMIT As Integer = 128

Declare Function ExpressionReceiptProperty(ByRef IdentityText As String, _
    ByVal PropertyText As String) As String
Declare Function ExpressionReceiptNumber(ByRef IdentityText As String, _
    ByVal PropertyText As String) As LongInt
Declare Function ExpressionReceiptCapability(ByVal ModuleOrdinal As LongInt, _
    ByVal FeatureText As String) As Integer
Declare Function ExpressionReceiptGroupComplete(ByRef IdentityText As String, _
    ByVal RequiredText As String) As Integer

Function ExpressionReceiptGroup(ByRef PropertyText As String) As Integer
    Select Case PropertyText
    Case "assignment-target-dtype", "assignment-kind": Return 1
    Case "numeric-selected-left-dtype", "numeric-selected-right-dtype", _
         "numeric-selected-left-expression", "numeric-selected-right-expression": Return 2
    Case "numeric-literal-kind", "numeric-literal-base", "numeric-literal-text", _
         "numeric-literal-text-complete": Return 3
    Case "size-query-kind", "size-query-dtype", "size-query-subtype", _
         "size-query-operand", "size-query-input": Return 4
    Case "string-intrinsic-kind", "string-intrinsic-count", "string-intrinsic-any": Return 5
    Case "call-argument-expression": Return 6
    Case "source-assignment-symbol", "source-assignment-kind": Return 7
    Case "formal-default-expression": Return 8
    Case "original-iif-inputs": Return 9
    End Select
    If Left(PropertyText, 26) = "string-intrinsic-argument-" Then Return 5
    Return 0
End Function

Function ExpressionReceiptParameterVariable(ByVal VariableId As LongInt, _
    ByVal ModuleOrdinal As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27Alias(Schema27Key( _
        "source-parameter-variable", LTrim(Str(VariableId))))
    If RowIndex = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> ModuleOrdinal Then Return 0
    Dim As LongInt ParameterRow = Schema27Find("S", Schema27Value(RowIndex, 2))
    Dim As LongInt ParameterType = Schema27Find("T", Schema27Value(RowIndex, 2))
    Return (ParameterRow > 0 AndAlso ParameterType > 0 AndAlso _
        Schema27Rows(ParameterRow).ModuleOrdinal = ModuleOrdinal AndAlso _
        Schema27Number(ParameterRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso _
        Schema27Value(ParameterType, 18) = "source")
End Function

Function ExpressionReceiptSourceAssignment(ByRef IdentityText As String, _
    ByVal ParentRow As LongInt) As Integer
    If ExpressionReceiptGroupComplete(IdentityText, _
        "source-assignment-symbol|source-assignment-kind") = 0 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(ParentRow).ModuleOrdinal
    If ExpressionReceiptCapability(ModuleOrdinal, "source-assignment-targets") = 0 Then Return 0
    Dim As LongInt SymbolId = ExpressionReceiptNumber(IdentityText, "source-assignment-symbol")
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SymbolId)))
    If SymbolId < 1 OrElse SymbolRow = 0 OrElse TypeRow = 0 OrElse _
       Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(TypeRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema20Choice(ExpressionReceiptProperty(IdentityText, "source-assignment-kind"), _
           "|assignment|initializer|") = 0 Then Return 0
    ' Use the shared wire vocabulary, not constants owned by the CLI's legacy
    ' model collector. Standalone reader clients compile this receipt layer too.
    ' Evaluate these string-owning lookups before the multi-value CASE. The
    ' bootstrap compiler can mismanage their temporaries when a later CASE
    ' value matches, as it does for a parameter's default initializer.
    Dim As Integer VariableClass = Schema20ClassId("variable")
    Dim As Integer ConstantClass = Schema20ClassId("constant")
    Dim As Integer ParameterClass = Schema20ClassId("parameter")
    Dim As Integer FieldClass = Schema20ClassId("field")
    Select Case Schema27Number(SymbolRow, 3)
    Case VariableClass, ConstantClass, ParameterClass, FieldClass
    Case Else
        Return 0
    End Select
    If Schema27Value(TypeRow, 18) = "source" Then Return -1
    ' A parameter's body variable is compiler-owned. Its G relationship and
    ' parameter-variable flags are the proof that its name came from source.
    Const PARAMETER_VARIABLE_ATTRIBUTES As LongInt = &h4000 Or &h8000 Or &h10000
    If Schema27Number(SymbolRow, 3) <> Schema20ClassId("variable") OrElse _
       (Schema27Number(SymbolRow, 7) And PARAMETER_VARIABLE_ATTRIBUTES) = 0 Then Return 0
    Return ExpressionReceiptParameterVariable(SymbolId, ModuleOrdinal)
End Function

Function ExpressionReceiptOriginalFormal(ByRef IdentityText As String, _
    ByVal ModuleOrdinal As LongInt) As Integer
    Dim As LongInt TypeRow = Schema27Find("T", IdentityText)
    If TypeRow = 0 OrElse Schema27Rows(TypeRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(TypeRow, 3) <> "parameter" Then Return 0
    Dim As String RoleText = Schema27Value(Schema27Find("K", "symbol", IdentityText, "formal-role"), 4)
    Dim As String TypeText = Schema27Value(Schema27Find("K", "symbol", IdentityText, "formal-written-type"), 4)
    Dim As LongInt AcceptedMode = Schema27Number(Schema27Find( _
        "K", "symbol", IdentityText, "formal-accepted-mode"), 4)
    Dim As LongInt WrittenMode = Schema27Number(Schema27Find( _
        "K", "symbol", IdentityText, "formal-written-mode"), 4)
    ' A generated unnamed formal has no declaration-name range, so T calls
    ' its symbol compiler-owned. Original parser role/type/mode receipts still
    ' prove that the formal was written; no physical name site is invented.
    ' Native modes 1 and 2 are BYVAL and BYREF. Descriptors and varargs cannot
    ' have an expression default, and an explicit mode must remain the choice.
    Return (Schema20Choice(RoleText, "|prototype|definition|") <> 0 AndAlso _
        Schema20Choice(TypeText, "|as|suffix|implicit|") <> 0 AndAlso _
        AcceptedMode >= 1 AndAlso AcceptedMode <= 2 AndAlso WrittenMode >= 0 AndAlso WrittenMode <= 2 AndAlso _
        (WrittenMode = 0 OrElse WrittenMode = AcceptedMode))
End Function

Function ExpressionReceiptFormalDefault(ByRef IdentityText As String, _
    ByVal ParentRow As LongInt) As Integer
    Dim As LongInt ModuleOrdinal = Schema27Rows(ParentRow).ModuleOrdinal
    If ExpressionReceiptCapability(ModuleOrdinal, "formal-default-inputs") = 0 OrElse _
       Schema27Number(ParentRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then Return 0
    Dim As LongInt PropertyRow = Schema27Find( _
        "K", "symbol", IdentityText, "formal-default-expression")
    Dim As LongInt ExpressionId = Schema27Number(PropertyRow, 4)
    Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
    If ExpressionId < 1 OrElse ExpressionRow = 0 OrElse _
       Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       ExpressionReceiptOriginalFormal(IdentityText, ModuleOrdinal) = 0 Then Return 0
    ' The older assignment-kind receipt describes numeric destinations only.
    ' Pointer, string and aggregate defaults use the original formal/root
    ' relationship instead. A numeric receipt, when present, must still agree.
    Dim As String AssignmentKind = ExpressionReceiptProperty(LTrim(Str(ExpressionId)), "assignment-kind")
    If Len(AssignmentKind) > 0 AndAlso AssignmentKind <> "initializer" Then Return 0
    ' G describes the final callable signature. A prototype can discard a
    ' definition-only default and retire that definition's parameter, while
    ' K and H retain the original initializer. Validate that original target
    ' rather than requiring the retired parameter to remain optional in G.
    ' Named destinations additionally carry assignment-symbol provenance.
    ' Unnamed generated formals do not, but their positive original-formal
    ' certificate above and exact initializer root below remain mandatory.
    Dim As LongInt ParameterType = Schema27Find("T", IdentityText)
    If Schema27Value(ParameterType, 18) = "source" OrElse _
       Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "source-assignment-symbol") > 0 Then
        If ExpressionReceiptProperty(LTrim(Str(ExpressionId)), "source-assignment-symbol") <> IdentityText OrElse _
           ExpressionReceiptProperty(LTrim(Str(ExpressionId)), "source-assignment-kind") <> "initializer" Then Return 0
    End If
    Dim As LongInt RelationRow = Schema27Alias(Schema27Key("formal-default-relation", IdentityText))
    If RelationRow = 0 Then Return 0
    Dim As LongInt NodeRow = Schema27Rows(RelationRow).WorkValue
    Return (NodeRow > 0 AndAlso Schema27Rows(NodeRow).ModuleOrdinal = ModuleOrdinal AndAlso _
        Schema27Value(NodeRow, 2) = IdentityText)
End Function

Function ExpressionReceiptIIfArguments(ByRef IdentityText As String, ByVal ParentRow As LongInt, _
    ByRef ConditionId As LongInt, ByRef TrueId As LongInt, ByRef FalseId As LongInt) As Integer
    ConditionId = 0: TrueId = 0: FalseId = 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(ParentRow).ModuleOrdinal
    If ExpressionReceiptCapability(ModuleOrdinal, "original-iif-inputs") = 0 OrElse _
       Schema27Alias(Schema27Key("iif-intrinsic-marker", IdentityText)) = 0 Then Return 0
    Dim As String Payload = ExpressionReceiptProperty(IdentityText, "original-iif-inputs")
    ' Schema27Value decoded the outer wire field already. The three payload
    ' fields are literal tabs and original parser identities, not AST links.
    If Len(Payload) > EXPRESSION_RECEIPT_ROLE_PAYLOAD_LIMIT OrElse FblintTsvFieldCount(Payload) <> 3 OrElse _
       FblintParseSemanticInteger(FblintTsvField(Payload, 0), ConditionId) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(Payload, 1), TrueId) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(Payload, 2), FalseId) = 0 OrElse _
       ConditionId < 1 OrElse TrueId <= ConditionId OrElse FalseId <= TrueId OrElse _
       FalseId >= Schema27Number(ParentRow, 1) Then Return 0
    Dim As String OwnerId = Schema27Value(Schema27Find("OWN", "expression", IdentityText), 3)
    If Len(OwnerId) = 0 Then Return 0
    For OperandIndex As Integer = 0 To 2
        Dim As String OperandId = FblintTsvField(Payload, OperandIndex)
        Dim As LongInt OperandRow = Schema27Find("E", OperandId)
        If OperandRow = 0 OrElse Schema27Rows(OperandRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Value(Schema27Find("OWN", "expression", OperandId), 3) <> OwnerId Then Return 0
    Next OperandIndex
    Return -1
End Function

Function ExpressionReceiptProperty(ByRef IdentityText As String, ByVal PropertyText As String) As String
    Return Schema27Value(Schema27Find("K", "expression", IdentityText, PropertyText), 4)
End Function

Function ExpressionReceiptNumber(ByRef IdentityText As String, ByVal PropertyText As String) As LongInt
    Return Schema27Number(Schema27Find("K", "expression", IdentityText, PropertyText), 4)
End Function

Function ExpressionReceiptCapability(ByVal ModuleOrdinal As LongInt, ByVal FeatureText As String) As Integer
    Return (Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), FeatureText), 3) = "available")
End Function

Function ExpressionReceiptNumericType(ByVal Dtype As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    ' The primitive table owns ABI-specific numeric slots for this module.
    Return (Schema27NumericPrimitiveClass(Dtype, ModuleOrdinal) <> 0)
End Function

Function ExpressionReceiptOperand(ByRef IdentityText As String, ByVal ParentRow As LongInt, _
    ByVal Nullable As Integer = 0, ByVal Earlier As Integer = -1) As LongInt
    If ParentRow < 1 OrElse ParentRow > Schema27RowCount Then Return 0
    If IdentityText = "0" AndAlso Nullable Then Return -1
    Dim As LongInt RowIndex = Schema27Find("E", IdentityText)
    If RowIndex = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(ParentRow).ModuleOrdinal Then Return 0
    If Earlier AndAlso Schema27Number(RowIndex, 1) >= Schema27Number(ParentRow, 1) Then Return 0
    Return RowIndex
End Function

Function ExpressionReceiptUntypedVaStatement(ByVal ExpressionRow As LongInt) As Integer
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount Then Return 0

    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt ModuleOrdinal = Schema27Rows(ExpressionRow).ModuleOrdinal
    If Len(IdentityText) = 0 OrElse Schema27Find("E", IdentityText) <> ExpressionRow OrElse _
       ExpressionReceiptCapability(ModuleOrdinal, "source-va-list-operations") = 0 Then Return 0

    ' GCC keeps the three non-value Cva operations as runtime-macro AST nodes.
    ' Their dtype is FB_DATATYPE_INVALID because the statements produce no
    ' value. The EX receipt supplies the operation contract, operands and
    ' physical source range. Cva_Arg is deliberately excluded because it does
    ' produce a typed value and must retain an NT receipt.
    Dim As String OperatorText = Schema27Value(ExpressionRow, 10)
    If Schema27Number(ExpressionRow, 8) <> 44 OrElse _
       Schema27Number(ExpressionRow, 9) <> -1 OrElse _
       Schema20Choice(OperatorText, "|va-start|va-copy|va-end|") = 0 OrElse _
       Schema27Value(ExpressionRow, 11) <> "builtin" OrElse _
       Schema27Number(ExpressionRow, 12) <> 2147483648LL OrElse _
       Len(Schema27Value(ExpressionRow, 15)) <> 0 Then Return 0

    Dim As LongInt OperationRow = Schema27Find("EX", IdentityText)
    If OperationRow = 0 OrElse _
       Schema27Rows(OperationRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(OperationRow, 2) <> "runtime-macro" OrElse _
       Schema27Value(OperationRow, 3) <> OperatorText Then Return 0

    Dim As LongInt LeftId = Schema27Number(OperationRow, 4)
    Dim As LongInt RightId = Schema27Number(OperationRow, 5)
    Dim As String LeftText = LTrim(Str(LeftId)), RightText = LTrim(Str(RightId))
    If LeftId < 1 OrElse ExpressionReceiptOperand(LeftText, ExpressionRow) = 0 Then Return 0
    If OperatorText = "va-end" Then
        If RightId <> 0 Then Return 0
    ElseIf RightId < 1 OrElse ExpressionReceiptOperand(RightText, ExpressionRow) = 0 Then
        Return 0
    End If

    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(OperationRow, 6))
    If SourceRow = 0 OrElse Schema27Number(SourceRow, 4) <> ModuleOrdinal Then Return 0
    Return -1
End Function

Function ExpressionReceiptGroupComplete(ByRef IdentityText As String, ByVal RequiredText As String) As Integer
    Dim As Integer StartPosition = 1, EndPosition
    Do While StartPosition <= Len(RequiredText)
        EndPosition = InStr(StartPosition, RequiredText, "|")
        If EndPosition = 0 Then EndPosition = Len(RequiredText) + 1
        If Schema27Find("K", "expression", IdentityText, Mid(RequiredText, StartPosition, EndPosition - StartPosition)) = 0 Then Return 0
        StartPosition = EndPosition + 1
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Numeric operations and literal identity
' -------------------------------------------------------------------------

Function ExpressionReceiptNumericConstant(ByVal RowIndex As LongInt) As Integer
    ' AST_NODECLASS_CONST is 16 in the accepted FBC AST version. A selected
    ' numeric CONST without its C payload is damaged evidence, not an unknown
    ' runtime value. Validate both snapshots before any consumer can report.
    If Schema27Number(RowIndex, 8) <> 16 Then Return -1
    Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(RowIndex, 1))
    If ValueRow = 0 Then Return 0
    Dim As LongInt BaseType = Schema27Number(RowIndex, 12) And 31
    If Schema27NumericPrimitiveClass(Schema27Number(RowIndex, 12), Schema27Rows(RowIndex).ModuleOrdinal) = 2 Then _
        Return (Schema27Value(ValueRow, 3) = "float64-bits")
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), LTrim(Str(BaseType)))
    If TypeRow = 0 Then Return 0
    ' The payload kind belongs to the selected target type. In particular an
    ' unsigned full-width maximum is not the signed value negative one.
    Return (Schema27Value(ValueRow, 3) = IIf(Schema27Number(TypeRow, 6) = 1, "signed", "unsigned"))
End Function

Function ExpressionReceiptNumericSelection(ByRef IdentityText As String, ByVal ParentRow As LongInt) As Integer
    If ExpressionReceiptGroupComplete(IdentityText, "numeric-selected-left-dtype|numeric-selected-right-dtype|numeric-selected-left-expression|numeric-selected-right-expression") = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
    If Schema27Value(OperandRow, 2) <> "binary" Then Return 0
    For Side As Integer = 0 To 1
        Dim As String SideText = IIf(Side = 0, "left", "right")
        Dim As String OriginalId = Schema27Value(OperandRow, 4 + Side)
        Dim As LongInt OriginalRow = ExpressionReceiptOperand(OriginalId, ParentRow)
        Dim As LongInt SelectedDtype = ExpressionReceiptNumber(IdentityText, "numeric-selected-" + SideText + "-dtype")
        Dim As String SelectedId = ExpressionReceiptProperty(IdentityText, "numeric-selected-" + SideText + "-expression")
        Dim As LongInt SelectedRow = ExpressionReceiptOperand(SelectedId, ParentRow)
        If OriginalRow = 0 OrElse SelectedRow = 0 Then Return 0
        If ExpressionReceiptNumericConstant(OriginalRow) = 0 OrElse ExpressionReceiptNumericConstant(SelectedRow) = 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ParentRow).ModuleOrdinal
        Dim As Integer OriginalAllowed = (Schema27Number(OriginalRow, 14) = 0 AndAlso _
            ExpressionReceiptNumericType(Schema27Number(OriginalRow, 12), ModuleOrdinal))
        If (Schema27Number(OriginalRow, 12) And &H1FF) = 10 Then
            ' Enum source types keep their canonical declaration identity. Only
            ' the converted snapshot is primitive, and older exporters do not
            ' promise this additional source domain.
            Dim As LongInt EnumRow = Schema27Find("T", Schema27Value(OriginalRow, 14))
            OriginalAllowed = (ExpressionReceiptCapability(ModuleOrdinal, "enum-selected-numeric-operands") AndAlso _
                EnumRow > 0 AndAlso Schema27Value(EnumRow, 3) = "enum" AndAlso _
                Schema27Rows(EnumRow).ModuleOrdinal = ModuleOrdinal)
        End If
        If OriginalAllowed = 0 OrElse _
           ExpressionReceiptNumericType(SelectedDtype, ModuleOrdinal) = 0 OrElse _
           Schema27Number(SelectedRow, 14) <> 0 OrElse _
           (Schema27Number(SelectedRow, 12) And &h1ff) <> (SelectedDtype And &h1ff) Then Return 0
    Next Side
    Return -1
End Function

Function ExpressionReceiptLiteral(ByRef IdentityText As String, ByVal ParentRow As LongInt) As Integer
    If ExpressionReceiptGroupComplete(IdentityText, "numeric-literal-kind|numeric-literal-base|numeric-literal-text|numeric-literal-text-complete") = 0 Then Return 0
    Dim As LongInt Dtype = Schema27Number(ParentRow, 12)
    Dim As Integer PrimitiveClass = Schema27NumericPrimitiveClass(Dtype, Schema27Rows(ParentRow).ModuleOrdinal)
    If (PrimitiveClass <> 1 AndAlso PrimitiveClass <> 2) OrElse _
       Schema27Number(ParentRow, 14) <> 0 Then Return 0
    Dim As LongInt ValueRow = Schema27Find("C", "expression", IdentityText)
    Dim As String KindText = ExpressionReceiptProperty(IdentityText, "numeric-literal-kind")
    Dim As String ValueKind = Schema27Value(ValueRow, 3)
    If ValueRow = 0 Then Return 0
    If PrimitiveClass = 2 Then
        If KindText <> "float" OrElse ValueKind <> "float64-bits" Then Return 0
    Else
        If KindText <> "integer" OrElse Schema20Choice(ValueKind, "|signed|unsigned|") = 0 Then Return 0
    End If
    Dim As String TextValue = ExpressionReceiptProperty(IdentityText, "numeric-literal-text")
    Dim As String CompleteText = ExpressionReceiptProperty(IdentityText, "numeric-literal-text-complete")
    If Len(TextValue) < 1 OrElse Len(TextValue) > 1024 OrElse Schema20Flag(CompleteText) = 0 Then Return 0
    If CompleteText = "1" AndAlso Len(TextValue) >= 64 Then Return 0
    Dim As String RadixText = ExpressionReceiptProperty(IdentityText, "numeric-literal-base"), AllowedText
    Select Case RadixText
    Case "decimal": AllowedText = IIf(KindText = "float", "0123456789.eEdD+-", "0123456789")
    Case "hex", "octal", "binary"
        Dim As String PrefixText = IIf(RadixText = "hex", "&H", IIf(RadixText = "octal", "&O", "&B"))
        If UCase(Left(TextValue, 2)) <> PrefixText Then Return 0
        TextValue = Mid(TextValue, 3)
        AllowedText = IIf(RadixText = "hex", "0123456789abcdefABCDEF", IIf(RadixText = "octal", "01234567", "01"))
    Case Else: Return 0
    End Select
    If Len(TextValue) = 0 Then Return 0
    For Position As Integer = 1 To Len(TextValue)
        If InStr(AllowedText, Mid(TextValue, Position, 1)) = 0 Then Return 0
    Next Position
    Return -1
End Function

' -------------------------------------------------------------------------
' Size and string selections captured before lowering
' -------------------------------------------------------------------------

Function ExpressionReceiptSizeQuery(ByRef IdentityText As String, ByVal ParentRow As LongInt) As Integer
    If ExpressionReceiptGroupComplete(IdentityText, "size-query-kind|size-query-dtype|size-query-subtype|size-query-operand|size-query-input") = 0 Then Return 0
    Dim As String KindText = ExpressionReceiptProperty(IdentityText, "size-query-kind")
    Dim As String InputText = ExpressionReceiptProperty(IdentityText, "size-query-input")
    If Schema20Choice(KindText, "|len|sizeof|") = 0 OrElse Schema20Choice(InputText, "|type|expression|array|") = 0 Then Return 0
    Dim As LongInt Dtype = ExpressionReceiptNumber(IdentityText, "size-query-dtype")
    If Dtype < 0 OrElse ((Dtype And &h1e0) Shr 5) > 8 OrElse _
       Schema27Find("Y", LTrim(Str(Schema27Rows(ParentRow).ModuleOrdinal)), LTrim(Str(Dtype And 31))) = 0 Then Return 0
    Dim As String SubtypeId = ExpressionReceiptProperty(IdentityText, "size-query-subtype")
    If Schema27Subject("symbol", SubtypeId, -1) = 0 Then Return 0
    Dim As String OperandId = ExpressionReceiptProperty(IdentityText, "size-query-operand")
    If ExpressionReceiptOperand(OperandId, ParentRow, -1, 0) = 0 Then Return 0
    If InputText = "type" AndAlso OperandId <> "0" Then Return 0
    Return -1
End Function

Function ExpressionReceiptStringIntrinsic(ByRef IdentityText As String, ByVal ParentRow As LongInt) As Integer
    If ExpressionReceiptGroupComplete(IdentityText, "string-intrinsic-kind|string-intrinsic-count|string-intrinsic-any") = 0 Then Return 0
    Dim As String KindText = ExpressionReceiptProperty(IdentityText, "string-intrinsic-kind")
    Dim As LongInt ArgumentCount = ExpressionReceiptNumber(IdentityText, "string-intrinsic-count")
    Dim As String AnyText = ExpressionReceiptProperty(IdentityText, "string-intrinsic-any")
    If Schema20Choice(KindText, "|chr|wchr|uchr|trim|ltrim|rtrim|str|str-qb|wstr|mid|") = 0 OrElse _
       ArgumentCount < 1 OrElse ArgumentCount > EXPRESSION_RECEIPT_ARGUMENT_LIMIT OrElse Schema20Flag(AnyText) = 0 Then Return 0
    Dim As Integer IsTrim = (KindText = "trim" OrElse KindText = "ltrim" OrElse KindText = "rtrim")
    Dim As Integer IsFormat = (Schema20Choice(KindText, "|str|str-qb|wstr|") <> 0)
    Dim As Integer IsMid = (KindText = "mid")
    If IsFormat Then
        If ArgumentCount <> 1 OrElse AnyText <> "0" OrElse _
           ExpressionReceiptCapability(Schema27Rows(ParentRow).ModuleOrdinal, "parsed-string-format-inputs") = 0 Then Return 0
    End If
    If IsTrim AndAlso ArgumentCount > 2 Then Return 0
    If AnyText = "1" AndAlso (IsTrim = 0 OrElse ArgumentCount <> 2) Then Return 0
    If IsMid AndAlso (ArgumentCount < 2 OrElse ArgumentCount > 3 OrElse AnyText <> "0") Then Return 0
    Dim As LongInt Marker = Schema27Alias(Schema27Key("string-intrinsic-marker", IdentityText))
    If Marker = 0 Then Return 0
    Dim As LongInt OwnRow = Schema27Find("OWN", "expression", IdentityText)
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnRow, 3))
    If StatementRow = 0 OrElse Schema27Number(StatementRow, 7) <> Schema27Rows(ParentRow).ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("STE", Schema27Value(StatementRow, 1)), 3) <> "parsed" Then Return 0
    Dim As LongInt BaseType = Schema27Number(ParentRow, 12) And &h1ff
    If (BaseType And &H1E0) <> 0 Then Return 0
    Dim As String Primitive = Schema27PrimitiveName(BaseType, Schema27Rows(ParentRow).ModuleOrdinal)
    If Schema20Choice(Primitive, "|zstring|wstring|string|ustring|") = 0 Then Return 0
    Dim As LongInt ClassId = Schema27Number(ParentRow, 8)
    If IsFormat Then
        ' Actual call effects remain a separate policy proof. A string
        ' passthrough or overloaded conversion still has an original input.
    ElseIf ClassId = 17 Then
        Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(ParentRow, 13))
        If IsTrim OrElse KindText = "uchr" OrElse (Schema27Number(SymbolRow, 7) And 1024) = 0 Then Return 0
        Dim As String ValueKind = Schema27Value(Schema27Find("C", "expression", IdentityText), 3)
        If KindText = "chr" AndAlso (BaseType <> 4 OrElse ValueKind <> "bytes") Then Return 0
        If KindText = "wchr" AndAlso (BaseType <> 7 OrElse ValueKind <> "wide-units") Then Return 0
    ElseIf ClassId = 9 Then
        Dim As LongInt SelectedRow = Schema27Find("T", Schema27Value(ParentRow, 13))
        If Schema27Value(SelectedRow, 18) <> "runtime" OrElse Schema27Value(SelectedRow, 3) <> "procedure" Then Return 0
        Dim As String AliasText = UCase(Schema27Value(SelectedRow, 15)), FamilyText = UCase(KindText)
        If IsTrim Then
            If AnyText = "1" Then FamilyText += "ANY"
            If AnyText = "0" AndAlso ArgumentCount = 2 Then FamilyText += "EX"
            If AliasText <> "FB_" + FamilyText AndAlso AliasText <> "FB_WSTR" + FamilyText AndAlso AliasText <> "FB_USTR" + FamilyText Then Return 0
        ElseIf IsMid Then
            If Schema27MidSelectionValid(ParentRow, AliasText) = 0 Then Return 0
        Else
            Dim As String ExpectedText = IIf(KindText = "chr", "FB_CHR", IIf(KindText = "wchr", "FB_WSTRCHR", "FB_USTRCHR"))
            If AliasText <> ExpectedText Then Return 0
        End If
    Else
        Return 0
    End If
    For Ordinal As Integer = 1 To CInt(ArgumentCount)
        Dim As String ArgumentId = ExpressionReceiptProperty(IdentityText, "string-intrinsic-argument-" + LTrim(Str(Ordinal)))
        If ExpressionReceiptOperand(ArgumentId, ParentRow) = 0 OrElse _
           Schema27Value(Schema27Find("OWN", "expression", ArgumentId), 3) <> Schema27Value(OwnRow, 3) Then Return 0
    Next Ordinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Whole-model receipt closure and provenance indexes
' -------------------------------------------------------------------------

Function ExpressionReceiptsValidate() As Integer
    Dim As LongInt WorkLeft = EXPRESSION_RECEIPT_WORK_LIMIT, RowIndex = Schema27First("G")
    ' Index source formal relationships once. Per-receipt scans would make a
    ' large, otherwise valid sidecar quadratic in its parameter count.
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String ParameterId = Schema27Value(RowIndex, 2)
        Dim As LongInt ParameterRow = Schema27Find("S", ParameterId)
        If ParameterRow > 0 AndAlso _
           Schema27Number(ParameterRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
            Dim As LongInt VariableId = Schema27Number(RowIndex, 7)
            If VariableId > 0 Then
                Dim As String VariableKey = Schema27Key( _
                    "source-parameter-variable", LTrim(Str(VariableId)))
                Dim As LongInt ExistingRow = Schema27Alias(VariableKey)
                If ExistingRow = 0 Then
                    If Schema27AddAlias(RowIndex, VariableKey) = 0 Then Return 0
                ElseIf Schema27Value(ExistingRow, 2) <> ParameterId OrElse _
                       Schema27Rows(ExistingRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                    Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If RoleText = "parsed-expression-source" OrElse RoleText = "size-query-source" Then
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse Schema27Value(RowIndex, 6) <> "0" Then Return 0
            Dim As String ParentId = Schema27Value(RowIndex, 2), SourceId = Schema27Value(RowIndex, 4)
            Dim As LongInt ParentRow = Schema27Find("E", ParentId), SourceRow = ExpressionReceiptOperand(SourceId, ParentRow)
            If SourceRow = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(ParentRow).ModuleOrdinal Then Return 0
            If RoleText = "parsed-expression-source" Then
                If Schema27AddAlias(RowIndex, Schema27Key("expression-predecessor", ParentId)) = 0 Then Return 0
            ElseIf ExpressionReceiptGroupComplete(SourceId, "size-query-kind|size-query-dtype|size-query-subtype|size-query-operand|size-query-input") = 0 Then
                Return 0
            Else
                ' Folding can merge several size-query contributions into one
                ' expression. Validate each original query, then retain an
                ' ambiguity marker instead of selecting the first contribution.
                Dim As String QueryKey = Schema27Key("expression-size-query", ParentId)
                Dim As LongInt ExistingQuery = Schema27Alias(QueryKey)
                If ExistingQuery = 0 Then
                    If Schema27AddAlias(RowIndex, QueryKey) = 0 Then Return 0
                ElseIf Schema27Value(ExistingQuery, 4) <> SourceId Then
                    Dim As String AmbiguousKey = Schema27Key("expression-size-query-ambiguous", ParentId)
                    If Schema27Alias(AmbiguousKey) = 0 Then
                        If Schema27AddAlias(RowIndex, AmbiguousKey) = 0 Then Return 0
                    End If
                End If
            End If
        ElseIf RoleText = "parsed-string-intrinsic" Then
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse Schema27Value(RowIndex, 6) <> "0" Then Return 0
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As String ParentId = Schema27Value(RowIndex, 4)
            Dim As LongInt ParentRow = Schema27Find("E", ParentId)
            If OwnerRow = 0 OrElse ParentRow = 0 OrElse Schema27Number(OwnerRow, 3) <> 8 OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(ParentRow).ModuleOrdinal OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(ParentRow).ModuleOrdinal OrElse _
               Schema27AddAlias(RowIndex, Schema27Key("string-intrinsic-marker", ParentId)) = 0 OrElse _
               Schema27Find("K", "expression", ParentId, "string-intrinsic-kind") = 0 Then Return 0
        ElseIf RoleText = "parsed-iif" Then
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               Schema27Value(RowIndex, 6) <> "0" Then Return 0
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As String ParentId = Schema27Value(RowIndex, 4)
            Dim As LongInt ParentRow = Schema27Find("E", ParentId)
            ' The exporter anchors builtin occurrence membership to the
            ' module's global namespace, native S class 8, not to a callee.
            If OwnerRow = 0 OrElse ParentRow = 0 OrElse Schema27Number(OwnerRow, 3) <> 8 OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(ParentRow).ModuleOrdinal OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(ParentRow).ModuleOrdinal OrElse _
               Schema27AddAlias(RowIndex, Schema27Key("iif-intrinsic-marker", ParentId)) = 0 OrElse _
               Schema27Find("K", "expression", ParentId, "original-iif-inputs") = 0 Then Return 0
        ElseIf RoleText = "source-expression" AndAlso Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" Then
            Dim As String NodeId = Schema27Value(RowIndex, 2)
            Dim As LongInt NodeRow = Schema27Find("N", NodeId)
            Dim As LongInt SourceExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            ' Positive native provenance must name real owners in the same
            ' module. A missing root cannot become unknown/unused evidence
            ' merely because it is not a selected ARG node.
            If NodeRow = 0 OrElse SourceExpressionRow = 0 OrElse Schema27Value(RowIndex, 6) <> "0" OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> Schema27Rows(SourceExpressionRow).ModuleOrdinal OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(SourceExpressionRow).ModuleOrdinal Then Return 0
            If Schema27Number(NodeRow, 4) = 22 AndAlso _
               ExpressionReceiptCapability(Schema27Rows(NodeRow).ModuleOrdinal, "selected-call-argument-inputs") Then
                If Schema27Value(Schema27Find("K", "node", NodeId, "call-argument-expression"), 4) <> Schema27Value(RowIndex, 4) Then Return 0
            End If
        ElseIf RoleText = "default-initializer" AndAlso _
               Schema27Value(RowIndex, 1) = "symbol" AndAlso _
               Schema27Value(RowIndex, 3) = "node" AndAlso _
               Schema27Value(RowIndex, 6) = "0" Then
            Dim As String ParameterId = Schema27Value(RowIndex, 2)
            Dim As LongInt ParameterRow = Schema27Find("S", ParameterId)
            Dim As LongInt ParameterType = Schema27Find("T", ParameterId)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ParameterRow > 0 AndAlso ParameterType > 0 AndAlso _
               Schema27Number(ParameterRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso _
               ExpressionReceiptOriginalFormal(ParameterId, ModuleOrdinal) <> 0 AndAlso _
               ExpressionReceiptCapability(ModuleOrdinal, "formal-default-inputs") Then
                Dim As LongInt PropertyRow = Schema27Find( _
                    "K", "symbol", ParameterId, "formal-default-expression")
                If PropertyRow = 0 Then Return 0
                Dim As String RelationKey = Schema27Key("formal-default-relation", ParameterId)
                Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 4))
                ' H's one alias slot belongs to the later initializer-root
                ' flow index. Keep this source relationship on its K receipt;
                ' WorkValue holds the checked node row, not a canonical formal.
                If Schema27Alias(RelationKey) = 0 Then
                    Schema27Rows(PropertyRow).WorkValue = NodeRow
                    If Schema27AddAlias(PropertyRow, RelationKey) = 0 Then Return 0
                ElseIf Schema27Rows(PropertyRow).WorkValue <> NodeRow Then
                    Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        Dim As Integer GroupId = ExpressionReceiptGroup(PropertyText)
        If GroupId > 0 Then
            Dim As String DomainText, IdentityText = Schema27Value(RowIndex, 2)
            Select Case GroupId
            Case 6: DomainText = "node"
            Case 8: DomainText = "symbol"
            Case Else: DomainText = "expression"
            End Select
            Dim As LongInt ParentRow = Schema27Subject(DomainText, IdentityText)
            If Schema27Value(RowIndex, 1) <> DomainText OrElse ParentRow = 0 OrElse _
               Schema27Rows(ParentRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            If GroupId = 5 AndAlso Left(PropertyText, 26) = "string-intrinsic-argument-" Then
                Dim As LongInt Ordinal
                Dim As String OrdinalText = Mid(PropertyText, 27)
                If FblintParseSemanticInteger(OrdinalText, Ordinal) = 0 OrElse Ordinal < 1 OrElse _
                   Ordinal > ExpressionReceiptNumber(IdentityText, "string-intrinsic-count") OrElse _
                   OrdinalText <> LTrim(Str(Ordinal)) Then Return 0
            End If
            ' Repeated, identical K observations are legal. Validate their
            ' group once per owner, not once per property or parser revisit.
            Dim As String GroupKey = Schema27Key("expression-receipt-group", DomainText, IdentityText, LTrim(Str(GroupId)))
            If GroupId = 8 Then
                WorkLeft -= 64
                If WorkLeft < 0 OrElse ExpressionReceiptFormalDefault(IdentityText, ParentRow) = 0 Then Return 0
            ElseIf Schema27Alias(GroupKey) = 0 Then
                If Schema27AddAlias(RowIndex, GroupKey) = 0 Then Return 0
                WorkLeft -= 64
                If WorkLeft < 0 Then Return 0
                Select Case GroupId
                Case 1
                    If ExpressionReceiptGroupComplete(IdentityText, "assignment-target-dtype|assignment-kind") = 0 OrElse _
                       Schema20Choice(ExpressionReceiptProperty(IdentityText, "assignment-kind"), "|assignment|initializer|") = 0 OrElse _
                       ExpressionReceiptNumericType(ExpressionReceiptNumber(IdentityText, "assignment-target-dtype"), Schema27Rows(ParentRow).ModuleOrdinal) = 0 Then Return 0
                Case 2
                    If ExpressionReceiptNumericSelection(IdentityText, ParentRow) = 0 Then Return 0
                Case 3
                    If ExpressionReceiptLiteral(IdentityText, ParentRow) = 0 Then Return 0
                Case 4
                    If ExpressionReceiptSizeQuery(IdentityText, ParentRow) = 0 Then Return 0
                Case 5
                    If ExpressionReceiptCapability(Schema27Rows(ParentRow).ModuleOrdinal, "parsed-string-intrinsics") = 0 OrElse _
                       ExpressionReceiptStringIntrinsic(IdentityText, ParentRow) = 0 Then Return 0
                Case 6
                    Dim As String ArgumentId = Schema27Value(RowIndex, 4)
                    Dim As LongInt ArgumentRow = Schema27Find("E", ArgumentId)
                    If Schema27Number(ParentRow, 4) <> 22 OrElse ArgumentRow = 0 OrElse _
                       Schema27Rows(ArgumentRow).ModuleOrdinal <> Schema27Rows(ParentRow).ModuleOrdinal OrElse _
                       Schema27Property(IdentityText, "default-argument") <> "0" Then Return 0
                    Dim As LongInt ParameterRow = Schema27Find("S", Schema27Value(ParentRow, 9))
                    If ParameterRow = 0 OrElse Schema27Number(ParameterRow, 3) <> 4 Then Return 0
                    Dim As LongInt CallRow = ParentRow
                    Do While Schema27Number(CallRow, 4) = 22
                        WorkLeft -= 1
                        If WorkLeft < 0 Then Return 0
                        CallRow = Schema27Find("N", Schema27Value(CallRow, 2))
                        If CallRow = 0 Then Return 0
                    Loop
                    If Schema27Number(CallRow, 4) <> 9 OrElse Schema27Value(CallRow, 9) <> Schema27Value(ParameterRow, 11) Then Return 0
                Case 7
                    If ExpressionReceiptSourceAssignment(IdentityText, ParentRow) = 0 Then Return 0
                Case 9
                    Dim As LongInt ConditionId, TrueId, FalseId
                    If ExpressionReceiptIIfArguments(IdentityText, ParentRow, ConditionId, TrueId, FalseId) = 0 Then Return 0
                End Select
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A valid-looking NT must agree with its actual E identity. In particular,
    ' a pointer may not acquire a scalar width, and a referenced variable may
    ' not be mistaken for the nominal subtype in E's adjacent fields.
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt TypeRow = Schema27Find("NT", "expression", IdentityText, "value")
        If TypeRow = 0 Then
            If ExpressionReceiptCapability(Schema27Rows(RowIndex).ModuleOrdinal, _
               "typed-source-expressions") AndAlso _
               ExpressionReceiptUntypedVaStatement(RowIndex) = 0 Then Return 0
        Else
            Dim As LongInt Dtype = Schema27Number(RowIndex, 12), Depth = (Dtype And &h1e0) Shr 5
            Dim As String ModuleText = LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal))
            Dim As LongInt BaseRow = Schema27Find("Y", ModuleText, LTrim(Str(Dtype And 31)))
            If Dtype < 0 OrElse BaseRow = 0 OrElse Depth > SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT OrElse _
               Schema27Number(TypeRow, 6) <> Depth OrElse _
               Schema27Number(TypeRow, 5) <> Schema27Number(RowIndex, 14) OrElse _
               Schema27Value(TypeRow, 4) <> Schema27Value(BaseRow, 2) Then Return 0
            Dim As LongInt PrimitiveType = Dtype And 31
            If Depth > 0 Then
                PrimitiveType = 24
                If Schema27Value(Schema27Find("CAP", ModuleText, "extended-integer-type-abi"), 3) = "available" AndAlso _
                   Schema27Value(Schema27Find("CAP", ModuleText, "stable-primitive-type-abi-v1"), 3) <> "available" Then PrimitiveType = 26
            End If
            Dim As LongInt PrimitiveRow = Schema27Find("Y", ModuleText, LTrim(Str(PrimitiveType)))
            If PrimitiveRow = 0 Then Return 0
            If Depth > 0 AndAlso Schema27Value(PrimitiveRow, 2) <> "pointer" Then Return 0
            If (Depth > 0 OrElse ExpressionReceiptNumericType(Dtype, Schema27Rows(RowIndex).ModuleOrdinal)) AndAlso _
               Schema27Number(TypeRow, 9) <> Schema27Number(PrimitiveRow, 4) Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_expression_receipts.bi
