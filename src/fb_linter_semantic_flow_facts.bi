' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_flow_facts.bi
' Purpose: Solve finite forward may/must facts on accepted procedure graphs.
' Responsibilities: Gen/kill transfer, entry facts, joins and bounded convergence.
' This file intentionally does NOT manufacture initialization or alias facts.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_FLOW_FACTS_BI
#Define FB_LINTER_SEMANTIC_FLOW_FACTS_BI
#Include Once "fb_linter_semantic_flow_graph.bi"

' A fact bit has meaning only in its rule-specific provider. Providers must
' establish every gen/kill and model unknown value effects conservatively.
' The graph proves ordering and joins, not that an imported call is pure.
' MAY joins use union; MUST joins use intersection. Kill happens before gen.
Const SEMANTIC_FLOW_MAY As Integer = 1
Const SEMANTIC_FLOW_MUST As Integer = 2
Const SEMANTIC_FLOW_GEN As Integer = 1
Const SEMANTIC_FLOW_KILL As Integer = 2
Const SEMANTIC_FLOW_ENTRY As Integer = 3
Const SEMANTIC_FLOW_FACT_LIMIT As LongInt = 4096
Const SEMANTIC_FLOW_CELL_LIMIT As LongInt = 131072
Const SEMANTIC_FLOW_WORD_BITS As Integer = 64

Type SemanticFlowProblem
    Epoch As ULongInt
    PhaseIdentity As LongInt
    NodeCount As LongInt
    FactCount As LongInt
    WordCount As LongInt
    MergeKind As Integer
    GenWords(Any) As ULongInt
    KillWords(Any) As ULongInt
    EntryWords(Any) As ULongInt
End Type

Type SemanticFlowSolution
    Epoch As ULongInt
    Ready As Integer
    PhaseIdentity As LongInt
    NodeCount As LongInt
    FactCount As LongInt
    WordCount As LongInt
    MergeKind As Integer
    InWords(Any) As ULongInt
    OutWords(Any) As ULongInt
End Type

' The cell limit bounds each flat vector to one MiB of 64-bit words. Four
' vectors (gen, kill, in, out) use at most four MiB, plus small entry/scratch
' vectors. No node-by-node dominator matrix or per-iteration vector is kept.
Sub SemanticFlowProblemReset(ByRef Problem As SemanticFlowProblem)
    Problem.Epoch = 0: Problem.PhaseIdentity = 0: Problem.NodeCount = 0
    Problem.FactCount = 0: Problem.WordCount = 0: Problem.MergeKind = 0
    Erase Problem.GenWords: Erase Problem.KillWords: Erase Problem.EntryWords
End Sub

Sub SemanticFlowSolutionReset(ByRef Solution As SemanticFlowSolution)
    Solution.Ready = 0: Solution.Epoch = 0: Solution.PhaseIdentity = 0
    Solution.NodeCount = 0: Solution.FactCount = 0: Solution.WordCount = 0: Solution.MergeKind = 0
    Erase Solution.InWords: Erase Solution.OutWords
End Sub

Function SemanticFlowLastMask(ByVal FactCount As LongInt) As ULongInt
    Dim As Integer UsedBits = CInt(FactCount Mod SEMANTIC_FLOW_WORD_BITS)
    If UsedBits = 0 Then Return &hffffffffffffffffull
    Return (1ull Shl UsedBits) - 1ull
End Function

Function SemanticFlowProblemInit(ByRef Graph As SemanticFlowGraph, ByVal FactCount As LongInt, _
    ByVal MergeKind As Integer, ByRef Problem As SemanticFlowProblem) As Integer
    SemanticFlowProblemReset Problem
    If SemanticFlowGraphLive(Graph) = 0 OrElse Graph.NodeCount < 1 OrElse FactCount < 1 OrElse _
       FactCount > SEMANTIC_FLOW_FACT_LIMIT OrElse (MergeKind <> SEMANTIC_FLOW_MAY AndAlso MergeKind <> SEMANTIC_FLOW_MUST) Then Return 0
    Dim As LongInt WordCount = (FactCount + SEMANTIC_FLOW_WORD_BITS - 1) \ SEMANTIC_FLOW_WORD_BITS
    If Graph.NodeCount > SEMANTIC_FLOW_CELL_LIMIT \ WordCount Then Return 0
    Dim As LongInt CellCount = Graph.NodeCount * WordCount
    Problem.Epoch = Graph.Epoch: Problem.PhaseIdentity = Graph.PhaseIdentity
    Problem.NodeCount = Graph.NodeCount: Problem.FactCount = FactCount
    Problem.WordCount = WordCount: Problem.MergeKind = MergeKind
    ReDim Problem.GenWords(0 To CellCount - 1)
    ReDim Problem.KillWords(0 To CellCount - 1)
    ReDim Problem.EntryWords(0 To WordCount - 1)
    Return -1
