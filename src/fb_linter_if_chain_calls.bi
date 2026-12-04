' Project: fb-linter
' File: fb_linter_if_chain_calls.bi
' Purpose: Compare original conditions containing one selected source call.
' Responsibilities: Callees, original inputs, formal conversions and typed values.
' This file intentionally does NOT claim purity or equal results from repeated calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_IF_CHAIN_CALLS_BI
#Define FB_LINTER_IF_CHAIN_CALLS_BI

Declare Function IfChainCallExpressionKey(ByVal ExpressionRow As LongInt, ByVal OwnerId As LongInt, _
    ByRef Graph As PointerGuardGraph, ByRef CallCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As String

Declare Function IfChainSelectedCallNodeKey(ByVal CallId As LongInt, ByVal ExpressionRow As LongInt, _
    ByVal OwnerId As LongInt, ByRef Graph As PointerGuardGraph, ByRef CallCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer) As String

' Length prefixes keep decoded strings, including punctuation and zero units,
' from becoming indistinguishable from the separators in a structural key.
Private Function IfChainCallPart(ByRef ValueText As String) As String
    Return LTrim(Str(Len(ValueText))) + ":" + ValueText
End Function

Private Function IfChainCallSymbol(ByVal SymbolId As LongInt, ByVal OwnerId As LongInt, _
    ByRef WorkLeft As LongInt) As String
    WorkLeft -= 1: If WorkLeft < 0 Then Return ""
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return ""
    With ContractSymbols(SymbolId)
        If .CanonicalId < 1 Then Return ""
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) AndAlso _
           IfChainSymbolOwner(SymbolId, OwnerId, WorkLeft) = 0 Then Return ""
        Return LTrim(Str(.CanonicalId))
    End With
End Function

