' Project: fb-linter
' File: fb_linter_file_ownership_flow.bi
' Purpose: Follow possible local file ownership through the native graph.
' Responsibilities: Bounded forward states and reverse proof of unclosed exits.
' This file intentionally does NOT infer call effects or assume OPEN succeeds.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_OWNERSHIP_FLOW_BI
#Define FB_LINTER_FILE_OWNERSHIP_FLOW_BI

Private Function FileOwnershipQueue(ByVal StateId As LongInt, ByRef Context As FileOwnershipContext, _
    ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse StateId < 4 OrElse StateId > UBound(Context.Marks) Then WorkLeft = -1: Return 0
    If Context.Marks(StateId) = Context.Stamp Then Return -1
    If Context.Count >= UBound(Context.Queue) Then WorkLeft = -1: Return 0
    Context.Marks(StateId) = Context.Stamp: Context.Leaks(StateId) = 0: Context.Heads(StateId) = 0
    Context.Count += 1: Context.Queue(Context.Count) = StateId
    Return -1
End Function

Private Sub FileOwnershipEdge(ByVal SourceState As LongInt, ByVal TargetSlot As LongInt, ByVal Flags As Integer, _
    ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt)
    If TargetSlot < 1 Then Exit Sub
    Dim As LongInt TargetState = TargetSlot * 4 + Flags
    If FileOwnershipQueue(TargetState, Context, WorkLeft) = 0 Then Exit Sub
    If Context.EdgeCount >= UBound(Context.Sources) Then WorkLeft = -1: Exit Sub
    Context.EdgeCount += 1
    Context.Sources(Context.EdgeCount) = SourceState
    Context.NextEdges(Context.EdgeCount) = Context.Heads(TargetState)
    Context.Heads(TargetState) = Context.EdgeCount
End Sub

' The forward pass records only accepted transitions. Reversing those edges
' identifies the same paths that reached an unclosed exit, rather than pairing
' an unrelated jump with a leak elsewhere in the procedure.
Private Function FileOwnershipBacktrack(ByRef Context As FileOwnershipContext, _
    ByVal BackCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ReadIndex = 1
    Do While ReadIndex <= BackCount AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt StateId = Context.BackQueue(ReadIndex)
        Dim As LongInt EdgeId = Context.Heads(StateId)
        ReadIndex += 1
        Do While EdgeId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As LongInt SourceState = Context.Sources(EdgeId)
            If Context.Leaks(SourceState) = 0 Then
                If BackCount >= UBound(Context.BackQueue) Then WorkLeft = -1: Return 0
                Context.Leaks(SourceState) = 1: BackCount += 1: Context.BackQueue(BackCount) = SourceState
            End If
            EdgeId = Context.NextEdges(EdgeId)
        Loop
    Loop
    Return (WorkLeft >= 0)
End Function

' Reverse reachability keeps early-exit reports on the very same known leaking
' path. An unknown cleanup call on one path cannot borrow another path's leak.
Private Function FileOwnershipLeaks(ByVal OpenSlot As LongInt, ByVal OpenId As LongInt, ByRef UnitKey As String, _
    ByVal OwnerId As LongInt, ByVal StatusOwner As LongInt, ByVal StableDomain As Integer, _
    ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt) As Integer
    Context.Stamp += 1: Context.Count = 0: Context.EdgeCount = 0
    Dim As LongInt StartState = OpenSlot * 4 + 1
    If FileOwnershipQueue(StartState, Context, WorkLeft) = 0 Then Return 0
    Dim As LongInt ReadIndex = 1
    Dim As LongInt BackCount
    Do While ReadIndex <= Context.Count AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt StateId = Context.Queue(ReadIndex)
        Dim As LongInt Slot = StateId \ 4
        Dim As Integer Flags = CInt(StateId Mod 4)
        ReadIndex += 1
        With Context.Mode.Flow.Blocks(Slot)
            If .Terminates OrElse .HasOpaqueFlow OrElse .EmbeddedTable > 0 Then Continue Do
            If FileOwnershipEffects(Slot, OpenId, UnitKey, OwnerId, StatusOwner, StableDomain, Flags, _
               (StateId = StartState AndAlso ReadIndex = 2), Context, WorkLeft) <> -1 Then Continue Do
            Dim As Integer BranchValue = FileOwnershipBranch(Slot, OpenId, StatusOwner, Flags, Context, WorkLeft)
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
                    If (Flags And 2) = 0 AndAlso Context.Leaks(StateId) = 0 Then
                        Context.Leaks(StateId) = 1: BackCount += 1: Context.BackQueue(BackCount) = StateId
                    End If
                Case "label", "conditional-label", "fallthrough", "case-label", "default-label"
                    Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                    If TargetSlot = OpenSlot Then
                        Context.Reused(OpenId) = 1
                        EdgeRow = Schema27Rows(EdgeRow).WorkCount: Continue Do
                    End If
                    If TargetSlot > 0 AndAlso Context.Mode.Flow.Blocks(TargetSlot).PhaseRow = .PhaseRow Then _
                        FileOwnershipEdge StateId, TargetSlot, Flags, Context, WorkLeft
                End Select
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
        End With
    Loop
    If FileOwnershipBacktrack(Context, BackCount, WorkLeft) = 0 Then Return 0
    For Index As LongInt = 1 To Context.Count
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt StateId = Context.Queue(Index)
        Dim As LongInt ExitNode = Context.ExitNodes(StateId \ 4)
        If Context.Leaks(StateId) Then Context.LeakingBlocks(StateId \ 4) = 1
        If Context.Leaks(StateId) AndAlso ExitNode > 0 Then Context.Early(ExitNode) = 1
    Next Index
    Return (Context.Leaks(StartState) <> 0)
End Function

#EndIf
' end of fb_linter_file_ownership_flow.bi
