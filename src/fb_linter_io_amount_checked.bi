' Project: fb-linter transfer amount control contracts
' File: fb_linter_io_amount_checked.bi
' Purpose: Prove private-count effects of compiler-generated GET error checks.
' Responsibilities: Exact RTL islands, retry/next labels and guaranteed writes.
' This file intentionally does NOT change the shared graph or erase opacity.
#Ifndef FB_LINTER_IO_AMOUNT_CHECKED_BI
#Define FB_LINTER_IO_AMOUNT_CHECKED_BI

Private Function IoAmountZeroNode(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 Then Return 0
    With ContractNodes(NodeId)
        Return (.ClassId = 16 AndAlso (.ConstantKey = "signed:0" OrElse .ConstantKey = "unsigned:0"))
    End With
End Function

Private Function IoAmountLabelArgument(ByVal NodeId As LongInt, ByVal LabelId As LongInt) As Integer
    If IoAmountZeroNode(NodeId) Then Return (LabelId = 0)
    If NodeId < 1 OrElse ContractNodes(NodeId).ClassId <> 6 Then Return 0
    Dim As LongInt ChildId = ContractNodes(NodeId).LeftId
    If ChildId < 1 OrElse ContractNodes(ChildId).ClassId <> 17 Then Return 0
    Return (EnumCanonicalSymbolId(ContractNodes(ChildId).SymbolId) = LabelId)
End Function

Private Function IoAmountPureArgument(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return 0
    If NodeId = 0 Then Return -1
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case 5, 6, 16 To 20, 22, 23, 25
        Case 3
            ' Division, modulus and arbitrary calls can fail before GET resets
            ' its count. Keep their write effects unknown.
            If Schema20Choice(.OperatorText, "|add|subtract|multiply|") = 0 Then Return 0
        Case 9
            Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(.SymbolId)))
            If .CallKind <> "runtime" OrElse Schema27Value(TypeRow, 18) <> "runtime" OrElse _
               Schema20Choice(UCase(Schema27Value(TypeRow, 15)), "|FB_STRLEN|FB_WSTRLEN|FB_USTRLEN|") = 0 Then Return 0
        Case Else: Return 0
        End Select
        Return IoAmountPureArgument(.LeftId, WorkLeft, Depth + 1) AndAlso _
            IoAmountPureArgument(.RightId, WorkLeft, Depth + 1)
    End With
End Function

