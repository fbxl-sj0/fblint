' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_flow_graph.bi
' Purpose: Own native procedure graphs and reusable structural flow proofs.
' Responsibilities: Successors, predecessors, reachability, dominators and loops.
' This file intentionally does NOT infer variable values, aliases or call effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_FLOW_GRAPH_BI
#Define FB_LINTER_SEMANTIC_FLOW_GRAPH_BI
#Include Once "fb_linter_control_flow.bi"

' Snapshots own their topology. The old control index uses shared row scratch;
' copy it once before another diagnostic can reuse those fields. Model reset,
' rejection and secondary-model suspension invalidate all derived snapshots.
' These APIs are synchronous, just like the underlying accepted model reader.
' Treat accepted snapshots as read-only. Providers own separate fact problems;
' changing graph edges or confidence flags is not a supported policy shortcut.
Const SEMANTIC_FLOW_BLOCK_LIMIT As LongInt = 131072
Const SEMANTIC_FLOW_EDGE_LIMIT As LongInt = 524288
Const SEMANTIC_FLOW_ROW_LIMIT As LongInt = SCHEMA27_ROW_LIMIT
Const SEMANTIC_FLOW_WORK_LIMIT As LongInt = 16 * SCHEMA27_ROW_LIMIT
Const SEMANTIC_FLOW_UNKNOWN As Integer = -1
Const SEMANTIC_FLOW_FALLTHROUGH As Integer = 1
Const SEMANTIC_FLOW_LABEL As Integer = 2
Const SEMANTIC_FLOW_CONDITIONAL As Integer = 3
Const SEMANTIC_FLOW_CASE As Integer = 4
Const SEMANTIC_FLOW_DEFAULT As Integer = 5
Const SEMANTIC_FLOW_PROCEDURE_EXIT As Integer = 6
Const SEMANTIC_FLOW_PROGRAM_EXIT As Integer = 7

Type SemanticFlowNode
    Identity As LongInt
    RootIdentity As LongInt
    StatementIdentity As LongInt
    PhaseRow As LongInt
    Ordinal As LongInt
    FirstSuccessor As LongInt
    FirstPredecessor As LongInt
    NextInPhase As LongInt
    ImmediateDominator As LongInt
    ReversePostorder As LongInt
    Component As LongInt
    HasUnknown As Integer
    Reachable As Integer
    Cyclic As Integer
End Type

Type SemanticFlowEdge
    SourceSlot As LongInt
    TargetSlot As LongInt
    NextSuccessor As LongInt
    NextPredecessor As LongInt
    TransferKind As Integer
End Type

Type SemanticFlowIndex
    Epoch As ULongInt
    Ready As Integer
    ModelRows As LongInt
    NodeCount As LongInt
    EdgeCount As LongInt
    Nodes(Any) As SemanticFlowNode
    Edges(Any) As SemanticFlowEdge
    PhaseHeads(Any) As LongInt
    OpaqueProcedures(Any) As UByte
End Type

Type SemanticFlowGraph
    Epoch As ULongInt
    Ready As Integer
    PhaseIdentity As LongInt
    ProcedureIdentity As LongInt
    ModuleOrdinal As LongInt
    NodeCount As LongInt
    EdgeCount As LongInt
    ReachableCount As LongInt
    ComponentCount As LongInt
    HasUnknown As Integer
    DominatorsReady As Integer
    Nodes(Any) As SemanticFlowNode
    Edges(Any) As SemanticFlowEdge
    Order(Any) As LongInt
End Type

' -------------------------------------------------------------------------
' Ownership, budgets and immutable native edge snapshots
' -------------------------------------------------------------------------

Function SemanticFlowChargeWork(ByRef WorkLeft As LongInt, ByVal Cost As LongInt = 1) As Integer
    ' Keep the existing -1 exhausted sentinel for nonnegative budgets. An
    ' already invalid signed budget is left alone; subtracting first could
    ' wrap the minimum LongInt into a seemingly generous positive budget.
    If Cost < 0 OrElse WorkLeft < 0 Then Return 0
    If Cost > WorkLeft Then WorkLeft = -1: Return 0
    WorkLeft -= Cost
    Return -1
End Function

Sub SemanticFlowIndexReset(ByRef Snapshot As SemanticFlowIndex)
    Snapshot.Ready = 0: Snapshot.Epoch = 0
    Snapshot.ModelRows = 0: Snapshot.NodeCount = 0: Snapshot.EdgeCount = 0
    Erase Snapshot.Nodes: Erase Snapshot.Edges
    Erase Snapshot.PhaseHeads: Erase Snapshot.OpaqueProcedures