' Native inputs are needed for hidden receivers and omitted default values.
' Explicit source operations use EX instead, so folding cannot erase them.
Private Function IfChainCallNativeKey(ByVal NodeId As LongInt, ByVal OwnerId As LongInt, _
    ByRef Graph As PointerGuardGraph, ByRef CallCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    Dim As String KeyText, LeftKey, RightKey
    With ContractNodes(NodeId)
        Dim As String TypeKey = LTrim(Str(.DataTypeId)) + ":" + LTrim(Str(.SubTypeId))
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            If Len(.ConstantKey) = 0 Then Return ""
            KeyText = "constant:" + TypeKey + ":" + IfChainCallPart(.ConstantKey)
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            Dim As String SymbolKey = IfChainCallSymbol(.SymbolId, OwnerId, WorkLeft)
            If Len(SymbolKey) = 0 Then Return ""
            If Len(ContractSymbols(.SymbolId).ConstantKey) Then
                KeyText = "constant:" + TypeKey + ":" + IfChainCallPart(ContractSymbols(.SymbolId).ConstantKey)
            Else
                KeyText = "variable:" + TypeKey + ":" + SymbolKey + ":" + LTrim(Str(.ByteOffset))
            End If
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, 6, 19, FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_UOP
            LeftKey = IfChainCallNativeKey(.LeftId, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
            If Len(LeftKey) = 0 Then Return ""
            KeyText = LTrim(Str(.ClassId)) + ":" + TypeKey + ":" + LTrim(Str(.SymbolId)) + ":" + _
                LTrim(Str(.ByteOffset)) + ":" + .OperatorText + ":" + IfChainCallPart(LeftKey)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP, 18
            LeftKey = IfChainCallNativeKey(.LeftId, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
            RightKey = IfChainCallNativeKey(.RightId, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
            If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 Then Return ""
            KeyText = LTrim(Str(.ClassId)) + ":" + TypeKey + ":" + LTrim(Str(.ByteOffset)) + ":" + _
                .OperatorText + ":" + IfChainCallPart(LeftKey) + IfChainCallPart(RightKey)
            If .ClassId = 18 Then
                Dim As LongInt ScaleRow = Schema27Find("K", "node", LTrim(Str(NodeId)), "index-scale")
                If ScaleRow = 0 Then WorkLeft = -1: Return ""
                KeyText += ":scale:" + Schema27Value(ScaleRow, 4)
            End If
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            Dim As LongInt ProcedureId = .SymbolId
            If .CallKind = "virtual" Then ProcedureId = .StaticTargetId
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return ""
            If ContractSymbols(ProcedureId).OriginText <> "source" OrElse _
               Schema20Choice(ContractSymbols(ProcedureId).ProcedureKind, _
                   "|constructor|destructor|operator|procedure-pointer|") Then Return ""
            ' A BYREF result retains an implicit dereference above its CALL.
            ' Field receivers can likewise retain a source call below their
            ' lvalue. Native ownership and original ARG receipts preserve the
            ' selected call even when no separate E snapshot names that CALL.
            Dim As String CallKey = IfChainSelectedCallNodeKey(NodeId, 0, _
                OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth)
            If Len(CallKey) = 0 Then Return ""
            KeyText = "native-call:" + TypeKey + ":" + CallKey
        Case Else: Return ""
        End Select
    End With
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function IfChainSelectedCallKey(ByVal ExpressionRow As LongInt, ByVal OwnerId As LongInt, _
    ByRef Graph As PointerGuardGraph, ByRef CallCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer) As String
    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1)
    Dim As LongInt NativeRow = Graph.Entries(Identity).NativeHead, CallId
    Do While NativeRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return ""
        Dim As LongInt NodeId = Schema27Number(NativeRow, 2)
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            If CallId > 0 AndAlso CallId <> NodeId Then Return ""
            CallId = NodeId
        End If
        NativeRow = Graph.NativeNext(NativeRow)
    Loop
    If CallId = 0 Then FailureText = "original source call lacks its selected CALL": Return ""
    Return IfChainSelectedCallNodeKey(CallId, ExpressionRow, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth)
End Function

Function IfChainSelectedCallNodeKey(ByVal CallId As LongInt, ByVal ExpressionRow As LongInt, _
    ByVal OwnerId As LongInt, ByRef Graph As PointerGuardGraph, ByRef CallCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    Select Case ContractNodes(CallId).CallKind
    Case "direct"
    Case "virtual": ProcedureId = ContractNodes(CallId).StaticTargetId
    Case Else: Return ""
    End Select
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
        FailureText = "original call selected procedure is unavailable": Return ""
    End If
    If ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
        FailureText = "original call target is not a procedure": Return ""
    End If
    If ContractNodes(CallId).OwnerId <> OwnerId OrElse _
       (ExpressionRow > 0 AndAlso Schema27Number(ExpressionRow, 13) <> ContractNodes(CallId).SymbolId AndAlso _
        Schema27Number(ExpressionRow, 13) <> ProcedureId) Then
        FailureText = "original source call disagrees with its selected target or owner": Return ""
    End If
    CallCount += 1
    Dim As String KeyText = "call:" + ContractNodes(CallId).CallKind + ":" + LTrim(Str(ProcedureId))
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId, Visits
    Do While ArgumentId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse Visits > UBound(ContractNodes) Then
            FailureText = "original call argument chain exceeds work budget": Return ""
        End If
        With ContractNodes(ArgumentId)
            If .ClassId <> 22 Then FailureText = "original call argument is not an ARG": Return ""
            Dim As LongInt ParameterId = .SymbolId
            Dim As Integer IsReceiver = (.SymbolId = ContractSymbols(ProcedureId).ReceiverParameterId)
            If ContractNodes(CallId).CallKind = "virtual" Then
                ' Virtual CALLs use an anonymous pointer signature. Its first
                ' explicit slot represents the source method's hidden THIS.
                ' Compare source formals, not incidental signature symbols.
                Dim As LongInt SignatureId = ContractNodes(CallId).SymbolId
                If SignatureId < 1 OrElse SignatureId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(SignatureId).ProcedureKind <> "procedure-pointer" OrElse _
                   ContractSymbols(SignatureId).ExplicitCount <> ContractSymbols(ProcedureId).ExplicitCount + 1 Then
                    FailureText = "virtual signature disagrees with its selected source interface": Return ""
                End If
                Dim As LongInt ParameterSlot = ContractSymbols(SignatureId).FirstParameter, ParameterVisits
                Do While ParameterSlot > 0
                    WorkLeft -= 1: ParameterVisits += 1
                    If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse _
                       ParameterVisits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
                        FailureText = "virtual source formal mapping exceeds work budget": Return ""
                    End If
                    If ContractParameters(ParameterSlot - 1).SymbolId = .SymbolId Then Exit Do
                    ParameterSlot = ContractParameters(ParameterSlot - 1).NextParameter
                Loop
                If ParameterSlot = 0 Then FailureText = "virtual selected formal is unavailable": Return ""
                Dim As LongInt Ordinal = ContractParameters(ParameterSlot - 1).Ordinal - 1
                Dim As String SourceMode = "byref"
                If Ordinal < 0 Then
                    IsReceiver = -1: ParameterId = ContractSymbols(ProcedureId).ReceiverParameterId
                Else
                    Dim As LongInt SourceSlot = ContractParameterAt(ProcedureId, Ordinal)
                    If SourceSlot < 0 Then FailureText = "virtual source formal is unavailable": Return ""
                    ParameterId = ContractParameters(SourceSlot).SymbolId
                    SourceMode = ContractParameters(SourceSlot).ModeText
                End If
                If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then
                    FailureText = "virtual source receiver is unavailable": Return ""
                End If
                If ContractParameters(ParameterSlot - 1).ModeText <> SourceMode OrElse _
                   ContractSymbols(.SymbolId).DataTypeId <> ContractSymbols(ParameterId).DataTypeId OrElse _
                   ContractSymbols(.SymbolId).SubTypeId <> ContractSymbols(ParameterId).SubTypeId Then
                    FailureText = "virtual formal type disagrees with its source interface": Return ""
                End If
            End If
            Dim As String ArgumentText = LTrim(Str(ArgumentId)), InputKey
            Dim As LongInt InputProperty = Schema27Find("K", "node", ArgumentText, "call-argument-expression")
            Dim As String DefaultText = Schema27Value(Schema27Find("K", "node", ArgumentText, "default-argument"), 4)
            If Schema20Choice(DefaultText, "|0|1|") = 0 Then
                FailureText = "original call default input observation is missing": Return ""
            End If
            If InputProperty > 0 Then
                Dim As LongInt InputRow = Schema27Find("E", Schema27Value(InputProperty, 4))
                If InputRow = 0 Then FailureText = "original call argument input is unavailable": Return ""
                InputKey = IfChainCallExpressionKey(InputRow, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
            ElseIf DefaultText = "1" OrElse IsReceiver Then
                InputKey = IfChainCallNativeKey(.LeftId, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
            Else
                FailureText = "explicit source argument lacks its original input": Return ""
            End If
            If Len(InputKey) = 0 Then Return ""
            If .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) Then
                FailureText = "selected call argument conversion is unavailable": Return ""
            End If
            ' Formal identity and actual passing mode distinguish overloads,
            ' receivers and ABI conversions even when source inputs match.
            KeyText += ":argument:" + LTrim(Str(ParameterId)) + ":" + .ArgumentMode + ":" + DefaultText + ":" + _
                LTrim(Str(ContractNodes(.LeftId).DataTypeId)) + ":" + LTrim(Str(ContractNodes(.LeftId).SubTypeId)) + ":" + _
                IfChainCallPart(InputKey)
            If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
            ArgumentId = .RightId
        End With
    Loop
    WorkLeft -= Len(KeyText)
    Return KeyText
End Function

Function IfChainCallExpressionKey(ByVal ExpressionRow As LongInt, ByVal OwnerId As LongInt, _
    ByRef Graph As PointerGuardGraph, ByRef CallCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer) As String
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return ""
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), OperandRow = Graph.Entries(Identity).OperandRow
    Dim As String KindText = Schema27Value(OperandRow, 2), KeyText
    If KindText = "group" Then Return IfChainCallExpressionKey(Schema27Find("E", Schema27Value(OperandRow, 4)), _
        OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
    Dim As String TypeKey = Schema27Value(ExpressionRow, 12) + ":" + Schema27Value(ExpressionRow, 14)
    If KindText = "unary" OrElse KindText = "binary" OrElse KindText = "cast" Then
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return ""
        Dim As String LeftKey = IfChainCallExpressionKey(Schema27Find("E", Schema27Value(OperandRow, 4)), _
            OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
        If Len(LeftKey) = 0 Then Return ""
        Dim As String RightKey = "zero"
        If KindText = "binary" Then RightKey = IfChainCallExpressionKey(Schema27Find("E", Schema27Value(OperandRow, 5)), _
            OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
        If Len(RightKey) = 0 Then Return ""
        Dim As String SelectedTypes
        For Side As Integer = 0 To 1
            Dim As LongInt SelectedRow = NumericSelectedOperand(Identity, Side)
            If SelectedRow > 0 Then
                SelectedTypes += ":selected:" + Schema27Value(SelectedRow, 12) + ":" + Schema27Value(SelectedRow, 14)
                Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(OperandRow, 4 + Side))
                ChildRow = NumericUngroup(ChildRow, WorkLeft)
                ChildRow = PointerGuardResolve(ChildRow, Graph, WorkLeft)
                Dim As LongInt SelectedValue = NumericSemanticValue(SelectedRow)
                If ChildRow > 0 AndAlso NumericSemanticValue(ChildRow) > 0 AndAlso SelectedValue > 0 AndAlso _
                   Graph.Entries(Schema27Number(ChildRow, 1)).OperandRow = 0 Then
                    ' Use the compiler's converted leaf value, never a folded
                    ' operation whose original effects or inputs disappeared.
                    Dim As String ValueKey = "selected-value:" + Schema27Value(SelectedValue, 3) + ":" + _
                        IfChainCallPart(Schema27Value(SelectedValue, 4))
                    If Side = 0 Then LeftKey = ValueKey Else RightKey = ValueKey
                End If
            End If
        Next Side
        KeyText = KindText + ":" + Schema27Value(OperandRow, 3) + ":" + TypeKey + ":" + _
            IfChainCallPart(LeftKey) + IfChainCallPart(RightKey) + SelectedTypes
    ElseIf Schema27Find("K", "expression", IdentityText, "array-subscript-symbol") > 0 Then
        Dim As LongInt StorageRow = Schema27Find("K", "expression", IdentityText, "array-storage-symbol")
        Dim As LongInt ReceiverRow = Schema27Find("K", "expression", IdentityText, "array-storage-receiver")
        Dim As LongInt RankRow = Schema27Find("K", "expression", IdentityText, "array-subscript-rank")
        If StorageRow = 0 OrElse ReceiverRow = 0 OrElse RankRow = 0 Then
            FailureText = "original array call input is incomplete": Return ""
        End If
        Dim As String StorageKey = IfChainCallSymbol(Schema27Number(StorageRow, 4), OwnerId, WorkLeft)
        If Len(StorageKey) = 0 Then Return ""
        Dim As String ReceiverKey = "zero"
        If Schema27Number(ReceiverRow, 4) > 0 Then ReceiverKey = IfChainCallNativeKey(Schema27Number(ReceiverRow, 4), OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
        If Len(ReceiverKey) = 0 Then Return ""
        KeyText = "array:" + TypeKey + ":" + StorageKey + ":" + IfChainCallPart(ReceiverKey)
        For Dimension As Integer = 0 To CInt(Schema27Number(RankRow, 4)) - 1
            Dim As String DimensionText = LTrim(Str(Dimension))
            Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", _
                IdentityText, "array-subscript-index:" + DimensionText), 4))
            If InputRow = 0 Then FailureText = "original array index is unavailable": Return ""
            Dim As String InputKey = IfChainCallExpressionKey(InputRow, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
            If Len(InputKey) = 0 Then Return ""
            KeyText += IfChainCallPart(InputKey)
        Next Dimension
    ElseIf Schema27Find("K", "expression", IdentityText, "pointer-dereference-count") > 0 Then
        KeyText = IfChainCallExpressionKey(Graph.Entries(Identity).InputRow, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth + 1)
        If Len(KeyText) = 0 Then Return ""
        KeyText = "dereference:" + TypeKey + ":" + Schema27Value(Schema27Find("K", "expression", _
            IdentityText, "pointer-dereference-count"), 4) + ":" + IfChainCallPart(KeyText)
    ElseIf Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
           Schema27Value(ExpressionRow, 11) <> "overloaded" Then
        KeyText = IfChainSelectedCallKey(ExpressionRow, OwnerId, Graph, CallCount, WorkLeft, FailureText, Depth)
        If Len(KeyText) Then KeyText = TypeKey + ":" + KeyText
    Else
        Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
        Dim As LongInt BindingRow = Schema27Find("K", "expression", IdentityText, "bound-value-symbol")
        Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
        If BindingRow > 0 Then SymbolId = Schema27Number(BindingRow, 4)
        If ValueRow > 0 Then
            KeyText = "constant:" + TypeKey + ":" + Schema27Value(ValueRow, 3) + ":" + IfChainCallPart(Schema27Value(ValueRow, 4))
        ElseIf SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) AndAlso _
               ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
               (BindingRow > 0 OrElse Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR) Then
            Dim As String SymbolKey = IfChainCallSymbol(SymbolId, OwnerId, WorkLeft)
            If Len(SymbolKey) Then KeyText = "variable:" + TypeKey + ":" + SymbolKey
        Else
            ' A bound field names its declaration, not the selected object.
            ' Retain the native receiver and offset instead of merging two
            ' objects which happen to use the same field declaration.
            Dim As LongInt NativeRow = Graph.Entries(Identity).NativeHead
            Dim As Integer InitialCalls = CallCount, RetainedCalls = CallCount
            Do While NativeRow > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                Dim As Integer CandidateCalls = InitialCalls
                Dim As String CandidateKey = IfChainCallNativeKey(Schema27Number(NativeRow, 2), OwnerId, Graph, CandidateCalls, WorkLeft, FailureText, Depth + 1)
                If Len(CandidateKey) Then
                    If Len(KeyText) AndAlso (KeyText <> CandidateKey OrElse RetainedCalls <> CandidateCalls) Then Return ""
                    KeyText = CandidateKey: RetainedCalls = CandidateCalls
                End If
                NativeRow = Graph.NativeNext(NativeRow)
            Loop
            CallCount = RetainedCalls
        End If
    End If
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function IfChainCallPredicateKey(ByVal ExpressionRow As LongInt, ByVal OwnerId As LongInt, _
    ByRef Graph As PointerGuardGraph, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As Integer CallCount
    Dim As String KeyText = IfChainCallExpressionKey(ExpressionRow, OwnerId, Graph, CallCount, WorkLeft, FailureText)
    If CallCount <> 1 Then Return ""
    Return KeyText
End Function

#EndIf
' end of fb_linter_if_chain_calls.bi
