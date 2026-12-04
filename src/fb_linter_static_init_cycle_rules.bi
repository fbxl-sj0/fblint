''
'' Project: fb-linter static initialization cycle analysis
'' File: fb_linter_static_init_cycle_rules.bi
'' Purpose: Find cycles through static initializers and complete direct callees.
'' Responsibilities: Exact reads/calls, first-entry Static behavior and SCCs.
'' This file intentionally does NOT infer aliases, hidden call effects, C++
'' undefined behavior, or a safe automatic initialization order.
''

#Ifndef FB_LINTER_STATIC_INIT_CYCLE_RULES_BI
#Define FB_LINTER_STATIC_INIT_CYCLE_RULES_BI
#Include Once "fb_linter_construction_inputs.bi"

Const STATIC_INIT_CYCLE_RULE_ID As String = "FBL-INIT-006"
Const STATIC_INIT_CYCLE_NODE_LIMIT As LongInt = 1048576
Const STATIC_INIT_CYCLE_EDGE_LIMIT As LongInt = 1048576
Const STATIC_INIT_CYCLE_FINDING_LIMIT As LongInt = 4096
Const STATIC_INIT_CYCLE_WORK_LIMIT As LongInt = 64 * SCHEMA27_ROW_LIMIT

Type StaticInitCycleEdge
    SourceId As LongInt
    TargetId As LongInt
    NextOut As LongInt
    NextIn As LongInt
End Type

Type StaticInitCycleGraph
    NodeBound As LongInt
    EdgeCount As LongInt
    Eligible(Any) As UByte
    IsVariable(Any) As UByte
    Heads(Any) As LongInt
    ReverseHeads(Any) As LongInt
    Edges(Any) As StaticInitCycleEdge
End Type

Type StaticInitUnevaluatedSpan
    StatementId As LongInt
    PathText As String
    StartLine As LongInt
    StartColumn As LongInt
    EndLine As LongInt
    EndColumn As LongInt
End Type

Type StaticInitCycleFinding
    Site As FormalSpanFinding
    VariableId As LongInt
    ComponentSize As LongInt
End Type

'' -------------------------------------------------------------------------
'' Native graph node boundaries
'' -------------------------------------------------------------------------

Private Function StaticInitCycleProcedure(ByVal RawId As LongInt) As LongInt
    Dim As LongInt ProcedureId = NativeConstructionSymbol(RawId)
    If ProcedureId < 1 OrElse _
       ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       ContractSymbols(ProcedureId).OriginText <> "source" OrElse _
       Len(ContractSymbols(ProcedureId).BodySourcePath) = 0 OrElse _
       ContractSymbols(ProcedureId).BodyHasOpaqueCode Then Return 0
    Select Case ContractSymbols(ProcedureId).ProcedureKind
    Case "function", "sub"
    Case Else: Return 0
    End Select
    Dim As LongInt OwnerId = ContractSymbols(ProcedureId).OwnerId
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
    Select Case ContractSymbols(OwnerId).ClassId
    Case 8
        Return ProcedureId
    Case 10
        If (ContractSymbols(ProcedureId).Attributes And _
           FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC) Then Return ProcedureId
    End Select
    Return 0
End Function

