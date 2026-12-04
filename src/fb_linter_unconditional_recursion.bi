' Project: fb-linter unconditional recursion
' File: fb_linter_unconditional_recursion.bi
' Purpose: Detect procedures that cannot return without direct self-recursion.
' Responsibilities: Exact self-call identity, evaluation flow and normal exits.
' This file intentionally does NOT infer recursion from source names or text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: RunUnconditionalRecursionChecks is registered by the shared check dispatch.

#Ifndef FB_LINTER_UNCONDITIONAL_RECURSION_BI
#Define FB_LINTER_UNCONDITIONAL_RECURSION_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"

Const UNCONDITIONAL_RECURSION_RULE_ID As String = "FBL-DESIGN-020"

Const UNCONDITIONAL_RECURSION_WORK_LIMIT As LongInt = 64 * 1000000
Const UNCONDITIONAL_RECURSION_DEPTH_LIMIT As Integer = 128
Const UNCONDITIONAL_RECURSION_MACRO_DEPTH_LIMIT As Integer = 64

Type UnconditionalRecursionContext
    EvaluationHeads(Any) As LongInt
    NextEvaluationEdges(Any) As LongInt
    IIfConditions(Any) As UByte
    RootHasIIf(Any) As UByte
    SelfCallSlots(Any) As LongInt
    RootHasSelfCall(Any) As UByte
    ProcedureCallHeads(Any) As LongInt
    CallNext(Any) As LongInt
    CallLocations(Any) As LongInt
    NodeBindings(Any) As LongInt
    ReturnStatements(Any) As UByte
    ActiveEvaluation(Any) As UByte
End Type

Type UnconditionalRecursionFinding
    SitePath As String
    SiteLine As Integer
    SiteColumn As Integer
    ProcedureName As String
    CallPath As String
    CallLine As LongInt
End Type

' -------------------------------------------------------------------------
' Required facts and physical source locations
' -------------------------------------------------------------------------

Private Function UnconditionalRecursionCategory() As String
    Return "design"
End Function

Private Function UnconditionalRecursionCapabilities(ByRef RootPath As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim Required(0 To 6) As String = { _
        "procedure-linkage", _
        "procedure-typing-inputs", _
        "parsed-expression-origins", _
        "macro-reference-origins", _
        "statement-control-operations", _
        "procedure-exit-inputs", _
        "sequence-tail-branch-contracts" _
    }
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        For CapabilityIndex As Integer = 0 To UBound(Required)
            WorkLeft -= 1
            If WorkLeft < 0 Then
                FailureText = "unconditional recursion capability budget exceeded"
                Return 0
            End If
            Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               Required(CapabilityIndex)), 3) <> "available" Then
                FailureText = "unconditional recursion " + _
                    Required(CapabilityIndex) + " are unavailable"
                Return 0
            End If
        Next CapabilityIndex
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Return -1
End Function

