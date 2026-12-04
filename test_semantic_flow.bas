' Project: fb-linter semantic infrastructure tests
' File: test_semantic_flow.bas
' Purpose: Exercise production graph and dataflow APIs without a full linter build.
' Responsibilities: Native projections, abstract fact transfers and failure contracts.
' This file intentionally does NOT implement a second model reader or BASIC parser.
#Lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const DECIMAL_RADIX As Integer = 10
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"
#Include "src/fb_linter_semantic_flow_facts.bi"

Sub FailTest(ByVal MessageText As String)
    Print "FAILED "; MessageText
    End 1
End Sub

Sub SetTestFact(ByRef Problem As SemanticFlowProblem, ByVal SetKind As Integer, _
    ByVal Slot As LongInt, ByVal FactOrdinal As LongInt)
    If SemanticFlowProblemSet(Problem, SetKind, Slot, FactOrdinal) = 0 Then FailTest("fact set")
    Print "set"; Chr(9); Problem.PhaseIdentity; Chr(9); Problem.MergeKind; Chr(9); SetKind; Chr(9); Slot; Chr(9); FactOrdinal
End Sub

Sub TestFactProblem(ByRef Graph As SemanticFlowGraph, ByVal MergeKind As Integer)
    ' These are abstract gen/kill facts, not assertions that slot N initializes
    ' a BASIC variable. The independent oracle consumes these same inputs and
    ' computes path joins without using the production bitset implementation.
    Dim As SemanticFlowProblem Problem
    Dim As SemanticFlowSolution Solution
    Dim As LongInt WorkLeft = SEMANTIC_FLOW_WORK_LIMIT
    Dim As String FailureText
    If SemanticFlowProblemInit(Graph, 70, MergeKind, Problem) = 0 Then FailTest("problem init")
    SetTestFact Problem, SEMANTIC_FLOW_ENTRY, 0, 1
    SetTestFact Problem, SEMANTIC_FLOW_ENTRY, 0, 64
    SetTestFact Problem, SEMANTIC_FLOW_ENTRY, 0, 70
    For Slot As LongInt = 1 To Graph.NodeCount
        If Slot Mod 5 = 2 Then SetTestFact Problem, SEMANTIC_FLOW_GEN, Slot, 1
        If Slot Mod 7 = 3 Then SetTestFact Problem, SEMANTIC_FLOW_KILL, Slot, 1
        If Slot Mod 9 = 4 Then SetTestFact Problem, SEMANTIC_FLOW_GEN, Slot, 2
        If Slot Mod 3 = 0 Then SetTestFact Problem, SEMANTIC_FLOW_KILL, Slot, 2
        If Slot Mod 7 = 4 Then SetTestFact Problem, SEMANTIC_FLOW_GEN, Slot, 64
        If Slot Mod 5 = 1 Then SetTestFact Problem, SEMANTIC_FLOW_KILL, Slot, 64
        If Slot Mod 6 = 5 Then SetTestFact Problem, SEMANTIC_FLOW_GEN, Slot, 65
        If Slot Mod 7 = 1 Then SetTestFact Problem, SEMANTIC_FLOW_KILL, Slot, 65
        If Slot Mod 11 = 1 Then SetTestFact Problem, SEMANTIC_FLOW_GEN, Slot, 70
        If Slot Mod 5 = 3 Then SetTestFact Problem, SEMANTIC_FLOW_KILL, Slot, 70
    Next Slot
    If SemanticFlowProblemSet(Problem, SEMANTIC_FLOW_GEN, 0, 1) OrElse _
       SemanticFlowProblemSet(Problem, SEMANTIC_FLOW_ENTRY, 1, 1) OrElse _
       SemanticFlowProblemSet(Problem, SEMANTIC_FLOW_GEN, 1, 0) OrElse _
       SemanticFlowProblemSet(Problem, SEMANTIC_FLOW_GEN, 1, 71) Then FailTest("fact bounds")
    Dim As Integer Solved = SemanticFlowSolve(Graph, Problem, Solution, WorkLeft, FailureText)
    If (Solved <> 0) = (Graph.HasUnknown <> 0) Then FailTest("opaque solve")
    Print "solve"; Chr(9); Graph.PhaseIdentity; Chr(9); MergeKind; Chr(9); Abs(Solved <> 0)
    If Solved Then
        For Slot As LongInt = 1 To Graph.NodeCount
            For FactOrdinal As LongInt = 1 To 70
                Print "fact"; Chr(9); Graph.PhaseIdentity; Chr(9); MergeKind; Chr(9); Slot; Chr(9); FactOrdinal; Chr(9); _
                    SemanticFlowFact(Graph, Solution, Slot, FactOrdinal); Chr(9); SemanticFlowFact(Graph, Solution, Slot, FactOrdinal, -1)
            Next FactOrdinal
        Next Slot
    ElseIf Solution.Ready OrElse Solution.Epoch Then
        FailTest("failed solve retained output")
    End If
    If SemanticFlowFact(Graph, Solution, 0, 1) <> SEMANTIC_FLOW_UNKNOWN OrElse _
       SemanticFlowFact(Graph, Solution, 1, 71) <> SEMANTIC_FLOW_UNKNOWN Then FailTest("query bounds")
    ' Shape and padding checks prevent a malformed problem from turning stale
    ' or out-of-universe bits into a seemingly complete analysis result.
    Problem.EntryWords(1) Or= (1ull Shl 63)
    If SemanticFlowSolve(Graph, Problem, Solution, WorkLeft, FailureText) OrElse Solution.Ready Then FailTest("padding")
    Problem.EntryWords(1) And= Not (1ull Shl 63)
    Problem.WordCount += 1
    If SemanticFlowProblemSet(Problem, SEMANTIC_FLOW_GEN, 1, 1) OrElse _
       SemanticFlowSolve(Graph, Problem, Solution, WorkLeft, FailureText) OrElse Solution.Ready Then FailTest("word shape")
    Problem.WordCount -= 1
    WorkLeft = 0
    If SemanticFlowSolve(Graph, Problem, Solution, WorkLeft, FailureText) OrElse Solution.Ready Then FailTest("solve budget")
