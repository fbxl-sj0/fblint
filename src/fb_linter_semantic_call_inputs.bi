' Project: fb-linter compiler integration
' File: fb_linter_semantic_call_inputs.bi
' Purpose: Validate selected virtual targets and original call arguments.
' Responsibilities: Virtual selections, formal ownership, module closure and bounded chains.
' This file intentionally does NOT infer call effects or caller source spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_CALL_INPUTS_BI
#Define FB_LINTER_SEMANTIC_CALL_INPUTS_BI

Function Schema27ValidateCallInput(ByVal RowIndex As LongInt, Fields() As String, _
    CallOwners() As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ArgumentRow = Schema27Subject("node", Fields(2))
    Dim As LongInt InputRow = Schema27Subject("expression", Fields(4))
    If Fields(1) <> "node" OrElse ArgumentRow = 0 OrElse InputRow = 0 OrElse _
       Schema20Decimal(Fields(4), 0) = 0 OrElse Schema27Number(ArgumentRow, 4) <> 22 OrElse _
       Schema27Rows(ArgumentRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       Schema27Rows(InputRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    If Schema27Value(Schema27Find("K", "node", Fields(2), "default-argument"), 4) <> "0" Then Return 0
    Dim As LongInt ParameterRow = Schema27Subject("symbol", Schema27Value(ArgumentRow, 9))
    If Schema27Number(ParameterRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then Return 0
    ' Argument lists are linked, so repeatedly walking every full prefix can
    ' become quadratic. Cache checked call owners by dense row index, and
    ' reject adversarial reorderings that exhaust the shared traversal budget.
    If UBound(CallOwners) < Schema27RowCount Then ReDim CallOwners(0 To Schema27RowCount)
    Dim As LongInt CallRow = ArgumentRow
    Do While Schema27Number(CallRow, 4) = 22
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If CallOwners(CallRow) > 0 Then
            CallRow = CallOwners(CallRow)
            Exit Do
        End If
        CallRow = Schema27Subject("node", Schema27Value(CallRow, 2))
    Loop
    If CallRow = 0 OrElse Schema27Number(CallRow, 4) <> 9 OrElse _
       Schema27Value(CallRow, 9) <> Schema27Value(ParameterRow, 11) Then Return 0
    CallOwners(ArgumentRow) = CallRow
    Return -1
End Function

' Original constants lose their symbol in the value-only AST. Bound values
' may instead retain an implicit BYREF dereference. These identities belong
' to an original expression receipt, with the module owning both endpoints.
Function Schema27ValidateCallAtom(ByVal RowIndex As LongInt, Fields() As String) As Integer
    If Schema20Choice(Fields(3), "|constant-symbol|constant-atom-kind|bound-value-symbol|") = 0 Then Return -1
    Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(2))
    If Fields(1) <> "expression" OrElse ExpressionRow = 0 OrElse _
       Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Dim As String FeatureName = "parsed-constant-symbols"
    If Fields(3) = "bound-value-symbol" Then FeatureName = "bound-expression-symbols"
    If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), FeatureName), 3) <> "available" Then Return 0
    Dim As String SymbolText = Fields(4)
    If Fields(3) = "constant-atom-kind" Then
        If Schema20Choice(Fields(4), "|named-constant|boolean-literal|") = 0 Then Return 0
        SymbolText = Schema27Value(Schema27Find("K", "expression", Fields(2), "constant-symbol"), 4)
    End If
    Dim As LongInt SymbolRow = Schema27Subject("symbol", SymbolText)
    If SymbolRow = 0 OrElse Schema20Decimal(SymbolText, 0) = 0 OrElse _
       Schema27Rows(SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Dim As LongInt ClassId = Schema27Number(SymbolRow, 3), ExpressionClass = Schema27Number(ExpressionRow, 8)
    If Fields(3) = "bound-value-symbol" Then
        If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
        If ExpressionClass <> 17 AndAlso ExpressionClass <> 19 AndAlso ExpressionClass <> 20 Then Return 0
        Return -1
    End If
    If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST OrElse (ExpressionClass <> 16 AndAlso ExpressionClass <> 17) Then Return 0
    Dim As String KindText = Schema27Value(Schema27Find("K", "expression", Fields(2), "constant-atom-kind"), 4)
    If Schema20Choice(KindText, "|named-constant|boolean-literal|") = 0 Then Return 0
    ' FBC's literal attribute is &H800. Its predefined Boolean constants are
    ' distinct from source named constants which happen to have equal values.
    If KindText = "boolean-literal" Then
        If ExpressionClass <> 16 OrElse Schema27Number(ExpressionRow, 12) <> 1 OrElse _
           Schema27Number(SymbolRow, 4) <> 1 OrElse (Schema27Number(SymbolRow, 7) And &H800) = 0 Then Return 0
    ElseIf Schema27Number(SymbolRow, 4) = 1 AndAlso (Schema27Number(SymbolRow, 7) And &H800) <> 0 Then
        Return 0
    End If
    Return -1
End Function

' A virtual CALL stores an anonymous function-pointer signature in N, while
' its static-target relation owns the selected source procedure. Index these
' relations once so validation never searches the whole H chain per call.
Function Schema27IndexStaticCallTargets(StaticTargets() As Long) As Integer
    ReDim StaticTargets(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso _
           Schema27Value(RowIndex, 5) = "static-target" Then
            Dim As LongInt NodeRow = Schema27Subject("node", Schema27Value(RowIndex, 2))
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 4))
            If NodeRow = 0 OrElse SymbolRow = 0 OrElse StaticTargets(NodeRow) <> 0 Then Return 0
            If Schema27Number(NodeRow, 4) <> 9 OrElse Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Rows(SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("K", "node", Schema27Value(NodeRow, 1), "call-kind"), 4) <> "virtual" Then Return 0
            StaticTargets(NodeRow) = SymbolRow
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Generated operator CALLs can lack a written source binding. Their
    ' selected virtual procedure still has to survive the model transaction.
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If Schema27Number(RowIndex, 4) = 9 AndAlso _
           Schema27Value(Schema27Find("K", "node", Schema27Value(RowIndex, 1), "call-kind"), 4) = "virtual" Then
            If StaticTargets(RowIndex) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateCallBinding(ByVal RowIndex As LongInt, Fields() As String, StaticTargets() As Long) As Integer
    If Fields(1) <> "node" OrElse Fields(3) <> "binding" OrElse Fields(5) <> "source-binding" Then Return -1
    Dim As LongInt NodeRow = Schema27Subject("node", Fields(2))
    If Schema27Number(NodeRow, 4) <> 9 Then Return -1
    Dim As String CallKind = Schema27Value(Schema27Find("K", "node", Fields(2), "call-kind"), 4)
    If Schema20Choice(CallKind, "|direct|virtual|") = 0 Then Return -1
    Dim As LongInt BindingRow = Schema27Subject("binding", Fields(4))
    Dim As String TargetId = Schema27Value(NodeRow, 9)
    If CallKind = "virtual" Then
        If StaticTargets(NodeRow) = 0 Then Return 0
        TargetId = Schema27Value(StaticTargets(NodeRow), 1)
    End If
    If BindingRow = 0 OrElse Schema27Value(BindingRow, 2) <> "reference" OrElse _
       Schema27Value(BindingRow, 1) <> TargetId OrElse _
       Schema27Rows(BindingRow).ModuleOrdinal <> Schema27Rows(NodeRow).ModuleOrdinal OrElse _
       Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(NodeRow).ModuleOrdinal Then Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_call_inputs.bi