End Function

Function SemanticFlowProblemSet(ByRef Problem As SemanticFlowProblem, ByVal SetKind As Integer, _
    ByVal Slot As LongInt, ByVal FactOrdinal As LongInt) As Integer
    If Schema27FactsComplete = 0 OrElse Problem.Epoch = 0 OrElse Problem.Epoch <> Schema27Epoch OrElse _
       Problem.FactCount < 1 OrElse Problem.FactCount > SEMANTIC_FLOW_FACT_LIMIT OrElse _
       FactOrdinal < 1 OrElse FactOrdinal > Problem.FactCount OrElse Problem.WordCount < 1 OrElse _
       Problem.NodeCount < 1 OrElse Problem.NodeCount > SEMANTIC_FLOW_BLOCK_LIMIT Then Return 0
    Dim As LongInt ExpectedWords = (Problem.FactCount + SEMANTIC_FLOW_WORD_BITS - 1) \ SEMANTIC_FLOW_WORD_BITS
    If Problem.WordCount <> ExpectedWords OrElse Problem.NodeCount > SEMANTIC_FLOW_CELL_LIMIT \ ExpectedWords Then Return 0
    Dim As LongInt Cells = Problem.NodeCount * ExpectedWords
    If LBound(Problem.GenWords) <> 0 OrElse UBound(Problem.GenWords) <> Cells - 1 OrElse _
       LBound(Problem.KillWords) <> 0 OrElse UBound(Problem.KillWords) <> Cells - 1 OrElse _
       LBound(Problem.EntryWords) <> 0 OrElse UBound(Problem.EntryWords) <> ExpectedWords - 1 Then Return 0
    Dim As LongInt WordSlot = (FactOrdinal - 1) \ SEMANTIC_FLOW_WORD_BITS
    Dim As ULongInt BitValue = 1ull Shl ((FactOrdinal - 1) Mod SEMANTIC_FLOW_WORD_BITS)
    If SetKind = SEMANTIC_FLOW_ENTRY Then
        If Slot <> 0 OrElse WordSlot > UBound(Problem.EntryWords) Then Return 0
        Problem.EntryWords(WordSlot) Or= BitValue
        Return -1
    End If
    If Slot < 1 OrElse Slot > Problem.NodeCount Then Return 0
    WordSlot += (Slot - 1) * Problem.WordCount
    Select Case SetKind
    Case SEMANTIC_FLOW_GEN
        If WordSlot > UBound(Problem.GenWords) Then Return 0
        Problem.GenWords(WordSlot) Or= BitValue
    Case SEMANTIC_FLOW_KILL
        If WordSlot > UBound(Problem.KillWords) Then Return 0
        Problem.KillWords(WordSlot) Or= BitValue
    Case Else: Return 0
    End Select
    Return -1
End Function

' -------------------------------------------------------------------------
' Fixed-point solution and checked fact queries
' -------------------------------------------------------------------------

