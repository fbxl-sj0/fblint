' Project: fb-linter
' File: fb_linter_file_session_flow.bi
' Purpose: Resolve terminal native branches in String cleanup sequences.
' Responsibilities: Typed LINK paths, label targets and session predecessor edges.
' This file intentionally does NOT accept arbitrary embedded control transfers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_SESSION_FLOW_BI
#Define FB_LINTER_FILE_SESSION_FLOW_BI

' Unicode String comparisons can save their result, release a temporary, then
' branch. FBC records the enclosing LINK as a fallthrough CB, while N/H retain
' the terminal comparison and its label. The final right-hand LINK path and
' always-evaluated EV edges prove that the branch runs after the cleanup.
' Restrict this refinement to the session context. Other native passes retain
' their existing conservative treatment of embedded branches.
Private Function FileSessionTerminalPath(ByVal Slot As LongInt, ByRef Context As FileSessionContext, _
    ByRef WorkLeft As LongInt) As Integer
    With Context.Blocks(Slot)
        If .KindText <> "sequence" OrElse .EmbeddedFlows <> 1 OrElse .EmbeddedBound < 1 OrElse _
           .EmbeddedJump > 0 OrElse .EmbeddedTable > 0 Then Return 0
        Dim As LongInt ChildRow = .EmbeddedBound
        Dim As String KindText = Schema27Property(Schema27Value(ChildRow, 1), "kind")
        If KindText <> "binary-operator" AndAlso KindText <> "unary-operator" Then Return 0
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            WorkLeft -= 1
            If WorkLeft < 0 OrElse Schema27Value(ChildRow, 3) <> "right" Then Return 0
            Dim As LongInt ParentRow = Schema27Find("N", Schema27Value(ChildRow, 2))
            If Schema27Number(ParentRow, 4) <> 15 OrElse ControlFlowAlwaysChild(ParentRow, ChildRow) = 0 Then Return 0
            If ParentRow = .NodeRow Then Return -1
            ChildRow = ParentRow
        Next Depth
    End With
    WorkLeft = -1
    Return 0
End Function

Private Sub FileSessionTerminalBranches(ByRef Context As FileSessionContext, ByRef WorkLeft As LongInt)
    Dim As UByte AssemblySlots()
    ReDim AssemblySlots(0 To UBound(Context.Blocks))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId <> 27 AndAlso ContractNodes(NodeId).ClassId <> 28 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot > 0 Then AssemblySlots(Slot) = 1
    Next NodeId
    For Slot As LongInt = 1 To UBound(Context.Blocks)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If AssemblySlots(Slot) OrElse FileSessionTerminalPath(Slot, Context, WorkLeft) = 0 Then Continue For
        Dim As LongInt TargetRow = Schema27Rows(Context.Blocks(Slot).EmbeddedBound).WorkValue
        If Schema27Value(TargetRow, 5) <> "branch-target" Then Continue For
        Dim As LongInt TargetSlot = ControlFlowLabelBlock(Schema27Value(Context.Blocks(Slot).RowIndex, 2), Schema27Value(TargetRow, 4))
        If TargetSlot < 1 OrElse Context.Blocks(TargetSlot).PhaseRow <> Context.Blocks(Slot).PhaseRow Then Continue For
        Context.Blocks(Slot).TerminalTarget = TargetSlot
        Context.Blocks(Slot).HasOpaqueFlow = 0
    Next Slot
End Sub

Private Sub FileSessionIncoming(ByVal SourceSlot As LongInt, ByVal TargetSlot As LongInt, ByRef Context As FileSessionContext)
    If SourceSlot < 1 OrElse TargetSlot < 1 Then Exit Sub
    If Context.Incoming(TargetSlot) = 0 Then
        Context.Incoming(TargetSlot) = 1: Context.Predecessors(TargetSlot) = SourceSlot
    ElseIf Context.Predecessors(TargetSlot) <> SourceSlot Then
        Context.Incoming(TargetSlot) = 2
    End If
End Sub

#EndIf
' end of fb_linter_file_session_flow.bi
