' Project: fb-linter condition-wait analysis
' File: fb_linter_spurious_graph.bi
' Purpose: Find real retry cycles in the accepted procedure control flow.
' Responsibilities: Bounded successor projection and iterative strongly connected sets.
' This file intentionally does NOT identify waits or classify application predicates.
#Ifndef FB_LINTER_SPURIOUS_GRAPH_BI
#Define FB_LINTER_SPURIOUS_GRAPH_BI

Const SPURIOUS_GRAPH_EDGE_LIMIT As LongInt = 4000000
Const SPURIOUS_WORK_LIMIT As LongInt = 64000000

Type SpuriousRetryGraph
    Count As Long
    EdgeCount As Long
    ComponentCount As Long
    Heads(Any) As Long
    ReverseHeads(Any) As Long
    FromSlots(Any) As Long
    ToSlots(Any) As Long
    NextEdges(Any) As Long
    ReverseNext(Any) As Long
    Components(Any) As Long
    Cyclic(Any) As UByte
    Reachable(Any) As UByte
End Type

' The root pass owns this graph synchronously. All vertex identities are
' validated dense control-block slots, never allocations indexed by wire IDs.
Private Function SpuriousRetryEdge(ByRef Graph As SpuriousRetryGraph, ByVal First As Long, _
    ByVal Last As Long, ByRef FailureText As String) As Integer
    If First < 1 OrElse First > Graph.Count OrElse Last < 1 OrElse Last > Graph.Count Then
        FailureText = "condition-wait control edge is out of bounds": Return 0
    End If
    If Graph.EdgeCount >= SPURIOUS_GRAPH_EDGE_LIMIT Then FailureText = "condition-wait edge limit exceeded": Return 0
    Graph.EdgeCount += 1
    If Graph.EdgeCount > UBound(Graph.ToSlots) Then
        Dim As Long Capacity = (UBound(Graph.ToSlots) + 1) * 2 - 1
        If Capacity > SPURIOUS_GRAPH_EDGE_LIMIT Then Capacity = SPURIOUS_GRAPH_EDGE_LIMIT
        ReDim Preserve Graph.FromSlots(0 To Capacity), Graph.ToSlots(0 To Capacity)
        ReDim Preserve Graph.NextEdges(0 To Capacity), Graph.ReverseNext(0 To Capacity)
    End If
    With Graph
        .FromSlots(.EdgeCount) = First: .ToSlots(.EdgeCount) = Last
        .NextEdges(.EdgeCount) = .Heads(First): .Heads(First) = .EdgeCount
        .ReverseNext(.EdgeCount) = .ReverseHeads(Last): .ReverseHeads(Last) = .EdgeCount
    End With
    Return -1
End Function