Private Function UnconditionalRecursionMacroReference(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt

    Dim As String NodeText = LTrim(Str(NodeId))
    Dim As String StatementText = Schema27Value( _
        Schema27Find("OWN", "node", NodeText), 3)
    If Len(StatementText) = 0 Then Return 0
    Dim As LongInt StartRow = Schema27Find("MR", "statement", _
        StatementText, "start")
    If StartRow = 0 Then Return 0
    Dim As LongInt EndRow = Schema27Find("MR", "statement", _
        StatementText, "end")
    Dim As LongInt MacroId = Schema27Number(StartRow, 3)
    If EndRow = 0 OrElse MacroId < 1 OrElse _
       Schema27Number(EndRow, 3) <> MacroId OrElse _
       Schema27Find("MI", LTrim(Str(MacroId))) = 0 Then
        FailureText = "unconditional recursion macro statement relation is incomplete"
        Return -1
    End If
    Dim As String SymbolText = LTrim(Str(SymbolId))
    Dim As String MacroText = LTrim(Str(MacroId))
    Dim As LongInt ReferenceCount, RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return -1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Value(RowIndex, 2) = SymbolText AndAlso _
           Schema27Value(RowIndex, 3) = MacroText AndAlso _
           Left(Schema27Value(RowIndex, 4), Len("reference-")) = _
               "reference-" Then ReferenceCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ReferenceCount = 0 Then
        FailureText = "unconditional recursion macro call relation is unavailable"
        Return -1
    End If
    Return MacroId
End Function

Private Function UnconditionalRecursionCallLocation( _
    ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef Context As UnconditionalRecursionContext, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    LocationRow = 0
    If Slot < 1 OrElse Slot > Calls.NodeCount Then Return 0
    Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt BindingId = Context.NodeBindings(NodeId)
    If BindingId > 0 Then
        Dim As String BindingText = LTrim(Str(BindingId))
        Dim As String StatementText = Schema27Value( _
            Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3)
        If Schema27Value(Schema27Find("OWN", "binding", BindingText), 3) <> _
           StatementText Then
            FailureText = "unconditional recursion call binding is unavailable"
            Return 0
        End If
        LocationRow = Schema27Find("LOC", "binding", BindingText, "range")
    ElseIf Calls.Nodes(Slot).ExpressionId > 0 Then
        If Calls.Nodes(Slot).SourceAmbiguous Then
            FailureText = "unconditional recursion call source is ambiguous"
            Return 0
        End If
        If SemanticCallMappedTargetLocation(Calls, Slot, LocationRow, WorkLeft, _
           FailureText) = 0 Then Return 0
        If LocationRow = 0 Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
               SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
                FailureText = "unconditional recursion call origin is unavailable"
                Return 0
            End If
            LocationRow = Origin.LocationRow
        End If
    Else
        Dim As LongInt MacroId = UnconditionalRecursionMacroReference(NodeId, _
            ContractNodes(NodeId).SymbolId, WorkLeft, FailureText)
        If MacroId < 0 OrElse WorkLeft < 0 Then Return 0
        If MacroId = 0 Then
            Dim As String StatementText = Schema27Value( _
                Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3)
            LocationRow = Schema27Find("LOC", "statement", StatementText, _
                "range")
        Else
            Dim As String MacroText = LTrim(Str(MacroId))
            For Depth As Integer = 0 To _
                UNCONDITIONAL_RECURSION_MACRO_DEPTH_LIMIT - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                Dim As LongInt MacroRow = Schema27Find("MI", MacroText)
                If MacroRow = 0 OrElse Schema27Value(MacroRow, 7) <> "normal" Then _
                    Exit For
                LocationRow = Schema27Find("LOC", "macro-attempt", _
                    MacroText, "invocation")
                If LocationRow > 0 AndAlso _
                   Schema27Value(LocationRow, 11) = "mapped" Then Exit For
                MacroText = Schema27Value(MacroRow, 2)
                If MacroText = "0" Then Exit For
            Next Depth
        End If
    End If
    If LocationRow < 1 OrElse Schema27Value(LocationRow, 11) <> "mapped" OrElse _
       Schema27Number(LocationRow, 5) < 1 OrElse _
       Schema27Number(LocationRow, 6) < 0 Then
        FailureText = "unconditional recursion call location is incomplete"
        Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Call, evaluation and normal-exit indexes
' -------------------------------------------------------------------------

Private Function UnconditionalRecursionIndexEvaluation( _
    ByRef Context As UnconditionalRecursionContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim Context.EvaluationHeads(0 To UBound(ContractNodes))
    ReDim Context.NextEvaluationEdges(0 To Schema27RowCount)
    ReDim Context.IIfConditions(0 To UBound(ContractNodes))
    ReDim Context.RootHasIIf(0 To UBound(ContractNodes))
    ReDim Context.ActiveEvaluation(0 To UBound(ContractNodes))
    Dim As LongInt Tails(), LastOrdinals()
    ReDim Tails(0 To UBound(ContractNodes))
    ReDim LastOrdinals(0 To UBound(ContractNodes))
    For Index As LongInt = 0 To UBound(LastOrdinals)
        LastOrdinals(Index) = -1
    Next Index
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        Dim As LongInt Ordinal = Schema27Number(RowIndex, 3)
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then
            FailureText = "unconditional recursion evaluation order is incomplete"
            Return 0
        End If
        Dim As String RoleText = Schema27Value(RowIndex, 4)
        If ContractNodes(ParentId).ClassId = _
           FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As Integer ExpectedOrdinal = -1
            Select Case RoleText
            Case "condition": ExpectedOrdinal = 0
            Case "true", "false": ExpectedOrdinal = 1
            Case "result": ExpectedOrdinal = 2
            End Select
            If Ordinal <> ExpectedOrdinal OrElse Ordinal < LastOrdinals(ParentId) Then
                FailureText = "unconditional recursion IIf evaluation order is incomplete"
                Return 0
            End If
        ElseIf Ordinal <> LastOrdinals(ParentId) + 1 AndAlso Not( _
               ContractNodes(ParentId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
               ContractNodes(ParentId).CallKind = "indirect" AndAlso _
               RoleText = "call-target" AndAlso _
               Ordinal > LastOrdinals(ParentId)) Then
            FailureText = "unconditional recursion evaluation order is incomplete"
            Return 0
        End If
        LastOrdinals(ParentId) = Ordinal
        If Context.EvaluationHeads(ParentId) = 0 Then
            Context.EvaluationHeads(ParentId) = RowIndex
        Else
            Context.NextEvaluationEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        If ContractNodes(ParentId).ClassId = _
           FBLINT_SEMANTIC_NODE_CLASS_IIF AndAlso _
           RoleText = "condition" Then _
            Context.IIfConditions(ChildId) = 1
        If ContractNodes(ParentId).ClassId = _
           FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As LongInt RootId = ContractNodes(ParentId).RootId
            If RootId < 1 OrElse RootId > UBound(Context.RootHasIIf) Then
                FailureText = "unconditional recursion IIf root is unavailable"
                Return 0
            End If
            Context.RootHasIIf(RootId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function UnconditionalRecursionIndexBindings( _
    ByRef Context As UnconditionalRecursionContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim Context.NodeBindings(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(Context.NodeBindings) OrElse _
               BindingId < 1 OrElse BindingId > Schema27Count("B") Then
                FailureText = "unconditional recursion source binding is out of range"
                Return 0
            End If
            If Context.NodeBindings(NodeId) <> 0 AndAlso _
               Context.NodeBindings(NodeId) <> BindingId Then
                FailureText = "unconditional recursion source binding is ambiguous"
                Return 0
            End If
            Context.NodeBindings(NodeId) = BindingId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function UnconditionalRecursionIndexReturns( _
    ByRef Context As UnconditionalRecursionContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim Context.ReturnStatements(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String KindText = Schema27Value(RowIndex, 2)
        If KindText = "procedure-return" OrElse _
           KindText = "procedure-explicit-exit" Then
            Dim As LongInt StatementId = Schema27Number(RowIndex, 1)
            If StatementId < 1 OrElse StatementId > Schema27RowCount OrElse _
               Schema27Find("ST", LTrim(Str(StatementId))) = 0 Then
                FailureText = "unconditional recursion return statement is unavailable"
                Return 0
            End If
            Context.ReturnStatements(StatementId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function UnconditionalRecursionIndexCalls( _
    ByRef Calls As SemanticCallIndex, _
    ByRef Context As UnconditionalRecursionContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim Context.SelfCallSlots(0 To UBound(ContractNodes))
    ReDim Context.RootHasSelfCall(0 To UBound(ContractNodes))
    ReDim Context.ProcedureCallHeads(0 To UBound(ContractSymbols))
    ReDim Context.CallNext(0 To Calls.NodeCount)
    ReDim Context.CallLocations(0 To Calls.NodeCount)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            FailureText = "unconditional recursion call identity is out of range"
            Return 0
        End If
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               .CallKind <> "direct" OrElse .SymbolId < 1 OrElse _
               .OwnerId <> .SymbolId Then Continue For
            If .SymbolId > UBound(Context.ProcedureCallHeads) OrElse _
               .RootId < 1 OrElse .RootId > UBound(Context.RootHasSelfCall) Then
                FailureText = "unconditional recursion call ownership is incomplete"
                Return 0
            End If
            If Context.SelfCallSlots(NodeId) <> 0 Then
                FailureText = "unconditional recursion call observation is duplicated"
                Return 0
            End If
            If Calls.Nodes(Slot).ExpressionId > 0 Then
                Dim As SemanticExpressionFact Fact
                If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
                   Fact.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
                   Fact.SymbolId <> .SymbolId Then
                    FailureText = "unconditional recursion call expression is incomplete"
                    Return 0
                End If
            End If
            If UnconditionalRecursionCallLocation(Calls, Slot, Context, _
               Context.CallLocations(Slot), WorkLeft, FailureText) = 0 Then Return 0
            Context.SelfCallSlots(NodeId) = Slot
            Context.RootHasSelfCall(.RootId) = 1
            Context.CallNext(Slot) = Context.ProcedureCallHeads(.SymbolId)
            Context.ProcedureCallHeads(.SymbolId) = Slot
        End With
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Evaluation and recursion-free reachability
' -------------------------------------------------------------------------

Private Function UnconditionalRecursionEvaluate(ByVal NodeId As LongInt, _
    ByVal RootId As LongInt, ByVal ProcedureId As LongInt, _
    ByRef Context As UnconditionalRecursionContext, _
    ByRef SawSelfCall As Integer, ByRef FirstCallSlot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer

    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > UNCONDITIONAL_RECURSION_DEPTH_LIMIT Then
        FailureText = "unconditional recursion evaluation budget exceeded"
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).RootId <> RootId Then
        FailureText = "unconditional recursion evaluation identity is incomplete"
        Return 0
    End If
    If Context.ActiveEvaluation(NodeId) Then
        FailureText = "unconditional recursion evaluation graph is cyclic"
        Return 0
    End If
    Context.ActiveEvaluation(NodeId) = 1

    Dim As LongInt CallSlot = Context.SelfCallSlots(NodeId)
    If CallSlot > 0 Then
        If ContractNodes(NodeId).SymbolId <> ProcedureId Then
            FailureText = "unconditional recursion call procedure is inconsistent"
            Context.ActiveEvaluation(NodeId) = 0
            Return 0
        End If
        SawSelfCall = -1
        If FirstCallSlot = 0 Then FirstCallSlot = CallSlot
        Context.ActiveEvaluation(NodeId) = 0
        Return 0
    End If

    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId, ResultId
        Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition"
                If ConditionId Then FailureText = "unconditional recursion IIf condition is duplicated": Exit Do
                ConditionId = Schema27Number(EdgeRow, 2)
            Case "true"
                If TrueId Then FailureText = "unconditional recursion IIf true arm is duplicated": Exit Do
                TrueId = Schema27Number(EdgeRow, 2)
            Case "false"
                If FalseId Then FailureText = "unconditional recursion IIf false arm is duplicated": Exit Do
                FalseId = Schema27Number(EdgeRow, 2)
            Case "result"
                If ResultId Then FailureText = "unconditional recursion IIf result is duplicated": Exit Do
                ResultId = Schema27Number(EdgeRow, 2)
            Case Else
                FailureText = "unconditional recursion IIf evaluation role is unsupported"
                Exit Do
            End Select
            EdgeRow = Context.NextEvaluationEdges(EdgeRow)
        Loop
        If Len(FailureText) = 0 AndAlso _
           (ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 OrElse _
            ResultId < 1) Then _
            FailureText = "unconditional recursion IIf evaluation is incomplete"
        If Len(FailureText) Then Context.ActiveEvaluation(NodeId) = 0: Return 0
        Dim As Integer ConditionSawSelf
        If UnconditionalRecursionEvaluate(ConditionId, RootId, ProcedureId, _
           Context, ConditionSawSelf, FirstCallSlot, WorkLeft, FailureText, _
           Depth + 1) = 0 Then
            If ConditionSawSelf Then SawSelfCall = -1
            Context.ActiveEvaluation(NodeId) = 0
            Return 0
        End If
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        Dim As Integer TrueAvoids, FalseAvoids
        If MemorySizeInteger(ConditionId, Magnitude, NegativeValue) Then
            If Magnitude = 0 Then
                FalseAvoids = UnconditionalRecursionEvaluate(FalseId, RootId, _
                    ProcedureId, Context, SawSelfCall, FirstCallSlot, WorkLeft, _
                    FailureText, Depth + 1)
            Else
                TrueAvoids = UnconditionalRecursionEvaluate(TrueId, RootId, _
                    ProcedureId, Context, SawSelfCall, FirstCallSlot, WorkLeft, _
                    FailureText, Depth + 1)
            End If
        Else
            TrueAvoids = UnconditionalRecursionEvaluate(TrueId, RootId, _
                ProcedureId, Context, SawSelfCall, FirstCallSlot, WorkLeft, _
                FailureText, Depth + 1)
            If Len(FailureText) = 0 Then _
                FalseAvoids = UnconditionalRecursionEvaluate(FalseId, RootId, _
                    ProcedureId, Context, SawSelfCall, FirstCallSlot, WorkLeft, _
                    FailureText, Depth + 1)
        End If
        Context.ActiveEvaluation(NodeId) = 0
        If Len(FailureText) Then Return 0
        Return (TrueAvoids OrElse FalseAvoids)
    End If

    If NodeId <> RootId AndAlso ContractNodes(NodeId).BranchTargetId > 0 AndAlso _
       Context.IIfConditions(NodeId) = 0 AndAlso _
       Context.RootHasSelfCall(RootId) Then
        FailureText = "unconditional recursion nested expression control is opaque"
        Context.ActiveEvaluation(NodeId) = 0
        Return 0
    End If
    Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
    Do While EdgeRow > 0
        Dim As Integer ChildSawSelf
        If UnconditionalRecursionEvaluate(Schema27Number(EdgeRow, 2), RootId, _
           ProcedureId, Context, ChildSawSelf, FirstCallSlot, WorkLeft, _
           FailureText, Depth + 1) = 0 Then
            If ChildSawSelf Then SawSelfCall = -1
            Context.ActiveEvaluation(NodeId) = 0
            Return 0
        End If
        If ChildSawSelf Then SawSelfCall = -1
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop
    Context.ActiveEvaluation(NodeId) = 0
    Return -1
End Function

Private Sub UnconditionalRecursionQueue(ByVal Slot As LongInt, _
    Seen() As UByte, Queue() As LongInt, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)

    WorkLeft -= 1
    If WorkLeft < 0 OrElse Slot < 1 OrElse Slot > UBound(Seen) Then Exit Sub
    If Seen(Slot) Then Exit Sub
    If QueueCount > UBound(Queue) Then WorkLeft = -1: Exit Sub
    Seen(Slot) = 1: Queue(WriteIndex) = Slot
    WriteIndex = (WriteIndex + 1) Mod (UBound(Queue) + 1)
    QueueCount += 1
End Sub

Private Function UnconditionalRecursionAnalyzeGraph( _
    ByRef Graph As SemanticFlowGraph, ByVal ProcedureId As LongInt, _
    ByRef Context As UnconditionalRecursionContext, _
    ByRef FirstCallSlot As LongInt, ByRef HasSelfCall As Integer, _
    ByRef HasNormalExit As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    FirstCallSlot = 0: HasSelfCall = 0: HasNormalExit = 0
    If Graph.NodeCount = 0 Then Return -1
    Dim As Integer SawReachableUnknown
    Dim As UByte Seen()
    Dim As LongInt Queue()
    ReDim Seen(0 To Graph.NodeCount)
    ReDim Queue(0 To Graph.NodeCount)
    Dim As LongInt ReadIndex, WriteIndex, QueueCount
    UnconditionalRecursionQueue 1, Seen(), Queue(), WriteIndex, QueueCount, _
        WorkLeft
    Do While QueueCount > 0 AndAlso WorkLeft >= 0 AndAlso _
             HasNormalExit = 0 AndAlso Len(FailureText) = 0
        Dim As LongInt Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Queue) + 1)
        QueueCount -= 1
        If Graph.Nodes(Slot).Reachable = 0 Then Continue Do
        Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
        If Graph.Nodes(Slot).HasUnknown Then
            SawReachableUnknown = -1
            If RootId < 1 OrElse RootId > UBound(Context.RootHasIIf) OrElse _
               Context.RootHasIIf(RootId) = 0 Then
                FailureText = "unconditional recursion procedure flow is opaque"
                Exit Do
            End If
        End If
        Dim As Integer RootAvoids = -1, RootSawSelf
        If RootId > 0 Then
            If RootId > UBound(ContractNodes) Then
                FailureText = "unconditional recursion flow root is out of range"
                Exit Do
            End If
            RootAvoids = UnconditionalRecursionEvaluate(RootId, RootId, _
                ProcedureId, Context, RootSawSelf, FirstCallSlot, WorkLeft, _
                FailureText)
            If RootSawSelf Then HasSelfCall = -1
        End If
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit Do
        If RootAvoids = 0 Then Continue Do

        Dim As LongInt StatementId = Graph.Nodes(Slot).StatementIdentity
        If StatementId > 0 AndAlso _
           StatementId <= UBound(Context.ReturnStatements) AndAlso _
           Context.ReturnStatements(StatementId) Then
            HasNormalExit = -1
            Exit Do
        End If
        Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Graph.Edges(EdgeRow).TargetSlot
            If TargetSlot > 0 Then
                UnconditionalRecursionQueue TargetSlot, Seen(), Queue(), _
                    WriteIndex, QueueCount, WorkLeft
            Else
                Select Case Graph.Edges(EdgeRow).TransferKind
                Case SEMANTIC_FLOW_PROCEDURE_EXIT
                    HasNormalExit = -1
                Case SEMANTIC_FLOW_PROGRAM_EXIT
                    ' Program termination is not a normal return from this procedure.
                Case Else
                    If StatementId > 0 AndAlso _
                       StatementId <= UBound(Context.ReturnStatements) AndAlso _
                       Context.ReturnStatements(StatementId) Then
                        HasNormalExit = -1
                    Else
                        FailureText = _
                            "unconditional recursion terminal flow is unsupported"
                    End If
                End Select
            End If
            If HasNormalExit OrElse Len(FailureText) Then Exit Do
            EdgeRow = Graph.Edges(EdgeRow).NextSuccessor
        Loop
    Loop
    If Graph.HasUnknown AndAlso HasNormalExit = 0 AndAlso _
       SawReachableUnknown = 0 AndAlso _
       Len(FailureText) = 0 Then _
        FailureText = "unconditional recursion procedure flow is opaque"
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "unconditional recursion flow budget exceeded"
    Return (Len(FailureText) = 0)
End Function

' -------------------------------------------------------------------------
' Whole-model analysis and atomic publication
' -------------------------------------------------------------------------

Sub RunUnconditionalRecursionChecks(ByRef RootPath As String)
    Dim As String RuleId = UNCONDITIONAL_RECURSION_RULE_ID
    Dim As String CategoryText = UnconditionalRecursionCategory()
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, CategoryText) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub

    Dim As LongInt WorkLeft = UNCONDITIONAL_RECURSION_WORK_LIMIT
    Dim As String FailureText
    If UnconditionalRecursionCapabilities(RootPath, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: unconditional recursion procedure headers are incomplete for " + RootPath
        Exit Sub
    End If
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex Flow
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Flow, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As UnconditionalRecursionContext Context
    If UnconditionalRecursionIndexEvaluation(Context, WorkLeft, FailureText) = 0 OrElse _
       UnconditionalRecursionIndexBindings(Context, WorkLeft, FailureText) = 0 OrElse _
       UnconditionalRecursionIndexReturns(Context, WorkLeft, FailureText) = 0 OrElse _
       UnconditionalRecursionIndexCalls(Calls, Context, WorkLeft, _
           FailureText) = 0 Then
        If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
            FailureText = "unconditional recursion indexing budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As LongInt PhaseRows()
    ReDim PhaseRows(0 To UBound(ContractSymbols))
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Schema27Number(PhaseRow, 4) = 1 Then
            Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
            If ProcedureId < 1 OrElse ProcedureId > UBound(PhaseRows) Then
                FailureText = "unconditional recursion phase procedure is out of range"
                Exit Do
            End If
            If PhaseRows(ProcedureId) <> 0 Then
                PhaseRows(ProcedureId) = -1
            Else
                PhaseRows(ProcedureId) = PhaseRow
            End If
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop

    Dim As UnconditionalRecursionFinding Pending()
    ReDim Pending(0 To HeaderCount)
    Dim As LongInt PendingCount
    For HeaderSlot As LongInt = 1 To HeaderCount
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Headers(HeaderSlot)
            If .RoleText <> "definition" Then Continue For
            Dim As LongInt ProcedureId = Schema27Number(.PropertyRow, 2)
            If ProcedureId < 1 OrElse _
               ProcedureId > UBound(Context.ProcedureCallHeads) Then
                FailureText = "unconditional recursion header procedure is out of range"
                Exit For
            End If
            If Context.ProcedureCallHeads(ProcedureId) = 0 Then Continue For
            If PhaseRows(ProcedureId) < 1 Then
                FailureText = "unconditional recursion phase is missing or ambiguous"
                Exit For
            End If
            Dim As SemanticFlowGraph Graph
            If SemanticFlowGraphBuildReachability(Flow, _
               Schema27Number(PhaseRows(ProcedureId), 1), Graph, WorkLeft, _
               FailureText) = 0 Then Exit For
            If Graph.ProcedureIdentity <> ProcedureId Then
                FailureText = "unconditional recursion graph owner is inconsistent"
                Exit For
            End If
            Dim As LongInt FirstCallSlot
            Dim As Integer HasSelfCall, HasNormalExit
            If UnconditionalRecursionAnalyzeGraph(Graph, ProcedureId, Context, _
               FirstCallSlot, HasSelfCall, HasNormalExit, WorkLeft, _
               FailureText) = 0 Then Exit For
            If HasSelfCall = 0 OrElse HasNormalExit Then Continue For
            If FirstCallSlot < 1 OrElse _
               FirstCallSlot > UBound(Context.CallLocations) OrElse _
               Context.CallLocations(FirstCallSlot) < 1 Then
                FailureText = "unconditional recursion report call is unavailable"
                Exit For
            End If
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, _
                SiteColumn
            Dim As LongInt CallLocationRow = Context.CallLocations(FirstCallSlot)
            Dim As LongInt SourceRow = Schema27Find("SRC", _
                Schema27Value(CallLocationRow, 4))
            Dim As LongInt FileRow
            If SourceRow > 0 Then _
                FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
            Dim As LongInt CallLine = Schema27Number(CallLocationRow, 5)
            If SiteLine < 1 OrElse FileRow < 1 OrElse CallLine < 1 OrElse _
               Len(Schema27Value(FileRow, 2)) = 0 Then
                FailureText = "unconditional recursion report location is unavailable"
                Exit For
            End If
            PendingCount += 1
            Pending(PendingCount).SitePath = SitePath
            Pending(PendingCount).SiteLine = SiteLine
            Pending(PendingCount).SiteColumn = SiteColumn
            Pending(PendingCount).ProcedureName = _
                Schema27Value(.SymbolRow, 2)
            If Len(Pending(PendingCount).ProcedureName) = 0 Then _
                Pending(PendingCount).ProcedureName = "<" + .KindText + ">"
            Pending(PendingCount).CallPath = Schema27Value(FileRow, 2)
            Pending(PendingCount).CallLine = CallLine
        End With
    Next HeaderSlot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "unconditional recursion traversal budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 1 To PendingCount
        With Pending(Index)
            Dim As String MessageText = "Procedure '" + .ProcedureName + _
                "' cannot reach a normal exit without passing the compiler-selected " + _
                "direct self-call at " + .CallPath + ":" + _
                LTrim(Str(.CallLine)) + ". Use an explicit loop if non-return is " + _
                "intentional; no automatic rewrite."
            If PlanFindingPublication(.SitePath, .SiteLine, .SiteColumn, RuleId, _
               MessageText) = 0 Then Exit For
        End With
    Next Index
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: unconditional recursion publication failed for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Index As LongInt = 1 To PendingCount
        With Pending(Index)
            Dim As String MessageText = "Procedure '" + .ProcedureName + _
                "' cannot reach a normal exit without passing the compiler-selected " + _
                "direct self-call at " + .CallPath + ":" + _
                LTrim(Str(.CallLine)) + _
                ". Use an explicit loop if non-return is intentional; no automatic rewrite."
            ConstantReportAt .SitePath, .SiteLine, .SiteColumn, RuleId, MessageText, _
                CategoryText, SEVERITY_WARNING
        End With
    Next Index
End Sub

#EndIf
' end of fb_linter_unconditional_recursion.bi
