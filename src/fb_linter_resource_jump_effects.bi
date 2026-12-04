' Project: fb-linter
' File: fb_linter_resource_jump_effects.bi
' Purpose: Classify effects on a possible successful raw allocation.
' Responsibilities: Canonical pointer storage, release calls and null guards.
' This file intentionally does NOT certify callees or infer pointer aliases.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RESOURCE_JUMP_EFFECTS_BI
#Define FB_LINTER_RESOURCE_JUMP_EFFECTS_BI

' Only pointer-to-pointer conversions retain the allocation value. An integer
' cast may truncate an address, so it cannot establish a non-null branch fact.
Private Function ResourceJumpPointer(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then _
            Return PointerFlowVariable(NodeId, WorkLeft)
        If (ContractNodes(NodeId).DataTypeId And &H1E0) = 0 Then Return 0
        NodeId = ContractNodes(NodeId).LeftId
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' fb_print.h declares these entries with scalar value inputs. Their numeric
' formatting cannot retain an allocation address, including a selected integer
' conversion used when PRINT displays the pointer itself.
Private Function ResourceJumpScalarPrint(ByVal CallId As LongInt) As Integer
    Select Case FileCallRuntime(CallId)
    Case "fb_PrintBool", "fb_PrintByte", "fb_PrintUByte", "fb_PrintShort", "fb_PrintUShort", _
         "fb_PrintInt", "fb_PrintUInt", "fb_PrintLongint", "fb_PrintULongint", "fb_PrintSingle", "fb_PrintDouble": Return -1
    End Select
    Return 0
End Function

Private Function ResourceJumpBranch(ByVal NodeId As LongInt, ByVal OwnerId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Return 0
        If (ResourceJumpPointer(.LeftId, WorkLeft) = OwnerId AndAlso PointerFlowZero(.RightId, WorkLeft)) OrElse _
           (ResourceJumpPointer(.RightId, WorkLeft) = OwnerId AndAlso PointerFlowZero(.LeftId, WorkLeft)) Then
            ' This pass starts with the possible successful allocation only.
            Select Case .OperatorText
            Case "equal": Return -1
            Case "not-equal": Return 1
            End Select
        End If
    End With
    Return 0
End Function

' The caller indexes every native node in the block. Walking each occurrence
' to its parents distinguishes a pointee access from copying the address or
' replacing the pointer. Serializer visitation order never orders releases.
Private Function ResourceJumpUse(ByVal NodeId As LongInt, ByVal OwnerId As LongInt, _
    ByVal InitializerId As LongInt, ByVal AllocationId As LongInt, ByVal Starting As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ChildId = NodeId
    Dim As Integer PointeeValue
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(ChildId).ParentId
        If ParentId < 1 Then Return -1
        Select Case ContractNodes(ParentId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            Return 0
        Case FBLINT_SEMANTIC_NODE_CLASS_DEREF, 20 ' Indexed pointee storage.
            PointeeValue = -1
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
            If ContractNodes(ParentId).LeftId = ChildId AndAlso PointeeValue = 0 Then
                Return (Starting AndAlso ParentId = InitializerId)
            End If
            If ContractNodes(ParentId).RightId = ChildId AndAlso _
               (PointeeValue = 0 OrElse (ContractNodes(ChildId).DataTypeId And &H1E0) <> 0) Then Return 0
        Case 22 ' The ARG chain binds the selected formal, including its mode.
            Dim As LongInt CallId = ContractNodes(ParentId).ParentId
            Dim As Integer ArgumentDepth
            Do While CallId > 0 AndAlso ContractNodes(CallId).ClassId = 22
                WorkLeft -= 1: ArgumentDepth += 1
                If WorkLeft < 0 OrElse ArgumentDepth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
                CallId = ContractNodes(CallId).ParentId
            Loop
            If MemorySemanticCall(CallId) = 2 AndAlso _
               ResourceJumpPointer(MemorySizeArgument(CallId, 0, WorkLeft), WorkLeft) = OwnerId Then Return -1
            If Starting AndAlso CallId = AllocationId AndAlso MemorySizeReallocation(CallId) Then Return -1
            If ResourceJumpScalarPrint(CallId) AndAlso MemorySemanticByValue(ParentId, CallId, WorkLeft) Then Return -1
            If PointeeValue = 0 OrElse (ContractNodes(ChildId).DataTypeId And &H1E0) <> 0 OrElse _
               MemorySemanticByValue(ParentId, CallId, WorkLeft) = 0 Then Return 0
            Return -1
        End Select
        ChildId = ParentId
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' Zero ends this ownership proof. It may mean a known release, a transfer,
' or an unknown effect; none permits a leak finding beyond this block. A free
' nested in a conditional expression cannot be treated as an unconditional
' release or as absent. Opaque nested flow is rejected by the graph pass.
Private Function ResourceJumpEffects(ByVal Slot As LongInt, ByVal OwnerId As LongInt, _
    ByVal InitializerId As LongInt, ByVal AllocationId As LongInt, ByVal Starting As Integer, _
    ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt NodeId = Context.Mode.Flow.FirstNodes(Slot)
    Dim As LongInt ReleaseId
    Do While NodeId > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso .SymbolId = OwnerId Then
                If ResourceJumpUse(NodeId, OwnerId, InitializerId, AllocationId, Starting, WorkLeft) = 0 Then Return 0
            End If
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                If Starting AndAlso NodeId = AllocationId Then
                    ' The allocation's selected result supplies this owner.
                ElseIf MemorySemanticCall(NodeId) = 2 Then
                    If ResourceJumpPointer(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft) <> OwnerId OrElse _
                       ReleaseId > 0 OrElse FileEofAlwaysRoot(NodeId, WorkLeft) = 0 Then Return 0
                    ReleaseId = NodeId
                ElseIf MemorySemanticCall(NodeId) <> 1 AndAlso FileModePreserves(NodeId) = 0 Then
                    Return 0
                End If
            End If
        End With
        NodeId = Context.Mode.Flow.NextNodes(NodeId)
    Loop
    Return (WorkLeft >= 0 AndAlso ReleaseId = 0)
End Function

#EndIf
' end of fb_linter_resource_jump_effects.bi
