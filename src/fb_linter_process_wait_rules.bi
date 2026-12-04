''
'' Project: fb-linter process lifetime rules
'' File: fb_linter_process_wait_rules.bi
'' Purpose: Detect compiler-proven POSIX child processes that can escape unreaped.
'' Responsibilities: Exact C identities, PID aliases, result partitions and flow.
'' This file intentionally does NOT infer process APIs from source spelling,
'' model arbitrary pointer aliases, or treat signalling a child as reaping it.
''

#Ifndef FB_LINTER_PROCESS_WAIT_RULES_BI
#Define FB_LINTER_PROCESS_WAIT_RULES_BI

#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"

Const PROCESS_WAIT_RULE As String = "FBL-PROC-001"
Const PROCESS_WAIT_CATEGORY As String = "process"

Const PROCESS_WAIT_RESULT_FAILED As UByte = 1
Const PROCESS_WAIT_RESULT_CHILD As UByte = 2
Const PROCESS_WAIT_RESULT_PARENT As UByte = 4
Const PROCESS_WAIT_RESULT_ALL As UByte = 7

Const PROCESS_WAIT_CALL_FORK As UByte = 1
Const PROCESS_WAIT_CALL_VFORK As UByte = 2
Const PROCESS_WAIT_CALL_WAITPID As UByte = 3
Const PROCESS_WAIT_CALL_KILL As UByte = 4
Const PROCESS_WAIT_CALL_EXIT As UByte = 5
Const PROCESS_WAIT_CALL_UNKNOWN As UByte = 6

Const PROCESS_WAIT_ASSIGN_NODE As LongInt = 2
Const PROCESS_WAIT_ALIAS_LIMIT As LongInt = 63
Const PROCESS_WAIT_PATH_LIMIT As LongInt = 64
Const PROCESS_WAIT_CELL_LIMIT As LongInt = 262144
Const PROCESS_WAIT_FINDING_LIMIT As LongInt = 4096
Const PROCESS_WAIT_WORK_LIMIT As LongInt = _
    32 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

Type ProcessWaitState
    ResultMask As UByte
    Aliases As ULongInt
End Type

Type ProcessWaitCell
    Value As ProcessWaitState
    BlockSlot As LongInt
    NextInBlock As LongInt
End Type

Type ProcessWaitFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
End Type

Type ProcessWaitContext
    Calls As SemanticCallIndex
    Flow As SemanticFlowIndex
    CallKinds(Any) As UByte
    CallSlots(Any) As LongInt
    AliasSymbols(0 To PROCESS_WAIT_ALIAS_LIMIT - 1) As LongInt
    Heads(Any) As LongInt
    Cells(Any) As ProcessWaitCell
    Queue(Any) As LongInt
    AliasCount As LongInt
    CellCount As LongInt
    QueueRead As LongInt
    QueueWrite As LongInt
End Type

'' -------------------------------------------------------------------------
'' Exact process API identities
'' -------------------------------------------------------------------------