End Sub

Sub TestSignedFlowBudgets(ByRef Graph As SemanticFlowGraph, ByRef Snapshot As SemanticFlowIndex)
    ' The model and graph here are real compiler output. Invalid signed
    ' budgets must refuse a proof, not wrap around to unlimited positive work.
    Dim As LongInt Budgets(0 To 1) = {&h8000000000000000ll, -1}
    Dim As String FailureText
    Dim As UByte Members()
    Dim As SemanticFlowNode Nodes()
    Dim As SemanticFlowEdge Edges()
    ReDim Nodes(0 To 1): ReDim Edges(0 To 1)
    Dim As SemanticFlowProblem Problem
    Dim As SemanticFlowSolution Solution
    If SemanticFlowProblemInit(Graph, 1, SEMANTIC_FLOW_MUST, Problem) = 0 Then FailTest("budget problem init")
    For TestIndex As Integer = 0 To 1
        Dim As LongInt WorkLeft = Budgets(TestIndex), EdgeCount
        If SemanticFlowDominates(Graph, 1, 1, WorkLeft) <> SEMANTIC_FLOW_UNKNOWN OrElse _
           WorkLeft <> Budgets(TestIndex) Then FailTest("negative dominance budget")
        If SemanticFlowAppendEdge(Nodes(), Edges(), EdgeCount, 1, 0, SEMANTIC_FLOW_LABEL, WorkLeft) OrElse _
           EdgeCount OrElse Nodes(1).FirstSuccessor OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative edge budget")
        If SemanticFlowNaturalLoop(Graph, 1, 1, Members(), WorkLeft) OrElse _
           UBound(Members) >= 0 OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative loop budget")
        If SemanticFlowSolve(Graph, Problem, Solution, WorkLeft, FailureText) OrElse _
           Solution.Ready OrElse Solution.Epoch OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative solve budget")
        Dim As SemanticFlowGraph Missing
        If SemanticFlowGraphBuild(Snapshot, Graph.PhaseIdentity, Missing, WorkLeft, FailureText) OrElse _
           Missing.Ready OrElse Missing.Epoch OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative graph budget")
        Dim As SemanticFlowIndex MissingIndex
        If SemanticFlowIndexBuild(MissingIndex, WorkLeft, FailureText) OrElse _
           MissingIndex.Ready OrElse MissingIndex.Epoch OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative index budget")
        If SemanticFlowVisit(Graph, WorkLeft) OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative visit budget")
        If SemanticFlowIntersect(Graph, 1, 1, WorkLeft) OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative intersection budget")
        If SemanticFlowBuildDominators(Graph, WorkLeft) OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative dominator builder budget")
        If SemanticFlowBuildComponents(Graph, WorkLeft) OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative components budget")
        If SemanticFlowChargeWork(WorkLeft, 0) OrElse WorkLeft <> Budgets(TestIndex) Then FailTest("negative zero-cost budget")
    Next TestIndex
    Dim As LongInt ExactWork = 1, EdgeCount
    If SemanticFlowDominates(Graph, 1, 1, ExactWork) <> 1 OrElse ExactWork <> 0 Then FailTest("exact dominance budget")
    If SemanticFlowDominates(Graph, 1, 1, ExactWork) <> SEMANTIC_FLOW_UNKNOWN OrElse ExactWork <> -1 Then FailTest("zero dominance budget")
    ExactWork = 1
    If SemanticFlowAppendEdge(Nodes(), Edges(), EdgeCount, 1, 0, SEMANTIC_FLOW_LABEL, ExactWork) = 0 OrElse _
       ExactWork <> 0 OrElse EdgeCount <> 1 Then FailTest("exact edge budget")
    If SemanticFlowAppendEdge(Nodes(), Edges(), EdgeCount, 1, 0, SEMANTIC_FLOW_LABEL, ExactWork) OrElse _
       ExactWork <> -1 OrElse EdgeCount <> 1 Then FailTest("zero edge budget")
    ExactWork = &h7fffffffffffffffll
    If SemanticFlowChargeWork(ExactWork, &h8000000000000000ll) OrElse ExactWork <> &h7fffffffffffffffll Then FailTest("negative charge")
    If SemanticFlowChargeWork(ExactWork, &h7fffffffffffffffll) = 0 OrElse ExactWork <> 0 Then FailTest("exact maximum charge")
    If SemanticFlowChargeWork(ExactWork, 0) = 0 OrElse ExactWork <> 0 Then FailTest("empty charge")
    ExactWork = 1
    If SemanticFlowChargeWork(ExactWork, &h7fffffffffffffffll) OrElse ExactWork <> -1 Then FailTest("excess maximum charge")
    Print "FLOW_SIGNED_BUDGET_GUARDS=30"
