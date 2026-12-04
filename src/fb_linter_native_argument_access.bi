' Project: fb-linter native call infrastructure
' File: fb_linter_native_argument_access.bi
' Purpose: Read exact selected argument ownership and value access contracts.
' Responsibilities: Bounded call chains, formal passing modes and const receivers.
' This file intentionally does NOT infer callee effects or use lowered pointer modes as source modes.

#Ifndef FB_LINTER_NATIVE_ARGUMENT_ACCESS_BI
#Define FB_LINTER_NATIVE_ARGUMENT_ACCESS_BI
#Include Once "fb_linter_native_lifetime.bi"

Private Function NativeArgumentCall(ByVal ArgumentId As LongInt, CallOwners() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt NodeId = ArgumentId, CallId
    Do
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native argument budget exceeded": Return 0
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse NodeId > UBound(CallOwners) OrElse _
           ContractNodes(NodeId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then
            FailureText = "native argument link is invalid": Return 0
        End If
        If CallOwners(NodeId) > 0 Then
            CallId = CallOwners(NodeId)
            Exit Do
        End If
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then _
            FailureText = "native argument call parent is unavailable": Return 0
        If ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            CallId = ParentId
            Exit Do
        End If
        NodeId = ParentId
    Loop
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then
        FailureText = "native argument cached owner is invalid": Return 0
    End If
    ' ARG lists are linked in reverse source order. Cache every checked prefix
    ' in the caller's accepted-root context so a wide call is not quadratic.
    NodeId = ArgumentId
    Do While CallOwners(NodeId) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native argument owner budget exceeded": Return 0
        CallOwners(NodeId) = CallId
        NodeId = ContractNodes(NodeId).ParentId
        If NodeId = CallId Then Exit Do
    Loop
    Return CallId
End Function

Private Function NativeArgumentReadOnly(ByVal ArgumentId As LongInt, _
    ByVal CallId As LongInt, ByVal AddressTaken As Integer, ByVal PointerFieldValue As Integer, _
    Modes() As UByte) As Integer
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    If Schema27Property(LTrim(Str(CallId)), "copyback-count") <> "0" Then Return 0
    Dim As LongInt SignatureId = ContractNodes(CallId).SymbolId
    Dim As LongInt TargetId = SignatureId
    If ContractNodes(CallId).CallKind = "virtual" Then TargetId = ContractNodes(CallId).StaticTargetId
    If TargetId < 1 OrElse TargetId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ParameterId = ContractNodes(ArgumentId).SymbolId
    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
       ParameterId > UBound(Modes) OrElse SignatureId < 1 OrElse SignatureId > UBound(ContractSymbols) OrElse _
       ContractSymbols(ParameterId).OwnerId <> SignatureId Then Return 0
    If ParameterId = ContractSymbols(SignatureId).ReceiverParameterId Then
        If SignatureId <> TargetId Then
            ' Virtual ARG nodes belong to the compiler's pointer signature.
            ' Require its exact receiver type to agree with the selected method.
            Dim As LongInt ReceiverId = ContractSymbols(TargetId).ReceiverParameterId
            If ReceiverId < 1 OrElse ReceiverId > UBound(ContractSymbols) Then Return 0
            If ContractSymbols(ReceiverId).DataTypeId <> ContractSymbols(ParameterId).DataTypeId OrElse _
               ContractSymbols(ReceiverId).SubTypeId <> ContractSymbols(ParameterId).SubTypeId Then Return 0
        End If
        Return ((ContractSymbols(TargetId).Attributes And FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST) <> 0)
    End If
    Dim As LongInt DataTypeId = ContractSymbols(ParameterId).DataTypeId
    ' Const on a pointer does not make its pointee const. Pointer/descriptor
    ' interfaces do not establish read-only access to the original value.
    If (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then _
        Return (Modes(ParameterId) = 1 AndAlso PointerFieldValue AndAlso AddressTaken = 0)
    If Modes(ParameterId) = 2 Then _
        Return ((DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0)
    If Modes(ParameterId) <> 1 Then Return 0
    If AddressTaken = 0 Then Return -1
    ' Managed values and UDTs use addresses in lowered calls even for written
    ' ByVal formals. Only the accepted G mode establishes that value copy.
    Select Case (DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK)
    Case NATIVE_LIFETIME_STRING_TYPE, NATIVE_LIFETIME_USTRING_TYPE, NATIVE_LIFETIME_STRUCT_TYPE
        Return -1
    End Select
    Return 0
End Function

#EndIf
' end of fb_linter_native_argument_access.bi
