' Project: fb-linter API contract checks
' File: fb_linter_nonnull_param.bi
' Purpose: Detect a ByRef call that forms a reference through a null pointer.
' Responsibilities: Match exact formals, follow local pointer flow and report arguments.
' This file intentionally does NOT infer non-null contracts from names, API lists
' or source spelling, and it does not duplicate ordinary ByVal dereference checks.
'
' FreeBASIC lowers a ByRef actual to the address supplied to the callee. An
' ordinary variable therefore appears as an address-of node, while *pointer
' supplies the pointer value itself. This rule follows that compiler-owned
' address and reports only when every reachable value at the call is null.
#Ifndef FB_LINTER_NONNULL_PARAM_BI
#Define FB_LINTER_NONNULL_PARAM_BI

Const NONNULL_PARAM_RULE_ID As String = "FBL-API-035"

Const NONNULL_PARAM_NULL As Integer = 1
Const NONNULL_PARAM_NONNULL As Integer = 2
Const NONNULL_PARAM_UNKNOWN As Integer = 3
Const NONNULL_PARAM_ARGUMENT_NODE As LongInt = 22

Type NonNullParamContext
    Blocks(Any) As CompilerControlBlock
    BlockCount As LongInt
    EvaluationHeads(Any) As LongInt
    NextEvaluationEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
    UnknownPhases(Any) As UByte
    UnsafePhases(Any) As UByte
    SymbolPhases(Any) As LongInt
    DirectPhases(Any) As UByte
    SiteSymbols(Any) As LongInt
    SiteExpressions(Any) As LongInt
    Findings(Any) As UByte
End Type

' -------------------------------------------------------------------------
' Exact ByRef call sites
' -------------------------------------------------------------------------

Private Function NonNullParamCall(ByVal ArgumentId As LongInt) As LongInt
    Dim As LongInt NodeId = ContractNodes(ArgumentId).ParentId
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
             ContractNodes(NodeId).ClassId = NONNULL_PARAM_ARGUMENT_NODE
        NodeId = ContractNodes(NodeId).ParentId
        Depth += 1
        If Depth > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then Return 0
    Loop
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       (ContractNodes(NodeId).CallKind <> "direct" AndAlso _
        ContractNodes(NodeId).CallKind <> "virtual") Then Return 0
    Return NodeId
End Function

Private Function NonNullParamFormal(ByVal CallId As LongInt, _
    ByVal ArgumentId As LongInt, ByRef OrdinalOut As LongInt) As Integer
    OrdinalOut = -1
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    Dim As LongInt ParameterId = ContractNodes(ArgumentId).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
       ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt Visited
    Do While ParameterIndex >= 0 AndAlso ParameterIndex < ContractParameterCount
        Visited += 1
        If Visited > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then Return 0
        With ContractParameters(ParameterIndex)
            If .SymbolId = ParameterId Then
                If .Ordinal < 0 OrElse .ModeText <> "byref" OrElse _
                   .DescriptorRank <> 0 Then Return 0
                OrdinalOut = .Ordinal
                Return -1
            End If
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    Return 0
End Function