' rtlErrorCheck builds a LINK island: optional retry label, GET=0 branch to
' next label, indirect branch through fb_ErrorThrowAt, next label. With no
' local error control, an outside handler cannot read a non-escaping private
' count. Exit, retry and resume-next do not introduce another read inside it.
' This is an effect proof for this rule; shared CFG confidence is unchanged.
Private Function IoAmountCheckedGet(ByRef Calls As SemanticCallIndex, ByVal GetSlot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt GetId = Schema27Number(Calls.Nodes(GetSlot).RowIndex, 1)
    Dim As LongInt RootId = ContractNodes(GetId).RootId
    If ContractNodes(RootId).ClassId <> 15 Then Return 0
    Dim As LongInt NextNode = ContractNodes(RootId).RightId, BodyNode = ContractNodes(RootId).LeftId
    If NextNode < 1 OrElse ContractNodes(NextNode).ClassId <> 21 OrElse BodyNode < 1 OrElse ContractNodes(BodyNode).ClassId <> 15 Then Return 0
    Dim As LongInt NextLabel = EnumCanonicalSymbolId(ContractNodes(NextNode).SymbolId)
    Dim As LongInt JumpId = ContractNodes(BodyNode).RightId, BeforeNode = ContractNodes(BodyNode).LeftId
    If JumpId < 1 OrElse ContractNodes(JumpId).ClassId <> 7 OrElse BeforeNode < 1 Then Return 0
    If Schema27Value(Schema27Find("K", "node", LTrim(Str(JumpId)), "branch-kind"), 4) <> "indirect" Then Return 0
    Dim As LongInt ConditionId = BeforeNode, RetryLabel
    If ContractNodes(BeforeNode).ClassId = 15 Then
        ConditionId = ContractNodes(BeforeNode).RightId
        Dim As LongInt RetryNode = ContractNodes(BeforeNode).LeftId
        If RetryNode < 1 OrElse ContractNodes(RetryNode).ClassId <> 21 Then Return 0
        RetryLabel = EnumCanonicalSymbolId(ContractNodes(RetryNode).SymbolId)
    End If
    If ConditionId < 1 OrElse ContractNodes(ConditionId).ClassId <> 3 OrElse _
       ContractNodes(ConditionId).OperatorText <> "equal" OrElse _
       EnumCanonicalSymbolId(ContractNodes(ConditionId).BranchTargetId) <> NextLabel OrElse NextLabel < 1 OrElse _
       IoAmountZeroNode(ContractNodes(ConditionId).RightId) = 0 Then Return 0
    Dim As LongInt SelectedGet = ContractNodes(ConditionId).LeftId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        If SelectedGet < 1 OrElse ContractNodes(SelectedGet).ClassId <> 5 Then Exit For
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        SelectedGet = ContractNodes(SelectedGet).LeftId
    Next Depth
    If SelectedGet <> GetId Then Return 0
    Dim As LongInt ThrowId = ContractNodes(JumpId).LeftId
    If ThrowId < 1 OrElse ContractNodes(ThrowId).ClassId <> 9 OrElse ContractNodes(ThrowId).CallKind <> "runtime" Then Return 0
    Dim As LongInt ThrowType = Schema27Find("T", LTrim(Str(ContractNodes(ThrowId).SymbolId)))
    If Schema27Value(ThrowType, 18) <> "runtime" OrElse UCase(Schema27Value(ThrowType, 15)) <> "FB_ERRORTHROWAT" Then Return 0
    Dim As LongInt ThrowSlot = Calls.RowToNode(Schema27Find("N", LTrim(Str(ThrowId))))
    If ThrowSlot < 1 Then FailureText = "GET error-check call observation is unavailable": Return 0
    Dim As LongInt ArgSlot
    If SemanticCallSelectedArgument(Calls, ThrowSlot, 2, ArgSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt ArgNode = Schema27Number(Calls.Nodes(Calls.Nodes(ArgSlot).LeftSlot).RowIndex, 1)
    If IoAmountLabelArgument(ArgNode, RetryLabel) = 0 Then Return 0
    If SemanticCallSelectedArgument(Calls, ThrowSlot, 3, ArgSlot, WorkLeft, FailureText) = 0 Then Return 0
    ArgNode = Schema27Number(Calls.Nodes(Calls.Nodes(ArgSlot).LeftSlot).RowIndex, 1)
    If IoAmountLabelArgument(ArgNode, NextLabel) = 0 AndAlso IoAmountZeroNode(ArgNode) = 0 Then Return 0
    If IoAmountPureArgument(ContractNodes(GetId).RightId, WorkLeft) = 0 Then Return 0
    Return -1
End Function

Private Function IoAmountIndexWrites(ByRef Context As IoAmountAccessIndex, ByRef Calls As SemanticCallIndex, _
    GetInputs() As Long, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Long GetSlots()
    ReDim GetSlots(0 To UBound(ContractNodes))
    For RootId As LongInt = 1 To UBound(ContractNodes)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Context.RootPhases(RootId) = 0 OrElse ContractNodes(RootId).ClassId <> 2 Then Continue For
        Dim As LongInt LeftId = ContractNodes(RootId).LeftId
        If LeftId > 0 AndAlso ContractNodes(LeftId).ClassId = 17 Then
            Context.AssignmentWrites(RootId) = CLng(EnumCanonicalSymbolId(ContractNodes(LeftId).SymbolId))
        End If
    Next RootId
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If GetInputs(NodeId) = 0 Then Continue For
        Dim As LongInt RootId = ContractNodes(NodeId).RootId
        If GetSlots(RootId) Then GetSlots(RootId) = -1 Else GetSlots(RootId) = CLng(Slot)
    Next Slot
    For RootId As LongInt = 1 To UBound(GetSlots)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt Slot = GetSlots(RootId)
        If Slot < 1 Then Continue For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        Dim As String AliasText = UCase(Schema27Value(Schema27Find("T", LTrim(Str(ContractNodes(NodeId).SymbolId))), 15))
        Dim As Integer IsArray, HasCount
        If IoAmountNativeGet(AliasText, IsArray, HasCount) = 0 Then Continue For
        Context.CheckedRoots(RootId) = CUByte(IoAmountCheckedGet(Calls, Slot, WorkLeft, FailureText) <> 0)
        If Len(FailureText) Then Return 0
        If HasCount AndAlso IoAmountPureArgument(ContractNodes(NodeId).RightId, WorkLeft) Then
            Dim As LongInt ArgumentSlot
            Dim As SemanticExpressionFact CountFact
            If SemanticCallArgument(Calls, Slot, IIf(IsArray, 3, 4), ArgumentSlot, CountFact, WorkLeft, FailureText) = 0 Then Return 0
            Context.GetWrites(RootId) = CLng(IoAmountLocal(CountFact))
        End If
    Next RootId
    Return -1
End Function

#EndIf
' end of fb_linter_io_amount_checked.bi