Function SemanticFlowSolve(ByRef Graph As SemanticFlowGraph, ByRef Problem As SemanticFlowProblem, _
    ByRef Solution As SemanticFlowSolution, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    SemanticFlowSolutionReset Solution
    FailureText = "semantic dataflow requires a live complete graph and matching fact problem"
    If SemanticFlowGraphLive(Graph) = 0 OrElse Graph.HasUnknown OrElse Problem.Epoch <> Graph.Epoch OrElse _
       Problem.PhaseIdentity <> Graph.PhaseIdentity OrElse Problem.NodeCount <> Graph.NodeCount OrElse _
       Problem.FactCount < 1 OrElse Problem.FactCount > SEMANTIC_FLOW_FACT_LIMIT OrElse Graph.NodeCount < 1 OrElse _
       (Problem.MergeKind <> SEMANTIC_FLOW_MAY AndAlso Problem.MergeKind <> SEMANTIC_FLOW_MUST) Then Return 0
    Dim As LongInt WordCount = (Problem.FactCount + SEMANTIC_FLOW_WORD_BITS - 1) \ SEMANTIC_FLOW_WORD_BITS
    If Problem.WordCount <> WordCount OrElse Graph.NodeCount > SEMANTIC_FLOW_CELL_LIMIT \ WordCount Then Return 0
    Dim As LongInt CellCount = Graph.NodeCount * WordCount
    If LBound(Problem.GenWords) <> 0 OrElse UBound(Problem.GenWords) <> CellCount - 1 OrElse _
       LBound(Problem.KillWords) <> 0 OrElse UBound(Problem.KillWords) <> CellCount - 1 OrElse _
       LBound(Problem.EntryWords) <> 0 OrElse UBound(Problem.EntryWords) <> WordCount - 1 OrElse WorkLeft < 1 Then Return 0
    Dim As ULongInt LastMask = SemanticFlowLastMask(Problem.FactCount)
    Dim As ULongInt Merged(), TopValue
    Dim As Integer Changed
    If (Problem.EntryWords(WordCount - 1) And Not LastMask) <> 0 Then Return 0
    For Slot As LongInt = 1 To Graph.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowSolveFailed
        Dim As LongInt LastCell = Slot * WordCount - 1
        If ((Problem.GenWords(LastCell) Or Problem.KillWords(LastCell)) And Not LastMask) <> 0 Then Return 0
    Next Slot
    ReDim Solution.InWords(0 To CellCount - 1)
    ReDim Solution.OutWords(0 To CellCount - 1)
    ReDim Merged(0 To WordCount - 1)
    ' Greatest fixed point for MUST, least fixed point for MAY. Unreachable
    ' nodes do not participate in joins and never acquire queryable facts.
    If Problem.MergeKind = SEMANTIC_FLOW_MUST Then
        For Rank As LongInt = 1 To Graph.ReachableCount
            Dim As LongInt Offset = (Graph.Order(Rank) - 1) * WordCount
            For WordSlot As LongInt = 0 To WordCount - 1
                If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowSolveFailed
                TopValue = &hffffffffffffffffull
                If WordSlot = WordCount - 1 Then TopValue = LastMask
                Solution.InWords(Offset + WordSlot) = TopValue
                Solution.OutWords(Offset + WordSlot) = TopValue
            Next WordSlot
        Next Rank
    End If
    Do
        Changed = 0
        For Rank As LongInt = 1 To Graph.ReachableCount
            Dim As LongInt Slot = Graph.Order(Rank), Offset = (Slot - 1) * WordCount
            For WordSlot As LongInt = 0 To WordCount - 1
                If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowSolveFailed
                TopValue = 0
                If Problem.MergeKind = SEMANTIC_FLOW_MUST Then
                    TopValue = &hffffffffffffffffull
                    If WordSlot = WordCount - 1 Then TopValue = LastMask
                End If
                Merged(WordSlot) = TopValue
                ' Entry is a virtual predecessor, not a special clamped row.
                ' A backedge into entry must still participate in its join.
                If Slot = 1 Then Merged(WordSlot) = Problem.EntryWords(WordSlot)
            Next WordSlot
            Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstPredecessor
            Do While EdgeRow > 0
                Dim As LongInt Predecessor = Graph.Edges(EdgeRow).SourceSlot
                If Graph.Nodes(Predecessor).Reachable Then
                    Dim As LongInt PredecessorOffset = (Predecessor - 1) * WordCount
                    For WordSlot As LongInt = 0 To WordCount - 1
                        If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowSolveFailed
                        If Problem.MergeKind = SEMANTIC_FLOW_MUST Then
                            Merged(WordSlot) And= Solution.OutWords(PredecessorOffset + WordSlot)
                        Else
                            Merged(WordSlot) Or= Solution.OutWords(PredecessorOffset + WordSlot)
                        End If
                    Next WordSlot
                End If
                If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowSolveFailed
                EdgeRow = Graph.Edges(EdgeRow).NextPredecessor
            Loop
            For WordSlot As LongInt = 0 To WordCount - 1
                If SemanticFlowChargeWork(WorkLeft) = 0 Then GoTo FlowSolveFailed
                Dim As ULongInt OutValue = (Merged(WordSlot) And Not Problem.KillWords(Offset + WordSlot)) Or _
                    Problem.GenWords(Offset + WordSlot)
                Solution.InWords(Offset + WordSlot) = Merged(WordSlot)
                If Solution.OutWords(Offset + WordSlot) <> OutValue Then
                    Solution.OutWords(Offset + WordSlot) = OutValue: Changed = -1
                End If
            Next WordSlot
        Next Rank
    Loop While Changed
    Solution.Epoch = Graph.Epoch: Solution.PhaseIdentity = Graph.PhaseIdentity
    Solution.NodeCount = Graph.NodeCount: Solution.FactCount = Problem.FactCount
    Solution.WordCount = WordCount: Solution.MergeKind = Problem.MergeKind
    Solution.Ready = -1: FailureText = ""
    Return -1
FlowSolveFailed:
    FailureText = "semantic dataflow work budget exceeded"
    SemanticFlowSolutionReset Solution
    Return 0
End Function

Function SemanticFlowFact(ByRef Graph As SemanticFlowGraph, ByRef Solution As SemanticFlowSolution, _
    ByVal Slot As LongInt, ByVal FactOrdinal As LongInt, ByVal AfterTransfer As Integer = 0) As Integer
    If SemanticFlowGraphLive(Graph) = 0 OrElse Solution.Ready = 0 OrElse Solution.Epoch <> Graph.Epoch OrElse _
       Solution.PhaseIdentity <> Graph.PhaseIdentity OrElse Solution.NodeCount <> Graph.NodeCount OrElse _
       Slot < 1 OrElse Slot > Graph.NodeCount OrElse Graph.Nodes(Slot).Reachable = 0 OrElse _
       Solution.FactCount < 1 OrElse Solution.FactCount > SEMANTIC_FLOW_FACT_LIMIT OrElse _
       FactOrdinal < 1 OrElse FactOrdinal > Solution.FactCount OrElse Solution.WordCount < 1 Then Return SEMANTIC_FLOW_UNKNOWN
    Dim As LongInt ExpectedWords = (Solution.FactCount + SEMANTIC_FLOW_WORD_BITS - 1) \ SEMANTIC_FLOW_WORD_BITS
    If Solution.WordCount <> ExpectedWords OrElse Graph.NodeCount > SEMANTIC_FLOW_CELL_LIMIT \ ExpectedWords Then Return SEMANTIC_FLOW_UNKNOWN
    Dim As LongInt Cells = Graph.NodeCount * ExpectedWords
    If LBound(Solution.InWords) <> 0 OrElse UBound(Solution.InWords) <> Cells - 1 OrElse _
       LBound(Solution.OutWords) <> 0 OrElse UBound(Solution.OutWords) <> Cells - 1 Then Return SEMANTIC_FLOW_UNKNOWN
    Dim As LongInt WordSlot = (Slot - 1) * Solution.WordCount + (FactOrdinal - 1) \ SEMANTIC_FLOW_WORD_BITS
    Dim As ULongInt BitValue = 1ull Shl ((FactOrdinal - 1) Mod SEMANTIC_FLOW_WORD_BITS)
    If AfterTransfer Then
        If WordSlot > UBound(Solution.OutWords) Then Return SEMANTIC_FLOW_UNKNOWN
        Return Abs((Solution.OutWords(WordSlot) And BitValue) <> 0)
    End If
    If WordSlot > UBound(Solution.InWords) Then Return SEMANTIC_FLOW_UNKNOWN
    Return Abs((Solution.InWords(WordSlot) And BitValue) <> 0)
End Function

#EndIf
' end of fb_linter_semantic_flow_facts.bi
