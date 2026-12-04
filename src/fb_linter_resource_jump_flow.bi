' Project: fb-linter
' File: fb_linter_resource_jump_flow.bi
' Purpose: Follow local raw allocation ownership through compiler graph edges.
' Responsibilities: Successful allocation paths and reverse exit reachability.
' This file intentionally does NOT model arbitrary aliases or execute fixtures.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RESOURCE_JUMP_FLOW_BI
#Define FB_LINTER_RESOURCE_JUMP_FLOW_BI

' Reuse the bounded file-state storage with flag zero for the raw owner. Each
' acquisition rebuilds its visited states and reverse edges. LeakingBlocks is
' the union of complete file and raw proofs for this accepted source context.
Private Sub CollectRawAllocationPath(ByVal InitializerId As LongInt, ByVal AllocationId As LongInt, _
    ByVal OwnerId As LongInt, ByVal StartSlot As LongInt, ByRef Context As FileOwnershipContext, _
    ByRef WorkLeft As LongInt)
    Context.Stamp += 1: Context.Count = 0: Context.EdgeCount = 0
    Dim As LongInt StartState = StartSlot * 4
    If FileOwnershipQueue(StartState, Context, WorkLeft) = 0 Then Exit Sub
    Dim As LongInt ReadIndex = 1, BackCount
    Do While ReadIndex <= Context.Count AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt StateId = Context.Queue(ReadIndex)
        Dim As LongInt Slot = StateId \ 4
        ReadIndex += 1
        With Context.Mode.Flow.Blocks(Slot)
            If .Terminates OrElse .HasOpaqueFlow OrElse .HasEmbeddedAssembly OrElse .EmbeddedTable > 0 Then Continue Do
            If ResourceJumpEffects(Slot, OwnerId, InitializerId, AllocationId, _
               (StateId = StartState AndAlso ReadIndex = 2), Context, WorkLeft) = 0 Then Continue Do
            Dim As Integer BranchValue = ResourceJumpBranch(Schema27Number(.NodeRow, 1), OwnerId, WorkLeft)
            Dim As LongInt EdgeRow = .FirstEdge
            Do While EdgeRow > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                Dim As String KindText = Schema27Value(EdgeRow, 4)
                If (KindText = "conditional-label" AndAlso BranchValue = -1) OrElse _
                   (KindText = "fallthrough" AndAlso BranchValue = 1) Then
                    EdgeRow = Schema27Rows(EdgeRow).WorkCount: Continue Do
                End If
                Select Case KindText
                Case "procedure-exit"
                    If Context.Leaks(StateId) = 0 Then
                        If BackCount >= UBound(Context.BackQueue) Then WorkLeft = -1: Exit Sub
                        Context.Leaks(StateId) = 1: BackCount += 1: Context.BackQueue(BackCount) = StateId
                    End If
                Case "label", "conditional-label", "fallthrough", "case-label", "default-label"
                    Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                    If TargetSlot > 0 AndAlso TargetSlot <> StartSlot AndAlso _
                       Context.Mode.Flow.Blocks(TargetSlot).PhaseRow = .PhaseRow Then _
                        FileOwnershipEdge StateId, TargetSlot, 0, Context, WorkLeft
                End Select
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
        End With
    Loop
    If FileOwnershipBacktrack(Context, BackCount, WorkLeft) = 0 Then Exit Sub
    For Index As LongInt = 1 To Context.Count
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt StateId = Context.Queue(Index)
        If Context.Leaks(StateId) Then Context.LeakingBlocks(StateId \ 4) = 1
    Next Index
End Sub

Private Sub CollectRawAllocationJumps(ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt)
    ' Retained pointer-storage addresses can mutate the local without another
    ' direct assignment. Reject that owner even if the address escaped before
    ' acquisition. A simple copy encountered after acquisition ends its path.
    Dim As UByte EscapedOwners()
    ReDim EscapedOwners(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Continue For
        Dim As LongInt OwnerId = PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
        If OwnerId > 0 AndAlso ArrayLoopInitializationAddress(NodeId, OwnerId) = 0 Then EscapedOwners(OwnerId) = 1
    Next NodeId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
        Dim As LongInt OwnerId = PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
        If OwnerId < 1 OrElse EscapedOwners(OwnerId) Then Continue For
        Dim As LongInt AllocationId = MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft)
        If MemorySemanticCall(AllocationId) <> 1 AndAlso MemorySizeReallocation(AllocationId) = 0 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 Then Continue For
        Dim As LongInt PhaseRow = Context.Mode.Flow.Blocks(Slot).PhaseRow
        If Schema27Number(PhaseRow, 4) <> 1 OrElse Context.UnknownPhases(PhaseRow) OrElse Context.Reachable(Slot) = 0 Then Continue For
        Dim As LongInt ProcedureId = ContractSymbols(OwnerId).OwnerId
        If ProcedureId < 1 OrElse ContractSymbols(ProcedureId).BodyHasOpaqueCode OrElse FileEofAlwaysRoot(NodeId, WorkLeft) = 0 Then Continue For
        CollectRawAllocationPath NodeId, AllocationId, OwnerId, Slot, Context, WorkLeft
    Next NodeId
End Sub

#EndIf
' end of fb_linter_resource_jump_flow.bi