End Sub

Sub SemanticFlowGraphReset(ByRef Graph As SemanticFlowGraph)
    Graph.Ready = 0: Graph.Epoch = 0
    Graph.PhaseIdentity = 0: Graph.ProcedureIdentity = 0: Graph.ModuleOrdinal = 0
    Graph.NodeCount = 0: Graph.EdgeCount = 0: Graph.ReachableCount = 0
    Graph.ComponentCount = 0: Graph.HasUnknown = 0: Graph.DominatorsReady = 0
    Erase Graph.Nodes: Erase Graph.Edges: Erase Graph.Order
End Sub

Function SemanticFlowGraphLive(ByRef Graph As SemanticFlowGraph) As Integer
    Return (Schema27FactsComplete <> 0 AndAlso Graph.Ready <> 0 AndAlso Graph.Epoch <> 0 AndAlso _
        Graph.Epoch = Schema27Epoch AndAlso Graph.NodeCount >= 0 AndAlso Graph.NodeCount <= SEMANTIC_FLOW_BLOCK_LIMIT AndAlso _
        Graph.EdgeCount >= 0 AndAlso Graph.EdgeCount <= SEMANTIC_FLOW_EDGE_LIMIT AndAlso _
        LBound(Graph.Nodes) = 0 AndAlso UBound(Graph.Nodes) = Graph.NodeCount AndAlso _
        LBound(Graph.Edges) = 0 AndAlso UBound(Graph.Edges) >= Graph.EdgeCount)
End Function

Function SemanticFlowTransferKind(ByVal KindText As String) As Integer
    Select Case KindText
    Case "fallthrough": Return SEMANTIC_FLOW_FALLTHROUGH
    Case "label": Return SEMANTIC_FLOW_LABEL
    Case "conditional-label": Return SEMANTIC_FLOW_CONDITIONAL
    Case "case-label": Return SEMANTIC_FLOW_CASE
    Case "default-label": Return SEMANTIC_FLOW_DEFAULT
    Case "procedure-exit": Return SEMANTIC_FLOW_PROCEDURE_EXIT
    End Select
    Return 0
End Function

Function SemanticFlowAppendEdge(Nodes() As SemanticFlowNode, Edges() As SemanticFlowEdge, _
    ByRef EdgeCount As LongInt, ByVal SourceSlot As LongInt, ByVal TargetSlot As LongInt, _
    ByVal TransferKind As Integer, ByRef WorkLeft As LongInt) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
    Dim As LongInt NodeUpper = UBound(Nodes)
    Dim As LongInt EdgeUpper = UBound(Edges)
    If WorkLeft < 0 OrElse NodeUpper < 1 OrElse EdgeUpper < 0 OrElse LBound(Nodes) <> 0 OrElse LBound(Edges) <> 0 OrElse _
       SourceSlot < 1 OrElse SourceSlot > NodeUpper OrElse TargetSlot < 0 OrElse TargetSlot > NodeUpper OrElse _
       EdgeCount < 0 OrElse EdgeCount > EdgeUpper OrElse EdgeCount >= SEMANTIC_FLOW_EDGE_LIMIT Then Return 0
    If EdgeCount = UBound(Edges) Then
        Dim As LongInt Capacity = UBound(Edges) * 2
        If Capacity < 32 Then Capacity = 32
        If Capacity > SEMANTIC_FLOW_EDGE_LIMIT Then Capacity = SEMANTIC_FLOW_EDGE_LIMIT
        ReDim Preserve Edges(0 To Capacity)
    End If
    EdgeCount += 1
    With Edges(EdgeCount)
        .SourceSlot = SourceSlot: .TargetSlot = TargetSlot: .TransferKind = TransferKind
        .NextSuccessor = Nodes(SourceSlot).FirstSuccessor
        .NextPredecessor = Nodes(TargetSlot).FirstPredecessor
    End With
    Nodes(SourceSlot).FirstSuccessor = EdgeCount
    Nodes(TargetSlot).FirstPredecessor = EdgeCount
    Return -1
End Function