Private Function StaticInitCycleVariable(ByVal RawId As LongInt, _
    ByRef FailureText As String) As LongInt
    Dim As LongInt VariableId = NativeConstructionSymbol(RawId)
    If VariableId < 1 OrElse _
       ContractSymbols(VariableId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       ContractSymbols(VariableId).OriginText <> "source" Then Return 0
    Dim As LongInt OwnerId = ContractSymbols(VariableId).OwnerId
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
    Select Case ContractSymbols(OwnerId).ClassId
    Case 8, 10
        Select Case ContractSymbols(VariableId).StorageText
        Case "external", "static", "shared", "global", "common"
        Case Else: Return 0
        End Select
    Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
        If ContractSymbols(VariableId).StorageText <> "static" Then Return 0
    Case Else: Return 0
    End Select
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", LTrim(Str(VariableId)), "value")
    If TypeRow < 1 Then
        FailureText = "static-cycle storage lacks its native type"
        Return 0
    End If
    If Schema27Number(TypeRow, 8) <> 0 Then Return 0
    Return VariableId
End Function

Private Function StaticInitCycleGraphInitialize(ByRef Graph As StaticInitCycleGraph, _
    ByRef FailureText As String) As Integer
    Graph.NodeBound = UBound(ContractSymbols)
    If Graph.NodeBound < 1 OrElse Graph.NodeBound > STATIC_INIT_CYCLE_NODE_LIMIT Then _
        FailureText = "static-cycle symbol bound is invalid": Return 0
    ReDim Graph.Eligible(0 To Graph.NodeBound)
    ReDim Graph.IsVariable(0 To Graph.NodeBound)
    ReDim Graph.Heads(0 To Graph.NodeBound)
    ReDim Graph.ReverseHeads(0 To Graph.NodeBound)
    ReDim Graph.Edges(0 To 31)
    Return -1
End Function

Private Function StaticInitCycleAddEdge(ByRef Graph As StaticInitCycleGraph, _
    ByVal SourceId As LongInt, ByVal TargetId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SourceId < 1 OrElse SourceId > Graph.NodeBound OrElse _
       TargetId < 1 OrElse TargetId > Graph.NodeBound OrElse _
       Graph.Eligible(SourceId) = 0 OrElse Graph.Eligible(TargetId) = 0 Then Return -1
    Dim As LongInt EdgeId = Graph.Heads(SourceId)
    Do While EdgeId > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle duplicate-edge budget exceeded": Return 0
        If Graph.Edges(EdgeId).TargetId = TargetId Then Return -1
        EdgeId = Graph.Edges(EdgeId).NextOut
    Loop
    If Graph.EdgeCount >= STATIC_INIT_CYCLE_EDGE_LIMIT Then _
        FailureText = "static-cycle edge limit exceeded": Return 0
    Graph.EdgeCount += 1
    If Graph.EdgeCount > UBound(Graph.Edges) Then
        Dim As LongInt Capacity = (UBound(Graph.Edges) + 1) * 2
        If Capacity > STATIC_INIT_CYCLE_EDGE_LIMIT Then Capacity = STATIC_INIT_CYCLE_EDGE_LIMIT
        ReDim Preserve Graph.Edges(0 To Capacity - 1)
    End If
    With Graph.Edges(Graph.EdgeCount)
        .SourceId = SourceId: .TargetId = TargetId
        .NextOut = Graph.Heads(SourceId): .NextIn = Graph.ReverseHeads(TargetId)
    End With
    Graph.Heads(SourceId) = Graph.EdgeCount
    Graph.ReverseHeads(TargetId) = Graph.EdgeCount
    Return -1
End Function

'' A local Static initializer executes while entering its containing procedure.
'' The dependency therefore belongs to both the storage node and the procedure
'' traversal, matching the native first-entry reentrancy observed at runtime.
Private Function StaticInitCycleAddSourceEdge(ByRef Graph As StaticInitCycleGraph, _
    ByVal SourceId As LongInt, ByVal TargetId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If StaticInitCycleAddEdge(Graph, SourceId, TargetId, WorkLeft, FailureText) = 0 Then Return 0
    If Graph.IsVariable(SourceId) Then
        Dim As LongInt OwnerId = ContractSymbols(SourceId).OwnerId
        If StaticInitCycleProcedure(OwnerId) > 0 Then _
            If StaticInitCycleAddEdge(Graph, OwnerId, TargetId, WorkLeft, FailureText) = 0 Then Return 0
    End If
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Exact reads, unevaluated operands and direct calls
'' -------------------------------------------------------------------------

Private Function StaticInitCycleCapabilities(ByRef FailureText As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        Dim As String AccessText = Schema27Value( _
            Schema27Find("CAP", ModuleText, "source-access-roles"), 3)
        Dim As String Required(0 To 4) = {"source-call-bindings", _
            "macro-reference-origins", "unevaluated-query-inputs", _
            "lowered-ast", "implicit-construction-inputs"}
        If Schema20Choice(AccessText, "|partial|available|") = 0 Then
            FailureText = "static-cycle access roles are unavailable": Return 0
        End If
        For Slot As Integer = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", ModuleText, Required(Slot)), 3) <> "available" Then
                FailureText = "static-cycle capability " + Required(Slot) + " is unavailable"
                Return 0
            End If
        Next Slot
    Next ModuleOrdinal
    Return -1
End Function

Private Function StaticInitCycleUnevaluated(Spans() As StaticInitUnevaluatedSpan, _
    ByRef SpanCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Spans(0 To 31)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle unevaluated budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "unevaluated-query-input" Then
            If Schema27Value(RowIndex, 4) <> "1" Then _
                FailureText = "static-cycle unevaluated marker is invalid": Return 0
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            Dim As LongInt OwnerRow = Schema27Find("OWN", "expression", Schema27Value(RowIndex, 2))
            If ExpressionRow < 1 OrElse OwnerRow < 1 OrElse _
               Schema27Value(ExpressionRow, 2) <> "1" Then
                FailureText = "static-cycle unevaluated operand is incomplete": Return 0
            End If
            If SpanCount > UBound(Spans) Then _
                ReDim Preserve Spans(0 To (UBound(Spans) + 1) * 2 - 1)
            With Spans(SpanCount)
                .StatementId = Schema27Number(OwnerRow, 3)
                .PathText = Schema27Value(ExpressionRow, 3)
                .StartLine = Schema27Number(ExpressionRow, 4)
                .StartColumn = Schema27Number(ExpressionRow, 5)
                .EndLine = Schema27Number(ExpressionRow, 6)
                .EndColumn = Schema27Number(ExpressionRow, 7)
            End With
            SpanCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function StaticInitCycleInsideUnevaluated(ByVal BindingRow As LongInt, _
    ByVal StatementId As LongInt, Spans() As StaticInitUnevaluatedSpan, _
    ByVal SpanCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For Slot As LongInt = 0 To SpanCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle span budget exceeded": Return 0
        With Spans(Slot)
            If .StatementId <> StatementId OrElse .PathText <> Schema27Value(BindingRow, 4) Then Continue For
            Dim As LongInt StartLine = Schema27Number(BindingRow, 5)
            Dim As LongInt StartColumn = Schema27Number(BindingRow, 6)
            Dim As LongInt EndLine = Schema27Number(BindingRow, 7)
            Dim As LongInt EndColumn = Schema27Number(BindingRow, 8)
            Dim As Integer StartsInside = (StartLine > .StartLine OrElse _
                (StartLine = .StartLine AndAlso StartColumn >= .StartColumn))
            Dim As Integer EndsInside = (EndLine < .EndLine OrElse _
                (EndLine = .EndLine AndAlso EndColumn <= .EndColumn))
            If StartsInside AndAlso EndsInside Then Return -1
        End With
    Next Slot
    Return 0
End Function

Private Function StaticInitCycleIndexBindings(ByRef Graph As StaticInitCycleGraph, _
    OwnerByStatement() As LongInt, Spans() As StaticInitUnevaluatedSpan, _
    ByVal SpanCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt BindingCount = Schema27Count("B"), BindingRows(), BindingId
    Dim As String BindingRoles()
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then _
        FailureText = "static-cycle binding count is invalid": Return 0
    ReDim BindingRows(0 To BindingCount), BindingRoles(0 To BindingCount)
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 OrElse BindingId > BindingCount Then _
            FailureText = "static-cycle binding index exceeded its bound": Return 0
        BindingRows(BindingId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then _
        FailureText = "static-cycle binding inventory is incomplete": Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle access-role budget exceeded": Return 0
        BindingId = Schema27Number(RowIndex, 1)
        Dim As String RoleText = Schema27Value(RowIndex, 2)
        If BindingId < 1 OrElse BindingId > BindingCount OrElse _
           Schema20Choice(RoleText, "|read|write|read-write|address|byref|") = 0 Then
            FailureText = "static-cycle access role is invalid": Return 0
        End If
        If Len(BindingRoles(BindingId)) = 0 Then
            BindingRoles(BindingId) = RoleText
        ElseIf BindingRoles(BindingId) <> RoleText Then
            FailureText = "static-cycle access role conflicts": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For BindingId = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle read budget exceeded": Return 0
        RowIndex = BindingRows(BindingId)
        If Schema27Value(RowIndex, 2) <> "reference" OrElse _
           Schema27Value(RowIndex, 3) <> "1" Then Continue For
        Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingId)))
        If OwnerRow < 1 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        If StatementRow < 1 Then Continue For
        Dim As LongInt SourceId
        If StatementRow <= UBound(OwnerByStatement) Then SourceId = OwnerByStatement(StatementRow)
        If SourceId = 0 Then SourceId = StaticInitCycleProcedure(Schema27Number(StatementRow, 4))
        If SourceId = 0 Then Continue For
        Dim As LongInt TargetId = StaticInitCycleVariable(Schema27Number(RowIndex, 1), FailureText)
        If Len(FailureText) Then Return 0
        If TargetId = 0 Then Continue For
        If Len(BindingRoles(BindingId)) = 0 Then _
            FailureText = "static-cycle read role is incomplete": Return 0
        If BindingRoles(BindingId) <> "read" OrElse _
           Schema27Find("MR", "binding", LTrim(Str(BindingId)), "name") > 0 Then Continue For
        If StaticInitCycleInsideUnevaluated(RowIndex, Schema27Number(OwnerRow, 3), _
           Spans(), SpanCount, WorkLeft, FailureText) Then Continue For
        If Len(FailureText) Then Return 0
        Graph.Eligible(TargetId) = 1: Graph.IsVariable(TargetId) = 1
        If StaticInitCycleAddSourceEdge(Graph, SourceId, TargetId, _
           WorkLeft, FailureText) = 0 Then Return 0
    Next BindingId
    Return -1
End Function

Private Function StaticInitCycleIndexCalls(ByRef Graph As StaticInitCycleGraph, _
    OwnerByStatement() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt BindingCount = Schema27Count("B"), BindingRows(), NodeBindings()
    ReDim BindingRows(0 To BindingCount), NodeBindings(0 To Calls.NodeCount)
    Dim As LongInt RowIndex = Schema27First("B"), BindingId
    Do While RowIndex > 0
        BindingId += 1
        If BindingId > BindingCount Then _
            FailureText = "static-cycle call binding count is invalid": Return 0
        BindingRows(BindingId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then _
        FailureText = "static-cycle call binding inventory is incomplete": Return 0
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle call-link budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt NodeSlot
            If NodeRow > 0 AndAlso NodeRow <= UBound(Calls.RowToNode) Then _
                NodeSlot = Calls.RowToNode(NodeRow)
            BindingId = Schema27Number(RowIndex, 4)
            If NodeSlot < 1 OrElse BindingId < 1 OrElse BindingId > BindingCount Then _
                FailureText = "static-cycle source-call binding is invalid": Return 0
            If NodeBindings(NodeSlot) <> 0 AndAlso NodeBindings(NodeSlot) <> BindingId Then _
                FailureText = "static-cycle source call has conflicting bindings": Return 0
            NodeBindings(NodeSlot) = BindingId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle call budget exceeded": Return 0
        With Calls.Nodes(Slot)
            If .SourceAmbiguous Then Continue For
            Dim As LongInt NodeId = Schema27Number(.RowIndex, 1)
            If Schema27Number(.RowIndex, 4) <> 9 OrElse _
               Schema27Property(LTrim(Str(NodeId)), "call-kind") <> "direct" Then Continue For
            Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If OwnerRow < 1 OrElse StatementRow < 1 Then Continue For
            Dim As LongInt SourceId
            If StatementRow <= UBound(OwnerByStatement) Then SourceId = OwnerByStatement(StatementRow)
            If SourceId = 0 Then SourceId = StaticInitCycleProcedure(Schema27Number(StatementRow, 4))
            If SourceId = 0 Then Continue For
            Dim As LongInt TargetId = StaticInitCycleProcedure(Schema27Number(.RowIndex, 9))
            If TargetId = 0 Then Continue For
            Dim As Integer PhysicalSource
            If .ExpressionId > 0 Then
                Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(.ExpressionId)))
                PhysicalSource = (ExpressionRow > 0 AndAlso _
                    Schema27Value(ExpressionRow, 2) = "1" AndAlso _
                    Schema27Find("MR", "expression", LTrim(Str(.ExpressionId)), "start") = 0)
            End If
            BindingId = NodeBindings(Slot)
            If PhysicalSource = 0 AndAlso BindingId > 0 Then
                Dim As LongInt BindingRow = BindingRows(BindingId)
                PhysicalSource = (Schema27Value(BindingRow, 1) = _
                    LTrim(Str(TargetId)) AndAlso Schema27Value(BindingRow, 2) = "reference" AndAlso _
                    Schema27Value(BindingRow, 3) = "1" AndAlso _
                    Schema27Find("MR", "binding", LTrim(Str(BindingId)), "name") = 0)
            End If
            If PhysicalSource = 0 Then _
                FailureText = "static-cycle direct call lacks an original source binding": Return 0
            Graph.Eligible(TargetId) = 1
            If StaticInitCycleAddSourceEdge(Graph, SourceId, TargetId, _
               WorkLeft, FailureText) = 0 Then Return 0
        End With
    Next Slot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Iterative strongly connected component analysis
'' -------------------------------------------------------------------------

Private Function StaticInitCycleComponents(ByRef Graph As StaticInitCycleGraph, _
    Components() As LongInt, ByRef ComponentCount As LongInt, _
    ComponentSizes() As LongInt, ComponentSelfLoops() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As UByte Visited(0 To Graph.NodeBound)
    Dim As LongInt FinishOrder(0 To Graph.NodeBound), FinishCount
    Dim As LongInt StackNodes(0 To Graph.NodeBound), StackEdges(0 To Graph.NodeBound)
    For StartId As LongInt = 1 To Graph.NodeBound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle first-pass budget exceeded": Return 0
        If Graph.Eligible(StartId) = 0 OrElse Visited(StartId) Then Continue For
        Dim As LongInt StackTop = 1
        StackNodes(StackTop) = StartId: StackEdges(StackTop) = Graph.Heads(StartId)
        Visited(StartId) = 1
        Do While StackTop > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "static-cycle first DFS exceeded its bound": Return 0
            Dim As LongInt EdgeId = StackEdges(StackTop)
            If EdgeId > 0 Then
                StackEdges(StackTop) = Graph.Edges(EdgeId).NextOut
                Dim As LongInt TargetId = Graph.Edges(EdgeId).TargetId
                If Visited(TargetId) = 0 Then
                    StackTop += 1
                    If StackTop > Graph.NodeBound Then _
                        FailureText = "static-cycle first DFS stack overflow": Return 0
                    StackNodes(StackTop) = TargetId
                    StackEdges(StackTop) = Graph.Heads(TargetId)
                    Visited(TargetId) = 1
                End If
            Else
                FinishCount += 1: FinishOrder(FinishCount) = StackNodes(StackTop)
                StackTop -= 1
            End If
        Loop
    Next StartId

    ReDim Components(0 To Graph.NodeBound)
    ReDim ComponentSizes(0 To Graph.NodeBound)
    ReDim ComponentSelfLoops(0 To Graph.NodeBound)
    For FinishSlot As LongInt = FinishCount To 1 Step -1
        Dim As LongInt StartId = FinishOrder(FinishSlot)
        If Components(StartId) Then Continue For
        ComponentCount += 1
        Dim As LongInt StackTop = 1
        StackNodes(StackTop) = StartId: Components(StartId) = ComponentCount
        Do While StackTop > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "static-cycle reverse DFS exceeded its bound": Return 0
            Dim As LongInt SourceId = StackNodes(StackTop): StackTop -= 1
            ComponentSizes(ComponentCount) += 1
            Dim As LongInt EdgeId = Graph.ReverseHeads(SourceId)
            Do While EdgeId > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "static-cycle reverse-edge budget exceeded": Return 0
                Dim As LongInt ParentId = Graph.Edges(EdgeId).SourceId
                If Components(ParentId) = 0 Then
                    Components(ParentId) = ComponentCount
                    StackTop += 1
                    If StackTop > Graph.NodeBound Then _
                        FailureText = "static-cycle reverse DFS stack overflow": Return 0
                    StackNodes(StackTop) = ParentId
                End If
                EdgeId = Graph.Edges(EdgeId).NextIn
            Loop
        Loop
    Next FinishSlot
    For EdgeId As LongInt = 1 To Graph.EdgeCount
        If Graph.Edges(EdgeId).SourceId = Graph.Edges(EdgeId).TargetId Then _
            ComponentSelfLoops(Components(Graph.Edges(EdgeId).SourceId)) = 1
    Next EdgeId
    Return -1
End Function

Private Function StaticInitCycleEarlier(ByRef LeftObservation As NativeConstructionObservation, _
    ByRef RightObservation As NativeConstructionObservation) As Integer
    If LeftObservation.ModuleOrdinal <> RightObservation.ModuleOrdinal Then _
        Return (LeftObservation.ModuleOrdinal < RightObservation.ModuleOrdinal)
    Dim As String LeftPath = UCase(Schema27Value(LeftObservation.SourceRow, 2))
    Dim As String RightPath = UCase(Schema27Value(RightObservation.SourceRow, 2))
    If LeftPath <> RightPath Then Return (LeftPath < RightPath)
    Return (Schema27Number(LeftObservation.StatementRow, 8) < _
        Schema27Number(RightObservation.StatementRow, 8))
End Function

'' -------------------------------------------------------------------------
'' Atomic analysis and publication
'' -------------------------------------------------------------------------

Sub RunStaticInitializationCycleChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(STATIC_INIT_CYCLE_RULE_ID, "init") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then _
        RecordAnalysisFailure "fb-linter: static-cycle native facts are unavailable for " + RootPath: Exit Sub
    Dim As String FailureText
    If StaticInitCycleCapabilities(FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    Dim As LongInt WorkLeft = STATIC_INIT_CYCLE_WORK_LIMIT, ObservationCount
    Dim As NativeConstructionObservation Observations()
    ReDim Observations(0 To 31)
    If NativeConstructionRead(Observations(), ObservationCount, _
       WorkLeft, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    Dim As StaticInitCycleGraph Graph
    If StaticInitCycleGraphInitialize(Graph, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt OwnerByStatement(0 To Schema27RowCount)
    Dim As LongInt ReportObservation(0 To Graph.NodeBound)
    For SymbolId As LongInt = 1 To Graph.NodeBound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle node budget exceeded": Exit For
        If StaticInitCycleProcedure(SymbolId) Then Graph.Eligible(SymbolId) = 1
    Next SymbolId
    For Slot As LongInt = 0 To ObservationCount - 1
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "static-cycle initializer budget exceeded": Exit For
        With Observations(Slot)
            Dim As LongInt VariableId = StaticInitCycleVariable(.OwnerId, FailureText)
            If Len(FailureText) Then Exit For
            If VariableId = 0 Then Continue For
            Graph.Eligible(VariableId) = 1: Graph.IsVariable(VariableId) = 1
            If .StatementRow < 1 OrElse .StatementRow > UBound(OwnerByStatement) Then _
                FailureText = "static-cycle initializer statement is invalid": Exit For
            Dim As Integer OriginalPhysical = (.MacroId = 0 AndAlso _
                Schema27Number(.StatementRow, 10) = 1 AndAlso _
                Schema27Find("MR", "statement", Schema27Value(.StatementRow, 1), "start") = 0)
            If OriginalPhysical = 0 Then Continue For
            If OwnerByStatement(.StatementRow) <> 0 AndAlso _
               OwnerByStatement(.StatementRow) <> VariableId Then _
                FailureText = "static-cycle initializer statement has conflicting owners": Exit For
            OwnerByStatement(.StatementRow) = VariableId
            If ReportObservation(VariableId) = 0 Then ReportObservation(VariableId) = Slot + 1
        End With
    Next Slot
    If Len(FailureText) Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    Dim As StaticInitUnevaluatedSpan Spans()
    Dim As LongInt SpanCount
    If StaticInitCycleUnevaluated(Spans(), SpanCount, WorkLeft, FailureText) = 0 OrElse _
       StaticInitCycleIndexBindings(Graph, OwnerByStatement(), Spans(), SpanCount, _
       WorkLeft, FailureText) = 0 OrElse _
       StaticInitCycleIndexCalls(Graph, OwnerByStatement(), WorkLeft, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    Dim As LongInt Components(), ComponentCount, ComponentSizes()
    Dim As UByte ComponentSelfLoops()
    If StaticInitCycleComponents(Graph, Components(), ComponentCount, _
       ComponentSizes(), ComponentSelfLoops(), WorkLeft, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt ChosenObservation(0 To ComponentCount)
    For VariableId As LongInt = 1 To Graph.NodeBound
        If ReportObservation(VariableId) < 1 Then Continue For
        Dim As LongInt ComponentId = Components(VariableId)
        If ComponentId < 1 OrElse _
           (ComponentSizes(ComponentId) < 2 AndAlso ComponentSelfLoops(ComponentId) = 0) Then Continue For
        Dim As LongInt ObservationSlot = ReportObservation(VariableId) - 1
        If ChosenObservation(ComponentId) = 0 OrElse _
           StaticInitCycleEarlier(Observations(ObservationSlot), _
           Observations(ChosenObservation(ComponentId) - 1)) Then _
            ChosenObservation(ComponentId) = ObservationSlot + 1
    Next VariableId

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, _
       ByteCount, WorkLeft, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As StaticInitCycleFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For ComponentId As LongInt = 1 To ComponentCount
        If ChosenObservation(ComponentId) = 0 Then Continue For
        If PendingCount >= STATIC_INIT_CYCLE_FINDING_LIMIT Then _
            FailureText = "static-cycle finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As LongInt ObservationSlot = ChosenObservation(ComponentId) - 1
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", _
            Schema27Value(Observations(ObservationSlot).StatementRow, 1), "opening-token")
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, _
           AnchorText, SourceBytes(), VerifiedFiles(), FileCount, _
           WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).VariableId = Observations(ObservationSlot).OwnerId
        Pending(PendingCount).ComponentSize = ComponentSizes(ComponentId)
        PendingCount += 1
    Next ComponentId
    If Len(FailureText) Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String MessageText = "Static initialization cycle involving '" + _
                ContractSymbols(.VariableId).NameText + _
                "' can re-enter static storage before its initializer completes."
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
               STATIC_INIT_CYCLE_RULE_ID, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then _
        RecordAnalysisFailure "fb-linter: static-cycle publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String MessageText = "Static initialization cycle involving '" + _
                ContractSymbols(.VariableId).NameText + _
                "' can re-enter static storage before its initializer completes."
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                STATIC_INIT_CYCLE_RULE_ID, MessageText, "init"
        End With
    Next Slot
End Sub

#EndIf
'' end of fb_linter_static_init_cycle_rules.bi