End Sub

Dim As String ModelPath = Command(1), Expected = Command(2)
Dim As String LatestTypes()
Dim As LongInt CanonicalIds()
Dim As Integer Accepted = FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds())
If Accepted = 0 Then
    If Expected <> "invalid" Then FailTest("metadata: " + Schema27Failure)
    If Schema27FactsComplete OrElse Schema27RowCount Then FailTest("rejection retained facts")
    Print "invalid"
    End 0
End If
If Expected = "invalid" Then FailTest("accepted damaged metadata")
Dim As SemanticFlowIndex Snapshot
Dim As LongInt WorkLeft = SEMANTIC_FLOW_WORK_LIMIT
Dim As String FailureText
If SemanticFlowIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
    If Expected <> "flow-invalid" Then FailTest("index: " + FailureText)
    If Snapshot.Ready OrElse Snapshot.Epoch Then FailTest("failed index retained facts")
    Print "flow-invalid"
    End 0
End If
If Expected <> "valid" Then FailTest("accepted damaged control flow")
Dim As SemanticFlowGraph Graph
Dim As LongInt PhaseRow = Schema27First("PH"), LastPhase
Do While PhaseRow > 0
    Dim As LongInt PhaseIdentity = Schema27Number(PhaseRow, 1)
    If SemanticFlowGraphBuild(Snapshot, PhaseIdentity, Graph, WorkLeft, FailureText) = 0 Then FailTest("graph: " + FailureText)
    If Command(3) = "budget" Then
        If Graph.NodeCount > 0 AndAlso Graph.DominatorsReady Then
            TestSignedFlowBudgets Graph, Snapshot
            End 0
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
        Continue Do
    End If
    Print "graph"; Chr(9); PhaseIdentity; Chr(9); Graph.NodeCount; Chr(9); Graph.EdgeCount; Chr(9); _
        Abs(Graph.HasUnknown <> 0); Chr(9); Graph.ReachableCount; Chr(9); Graph.ProcedureIdentity
    For EdgeRow As LongInt = 1 To Graph.EdgeCount
        With Graph.Edges(EdgeRow)
            Print "edge"; Chr(9); PhaseIdentity; Chr(9); .SourceSlot; Chr(9); .TargetSlot; Chr(9); .TransferKind
        End With
    Next EdgeRow
    For Slot As LongInt = 1 To Graph.NodeCount
        With Graph.Nodes(Slot)
            Print "node"; Chr(9); PhaseIdentity; Chr(9); Slot; Chr(9); .Identity; Chr(9); .RootIdentity; Chr(9); _
                .StatementIdentity; Chr(9); SemanticFlowReachable(Graph, Slot); Chr(9); SemanticFlowInCycle(Graph, Slot); Chr(9); .ImmediateDominator
        End With
        For Dominator As LongInt = 1 To Graph.NodeCount
            Print "dom"; Chr(9); PhaseIdentity; Chr(9); Dominator; Chr(9); Slot; Chr(9); SemanticFlowDominates(Graph, Dominator, Slot, WorkLeft)
        Next Dominator
    Next Slot
    For EdgeRow As LongInt = 1 To Graph.EdgeCount
        Dim As LongInt Header = Graph.Edges(EdgeRow).TargetSlot, Tail = Graph.Edges(EdgeRow).SourceSlot
        If Header < 1 Then Continue For
        Dim As UByte Members()
        If SemanticFlowNaturalLoop(Graph, Header, Tail, Members(), WorkLeft) Then
            For Slot As LongInt = 1 To Graph.NodeCount
                If Members(Slot) Then Print "loop"; Chr(9); PhaseIdentity; Chr(9); Header; Chr(9); Tail; Chr(9); Slot
            Next Slot
        End If
    Next EdgeRow
    If Graph.NodeCount Then
        TestFactProblem Graph, SEMANTIC_FLOW_MAY
        TestFactProblem Graph, SEMANTIC_FLOW_MUST
        Dim As SemanticFlowProblem Oversized
        If SemanticFlowProblemInit(Graph, SEMANTIC_FLOW_FACT_LIMIT + 1, SEMANTIC_FLOW_MAY, Oversized) OrElse Oversized.Epoch Then FailTest("fact limit")
    End If
    LastPhase = PhaseIdentity
    PhaseRow = Schema27Rows(PhaseRow).NextTag
