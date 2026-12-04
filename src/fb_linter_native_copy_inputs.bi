' Project: fb-linter compiler input infrastructure
' File: fb_linter_native_copy_inputs.bi
' Purpose: Associate named copy initializers with original source expressions.
' Responsibilities: Selected copy members, exact receiver identity and source ownership.
' This file intentionally does NOT classify copy cost or decide alias safety.

#Ifndef FB_LINTER_NATIVE_COPY_INPUTS_BI
#Define FB_LINTER_NATIVE_COPY_INPUTS_BI
#Include Once "fb_linter_construction_inputs.bi"

Private Function NativeCopyReceiver(ByVal ArgumentId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    Dim As LongInt NodeId = ContractNodes(ArgumentId).LeftId
    ' Const receivers may have a qualifier-only cast around their address.
    ' The producer's conversion flag distinguishes it from a value conversion.
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then Exit For
        Dim As LongInt PropertyRow = Schema27Find("K", "node", LTrim(Str(NodeId)), "conversion")
        If PropertyRow < 1 OrElse Schema27Value(PropertyRow, 4) <> "0" Then Return 0
        NodeId = ContractNodes(NodeId).LeftId
    Next Depth
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Return 0
    NodeId = ContractNodes(NodeId).LeftId
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Return NativeConstructionSymbol(ContractNodes(NodeId).SymbolId)
End Function

Private Function NativeCopyRemember(ByVal TargetId As LongInt, ByVal ExpressionRow As LongInt, _
    ByVal StatementRow As LongInt, ExpressionRows() As LongInt, StatementRows() As LongInt, _
    ByRef FailureText As String) As Integer
    If TargetId < 1 OrElse TargetId > UBound(ExpressionRows) OrElse _
       ExpressionRow < 1 OrElse StatementRow < 1 Then Return -1
    If ExpressionRows(TargetId) > 0 AndAlso _
       (ExpressionRows(TargetId) <> ExpressionRow OrElse StatementRows(TargetId) <> StatementRow) Then
        FailureText = "native copy initializer identity is ambiguous": Return 0
    End If
    ExpressionRows(TargetId) = ExpressionRow: StatementRows(TargetId) = StatementRow
    Return -1
End Function

' Trivial aggregate and managed-string initialization retains source-assignment
' properties. User copy constructors instead retain an exact formal-to-argument
' link. These are two producer representations of the same source operation.
' Index both once; policies must not rediscover a source by scanning its text.
Private Function NativeCopyInitializers(ExpressionRows() As LongInt, StatementRows() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim ExpressionRows(0 To UBound(ContractSymbols))
    ReDim StatementRows(0 To UBound(ContractSymbols))
    Dim As NativeConstructionObservation Observations()
    Dim As LongInt ObservationCount
    If NativeConstructionRead(Observations(), ObservationCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt StatementHeads(), NextObservation()
    ReDim StatementHeads(0 To Schema27RowCount)
    ReDim NextObservation(0 To ObservationCount)
    For Slot As LongInt = 0 To ObservationCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native copy observation budget exceeded": Return 0
        Dim As LongInt StatementRow = Observations(Slot).StatementRow
        NextObservation(Slot) = StatementHeads(StatementRow)
        StatementHeads(StatementRow) = Slot + 1
    Next Slot

    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native copy property budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "source-assignment-kind" AndAlso _
           Schema27Value(RowIndex, 4) = "initializer" Then
            Dim As String ExpressionText = Schema27Value(RowIndex, 2)
            Dim As LongInt ExpressionRow = Schema27Find("E", ExpressionText)
            Dim As LongInt TargetId = NativeConstructionSymbol(Schema27Number(Schema27Find( _
                "K", "expression", ExpressionText, "source-assignment-symbol"), 4))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
                "OWN", "expression", ExpressionText), 3))
            If NativeCopyRemember(TargetId, ExpressionRow, StatementRow, _
               ExpressionRows(), StatementRows(), FailureText) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native copy call budget exceeded": Return 0
        If ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt ProcedureId = NativeConstructionSymbol(ContractNodes(CallId).SymbolId)
        If ProcedureId = 0 Then Continue For
        Dim As LongInt TypeId = ContractSymbols(ProcedureId).OwnerId
        If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Continue For
        If ContractSymbols(TypeId).CopyConstructorId <> ProcedureId AndAlso _
           ContractSymbols(TypeId).ConstCopyConstructorId <> ProcedureId Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
            "OWN", "node", LTrim(Str(CallId))), 3))
        If StatementRow < 1 Then Continue For
        Dim As LongInt ReceiverId, ExpressionRow, ArgumentCount
        Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
        Do While ArgumentId > 0
            WorkLeft -= 1: ArgumentCount += 1
            If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse ArgumentCount > 2 Then Exit Do
            If ContractNodes(ArgumentId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then Exit Do
            Dim As LongInt ParameterId = NativeConstructionSymbol(ContractNodes(ArgumentId).SymbolId)
            If ParameterId = ContractSymbols(ProcedureId).ReceiverParameterId Then
                ReceiverId = NativeCopyReceiver(ArgumentId, WorkLeft)
            ElseIf ParameterId > 0 AndAlso ContractSymbols(ParameterId).OwnerId = ProcedureId Then
                Dim As String ExpressionText = Schema27Value(Schema27Find("K", "node", _
                    LTrim(Str(ArgumentId)), "call-argument-expression"), 4)
                ExpressionRow = Schema27Find("E", ExpressionText)
            End If
            ArgumentId = ContractNodes(ArgumentId).RightId
        Loop
        If WorkLeft < 0 Then FailureText = "native copy argument budget exceeded": Return 0
        If ArgumentId <> 0 OrElse ArgumentCount <> 2 OrElse ReceiverId = 0 OrElse ExpressionRow = 0 Then Continue For
        Dim As String ExpressionText = Schema27Value(ExpressionRow, 1)
        If Schema27Number(ExpressionRow, 2) <> 1 OrElse _
           Schema27Value(Schema27Find("OWN", "expression", ExpressionText), 3) <> _
           Schema27Value(StatementRow, 1) Then Continue For
        Dim As LongInt LinkSlot = StatementHeads(StatementRow)
        Do While LinkSlot > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "native copy selection budget exceeded": Return 0
            Dim As LongInt Slot = LinkSlot - 1
            With Observations(Slot)
                If .OwnerId = ReceiverId AndAlso .TargetId = ProcedureId AndAlso .TypeId = TypeId Then
                    If NativeCopyRemember(ReceiverId, ExpressionRow, StatementRow, _
                       ExpressionRows(), StatementRows(), FailureText) = 0 Then Return 0
                    Exit Do
                End If
            End With
            LinkSlot = NextObservation(Slot)
        Loop
    Next CallId
    Return -1
End Function

#EndIf
' end of fb_linter_native_copy_inputs.bi
