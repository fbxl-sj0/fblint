' Project: fb-linter semantic policy
' File: fb_linter_recursion_graph.bi
' Purpose: Build deterministic procedure recursion components without using the process stack.
' Responsibilities: Canonical graph ordering, edge coalescing, SCC discovery and witness paths.
' This file intentionally does NOT contain semantic-model decoding or diagnostic publication.

' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RECURSION_GRAPH_BI
#Define FB_LINTER_RECURSION_GRAPH_BI

Const FBLINT_RECURSION_GRAPH_LIMIT As LongInt = 2000000

Type FblintRecursionGraphNode
    ProcedureId As LongInt
    LinkageKey As String
    RootKey As String
    DisplayName As String
    DefinitionPath As String
    DefinitionLine As LongInt
    DefinitionColumn As LongInt
End Type

Type FblintRecursionGraphEdge
    Caller As LongInt
    Callee As LongInt
    SitePath As String
    SiteLine As LongInt
    SiteColumn As LongInt
    RootKey As String
    Occurrence As LongInt
End Type

Type FblintRecursionComponent
    FirstMember As LongInt
    MemberCount As LongInt
    FirstWitness As LongInt
    WitnessCount As LongInt
    Cyclic As Integer
End Type

Type FblintRecursionAnalysis
    Nodes(Any) As FblintRecursionGraphNode
    Edges(Any) As FblintRecursionGraphEdge
    Components(Any) As FblintRecursionComponent
    ComponentOfNode(Any) As LongInt
    Members(Any) As LongInt
    WitnessEdges(Any) As LongInt
    NodeCount As LongInt
    EdgeCount As LongInt
    ComponentCount As LongInt
    CyclicComponentCount As LongInt
    MemberCount As LongInt
    WitnessCount As LongInt
End Type

' -------------------------------------------------------------------------
' Result ownership and bounded-work helpers
' -------------------------------------------------------------------------

Sub FblintResetRecursionAnalysis(ByRef Result As FblintRecursionAnalysis)
    Erase Result.Nodes
    Erase Result.Edges
    Erase Result.Components
    Erase Result.ComponentOfNode
    Erase Result.Members
    Erase Result.WitnessEdges
    Result.NodeCount = 0
    Result.EdgeCount = 0
    Result.ComponentCount = 0
    Result.CyclicComponentCount = 0
    Result.MemberCount = 0
    Result.WitnessCount = 0
End Sub

Private Function FblintRecursionSpend(ByRef WorkLeft As LongInt, ByVal Amount As LongInt = 1) As Integer
    If Amount < 0 OrElse WorkLeft < Amount Then
        WorkLeft = -1
        Return 0
    End If
    WorkLeft -= Amount
    Return -1
End Function

Private Function FblintRecursionTextCompare(ByRef LeftText As String, ByRef RightText As String) As Integer
    If LeftText < RightText Then Return -1
    If LeftText > RightText Then Return 1
    Return 0
End Function

' -------------------------------------------------------------------------
' Stable bottom-up ordering
' -------------------------------------------------------------------------

Private Function FblintRecursionNodeBefore(ByVal LeftIndex As LongInt, ByVal RightIndex As LongInt, _
    Nodes() As FblintRecursionGraphNode, ByRef WorkLeft As LongInt) As Integer
    If FblintRecursionSpend(WorkLeft) = 0 Then Return 0
    Dim As Integer Compared = FblintRecursionTextCompare(Nodes(LeftIndex).LinkageKey, Nodes(RightIndex).LinkageKey)
    If Compared <> 0 Then Return (Compared < 0)
    Compared = FblintRecursionTextCompare(Nodes(LeftIndex).DefinitionPath, Nodes(RightIndex).DefinitionPath)
    If Compared <> 0 Then Return (Compared < 0)
    If Nodes(LeftIndex).DefinitionLine <> Nodes(RightIndex).DefinitionLine Then _
        Return (Nodes(LeftIndex).DefinitionLine < Nodes(RightIndex).DefinitionLine)
    If Nodes(LeftIndex).DefinitionColumn <> Nodes(RightIndex).DefinitionColumn Then _
        Return (Nodes(LeftIndex).DefinitionColumn < Nodes(RightIndex).DefinitionColumn)
    Return (LeftIndex < RightIndex)
End Function