Function SemanticFlowIndexBuild(ByRef Snapshot As SemanticFlowIndex, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    SemanticFlowIndexReset Snapshot
    FailureText = "semantic flow index exceeds its input or work budget"
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse WorkLeft < 1 OrElse _
       Schema27RowCount > SEMANTIC_FLOW_ROW_LIMIT OrElse Schema27Count("CB") > SEMANTIC_FLOW_BLOCK_LIMIT Then Return 0
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, NativeWork
    If IndexCompilerControlFlow(Blocks(), BlockCount, NativeWork, FailureText) = 0 Then Return 0
    If NativeWork < 0 OrElse NativeWork > CONTROL_FLOW_WORK_LIMIT Then Return 0
    If SemanticFlowChargeWork(WorkLeft, CONTROL_FLOW_WORK_LIMIT - NativeWork) = 0 Then Return 0
    Snapshot.Epoch = Schema27Epoch: Snapshot.ModelRows = Schema27RowCount
    Snapshot.NodeCount = BlockCount
    ReDim Snapshot.Nodes(0 To BlockCount)
    ReDim Snapshot.Edges(0 To 32)
    ReDim Snapshot.PhaseHeads(0 To Schema27RowCount)
    ReDim Snapshot.OpaqueProcedures(0 To Schema27RowCount)
    Dim As String Keywords()
    Dim As LongInt RowIndex
    If EmptyBodyKeywordNames(Keywords()) = 0 Then GoTo FlowIndexFailed
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowIndexFailed
        ' Native ON/RESUME/GOSUB tokens cover runtime/setjmp error and legacy
        ' subroutine flow that ordinary CE paths cannot describe completely.
        If Schema20Choice(EmptyBodyKeyword(RowIndex, Keywords()), "|ON|RESUME|GOSUB|") Then
            Snapshot.OpaqueProcedures(Schema27Find("T", Schema27Value(RowIndex, 4))) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To BlockCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowIndexFailed
        With Snapshot.Nodes(Slot)
            .Identity = Schema27Number(Blocks(Slot).RowIndex, 1)
            .RootIdentity = Schema27Number(Blocks(Slot).NodeRow, 1)
            .StatementIdentity = Schema27Number(Blocks(Slot).OwnerRow, 1)
            .PhaseRow = Blocks(Slot).PhaseRow
            .Ordinal = Schema27Number(Blocks(Slot).RowIndex, 3)
            .HasUnknown = Blocks(Slot).HasOpaqueFlow
            .NextInPhase = Snapshot.PhaseHeads(.PhaseRow)
            Snapshot.PhaseHeads(.PhaseRow) = Slot
        End With
    Next Slot
    For Slot As LongInt = 1 To BlockCount
        If Blocks(Slot).Terminates Then
            If SemanticFlowAppendEdge(Snapshot.Nodes(), Snapshot.Edges(), Snapshot.EdgeCount, Slot, 0, _
               SEMANTIC_FLOW_PROGRAM_EXIT, WorkLeft) = 0 Then GoTo FlowIndexFailed
            Continue For
        End If
        ' Only the checked GAS table lowering substitutes its real table
        ' destinations for an enclosing sequence's misleading fallthrough.
        If Blocks(Slot).EmbeddedTable > 0 AndAlso Blocks(Slot).HasOpaqueFlow = 0 Then
            If SemanticFlowAppendEdge(Snapshot.Nodes(), Snapshot.Edges(), Snapshot.EdgeCount, Slot, _
               Blocks(Slot).TableDefault, SEMANTIC_FLOW_DEFAULT, WorkLeft) = 0 Then GoTo FlowIndexFailed
            RowIndex = Schema27Rows(Blocks(Slot).EmbeddedTable).WorkCount
            Do While RowIndex > 0
                If SemanticFlowAppendEdge(Snapshot.Nodes(), Snapshot.Edges(), Snapshot.EdgeCount, Slot, _
                   Schema27Rows(RowIndex).WorkValue, SEMANTIC_FLOW_CASE, WorkLeft) = 0 Then GoTo FlowIndexFailed
                RowIndex = Schema27Rows(RowIndex).WorkOrdinal
            Loop
        End If
        RowIndex = Blocks(Slot).FirstEdge
        Do While RowIndex > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowIndexFailed
            Dim As String KindText = Schema27Value(RowIndex, 4)
            Dim As Integer KindValue = SemanticFlowTransferKind(KindText)
            If KindValue = 0 Then
                Snapshot.Nodes(Slot).HasUnknown = -1
            ElseIf KindValue <> SEMANTIC_FLOW_FALLTHROUGH OrElse Blocks(Slot).EmbeddedTable = 0 OrElse _
                Blocks(Slot).HasOpaqueFlow <> 0 Then
                Dim As LongInt TargetSlot = Schema27Rows(RowIndex).WorkValue
                If TargetSlot > 0 AndAlso Snapshot.Nodes(TargetSlot).PhaseRow <> Snapshot.Nodes(Slot).PhaseRow Then GoTo FlowIndexFailed
                If SemanticFlowAppendEdge(Snapshot.Nodes(), Snapshot.Edges(), Snapshot.EdgeCount, Slot, _
                   TargetSlot, KindValue, WorkLeft) = 0 Then GoTo FlowIndexFailed
            End If
            RowIndex = Schema27Rows(RowIndex).WorkCount
        Loop
    Next Slot
    Snapshot.Ready = -1: FailureText = ""
    Return -1
FlowIndexFailed:
    If WorkLeft < 0 Then FailureText = "semantic flow index work budget exceeded"
    If Len(FailureText) = 0 Then FailureText = "semantic flow snapshot is incomplete"
    SemanticFlowIndexReset Snapshot
    Return 0
End Function

' -------------------------------------------------------------------------
' Reachable order, dominator tree and strongly connected components
' -------------------------------------------------------------------------

Function SemanticFlowVisit(ByRef Graph As SemanticFlowGraph, ByRef WorkLeft As LongInt) As Integer
    If WorkLeft < 0 Then Return 0
    ReDim Graph.Order(0 To Graph.NodeCount)
    If Graph.NodeCount = 0 Then Return -1
    Dim As LongInt Slots(), NextEdges(), Postorder(), Top, Finished, EdgeRow, Target
    ReDim Slots(0 To Graph.NodeCount)
    ReDim NextEdges(0 To Graph.NodeCount)
    ReDim Postorder(0 To Graph.NodeCount)
    Slots(0) = 1: NextEdges(0) = Graph.Nodes(1).FirstSuccessor
    Graph.Nodes(1).Reachable = -1
    Do While Top >= 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        EdgeRow = NextEdges(Top)
        If EdgeRow = 0 Then
            Finished += 1: Postorder(Finished) = Slots(Top): Top -= 1
            Continue Do
        End If
        NextEdges(Top) = Graph.Edges(EdgeRow).NextSuccessor
        Target = Graph.Edges(EdgeRow).TargetSlot
        If Target = 0 OrElse Graph.Nodes(Target).Reachable Then Continue Do
        If Top >= Graph.NodeCount - 1 Then Return 0
        Top += 1: Slots(Top) = Target
        NextEdges(Top) = Graph.Nodes(Target).FirstSuccessor
        Graph.Nodes(Target).Reachable = -1
    Loop
    Graph.ReachableCount = Finished
    For Rank As LongInt = 1 To Finished
        Target = Postorder(Finished - Rank + 1)
        Graph.Order(Rank) = Target: Graph.Nodes(Target).ReversePostorder = Rank
        If Graph.Nodes(Target).HasUnknown Then Graph.HasUnknown = -1
    Next Rank
    Return -1
End Function

Function SemanticFlowIntersect(ByRef Graph As SemanticFlowGraph, ByVal LeftSlot As LongInt, _
    ByVal RightSlot As LongInt, ByRef WorkLeft As LongInt) As LongInt
    If WorkLeft < 0 OrElse LeftSlot < 1 OrElse LeftSlot > Graph.NodeCount OrElse _
       RightSlot < 1 OrElse RightSlot > Graph.NodeCount Then Return 0
    Do While LeftSlot <> RightSlot
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse LeftSlot < 1 OrElse LeftSlot > Graph.NodeCount OrElse _
           RightSlot < 1 OrElse RightSlot > Graph.NodeCount Then Return 0
        If Graph.Nodes(LeftSlot).ReversePostorder > Graph.Nodes(RightSlot).ReversePostorder Then
            LeftSlot = Graph.Nodes(LeftSlot).ImmediateDominator
        Else
            RightSlot = Graph.Nodes(RightSlot).ImmediateDominator
        End If
    Loop
    Return LeftSlot
End Function

Function SemanticFlowBuildDominators(ByRef Graph As SemanticFlowGraph, ByRef WorkLeft As LongInt) As Integer
    If WorkLeft < 0 Then Return 0
    If Graph.HasUnknown Then Return -1
    If Graph.NodeCount = 0 Then Graph.DominatorsReady = -1: Return -1
    Graph.Nodes(1).ImmediateDominator = 1
    Dim As Integer Changed
    Do
        Changed = 0
        For Rank As LongInt = 2 To Graph.ReachableCount
            Dim As LongInt Slot = Graph.Order(Rank), Candidate, Predecessor
            Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstPredecessor
            Candidate = 0
            Do While EdgeRow > 0
                If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
                Predecessor = Graph.Edges(EdgeRow).SourceSlot
                If Graph.Nodes(Predecessor).ImmediateDominator > 0 Then
                    If Candidate = 0 Then
                        Candidate = Predecessor
                    Else
                        Candidate = SemanticFlowIntersect(Graph, Candidate, Predecessor, WorkLeft)
                        If Candidate = 0 Then Return 0
                    End If
                End If
                EdgeRow = Graph.Edges(EdgeRow).NextPredecessor
            Loop
            If Candidate < 1 Then Return 0
            If Graph.Nodes(Slot).ImmediateDominator <> Candidate Then
                Graph.Nodes(Slot).ImmediateDominator = Candidate: Changed = -1
            End If
        Next Rank
    Loop While Changed
    Graph.DominatorsReady = -1
    Return -1
End Function

Function SemanticFlowBuildComponents(ByRef Graph As SemanticFlowGraph, ByRef WorkLeft As LongInt) As Integer
    If WorkLeft < 0 Then Return 0
    Dim As LongInt Queue(), ComponentSizes(), Count, ReadIndex, Slot, Target, EdgeRow
    ReDim Queue(0 To Graph.NodeCount)
    ReDim ComponentSizes(0 To Graph.NodeCount)
    ' Reverse-graph walks in decreasing forward finishing order are Kosaraju's
    ' decomposition. It also covers irreducible cycles without claiming that
    ' every cycle has a single dominating loop header.
    For Rank As LongInt = 1 To Graph.ReachableCount
        Slot = Graph.Order(Rank)
        If Graph.Nodes(Slot).Component Then Continue For
        Graph.ComponentCount += 1
        Count = 1: ReadIndex = 0: Queue(0) = Slot
        Graph.Nodes(Slot).Component = Graph.ComponentCount
        Do While ReadIndex < Count
            Slot = Queue(ReadIndex): ReadIndex += 1
            ComponentSizes(Graph.ComponentCount) += 1
            EdgeRow = Graph.Nodes(Slot).FirstPredecessor
            Do While EdgeRow > 0
                If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
                Target = Graph.Edges(EdgeRow).SourceSlot
                If Graph.Nodes(Target).Reachable AndAlso Graph.Nodes(Target).Component = 0 Then
                    If Count >= Graph.NodeCount Then Return 0
                    Graph.Nodes(Target).Component = Graph.ComponentCount
                    Queue(Count) = Target: Count += 1
                End If
                EdgeRow = Graph.Edges(EdgeRow).NextPredecessor
            Loop
        Loop
    Next Rank
    For Slot = 1 To Graph.NodeCount
        If Graph.Nodes(Slot).Reachable = 0 Then Continue For
        If ComponentSizes(Graph.Nodes(Slot).Component) > 1 Then Graph.Nodes(Slot).Cyclic = -1
        EdgeRow = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeRow > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
            If Graph.Edges(EdgeRow).TargetSlot = Slot Then Graph.Nodes(Slot).Cyclic = -1
            EdgeRow = Graph.Edges(EdgeRow).NextSuccessor
        Loop
    Next Slot
    Return -1
End Function

Private Function SemanticFlowGraphBuildCore(ByRef Snapshot As SemanticFlowIndex, ByVal PhaseIdentity As LongInt, _
    ByRef Graph As SemanticFlowGraph, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal IncludePathProofs As Integer) As Integer
    SemanticFlowGraphReset Graph
    FailureText = "semantic flow snapshot is missing, stale or outside its phase"
    If Snapshot.Ready = 0 OrElse Snapshot.Epoch = 0 OrElse Snapshot.Epoch <> Schema27Epoch OrElse _
       Schema27FactsComplete = 0 OrElse Snapshot.ModelRows <> Schema27RowCount OrElse WorkLeft < 1 Then Return 0
    Dim As LongInt PhaseRow = Schema27Find("PH", LTrim(Str(PhaseIdentity)))
    If PhaseRow < 1 OrElse PhaseRow > UBound(Snapshot.PhaseHeads) Then Return 0
    Graph.Epoch = Snapshot.Epoch: Graph.PhaseIdentity = PhaseIdentity
    Graph.ProcedureIdentity = Schema27Number(PhaseRow, 2)
    Graph.ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
    Dim As LongInt ProcedureRow = Schema27Find("T", LTrim(Str(Graph.ProcedureIdentity)))
    Graph.HasUnknown = (Schema27Number(PhaseRow, 4) <> 1 OrElse Snapshot.OpaqueProcedures(ProcedureRow) <> 0)
    Dim As LongInt SourceSlot = Snapshot.PhaseHeads(PhaseRow), Slot, EdgeRow, TargetSlot
    Do While SourceSlot > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowGraphFailed
        Graph.NodeCount += 1
        SourceSlot = Snapshot.Nodes(SourceSlot).NextInPhase
    Loop
    ReDim Graph.Nodes(0 To Graph.NodeCount)
    ReDim Graph.Edges(0 To 32)
    SourceSlot = Snapshot.PhaseHeads(PhaseRow)
    Do While SourceSlot > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowGraphFailed
        Slot = Snapshot.Nodes(SourceSlot).Ordinal + 1
        If Slot < 1 OrElse Slot > Graph.NodeCount OrElse Graph.Nodes(Slot).Identity <> 0 Then GoTo FlowGraphFailed
        Graph.Nodes(Slot) = Snapshot.Nodes(SourceSlot)
        Graph.Nodes(Slot).FirstSuccessor = 0: Graph.Nodes(Slot).FirstPredecessor = 0
        Graph.Nodes(Slot).NextInPhase = 0
        EdgeRow = Snapshot.Nodes(SourceSlot).FirstSuccessor
        Do While EdgeRow > 0
            TargetSlot = Snapshot.Edges(EdgeRow).TargetSlot
            If TargetSlot > 0 Then
                If Snapshot.Nodes(TargetSlot).PhaseRow <> PhaseRow Then GoTo FlowGraphFailed
                TargetSlot = Snapshot.Nodes(TargetSlot).Ordinal + 1
            End If
            If SemanticFlowAppendEdge(Graph.Nodes(), Graph.Edges(), Graph.EdgeCount, Slot, TargetSlot, _
               Snapshot.Edges(EdgeRow).TransferKind, WorkLeft) = 0 Then GoTo FlowGraphFailed
            EdgeRow = Snapshot.Edges(EdgeRow).NextSuccessor
        Loop
        SourceSlot = Snapshot.Nodes(SourceSlot).NextInPhase
    Loop
    ' Copying a later node must not erase predecessors already appended to it.
    For Slot = 0 To Graph.NodeCount
        Graph.Nodes(Slot).FirstPredecessor = 0
    Next Slot
    For EdgeRow = 1 To Graph.EdgeCount
        TargetSlot = Graph.Edges(EdgeRow).TargetSlot
        Graph.Edges(EdgeRow).NextPredecessor = Graph.Nodes(TargetSlot).FirstPredecessor
        Graph.Nodes(TargetSlot).FirstPredecessor = EdgeRow
    Next EdgeRow
    If SemanticFlowVisit(Graph, WorkLeft) = 0 Then GoTo FlowGraphFailed
    ' Some callers only need accepted reachability and unknown-flow markers.
    ' Building dominators and cycle components for those summaries repeats
    ' work that their consumer does not use.
    If IncludePathProofs Then
        If SemanticFlowBuildDominators(Graph, WorkLeft) = 0 OrElse _
           SemanticFlowBuildComponents(Graph, WorkLeft) = 0 Then GoTo FlowGraphFailed
    End If
    Graph.Ready = -1: FailureText = ""
    Return -1
FlowGraphFailed:
    FailureText = "semantic phase graph is incomplete"
    If WorkLeft < 0 Then FailureText = "semantic phase graph work budget exceeded"
    SemanticFlowGraphReset Graph
    Return 0
End Function

Function SemanticFlowGraphBuild(ByRef Snapshot As SemanticFlowIndex, ByVal PhaseIdentity As LongInt, _
    ByRef Graph As SemanticFlowGraph, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Return SemanticFlowGraphBuildCore(Snapshot, PhaseIdentity, Graph, WorkLeft, FailureText, -1)
End Function

Function SemanticFlowGraphBuildReachability(ByRef Snapshot As SemanticFlowIndex, ByVal PhaseIdentity As LongInt, _
    ByRef Graph As SemanticFlowGraph, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Return SemanticFlowGraphBuildCore(Snapshot, PhaseIdentity, Graph, WorkLeft, FailureText, 0)
End Function

' -------------------------------------------------------------------------
' Three-valued structural queries and natural-loop membership
' -------------------------------------------------------------------------

Function SemanticFlowReachable(ByRef Graph As SemanticFlowGraph, ByVal Slot As LongInt) As Integer
    If SemanticFlowGraphLive(Graph) = 0 OrElse Slot < 1 OrElse Slot > Graph.NodeCount Then Return SEMANTIC_FLOW_UNKNOWN
    If Graph.Nodes(Slot).Reachable Then Return 1
    If Graph.HasUnknown Then Return SEMANTIC_FLOW_UNKNOWN
    Return 0
End Function

Function SemanticFlowDominates(ByRef Graph As SemanticFlowGraph, ByVal Dominator As LongInt, _
    ByVal Slot As LongInt, ByRef WorkLeft As LongInt) As Integer
    If SemanticFlowGraphLive(Graph) = 0 OrElse Graph.DominatorsReady = 0 OrElse Dominator < 1 OrElse _
       Dominator > Graph.NodeCount OrElse Slot < 1 OrElse Slot > Graph.NodeCount OrElse _
       Graph.Nodes(Dominator).Reachable = 0 OrElse Graph.Nodes(Slot).Reachable = 0 Then Return SEMANTIC_FLOW_UNKNOWN
    Do
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return SEMANTIC_FLOW_UNKNOWN
        If Slot = Dominator Then Return 1
        If Slot = 1 OrElse Graph.Nodes(Slot).ReversePostorder < Graph.Nodes(Dominator).ReversePostorder Then Return 0
        Slot = Graph.Nodes(Slot).ImmediateDominator
        If Slot < 1 OrElse Slot > Graph.NodeCount Then Return SEMANTIC_FLOW_UNKNOWN
    Loop
End Function

Function SemanticFlowInCycle(ByRef Graph As SemanticFlowGraph, ByVal Slot As LongInt) As Integer
    If SemanticFlowGraphLive(Graph) = 0 OrElse Slot < 1 OrElse Slot > Graph.NodeCount OrElse _
       Graph.Nodes(Slot).Reachable = 0 Then Return SEMANTIC_FLOW_UNKNOWN
    If Graph.Nodes(Slot).Cyclic Then Return 1
    If Graph.HasUnknown Then Return SEMANTIC_FLOW_UNKNOWN
    Return 0
End Function

Function SemanticFlowNaturalLoop(ByRef Graph As SemanticFlowGraph, ByVal Header As LongInt, _
    ByVal Tail As LongInt, Members() As UByte, ByRef WorkLeft As LongInt) As Integer
    Erase Members
    If SemanticFlowDominates(Graph, Header, Tail, WorkLeft) <> 1 Then Return 0
    Dim As LongInt EdgeRow = Graph.Nodes(Tail).FirstSuccessor
    Dim As Integer HasBackEdge
    Do While EdgeRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Graph.Edges(EdgeRow).TargetSlot = Header Then HasBackEdge = -1
        EdgeRow = Graph.Edges(EdgeRow).NextSuccessor
    Loop
    If HasBackEdge = 0 Then Return 0
    ReDim Members(0 To Graph.NodeCount)
    Dim As LongInt Queue(), Count, ReadIndex, Slot, Predecessor
    ReDim Queue(0 To Graph.NodeCount)
    Members(Header) = 1: Members(Tail) = 1
    If Tail <> Header Then Queue(0) = Tail: Count = 1
    Do While ReadIndex < Count
        Slot = Queue(ReadIndex): ReadIndex += 1
        EdgeRow = Graph.Nodes(Slot).FirstPredecessor
        Do While EdgeRow > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Erase Members: Return 0
            Predecessor = Graph.Edges(EdgeRow).SourceSlot
            If Graph.Nodes(Predecessor).Reachable AndAlso Members(Predecessor) = 0 Then
                If Count >= Graph.NodeCount Then Erase Members: Return 0
                Members(Predecessor) = 1: Queue(Count) = Predecessor: Count += 1
            End If
            EdgeRow = Graph.Edges(EdgeRow).NextPredecessor
        Loop
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_flow_graph.bi