' Kosaraju's two walks use explicit stacks. A source file with deeply nested
' or generated control flow must not consume the native call stack.
Private Function SpuriousRetryComponents(ByRef Graph As SpuriousRetryGraph, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim Seen() As UByte
    Dim Stack() As Long, Cursors() As Long, Order() As Long, Sizes() As Long
    ReDim Seen(0 To Graph.Count), Stack(0 To Graph.Count), Cursors(0 To Graph.Count)
    ReDim Order(0 To Graph.Count), Sizes(0 To Graph.Count)
    ReDim Graph.Components(0 To Graph.Count), Graph.Cyclic(0 To Graph.Count)
    Dim As Long OrderCount, Top, Slot, EdgeSlot, Target
    For Start As Long = 1 To Graph.Count
        If Seen(Start) Then Continue For
        Top = 1: Stack(Top) = Start: Cursors(Top) = Graph.Heads(Start): Seen(Start) = 1
        Do While Top > 0
            If SemanticValueSpendWork(WorkLeft, "condition-wait component budget exceeded", FailureText) = 0 Then Return 0
            Slot = Stack(Top): EdgeSlot = Cursors(Top)
            If EdgeSlot = 0 Then
                OrderCount += 1: Order(OrderCount) = Slot: Top -= 1
            Else
                Cursors(Top) = Graph.NextEdges(EdgeSlot): Target = Graph.ToSlots(EdgeSlot)
                If Seen(Target) = 0 Then
                    Seen(Target) = 1: Top += 1
                    Stack(Top) = Target: Cursors(Top) = Graph.Heads(Target)
                End If
            End If
        Loop
    Next Start
    For Position As Long = OrderCount To 1 Step -1
        Slot = Order(Position)
        If Graph.Components(Slot) Then Continue For
        Graph.ComponentCount += 1
        Top = 1: Stack(Top) = Slot: Graph.Components(Slot) = Graph.ComponentCount
        Do While Top > 0
            If SemanticValueSpendWork(WorkLeft, "condition-wait reverse component budget exceeded", FailureText) = 0 Then Return 0
            Slot = Stack(Top): Top -= 1: Sizes(Graph.ComponentCount) += 1
            EdgeSlot = Graph.ReverseHeads(Slot)
            Do While EdgeSlot > 0
                If SemanticValueSpendWork(WorkLeft, "condition-wait reverse edge budget exceeded", FailureText) = 0 Then Return 0
                Target = Graph.FromSlots(EdgeSlot)
                If Graph.Components(Target) = 0 Then
                    Graph.Components(Target) = Graph.ComponentCount
                    Top += 1: Stack(Top) = Target
                End If
                EdgeSlot = Graph.ReverseNext(EdgeSlot)
            Loop
        Loop
        If Sizes(Graph.ComponentCount) > 1 Then Graph.Cyclic(Graph.ComponentCount) = 1
    Next Position
    For EdgeSlot = 1 To Graph.EdgeCount
        If SemanticValueSpendWork(WorkLeft, "condition-wait self-edge budget exceeded", FailureText) = 0 Then Return 0
        If Graph.FromSlots(EdgeSlot) = Graph.ToSlots(EdgeSlot) Then Graph.Cyclic(Graph.Components(Graph.FromSlots(EdgeSlot))) = 1
    Next EdgeSlot
    Return -1
End Function

Private Function SpuriousRetryBuild(ByRef Graph As SpuriousRetryGraph, Blocks() As CompilerControlBlock, _
    NodeSlots() As Long, UnknownPhases() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BlockCount, Reachable()
    Dim NoReturnProcedures() As UByte
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt IndexCost = CONTROL_FLOW_WORK_LIMIT - WorkLeft
    If IndexCost < 0 OrElse IndexCost > SPURIOUS_WORK_LIMIT Then FailureText = "condition-wait control index budget exceeded": Return 0
    WorkLeft = SPURIOUS_WORK_LIMIT - IndexCost
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        FailureText = "condition-wait no-return projection is incomplete": Return 0
    End If
    Graph.Count = CLng(BlockCount)
    ReDim Graph.Reachable(0 To Graph.Count)
    ReDim Graph.Heads(0 To Graph.Count), Graph.ReverseHeads(0 To Graph.Count)
    ReDim Graph.FromSlots(0 To 127), Graph.ToSlots(0 To 127), Graph.NextEdges(0 To 127), Graph.ReverseNext(0 To 127)
    ReDim NodeSlots(0 To Schema27RowCount)
    Dim Queue() As LongInt, Marks() As LongInt
    ReDim Queue(0 To BlockCount), Marks(0 To BlockCount)
    For Slot As Long = 1 To Graph.Count
        Graph.Reachable(Slot) = Abs(Reachable(Slot) <> 0)
        If SemanticValueSpendWork(WorkLeft, "condition-wait successor budget exceeded", FailureText) = 0 Then Return 0
        If NodeSlots(Blocks(Slot).NodeRow) Then FailureText = "condition-wait control root is duplicated": Return 0
        NodeSlots(Blocks(Slot).NodeRow) = Slot
        Dim As LongInt Count = 0
        Dim As Integer HasUnknown
        If QueueCompilerControlSuccessors(Blocks(), Slot, Queue(), Marks(), Slot, Count, HasUnknown, WorkLeft) = 0 Then
            FailureText = "condition-wait successors are incomplete": Return 0
        End If
        If HasUnknown Then UnknownPhases(Blocks(Slot).PhaseRow) = 1
        For Position As LongInt = 0 To Count - 1
            Dim As Long Target = CLng(Queue(Position))
            If Blocks(Target).PhaseRow <> Blocks(Slot).PhaseRow Then FailureText = "condition-wait edge crosses a procedure phase": Return 0
            If SpuriousRetryEdge(Graph, Slot, Target, FailureText) = 0 Then Return 0
        Next Position
    Next Slot
    Return SpuriousRetryComponents(Graph, WorkLeft, FailureText)
End Function

#EndIf
' end of fb_linter_spurious_graph.bi