Private Function NonNullParamIndexSites(ByRef Context As NonNullParamContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.SymbolPhases(0 To UBound(ContractSymbols))
    ReDim Context.DirectPhases(0 To Schema27RowCount)
    ReDim Context.SiteSymbols(0 To UBound(ContractNodes))
    ReDim Context.SiteExpressions(0 To UBound(ContractNodes))
    ReDim Context.Findings(0 To Schema27RowCount)
    For ArgumentId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractNodes(ArgumentId).ClassId <> NONNULL_PARAM_ARGUMENT_NODE Then _
            Continue For
        Dim As LongInt CallId = NonNullParamCall(ArgumentId)
        Dim As LongInt FormalOrdinal
        If CallId = 0 OrElse _
           NonNullParamFormal(CallId, ArgumentId, FormalOrdinal) = 0 Then _
            Continue For
        Dim As SemanticExpressionFact ArgumentFact
        If SemanticCallArgumentInput(ArgumentId, ArgumentFact) = 0 Then
            ' Virtual signatures expose the implicit receiver as their first
            ' ByRef argument. Generated operators also use ByRef internally.
            ' Neither is a written actual argument for this source rule.
            If ContractNodes(CallId).CallKind = "virtual" AndAlso _
               FormalOrdinal = 0 Then Continue For
            Dim As LongInt BindingRow = Schema27Find("H", "node", _
                LTrim(Str(CallId)), "binding")
            If BindingRow = 0 OrElse _
               Schema27Value(BindingRow, 5) <> "source-binding" Then _
                Continue For
            FailureText = "source ByRef call argument receipt is unavailable"
            Return 0
        End If
        If ArgumentFact.RowIndex < 1 OrElse _
           ArgumentFact.RowIndex > Schema27RowCount Then
            FailureText = "ByRef call argument expression is out of range"
            Return 0
        End If
        Dim As LongInt PhaseRow = MemorySemanticPhase(ArgumentId)
        If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount OrElse _
           Schema27Number(PhaseRow, 4) <> 1 Then
            FailureText = "ByRef call argument has no executable phase"
            Return 0
        End If
        Dim As LongInt ActualId = MemorySemanticUnwrap( _
            ContractNodes(ArgumentId).LeftId, WorkLeft)
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = PointerFlowVariable(ActualId, WorkLeft)
        If SymbolId > 0 Then
            If Context.SymbolPhases(SymbolId) <> 0 AndAlso _
               Context.SymbolPhases(SymbolId) <> PhaseRow Then
                FailureText = "ByRef pointer value crosses procedure phases"
                Return 0
            End If
            Context.SymbolPhases(SymbolId) = PhaseRow
            Context.SiteSymbols(ArgumentId) = SymbolId
        ElseIf PointerFlowZero(ActualId, WorkLeft) Then
            Context.DirectPhases(PhaseRow) = 1
            Context.SiteSymbols(ArgumentId) = -1
        Else
            ' Address-of storage is non-null. Calls, fields, indexes and other
            ' values are unknown without a relational address proof.
            Continue For
        End If
        Context.SiteExpressions(ArgumentId) = ArgumentFact.RowIndex
    Next ArgumentId
    If WorkLeft < 0 Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Local pointer value flow
' -------------------------------------------------------------------------

Private Function NonNullParamEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As Integer, _
    ByRef Context As NonNullParamContext, ByRef TrueStates As Integer, _
    ByRef FalseStates As Integer, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As Integer
    TrueStates = Incoming: FalseStates = Incoming
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       Incoming = 0 Then Return Incoming
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    Dim As Integer State = Incoming
    Dim As Integer ChildTrue, ChildFalse, LeftTrue, LeftFalse
    Dim As Integer RightTrue, RightFalse
    Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
    Dim As LongInt ChildId, ConditionId, TrueId, FalseId
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            ChildId = Schema27Number(EdgeRow, 2)
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = ChildId
            Case "true": TrueId = ChildId
            Case "false": FalseId = ChildId
            End Select
            EdgeRow = Context.NextEvaluationEdges(EdgeRow)
        Loop
        State = NonNullParamEvaluate(ConditionId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As Integer TrueInput = State, FalseInput = State
        If ConditionId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
               ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As Integer TrueOutput = NonNullParamEvaluate(TrueId, SymbolId, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As Integer FalseOutput = NonNullParamEvaluate(FalseId, SymbolId, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue
        FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = NonNullParamEvaluate(ChildId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        End If
        If ChildId = ContractNodes(NodeId).RightId Then
            RightTrue = ChildTrue: RightFalse = ChildFalse
        End If
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop
    Dim As LongInt SiteExpression = Context.SiteExpressions(NodeId)
    If Publish AndAlso SiteExpression > 0 Then
        If Context.SiteSymbols(NodeId) = -1 OrElse _
           (Context.SiteSymbols(NodeId) = SymbolId AndAlso _
            (State And NONNULL_PARAM_NULL) <> 0 AndAlso _
            (State And NONNULL_PARAM_NONNULL) = 0) Then
            Context.Findings(SiteExpression) = 1
        End If
    End If
    If SymbolId > 0 Then
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
                Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                If PointerFlowVariable(ValueId, WorkLeft) = SymbolId Then
                    ' A direct self-copy preserves the path state.
                ElseIf MemorySizeInteger(ValueId, Magnitude, NegativeValue) Then
                    State = IIf(Magnitude = 0, NONNULL_PARAM_NULL, _
                        NONNULL_PARAM_NONNULL)
                ElseIf ValueId > 0 AndAlso _
                       ContractNodes(ValueId).ClassId = _
                           FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                    State = NONNULL_PARAM_NONNULL
                Else
                    State = NONNULL_PARAM_UNKNOWN
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
                Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
                If DestinationId > 0 AndAlso _
                   ContractNodes(DestinationId).ClassId = _
                       FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   PointerFlowVariable(ContractNodes(DestinationId).LeftId, _
                       WorkLeft) = SymbolId Then
                    State = NONNULL_PARAM_UNKNOWN
                    Dim As ULongInt Bytes
                    Dim As Integer ByteNegative
                    If .IsZeroFill AndAlso .FillByte = 0 AndAlso _
                       ((.MemoryBytes = ContractSymbols(SymbolId).ElementBytes) OrElse _
                        (MemorySizeInteger(.RightId, Bytes, ByteNegative) AndAlso _
                         ByteNegative = 0 AndAlso _
                         Bytes = ContractSymbols(SymbolId).ElementBytes)) Then _
                        State = NONNULL_PARAM_NULL
                End If
            ElseIf MemoryRawOperation(NodeId) > 0 Then
                Dim As LongInt DestinationId = MemorySemanticUnwrap( _
                    MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
                If DestinationId > 0 AndAlso _
                   ContractNodes(DestinationId).ClassId = _
                       FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   PointerFlowVariable(ContractNodes(DestinationId).LeftId, _
                       WorkLeft) = SymbolId Then
                    State = NONNULL_PARAM_UNKNOWN
                    Dim As ULongInt Bytes
                    Dim As Integer ByteNegative
                    If MemoryRawOperation(NodeId) <= 2 AndAlso _
                       PointerFlowZero(MemorySizeArgument(NodeId, 1, WorkLeft), _
                           WorkLeft) AndAlso _
                       MemorySizeInteger(MemorySizeArgument(NodeId, 2, WorkLeft), _
                           Bytes, ByteNegative) AndAlso ByteNegative = 0 AndAlso _
                       Bytes = ContractSymbols(SymbolId).ElementBytes Then _
                        State = NONNULL_PARAM_NULL
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   PointerFlowVariable(.LeftId, WorkLeft) = SymbolId AndAlso _
                   PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then
                State = NONNULL_PARAM_UNKNOWN
            End If
            TrueStates = State: FalseStates = State
            Dim As Integer Guard = PointerFlowGuard(NodeId, SymbolId, WorkLeft)
            If Guard <> 0 Then
                TrueStates = State And IIf(Guard = 1, NONNULL_PARAM_NULL, _
                    NONNULL_PARAM_NONNULL)
                FalseStates = State And IIf(Guard = 1, NONNULL_PARAM_NONNULL, _
                    NONNULL_PARAM_NULL)
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
                   PointerFlowZero(.RightId, WorkLeft) AndAlso _
                   (.OperatorText = "equal" OrElse _
                    .OperatorText = "not-equal") Then
                TrueStates = IIf(.OperatorText = "equal", LeftFalse, LeftTrue)
                FalseStates = IIf(.OperatorText = "equal", LeftTrue, LeftFalse)
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                If PointerFlowVariable(.LeftId, WorkLeft) <> SymbolId Then
                    TrueStates = RightTrue: FalseStates = RightFalse
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
                TrueStates = LeftTrue: FalseStates = LeftFalse
            End If
        End With
    End If
    Return State
End Function

Private Sub NonNullParamAnalyzePhase(ByVal PhaseRow As LongInt, _
    ByVal SymbolId As LongInt, ByVal EntryState As Integer, _
    ByRef Context As NonNullParamContext, ByRef WorkLeft As LongInt)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount Then Exit Sub
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Context.Incoming(EntrySlot) = EntryState
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Dim As Integer State, TrueStates, FalseStates, EdgeState, Joined
    Dim As LongInt TargetSlot, NodeId, EdgeRow
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        State = NonNullParamEvaluate(NodeId, SymbolId, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, _
            WorkLeft, 0)
        If Context.Blocks(Slot).Terminates Then Continue Do
        EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            TargetSlot = Schema27Rows(EdgeRow).WorkValue
            EdgeState = State
            If ContractNodes(NodeId).BranchTargetId > 0 Then
                If Schema27Value(EdgeRow, 4) = "conditional-label" Then _
                    EdgeState = TrueStates
                If Schema27Value(EdgeRow, 4) = "fallthrough" Then _
                    EdgeState = FalseStates
            End If
            If TargetSlot > 0 Then
                Joined = Context.Incoming(TargetSlot) Or EdgeState
                If Joined <> Context.Incoming(TargetSlot) Then
                    Context.Incoming(TargetSlot) = Joined
                    If Context.Queued(TargetSlot) = 0 Then
                        If QueueCount > Context.BlockCount Then
                            WorkLeft = -1
                            Exit Do
                        End If
                        Context.Queue(WriteIndex) = TargetSlot
                        WriteIndex = (WriteIndex + 1) Mod _
                            (Context.BlockCount + 1)
                        QueueCount += 1: Context.Queued(TargetSlot) = 1
                    End If
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then Exit Sub
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) <> 0 Then
            NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            State = NonNullParamEvaluate(NodeId, SymbolId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

' -------------------------------------------------------------------------
' Bounded orchestration and atomic publication
' -------------------------------------------------------------------------

Private Function NonNullParamIndex(ByRef Context As NonNullParamContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then Return 0
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - _
        (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        FailureText = "ByRef call reachability is incomplete"
        Return 0
    End If
    ReDim Context.EvaluationHeads(0 To UBound(ContractNodes))
    ReDim Context.NextEvaluationEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)
    ReDim Context.Incoming(0 To Context.BlockCount)
    ReDim Context.Queued(0 To Context.BlockCount)
    ReDim Context.Queue(0 To Context.BlockCount)
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), Context.BlockCount, _
        Context.EvaluationHeads(), Tails(), Context.NextEvaluationEdges(), _
        Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If Context.Blocks(Slot).HasOpaqueFlow OrElse _
           Context.Blocks(Slot).HasEmbeddedAssembly Then _
            Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|" + _
               "subroutine-return|") <> 0 Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    If WorkLeft < 0 Then
        FailureText = "ByRef call flow index budget exceeded"
        Return 0
    End If
    If NonNullParamIndexSites(Context, WorkLeft, FailureText) = 0 Then Return 0
    For PhaseRow As LongInt = 1 To UBound(Context.DirectPhases)
        If Context.DirectPhases(PhaseRow) AndAlso _
           (Context.UnknownPhases(PhaseRow) OrElse _
            Context.UnsafePhases(PhaseRow)) Then
            FailureText = "ByRef call path is opaque"
            Return 0
        End If
    Next PhaseRow
    For SymbolId As LongInt = 1 To UBound(Context.SymbolPhases)
        Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
        If PhaseRow > 0 AndAlso _
           (Context.UnknownPhases(PhaseRow) OrElse _
            Context.UnsafePhases(PhaseRow)) Then
            FailureText = "ByRef pointer path is opaque"
            Return 0
        End If
    Next SymbolId
    Return -1
End Function

Private Sub NonNullParamPublish(ByRef RootPath As String, _
    ByRef Context As NonNullParamContext)
    For ExpressionRow As LongInt = 1 To UBound(Context.Findings)
        If Context.Findings(ExpressionRow) Then _
            NumericSemanticReport RootPath, ExpressionRow, 0, _
                NONNULL_PARAM_RULE_ID, _
                "compiler control flow proves this ByRef argument forms a reference through a null pointer.", _
                "api"
    Next ExpressionRow
End Sub

Sub RunNonNullParamChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse _
       Options.SemanticAnalysis = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse _
       RuleIsEnabled(NONNULL_PARAM_RULE_ID, "api") = 0 Then Exit Sub
    Dim As NonNullParamContext Context
    Dim As LongInt WorkLeft
    Dim As String FailureText
    If NonNullParamIndex(Context, RootPath, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For PhaseRow As LongInt = 1 To UBound(Context.DirectPhases)
        If Context.DirectPhases(PhaseRow) Then _
            NonNullParamAnalyzePhase PhaseRow, 0, NONNULL_PARAM_NONNULL, _
                Context, WorkLeft
    Next PhaseRow
    For SymbolId As LongInt = 1 To UBound(Context.SymbolPhases)
        If Context.SymbolPhases(SymbolId) > 0 Then _
            NonNullParamAnalyzePhase Context.SymbolPhases(SymbolId), SymbolId, _
                NONNULL_PARAM_UNKNOWN, Context, WorkLeft
    Next SymbolId
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: ByRef pointer flow budget exceeded for " + RootPath
        Exit Sub
    End If
    NonNullParamPublish RootPath, Context
End Sub

#EndIf
' end of fb_linter_nonnull_param.bi