Private Function FblintRecursionSortNodes(Order() As LongInt, Temporary() As LongInt, _
    Nodes() As FblintRecursionGraphNode, ByVal Count As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Index As LongInt = 1 To Count
        Order(Index) = Index
    Next Index

    Dim As LongInt MergeWidth = 1
    Do While MergeWidth < Count
        Dim As LongInt First = 1
        Do While First <= Count
            Dim As LongInt Middle = First + MergeWidth
            Dim As LongInt Ending = First + MergeWidth + MergeWidth
            If Middle > Count + 1 Then Middle = Count + 1
            If Ending > Count + 1 Then Ending = Count + 1
            Dim As LongInt LeftIndex = First
            Dim As LongInt RightIndex = Middle
            For OutputIndex As LongInt = First To Ending - 1
                If LeftIndex >= Middle Then
                    Temporary(OutputIndex) = Order(RightIndex): RightIndex += 1
                ElseIf RightIndex >= Ending Then
                    Temporary(OutputIndex) = Order(LeftIndex): LeftIndex += 1
                ElseIf FblintRecursionNodeBefore(Order(RightIndex), Order(LeftIndex), Nodes(), WorkLeft) Then
                    Temporary(OutputIndex) = Order(RightIndex): RightIndex += 1
                Else
                    Temporary(OutputIndex) = Order(LeftIndex): LeftIndex += 1
                End If
                If WorkLeft < 0 Then Return 0
            Next OutputIndex
            First = Ending
        Loop
        For Index As LongInt = 1 To Count
            Order(Index) = Temporary(Index)
        Next Index
        If MergeWidth > Count \ 2 Then Exit Do
        MergeWidth *= 2
    Loop
    Return -1
End Function

Private Function FblintRecursionEdgeBefore(ByVal LeftIndex As LongInt, ByVal RightIndex As LongInt, _
    Edges() As FblintRecursionGraphEdge, ByRef WorkLeft As LongInt) As Integer
    If FblintRecursionSpend(WorkLeft) = 0 Then Return 0
    If Edges(LeftIndex).Caller <> Edges(RightIndex).Caller Then _
        Return (Edges(LeftIndex).Caller < Edges(RightIndex).Caller)
    If Edges(LeftIndex).Callee <> Edges(RightIndex).Callee Then _
        Return (Edges(LeftIndex).Callee < Edges(RightIndex).Callee)
    Dim As Integer Compared = FblintRecursionTextCompare(Edges(LeftIndex).SitePath, Edges(RightIndex).SitePath)
    If Compared <> 0 Then Return (Compared < 0)
    If Edges(LeftIndex).SiteLine <> Edges(RightIndex).SiteLine Then _
        Return (Edges(LeftIndex).SiteLine < Edges(RightIndex).SiteLine)
    If Edges(LeftIndex).SiteColumn <> Edges(RightIndex).SiteColumn Then _
        Return (Edges(LeftIndex).SiteColumn < Edges(RightIndex).SiteColumn)
    Compared = FblintRecursionTextCompare(Edges(LeftIndex).RootKey, Edges(RightIndex).RootKey)
    If Compared <> 0 Then Return (Compared < 0)
    If Edges(LeftIndex).Occurrence <> Edges(RightIndex).Occurrence Then _
        Return (Edges(LeftIndex).Occurrence < Edges(RightIndex).Occurrence)
    Return (LeftIndex < RightIndex)
End Function

Private Function FblintRecursionSortEdges(Order() As LongInt, Temporary() As LongInt, _
    Edges() As FblintRecursionGraphEdge, ByVal Count As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Index As LongInt = 1 To Count
        Order(Index) = Index
    Next Index

    Dim As LongInt MergeWidth = 1
    Do While MergeWidth < Count
        Dim As LongInt First = 1
        Do While First <= Count
            Dim As LongInt Middle = First + MergeWidth
            Dim As LongInt Ending = First + MergeWidth + MergeWidth
            If Middle > Count + 1 Then Middle = Count + 1
            If Ending > Count + 1 Then Ending = Count + 1
            Dim As LongInt LeftIndex = First
            Dim As LongInt RightIndex = Middle
            For OutputIndex As LongInt = First To Ending - 1
                If LeftIndex >= Middle Then
                    Temporary(OutputIndex) = Order(RightIndex): RightIndex += 1
                ElseIf RightIndex >= Ending Then
                    Temporary(OutputIndex) = Order(LeftIndex): LeftIndex += 1
                ElseIf FblintRecursionEdgeBefore(Order(RightIndex), Order(LeftIndex), Edges(), WorkLeft) Then
                    Temporary(OutputIndex) = Order(RightIndex): RightIndex += 1
                Else
                    Temporary(OutputIndex) = Order(LeftIndex): LeftIndex += 1
                End If
                If WorkLeft < 0 Then Return 0
            Next OutputIndex
            First = Ending
        Loop
        For Index As LongInt = 1 To Count
            Order(Index) = Temporary(Index)
        Next Index
        If MergeWidth > Count \ 2 Then Exit Do
        MergeWidth *= 2
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Iterative strongly connected component discovery
' -------------------------------------------------------------------------

Private Function FblintRecursionDiscoverComponents(ByRef Result As FblintRecursionAnalysis, _
    ForwardOffsets() As LongInt, ReverseOffsets() As LongInt, ReverseEdges() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As UByte State(Any)
    Dim As LongInt FinishOrder(Any), StackNodes(Any), StackEdges(Any)
    Dim As LongInt RawComponent(Any), ComponentRemap(Any)
    ReDim State(1 To Result.NodeCount)
    ReDim FinishOrder(1 To Result.NodeCount)
    ReDim StackNodes(1 To Result.NodeCount)
    ReDim StackEdges(1 To Result.NodeCount)
    ReDim RawComponent(1 To Result.NodeCount)

    Dim As LongInt FinishCount = 0
    For StartNode As LongInt = 1 To Result.NodeCount
        If State(StartNode) <> 0 Then Continue For
        Dim As LongInt StackCount = 1
        StackNodes(1) = StartNode
        StackEdges(1) = ForwardOffsets(StartNode)
        State(StartNode) = 1
        Do While StackCount > 0
            If FblintRecursionSpend(WorkLeft) = 0 Then FailureText = "recursion graph work budget exhausted": Return 0
            Dim As LongInt Current = StackNodes(StackCount)
            Dim As LongInt EdgePosition = StackEdges(StackCount)
            If EdgePosition < ForwardOffsets(Current + 1) Then
                StackEdges(StackCount) += 1
                Dim As LongInt Target = Result.Edges(EdgePosition).Callee
                If State(Target) = 0 Then
                    StackCount += 1
                    StackNodes(StackCount) = Target
                    StackEdges(StackCount) = ForwardOffsets(Target)
                    State(Target) = 1
                End If
            Else
                State(Current) = 2
                FinishCount += 1
                FinishOrder(FinishCount) = Current
                StackCount -= 1
            End If
        Loop
    Next StartNode

    Dim As LongInt RawCount = 0
    For FinishIndex As LongInt = FinishCount To 1 Step -1
        Dim As LongInt StartNode = FinishOrder(FinishIndex)
        If RawComponent(StartNode) <> 0 Then Continue For
        RawCount += 1
        Dim As LongInt StackCount = 1
        StackNodes(1) = StartNode
        RawComponent(StartNode) = RawCount
        Do While StackCount > 0
            If FblintRecursionSpend(WorkLeft) = 0 Then FailureText = "recursion graph work budget exhausted": Return 0
            Dim As LongInt Current = StackNodes(StackCount)
            StackCount -= 1
            For ReversePosition As LongInt = ReverseOffsets(Current) To ReverseOffsets(Current + 1) - 1
                Dim As LongInt SourceNode = Result.Edges(ReverseEdges(ReversePosition)).Caller
                If RawComponent(SourceNode) = 0 Then
                    RawComponent(SourceNode) = RawCount
                    StackCount += 1
                    StackNodes(StackCount) = SourceNode
                End If
            Next ReversePosition
        Loop
    Next FinishIndex

    ReDim ComponentRemap(1 To RawCount)
    Dim As LongInt OrderedComponentCount = 0
    For NodeIndex As LongInt = 1 To Result.NodeCount
        Dim As LongInt RawId = RawComponent(NodeIndex)
        If ComponentRemap(RawId) = 0 Then
            OrderedComponentCount += 1
            ComponentRemap(RawId) = OrderedComponentCount
        End If
    Next NodeIndex
    If OrderedComponentCount <> RawCount Then FailureText = "recursion component ordering is incomplete": Return 0

    Result.ComponentCount = RawCount
    ReDim Result.Components(1 To RawCount)
    ReDim Result.ComponentOfNode(1 To Result.NodeCount)
    ReDim Result.Members(1 To Result.NodeCount)
    For NodeIndex As LongInt = 1 To Result.NodeCount
        Dim As LongInt ComponentIndex = ComponentRemap(RawComponent(NodeIndex))
        Result.ComponentOfNode(NodeIndex) = ComponentIndex
        Result.Components(ComponentIndex).MemberCount += 1
    Next NodeIndex
    Dim As LongInt NextMember = 1
    For ComponentIndex As LongInt = 1 To RawCount
        Result.Components(ComponentIndex).FirstMember = NextMember
        NextMember += Result.Components(ComponentIndex).MemberCount
        Result.Components(ComponentIndex).MemberCount = 0
    Next ComponentIndex
    For NodeIndex As LongInt = 1 To Result.NodeCount
        Dim As LongInt ComponentIndex = Result.ComponentOfNode(NodeIndex)
        Dim As LongInt MemberPosition = Result.Components(ComponentIndex).FirstMember + _
            Result.Components(ComponentIndex).MemberCount
        Result.Members(MemberPosition) = NodeIndex
        Result.Components(ComponentIndex).MemberCount += 1
    Next NodeIndex
    Result.MemberCount = Result.NodeCount
    Return -1
End Function

' -------------------------------------------------------------------------
' Deterministic example cycles
' -------------------------------------------------------------------------

Private Function FblintRecursionBuildWitnesses(ByRef Result As FblintRecursionAnalysis, _
    ForwardOffsets() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Seen(Any), ParentEdge(Any), Queue(Any), ReversePath(Any)
    ReDim Seen(1 To Result.NodeCount)
    ReDim ParentEdge(1 To Result.NodeCount)
    ReDim Queue(1 To Result.NodeCount)
    ReDim ReversePath(1 To Result.NodeCount)
    If Result.EdgeCount > 0 Then ReDim Result.WitnessEdges(1 To Result.EdgeCount)

    Dim As LongInt Generation = 0
    For ComponentIndex As LongInt = 1 To Result.ComponentCount
        Dim As LongInt FirstMember = Result.Components(ComponentIndex).FirstMember
        Dim As LongInt MemberCount = Result.Components(ComponentIndex).MemberCount
        Dim As LongInt StartNode = Result.Members(FirstMember)
        Dim As LongInt FirstEdge = 0
        For EdgeIndex As LongInt = ForwardOffsets(StartNode) To ForwardOffsets(StartNode + 1) - 1
            If Result.ComponentOfNode(Result.Edges(EdgeIndex).Callee) = ComponentIndex Then
                FirstEdge = EdgeIndex
                Exit For
            End If
        Next EdgeIndex

        Dim As Integer Cyclic = (MemberCount > 1)
        If MemberCount = 1 AndAlso FirstEdge > 0 Then _
            Cyclic = (Result.Edges(FirstEdge).Callee = StartNode)
        Result.Components(ComponentIndex).Cyclic = Cyclic
        If Cyclic = 0 Then Continue For
        If FirstEdge = 0 Then FailureText = "cyclic recursion component has no internal edge": Return 0

        Result.CyclicComponentCount += 1
        Result.Components(ComponentIndex).FirstWitness = Result.WitnessCount + 1
        Result.WitnessCount += 1
        Result.WitnessEdges(Result.WitnessCount) = FirstEdge
        Dim As LongInt TargetNode = Result.Edges(FirstEdge).Callee
        If TargetNode = StartNode Then
            Result.Components(ComponentIndex).WitnessCount = 1
            Continue For
        End If

        Generation += 1
        If Generation <= 0 Then FailureText = "recursion witness generation overflow": Return 0
        Dim As LongInt QueueFirst = 1, QueueLast = 1
        Queue(1) = TargetNode
        Seen(TargetNode) = Generation
        Dim As Integer Found = 0
        Do While QueueFirst <= QueueLast AndAlso Found = 0
            If FblintRecursionSpend(WorkLeft) = 0 Then FailureText = "recursion graph work budget exhausted": Return 0
            Dim As LongInt Current = Queue(QueueFirst)
            QueueFirst += 1
            For EdgeIndex As LongInt = ForwardOffsets(Current) To ForwardOffsets(Current + 1) - 1
                Dim As LongInt NextNode = Result.Edges(EdgeIndex).Callee
                If Result.ComponentOfNode(NextNode) <> ComponentIndex OrElse Seen(NextNode) = Generation Then Continue For
                Seen(NextNode) = Generation
                ParentEdge(NextNode) = EdgeIndex
                If NextNode = StartNode Then Found = -1: Exit For
                QueueLast += 1
                Queue(QueueLast) = NextNode
            Next EdgeIndex
        Loop
        If Found = 0 Then FailureText = "recursion component has no return path": Return 0

        Dim As LongInt ReverseCount = 0
        Dim As LongInt Current = StartNode
        Do While Current <> TargetNode
            Dim As LongInt EdgeIndex = ParentEdge(Current)
            If EdgeIndex < 1 OrElse EdgeIndex > Result.EdgeCount Then _
                FailureText = "recursion witness parent edge is invalid": Return 0
            ReverseCount += 1
            If ReverseCount > Result.NodeCount Then FailureText = "recursion witness path is cyclic": Return 0
            ReversePath(ReverseCount) = EdgeIndex
            Current = Result.Edges(EdgeIndex).Caller
        Loop
        For ReverseIndex As LongInt = ReverseCount To 1 Step -1
            Result.WitnessCount += 1
            If Result.WitnessCount > Result.EdgeCount Then _
                FailureText = "recursion witness storage bound exceeded": Return 0
            Result.WitnessEdges(Result.WitnessCount) = ReversePath(ReverseIndex)
        Next ReverseIndex
        Result.Components(ComponentIndex).WitnessCount = ReverseCount + 1
    Next ComponentIndex
    Return -1
End Function

' -------------------------------------------------------------------------
' Public graph analysis
' -------------------------------------------------------------------------

Function FblintAnalyzeRecursionGraph(InputNodes() As FblintRecursionGraphNode, ByVal InputNodeCount As LongInt, _
    InputEdges() As FblintRecursionGraphEdge, ByVal InputEdgeCount As LongInt, ByVal WorkBudget As LongInt, _
    ByRef Result As FblintRecursionAnalysis, ByRef FailureText As String) As Integer
    FblintResetRecursionAnalysis Result
    FailureText = ""
    If InputNodeCount < 0 OrElse InputNodeCount > FBLINT_RECURSION_GRAPH_LIMIT OrElse _
       InputEdgeCount < 0 OrElse InputEdgeCount > FBLINT_RECURSION_GRAPH_LIMIT Then
        FailureText = "recursion graph exceeds the supported node or edge limit"
        Return 0
    End If
    If WorkBudget < InputNodeCount + InputEdgeCount Then
        FailureText = "recursion graph work budget is too small"
        Return 0
    End If
    If InputNodeCount = 0 Then
        If InputEdgeCount <> 0 Then FailureText = "recursion graph has edges without nodes": Return 0
        Return -1
    End If

    Dim As LongInt WorkLeft = WorkBudget
    Dim As LongInt NodeOrder(Any), TemporaryOrder(Any), OldToNew(Any)
    ReDim NodeOrder(1 To InputNodeCount)
    ReDim TemporaryOrder(1 To InputNodeCount)
    ReDim OldToNew(1 To InputNodeCount)
    For NodeIndex As LongInt = 1 To InputNodeCount
        If Len(InputNodes(NodeIndex).LinkageKey) = 0 OrElse Len(InputNodes(NodeIndex).DisplayName) = 0 OrElse _
           Len(InputNodes(NodeIndex).DefinitionPath) = 0 OrElse _
           InputNodes(NodeIndex).DefinitionLine < 1 OrElse InputNodes(NodeIndex).DefinitionColumn < 0 Then
            FailureText = "recursion graph contains an invalid procedure definition"
            Return 0
        End If
    Next NodeIndex
    If FblintRecursionSortNodes(NodeOrder(), TemporaryOrder(), InputNodes(), InputNodeCount, WorkLeft) = 0 Then
        FailureText = "recursion graph node ordering exhausted its work budget"
        Return 0
    End If

    Result.NodeCount = InputNodeCount
    ReDim Result.Nodes(1 To InputNodeCount)
    For NewIndex As LongInt = 1 To InputNodeCount
        Dim As LongInt OldIndex = NodeOrder(NewIndex)
        If NewIndex > 1 AndAlso InputNodes(OldIndex).LinkageKey = Result.Nodes(NewIndex - 1).LinkageKey Then
            FailureText = "recursion graph contains duplicate canonical procedure keys"
            FblintResetRecursionAnalysis Result
            Return 0
        End If
        Result.Nodes(NewIndex) = InputNodes(OldIndex)
        OldToNew(OldIndex) = NewIndex
    Next NewIndex

    Dim As FblintRecursionGraphEdge RemappedEdges(Any)
    Dim As LongInt EdgeOrder(Any), EdgeTemporary(Any)
    If InputEdgeCount > 0 Then
        ReDim RemappedEdges(1 To InputEdgeCount)
        ReDim EdgeOrder(1 To InputEdgeCount)
        ReDim EdgeTemporary(1 To InputEdgeCount)
    End If
    For EdgeIndex As LongInt = 1 To InputEdgeCount
        If InputEdges(EdgeIndex).Caller < 1 OrElse InputEdges(EdgeIndex).Caller > InputNodeCount OrElse _
           InputEdges(EdgeIndex).Callee < 1 OrElse InputEdges(EdgeIndex).Callee > InputNodeCount OrElse _
           Len(InputEdges(EdgeIndex).SitePath) = 0 OrElse InputEdges(EdgeIndex).SiteLine < 0 OrElse _
           InputEdges(EdgeIndex).SiteColumn < 0 OrElse _
           (InputEdges(EdgeIndex).SiteLine = 0 AndAlso InputEdges(EdgeIndex).SiteColumn <> 0) OrElse _
           Len(InputEdges(EdgeIndex).RootKey) = 0 OrElse _
           InputEdges(EdgeIndex).Occurrence < 1 Then
            FailureText = "recursion graph contains an invalid call edge"
            FblintResetRecursionAnalysis Result
            Return 0
        End If
        RemappedEdges(EdgeIndex) = InputEdges(EdgeIndex)
        RemappedEdges(EdgeIndex).Caller = OldToNew(InputEdges(EdgeIndex).Caller)
        RemappedEdges(EdgeIndex).Callee = OldToNew(InputEdges(EdgeIndex).Callee)
    Next EdgeIndex
    If InputEdgeCount > 0 Then
        If FblintRecursionSortEdges(EdgeOrder(), EdgeTemporary(), RemappedEdges(), InputEdgeCount, WorkLeft) = 0 Then
            FailureText = "recursion graph edge ordering exhausted its work budget"
            FblintResetRecursionAnalysis Result
            Return 0
        End If
        ReDim Result.Edges(1 To InputEdgeCount)
        For OrderedIndex As LongInt = 1 To InputEdgeCount
            Dim As FblintRecursionGraphEdge Candidate = RemappedEdges(EdgeOrder(OrderedIndex))
            If Result.EdgeCount > 0 AndAlso Result.Edges(Result.EdgeCount).Caller = Candidate.Caller AndAlso _
               Result.Edges(Result.EdgeCount).Callee = Candidate.Callee Then Continue For
            Result.EdgeCount += 1
            Result.Edges(Result.EdgeCount) = Candidate
        Next OrderedIndex
        ReDim Preserve Result.Edges(1 To Result.EdgeCount)
    End If

    Dim As LongInt ForwardOffsets(Any), ReverseOffsets(Any), ReverseEdges(Any), ReverseNext(Any)
    ReDim ForwardOffsets(1 To Result.NodeCount + 1)
    ReDim ReverseOffsets(1 To Result.NodeCount + 1)
    ReDim ReverseNext(1 To Result.NodeCount)
    If Result.EdgeCount > 0 Then ReDim ReverseEdges(1 To Result.EdgeCount)
    ForwardOffsets(1) = 1
    ReverseOffsets(1) = 1
    For EdgeIndex As LongInt = 1 To Result.EdgeCount
        ForwardOffsets(Result.Edges(EdgeIndex).Caller + 1) += 1
        ReverseOffsets(Result.Edges(EdgeIndex).Callee + 1) += 1
    Next EdgeIndex
    For NodeIndex As LongInt = 1 To Result.NodeCount
        ForwardOffsets(NodeIndex + 1) += ForwardOffsets(NodeIndex)
        ReverseOffsets(NodeIndex + 1) += ReverseOffsets(NodeIndex)
    Next NodeIndex
    For NodeIndex As LongInt = 1 To Result.NodeCount
        ReverseNext(NodeIndex) = ReverseOffsets(NodeIndex)
    Next NodeIndex
    For EdgeIndex As LongInt = 1 To Result.EdgeCount
        Dim As LongInt Target = Result.Edges(EdgeIndex).Callee
        Dim As LongInt Position = ReverseNext(Target)
        ReverseEdges(Position) = EdgeIndex
        ReverseNext(Target) += 1
    Next EdgeIndex

    If FblintRecursionDiscoverComponents(Result, ForwardOffsets(), ReverseOffsets(), ReverseEdges(), _
       WorkLeft, FailureText) = 0 OrElse _
       FblintRecursionBuildWitnesses(Result, ForwardOffsets(), WorkLeft, FailureText) = 0 Then
        FblintResetRecursionAnalysis Result
        Return 0
    End If
    Return -1
End Function

#Endif

' end of fb_linter_recursion_graph.bi