Loop
If Command(3) = "budget" Then FailTest("no native complete graph for budget controls")
If WorkLeft < 0 Then FailTest("projection budget")
Dim As SemanticFlowNode EmptyNodes()
Dim As SemanticFlowEdge EmptyEdges()
Dim As LongInt EmptyCount, EmptyWork = 20
If SemanticFlowAppendEdge(EmptyNodes(), EmptyEdges(), EmptyCount, 1, 0, SEMANTIC_FLOW_LABEL, EmptyWork) Then FailTest("empty append")
ReDim EmptyNodes(0 To 1)
If SemanticFlowAppendEdge(EmptyNodes(), EmptyEdges(), EmptyCount, 1, 0, SEMANTIC_FLOW_LABEL, EmptyWork) Then FailTest("empty edge append")
' Re-indexing scratch must not alter a graph's owned edges or query results.
Dim As SemanticFlowIndex OtherSnapshot
Dim As LongInt OtherWork = SEMANTIC_FLOW_WORK_LIMIT
If SemanticFlowIndexBuild(OtherSnapshot, OtherWork, FailureText) = 0 OrElse SemanticFlowGraphLive(Graph) = 0 Then FailTest("scratch independence")
Dim As LongInt ZeroWork
Dim As SemanticFlowGraph Missing
If SemanticFlowGraphBuild(Snapshot, LastPhase, Missing, ZeroWork, FailureText) OrElse Missing.Ready Then FailTest("graph budget")
Dim As Schema27IndexSnapshot Saved
If Schema27SuspendIndex(Saved) = 0 Then FailTest("suspend")
If SemanticFlowGraphLive(Graph) Then FailTest("suspended graph")
Schema27ResumeIndex Saved
If SemanticFlowGraphLive(Graph) Then FailTest("restored stale graph")
If SemanticFlowGraphBuild(Snapshot, LastPhase, Missing, OtherWork, FailureText) OrElse Missing.Ready Then FailTest("stale index")
If SemanticFlowIndexBuild(Snapshot, OtherWork, FailureText) = 0 OrElse _
   SemanticFlowGraphBuild(Snapshot, LastPhase, Graph, OtherWork, FailureText) = 0 Then FailTest("reacquire")
ResetSchema27Facts
If SemanticFlowGraphLive(Graph) Then FailTest("reset graph")
Print "valid"
End 0
' end of test_semantic_flow.bas
