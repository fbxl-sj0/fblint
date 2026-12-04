' Project: fb-linter native value-source infrastructure
' File: fb_linter_native_reference_inputs.bi
' Purpose: Associate original copy inputs with selected const reference returns.
' Responsibilities: Exact call identity, return contracts and stable receiver identity.
' This file intentionally does NOT infer pointee lifetimes or inspect callee bodies.

#Ifndef FB_LINTER_NATIVE_REFERENCE_INPUTS_BI
#Define FB_LINTER_NATIVE_REFERENCE_INPUTS_BI

Private Function NativeReferenceValueNode(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT Then
                NodeId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
                Dim As LongInt PropertyRow = Schema27Find("K", "node", LTrim(Str(NodeId)), "conversion")
                If PropertyRow < 1 OrElse Schema27Value(PropertyRow, 4) <> "0" Then Return 0
                NodeId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
                NodeId = .LeftId
            Else
                Return NodeId
            End If
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function NativeReferenceReceiver(ByVal CallId As LongInt, ByVal ProcedureId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt SignatureId = ContractNodes(CallId).SymbolId
    If SignatureId < 1 OrElse SignatureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId, Seen
    Do While ArgumentId > 0
        WorkLeft -= 1: Seen += 1
        If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse _
           Seen > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS + 1 Then Return 0
        If ContractNodes(ArgumentId).SymbolId = ContractSymbols(SignatureId).ReceiverParameterId Then
            Dim As LongInt NodeId = NativeReferenceValueNode(ContractNodes(ArgumentId).LeftId, WorkLeft)
            If NodeId < 1 Then Return 0
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
                NodeId = NativeReferenceValueNode(ContractNodes(NodeId).LeftId, WorkLeft)
            If NodeId < 1 OrElse ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
            Dim As LongInt ReceiverId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            If ReceiverId < 1 Then Return 0
            If (ContractSymbols(ReceiverId).DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK) <> _
               NATIVE_LIFETIME_STRUCT_TYPE Then Return 0
            Dim As LongInt TypeId = ContractSymbols(ReceiverId).SubTypeId
            For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
                WorkLeft -= 1
                If WorkLeft < 0 OrElse TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
                If TypeId = ContractSymbols(ProcedureId).OwnerId Then Return ReceiverId
                TypeId = ContractSymbols(TypeId).BaseTypeId
            Next Depth
            Return 0
        End If
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return 0
End Function

Private Function NativeReferenceCopyInputs(ExpressionRows() As LongInt, _
    Procedures() As LongInt, Receivers() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Procedures(0 To UBound(ContractSymbols)), Receivers(0 To UBound(ContractSymbols))
    Dim As LongInt Heads(), Following()
    ReDim Heads(0 To Schema27RowCount), Following(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "reference input index budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If ExpressionRow > 0 Then
                Following(RowIndex) = Heads(ExpressionRow): Heads(ExpressionRow) = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For TargetId As LongInt = 1 To UBound(ExpressionRows)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "reference input candidate budget exceeded": Return 0
        Dim As LongInt ExpressionRow = ExpressionRows(TargetId)
        If ExpressionRow < 1 OrElse Schema27Find("EX", Schema27Value(ExpressionRow, 1)) <> 0 Then Continue For
        Dim As LongInt ClassId = Schema27Number(ExpressionRow, 8)
        If ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF Then Continue For
        RowIndex = Heads(ExpressionRow)
        Do While RowIndex > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "reference input provenance budget exceeded": Return 0
            Dim As LongInt CallId = NativeReferenceValueNode(Schema27Number(RowIndex, 2), WorkLeft)
            If CallId > 0 AndAlso ContractNodes(CallId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
                If ContractNodes(CallId).CallKind = "virtual" Then ProcedureId = ContractNodes(CallId).StaticTargetId
                If ProcedureId > 0 AndAlso ProcedureId <= UBound(ContractSymbols) AndAlso _
                   Schema20Choice(ContractNodes(CallId).CallKind, "|direct|virtual|") Then
                    With ContractSymbols(ProcedureId)
                        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso .ReturnByRef AndAlso _
                           (.DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0 AndAlso _
                           (.ExplicitCount = 0 OrElse (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0) Then
                            Dim As LongInt ReceiverId
                            Dim As Integer Accepted = -1
                            If (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0 Then
                                Accepted = ((.Attributes And FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST) <> 0)
                                If Accepted Then ReceiverId = NativeReferenceReceiver(CallId, ProcedureId, WorkLeft)
                                If ReceiverId = 0 Then Accepted = 0
                            End If
                            If Accepted Then
                                If Procedures(TargetId) <> 0 AndAlso _
                                   (Procedures(TargetId) <> ProcedureId OrElse Receivers(TargetId) <> ReceiverId) Then
                                    FailureText = "reference input native identity is ambiguous": Return 0
                                End If
                                Procedures(TargetId) = ProcedureId: Receivers(TargetId) = ReceiverId
                            End If
                        End If
                    End With
                End If
            End If
            RowIndex = Following(RowIndex)
        Loop
    Next TargetId
    If WorkLeft < 0 Then FailureText = "reference input traversal budget exceeded": Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_native_reference_inputs.bi