Private Function ProcessWaitSignature(ByVal ProcedureId As LongInt, _
    ByRef AliasText As String) As Integer

    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(ProcedureId)))
    If ProcedureRow = 0 OrElse SymbolRow = 0 OrElse _
       Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Value(ProcedureRow, 3) <> "cdecl" OrElse _
       Schema27Value(SymbolRow, 3) <> "procedure" OrElse _
       Schema27Value(SymbolRow, 4) <> "numeric" Then Return 0
    Dim As LongInt ExpectedCount
    Select Case AliasText
    Case "fork", "vfork": ExpectedCount = 0
    Case "waitpid": ExpectedCount = 3
    Case "kill": ExpectedCount = 2
    Case Else: Return 0
    End Select
    If Schema27Number(ProcedureRow, 4) <> ExpectedCount Then Return 0
    For Ordinal As LongInt = 0 To ExpectedCount - 1
        Dim As LongInt FormalRow = Schema27Find("G", _
            LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
        If FormalRow = 0 OrElse Schema27Value(FormalRow, 4) <> "byval" Then Return 0
        Dim As LongInt FormalSymbol = Schema27Number(FormalRow, 2)
        If FormalSymbol < 1 OrElse FormalSymbol > UBound(ContractSymbols) Then Return 0
        Dim As Integer IsPointer = _
            ((ContractSymbols(FormalSymbol).DataTypeId And &H1E0) <> 0)
        If AliasText = "waitpid" AndAlso Ordinal = 1 Then
            If IsPointer = 0 Then Return 0
        ElseIf IsPointer Then
            Return 0
        End If
    Next Ordinal
    Return -1
End Function

Private Function ProcessWaitClassifyCall(ByRef Context As ProcessWaitContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As UByte

    Dim As String AliasText = LCase(SemanticCallExternalAlias(Context.Calls, _
        CallSlot, WorkLeft, FailureText, -1))
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Return 0
    Dim As LongInt NodeRow = Context.Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt ProcedureId = Schema27Number(NodeRow, 9)
    Select Case AliasText
    Case "fork"
        If ProcessWaitSignature(ProcedureId, AliasText) Then Return PROCESS_WAIT_CALL_FORK
    Case "vfork"
        If ProcessWaitSignature(ProcedureId, AliasText) Then Return PROCESS_WAIT_CALL_VFORK
    Case "waitpid"
        If ProcessWaitSignature(ProcedureId, AliasText) Then Return PROCESS_WAIT_CALL_WAITPID
    Case "kill"
        If ProcessWaitSignature(ProcedureId, AliasText) Then Return PROCESS_WAIT_CALL_KILL
    Case "exit", "_exit", "abort"
        Return PROCESS_WAIT_CALL_EXIT
    End Select

    Dim As LongInt NodeId = Schema27Number(NodeRow, 1)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
        If .CallKind = "direct" OrElse .CallKind = "indirect" OrElse _
           .CallKind = "virtual" Then Return PROCESS_WAIT_CALL_UNKNOWN
    End With
    Return 0
End Function

Private Function ProcessWaitIndexCalls(ByRef Context As ProcessWaitContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim Context.CallKinds(0 To UBound(ContractNodes))
    ReDim Context.CallSlots(0 To UBound(ContractNodes))
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "process call index budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(Context.Calls.Nodes(CallSlot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
            FailureText = "process call identity is outside the accepted model": Return 0
        Context.CallSlots(NodeId) = CallSlot
        Context.CallKinds(NodeId) = ProcessWaitClassifyCall(Context, _
            CallSlot, WorkLeft, FailureText)
        If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Return 0
    Next CallSlot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Local PID storage and aliases
'' -------------------------------------------------------------------------

Private Function ProcessWaitLocalInteger(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As LongInt

    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 OrElse _
           .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
        Dim As LongInt SymbolId = .SymbolId
        With ContractSymbols(SymbolId)
            If .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               .OwnerId <> ProcedureId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               (.Attributes And CONTRACT_SYMBOL_ATTRIB_REF) <> 0 OrElse _
               (.DataTypeId And &H1E0) <> 0 Then Return 0
        End With
        Return SymbolId
    End With
End Function

Private Function ProcessWaitAliasBit(ByRef Context As ProcessWaitContext, _
    ByVal SymbolId As LongInt, ByVal AddMissing As Integer, _
    ByRef FailureText As String) As ULongInt

    If SymbolId < 1 Then Return 0
    For Slot As LongInt = 0 To Context.AliasCount - 1
        If Context.AliasSymbols(Slot) = SymbolId Then _
            Return CULngInt(1) Shl Slot
    Next Slot
    If AddMissing = 0 Then Return 0
    If Context.AliasCount >= PROCESS_WAIT_ALIAS_LIMIT Then
        FailureText = "process PID alias limit exceeded"
        Return 0
    End If
    Context.AliasSymbols(Context.AliasCount) = SymbolId
    Dim As ULongInt Result = CULngInt(1) Shl Context.AliasCount
    Context.AliasCount += 1
    Return Result
End Function

Private Function ProcessWaitAssignmentTarget(ByVal CallId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As LongInt

    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    Dim As LongInt ParentId = ContractNodes(CallId).ParentId
    If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
    With ContractNodes(ParentId)
        If .ClassId <> PROCESS_WAIT_ASSIGN_NODE OrElse .OperatorText <> "assign" OrElse _
           .RightId <> CallId Then Return 0
        Return ProcessWaitLocalInteger(.LeftId, ProcedureId, WorkLeft)
    End With
End Function

Private Function ProcessWaitArgument(ByVal CallId As LongInt, _
    ByVal Ordinal As LongInt, ByRef WorkLeft As LongInt) As LongInt

    Return MemorySizeArgument(CallId, Ordinal, WorkLeft)
End Function

Private Function ProcessWaitArgumentUsesAlias(ByVal CallId As LongInt, _
    ByVal ProcedureId As LongInt, ByVal Aliases As ULongInt, _
    ByRef Context As ProcessWaitContext, ByRef WorkLeft As LongInt) As Integer

    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    Dim As String AliasFailure
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
    Do While ArgumentId > 0 AndAlso ArgumentId <= UBound(ContractNodes)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt SymbolId = ProcessWaitLocalInteger( _
            ContractNodes(ArgumentId).LeftId, ProcedureId, WorkLeft)
        If SymbolId > 0 Then
            Dim As ULongInt BitValue = ProcessWaitAliasBit(Context, _
                SymbolId, 0, AliasFailure)
            If (Aliases And BitValue) <> 0 Then Return -1
        End If
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Statement effects and branch result partitions
'' -------------------------------------------------------------------------

Private Sub ProcessWaitApplyNode(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As ProcessWaitState, _
    ByRef Context As ProcessWaitContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0)

    If State.ResultMask = 0 OrElse WorkLeft < 0 OrElse Len(FailureText) > 0 Then Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        FailureText = "process statement depth limit exceeded": Exit Sub
    If SemanticFlowChargeWork(WorkLeft) = 0 Then _
        FailureText = "process statement budget exceeded": Exit Sub

    Dim As LongInt LeftId = ContractNodes(NodeId).LeftId
    Dim As LongInt RightId = ContractNodes(NodeId).RightId
    If LeftId > 0 Then ProcessWaitApplyNode LeftId, ProcedureId, State, _
        Context, WorkLeft, FailureText, Depth + 1
    If RightId > 0 Then ProcessWaitApplyNode RightId, ProcedureId, State, _
        Context, WorkLeft, FailureText, Depth + 1
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Exit Sub

    With ContractNodes(NodeId)
        If .ClassId = PROCESS_WAIT_ASSIGN_NODE AndAlso .OperatorText = "assign" Then
            Dim As LongInt SourceSymbol = ProcessWaitLocalInteger(.RightId, _
                ProcedureId, WorkLeft)
            Dim As LongInt TargetSymbol = ProcessWaitLocalInteger(.LeftId, _
                ProcedureId, WorkLeft)
            Dim As ULongInt SourceBit = ProcessWaitAliasBit(Context, _
                SourceSymbol, 0, FailureText)
            Dim As ULongInt TargetBit = ProcessWaitAliasBit(Context, _
                TargetSymbol, 0, FailureText)
            If (State.Aliases And SourceBit) <> 0 Then
                If TargetSymbol > 0 Then
                    TargetBit = ProcessWaitAliasBit(Context, TargetSymbol, -1, FailureText)
                    State.Aliases Or= TargetBit
                Else
                    '' Storing a PID outside a plain local transfers responsibility.
                    State.ResultMask And= Not PROCESS_WAIT_RESULT_PARENT
                End If
            ElseIf (State.Aliases And TargetBit) <> 0 Then
                State.Aliases And= Not TargetBit
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As UByte CallKind = Context.CallKinds(NodeId)
            If CallKind = PROCESS_WAIT_CALL_WAITPID Then
                Dim As LongInt PidNode = ProcessWaitArgument(NodeId, 0, WorkLeft)
                Dim As LongInt OptionNode = ProcessWaitArgument(NodeId, 2, WorkLeft)
                Dim As LongInt PidSymbol = ProcessWaitLocalInteger(PidNode, _
                    ProcedureId, WorkLeft)
                Dim As ULongInt PidBit = ProcessWaitAliasBit(Context, _
                    PidSymbol, 0, FailureText)
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                If (State.Aliases And PidBit) <> 0 AndAlso _
                   MemorySizeInteger(OptionNode, Magnitude, NegativeValue) AndAlso _
                   Magnitude = 0 Then
                    State.ResultMask And= Not PROCESS_WAIT_RESULT_PARENT
                End If
            ElseIf CallKind = PROCESS_WAIT_CALL_EXIT Then
                State.ResultMask And= Not PROCESS_WAIT_RESULT_PARENT
            ElseIf CallKind = PROCESS_WAIT_CALL_UNKNOWN Then
                If ProcessWaitArgumentUsesAlias(NodeId, ProcedureId, _
                   State.Aliases, Context, WorkLeft) Then
                    '' Match Clippy's false-positive policy: an unknown callee
                    '' receiving the PID may perform the wait on our behalf.
                    State.ResultMask And= Not PROCESS_WAIT_RESULT_PARENT
                End If
            End If
        End If
    End With
End Sub

Private Function ProcessWaitRelation(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByVal Aliases As ULongInt, _
    ByRef Context As ProcessWaitContext, ByRef OperationText As String, _
    ByRef WorkLeft As LongInt) As Integer

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As String AliasFailure
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           BooleanModelRelation(.OperatorText) = 0 Then Return 0
        Dim As LongInt LeftSymbol = ProcessWaitLocalInteger(.LeftId, _
            ProcedureId, WorkLeft)
        Dim As LongInt RightSymbol = ProcessWaitLocalInteger(.RightId, _
            ProcedureId, WorkLeft)
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If LeftSymbol > 0 AndAlso _
           (Aliases And ProcessWaitAliasBit(Context, LeftSymbol, 0, _
           AliasFailure)) <> 0 AndAlso _
           MemorySizeInteger(.RightId, Magnitude, NegativeValue) AndAlso _
           Magnitude = 0 Then
            OperationText = .OperatorText
            Return -1
        End If
        If RightSymbol > 0 AndAlso _
           (Aliases And ProcessWaitAliasBit(Context, RightSymbol, 0, _
           AliasFailure)) <> 0 AndAlso _
           MemorySizeInteger(.LeftId, Magnitude, NegativeValue) AndAlso _
           Magnitude = 0 Then
            OperationText = NumericReverseComparison(.OperatorText)
            Return (Len(OperationText) > 0)
        End If
    End With
    Return 0
End Function

Private Function ProcessWaitTruthMask(ByRef OperationText As String, _
    ByVal TruthValue As Integer) As UByte

    Dim As UByte Result
    For Category As Integer = 0 To 2
        Dim As LongInt ComparisonValue = Category - 1
        Dim As Integer IsTrue
        Select Case OperationText
        Case "equal": IsTrue = (ComparisonValue = 0)
        Case "not-equal": IsTrue = (ComparisonValue <> 0)
        Case "greater-than": IsTrue = (ComparisonValue > 0)
        Case "greater-or-equal": IsTrue = (ComparisonValue >= 0)
        Case "less-than": IsTrue = (ComparisonValue < 0)
        Case "less-or-equal": IsTrue = (ComparisonValue <= 0)
        Case Else: Return PROCESS_WAIT_RESULT_ALL
        End Select
        If IsTrue = TruthValue Then Result Or= CByte(1 Shl Category)
    Next Category
    Return Result
End Function

'' -------------------------------------------------------------------------
'' Bounded path analysis
'' -------------------------------------------------------------------------

Private Function ProcessWaitQueueState(ByVal BlockSlot As LongInt, _
    ByRef State As ProcessWaitState, ByRef Context As ProcessWaitContext, _
    ByRef FailureText As String) As Integer

    If State.ResultMask = 0 Then Return -1
    If BlockSlot < 1 OrElse BlockSlot > UBound(Context.Heads) Then _
        FailureText = "process flow target is outside its procedure": Return 0
    Dim As LongInt RowIndex = Context.Heads(BlockSlot), PathCount
    Do While RowIndex > 0
        PathCount += 1
        With Context.Cells(RowIndex).Value
            If .ResultMask = State.ResultMask AndAlso _
               .Aliases = State.Aliases Then Return -1
        End With
        RowIndex = Context.Cells(RowIndex).NextInBlock
    Loop
    If PathCount >= PROCESS_WAIT_PATH_LIMIT OrElse _
       Context.CellCount >= PROCESS_WAIT_CELL_LIMIT Then
        FailureText = "process path-state limit exceeded"
        Return 0
    End If
    Context.CellCount += 1
    With Context.Cells(Context.CellCount)
        .Value = State: .BlockSlot = BlockSlot
        .NextInBlock = Context.Heads(BlockSlot)
    End With
    Context.Heads(BlockSlot) = Context.CellCount
    Context.Queue(Context.QueueWrite) = Context.CellCount
    Context.QueueWrite += 1
    Return -1
End Function

Private Function ProcessWaitAnalyzeAcquisition(ByVal CallId As LongInt, _
    ByVal TargetSymbol As LongInt, ByRef Context As ProcessWaitContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
    If PhaseRow = 0 Then FailureText = "process acquisition has no compiler phase": Return 0
    Dim As SemanticFlowGraph Graph
    If SemanticFlowGraphBuildReachability(Context.Flow, _
       Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Return 0
    If Graph.HasUnknown Then Return 0
    Dim As LongInt ProcedureId = Graph.ProcedureIdentity
    Dim As LongInt OwnerStatement = Schema27Number(Schema27Find("OWN", _
        "node", LTrim(Str(CallId))), 3)
    Dim As LongInt AcquisitionSlot
    For Slot As LongInt = 1 To Graph.NodeCount
        If Graph.Nodes(Slot).StatementIdentity = OwnerStatement Then
            AcquisitionSlot = Slot
            Exit For
        End If
    Next Slot
    If AcquisitionSlot = 0 Then _
        FailureText = "process acquisition is absent from compiler flow": Return 0

    Context.AliasCount = 0: Context.CellCount = 0
    Context.QueueRead = 0: Context.QueueWrite = 0
    ReDim Context.Heads(0 To Graph.NodeCount)
    ReDim Context.Cells(0 To PROCESS_WAIT_CELL_LIMIT)
    ReDim Context.Queue(0 To PROCESS_WAIT_CELL_LIMIT - 1)
    Dim As String AliasFailure
    Dim As ULongInt InitialBit = ProcessWaitAliasBit(Context, _
        TargetSymbol, -1, AliasFailure)
    If Len(AliasFailure) Then FailureText = AliasFailure: Return 0
    Dim As ProcessWaitState InitialState
    InitialState.ResultMask = PROCESS_WAIT_RESULT_ALL
    InitialState.Aliases = InitialBit

    Dim As LongInt EdgeSlot = Graph.Nodes(AcquisitionSlot).FirstSuccessor
    Do While EdgeSlot > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "process acquisition edge budget exceeded": Return 0
        With Graph.Edges(EdgeSlot)
            If .TargetSlot = 0 Then
                If .TransferKind = SEMANTIC_FLOW_PROCEDURE_EXIT Then Return 1
            ElseIf ProcessWaitQueueState(.TargetSlot, InitialState, _
               Context, FailureText) = 0 Then
                Return 0
            End If
            EdgeSlot = .NextSuccessor
        End With
    Loop

    Do While Context.QueueRead < Context.QueueWrite
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "process flow budget exceeded": Return 0
        Dim As LongInt CellSlot = Context.Queue(Context.QueueRead)
        Context.QueueRead += 1
        Dim As LongInt BlockSlot = Context.Cells(CellSlot).BlockSlot
        Dim As ProcessWaitState State = Context.Cells(CellSlot).Value
        ProcessWaitApplyNode Graph.Nodes(BlockSlot).RootIdentity, _
            ProcedureId, State, Context, WorkLeft, FailureText
        If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Return 0
        If State.ResultMask = 0 Then Continue Do

        Dim As String RelationText
        Dim As Integer HasRelation = ProcessWaitRelation( _
            Graph.Nodes(BlockSlot).RootIdentity, ProcedureId, State.Aliases, _
            Context, RelationText, WorkLeft)
        EdgeSlot = Graph.Nodes(BlockSlot).FirstSuccessor
        Do While EdgeSlot > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then _
                FailureText = "process successor budget exceeded": Return 0
            Dim As ProcessWaitState NextState = State
            With Graph.Edges(EdgeSlot)
                If HasRelation Then
                    If .TransferKind = SEMANTIC_FLOW_CONDITIONAL Then
                        NextState.ResultMask And= ProcessWaitTruthMask(RelationText, -1)
                    ElseIf .TransferKind = SEMANTIC_FLOW_FALLTHROUGH Then
                        NextState.ResultMask And= ProcessWaitTruthMask(RelationText, 0)
                    End If
                End If
                If .TargetSlot = 0 Then
                    If .TransferKind = SEMANTIC_FLOW_PROCEDURE_EXIT AndAlso _
                       (NextState.ResultMask And PROCESS_WAIT_RESULT_PARENT) <> 0 Then Return 1
                ElseIf ProcessWaitQueueState(.TargetSlot, NextState, _
                   Context, FailureText) = 0 Then
                    Return 0
                End If
                EdgeSlot = .NextSuccessor
            End With
        Loop
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Atomic collection and publication
'' -------------------------------------------------------------------------

Sub RunProcessWaitChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(PROCESS_WAIT_RULE, PROCESS_WAIT_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: process-wait analysis requires complete compiler facts for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, _
           "statement-control-operations"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "source-assignment-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "source-call-bindings"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: process-wait inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As ProcessWaitContext Context
    Dim As LongInt WorkLeft = PROCESS_WAIT_WORK_LIMIT
    Dim As String FailureText
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Context.Flow, WorkLeft, FailureText) = 0 OrElse _
       ProcessWaitIndexCalls(Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "process-wait model is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As ProcessWaitFinding Findings(0 To PROCESS_WAIT_FINDING_LIMIT - 1)
    Dim As LongInt FindingCount
    For CallId As LongInt = 1 To UBound(Context.CallKinds)
        If Context.CallKinds(CallId) <> PROCESS_WAIT_CALL_FORK AndAlso _
           Context.CallKinds(CallId) <> PROCESS_WAIT_CALL_VFORK Then Continue For
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "process acquisition budget exceeded": Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
        Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
        Dim As LongInt TargetSymbol = ProcessWaitAssignmentTarget(CallId, _
            ProcedureId, WorkLeft)
        If TargetSymbol = 0 Then Continue For
        Dim As Integer Leaks = ProcessWaitAnalyzeAcquisition(CallId, _
            TargetSymbol, Context, WorkLeft, FailureText)
        If Len(FailureText) > 0 OrElse WorkLeft < 0 Then Exit For
        If Leaks <> 1 Then Continue For
        If FindingCount >= PROCESS_WAIT_FINDING_LIMIT Then _
            FailureText = "process finding limit exceeded": Exit For
        Dim As LongInt CallSlot = Context.CallSlots(CallId), LocationRow
        If SemanticCallMappedTargetLocation(Context.Calls, CallSlot, _
           LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then _
            FailureText = "process acquisition has no physical call site": Exit For
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If FileRow = 0 Then FailureText = "process acquisition source is unavailable": Exit For
        With Findings(FindingCount)
            .Path = Schema27Value(FileRow, 2)
            .LineNumber = Schema27Number(LocationRow, 5)
            .ColumnNumber = Schema27Number(LocationRow, 6) + 1
        End With
        FindingCount += 1
    Next CallId
    If Len(FailureText) > 0 OrElse WorkLeft < 0 Then
        If Len(FailureText) = 0 Then FailureText = "process-wait work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As String MessageText = _
        "compiler-bound POSIX child can reach procedure exit without waitpid on every parent path."
    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                PROCESS_WAIT_RULE, MessageText, PROCESS_WAIT_CATEGORY
        End With
    Next Slot
End Sub

#EndIf
'' end of fb_linter_process_wait_rules.bi
