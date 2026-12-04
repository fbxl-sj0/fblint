' Project: fb-linter
' File: fb_linter_string_borrow_rules.bi
' Purpose: Review character-buffer borrows after observed descriptor mutation.
' Responsibilities: Local owners, scalar aliases, native writes, control flow and reacquisition.
' This file intentionally does NOT infer interprocedural effects, heap ownership or
' aggregate-field aliases.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_BORROW_RULES_BI
#Define FB_LINTER_STRING_BORROW_RULES_BI

' Alternatives remain separate at joins. A borrow can be absent, valid or
' invalidated on a reachable path. Reacquisition replaces the old history.
Const STRING_BORROW_ABSENT As Integer = 1
Const STRING_BORROW_VALID As Integer = 2
Const STRING_BORROW_INVALID As Integer = 4

#Ifdef FBLINT_STRING_BORROW_TEST_STATE_CELL_LIMIT
#If FBLINT_STRING_BORROW_TEST_STATE_CELL_LIMIT < 1
#Error FBLINT_STRING_BORROW_TEST_STATE_CELL_LIMIT must be positive
#EndIf
Const STRING_BORROW_STATE_CELL_LIMIT As LongInt = _
    FBLINT_STRING_BORROW_TEST_STATE_CELL_LIMIT
#Else
Const STRING_BORROW_STATE_CELL_LIMIT As LongInt = 262144
#EndIf
Const STRING_BORROW_WORK_LIMIT As LongInt = _
    32 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

Type StringBorrowAliasContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    NodeOwners(Any) As LongInt
    Reads(Any) As UByte
    CandidatePhases(Any) As LongInt
    CandidateUnstable(Any) As UByte
    OwnerPhases(Any) As LongInt
    OwnerEscaped(Any) As UByte
End Type

' -------------------------------------------------------------------------
' Parsed reads that survive character-buffer lowering
' -------------------------------------------------------------------------

Sub StringBorrowReadIndex(Unevaluated() As UByte, Reads() As UByte, ByRef WorkLeft As LongInt)
    Dim As UByte Inputs()
    ReDim Inputs(0 To UBound(Unevaluated))
    ReDim Reads(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           (Schema27Value(RowIndex, 3) = "pointer-dereference-operand" OrElse Schema27Value(RowIndex, 3) = "pointer-index-operand") Then
            If Unevaluated(Schema27Number(RowIndex, 2)) = 0 Then Inputs(Schema27Number(RowIndex, 4)) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' PRINT *zstringPointer can consume the dereference while retaining its
    ' pointer input as a runtime argument. The parser receipt preserves that
    ' read; surviving DEREF nodes alone would miss this common operation.
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            If Inputs(Schema27Number(RowIndex, 4)) Then Reads(Schema27Number(RowIndex, 2)) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' -------------------------------------------------------------------------
' Ordered effects and conditional alternatives
' -------------------------------------------------------------------------

Function StringBorrowPointer(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt PointerId = PointerFlowPointeeBase(NodeId, WorkLeft)
    If PointerId = 0 Then PointerId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
    Return PointerId
End Function

Sub StringBorrowConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As StringBorrowAliasContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, ByRef ResultId As LongInt, _
    ByRef WorkLeft As LongInt)
    ConditionId = 0: TrueId = 0: FalseId = 0: ResultId = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.Heads) Then WorkLeft = -1: Exit Sub
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then WorkLeft = -1: Exit Sub
        Select Case Schema27Value(EdgeRow, 4)
        Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        Case "result": ResultId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
End Sub

Function StringBorrowExpressionState(ByVal NodeId As LongInt, ByVal OwnerId As LongInt, _
    CandidateSlots() As LongInt, State() As UByte, _
    ByRef Context As StringBorrowAliasContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As UByte
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
    Dim As LongInt ExpressionOwner = _
        StringStorageBorrowBase(NodeId, Context.NodeOwners(), WorkLeft)
    If ExpressionOwner <> 0 Then
        If ExpressionOwner = OwnerId Then Return STRING_BORROW_VALID
        Return STRING_BORROW_ABSENT
    End If
    Dim As LongInt PointerId = StringBorrowPointer(NodeId, WorkLeft)
    If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) Then
        Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
        If CandidateSlot > 0 AndAlso CandidateSlot <= UBound(State) Then Return State(CandidateSlot)
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId, ResultId
        StringBorrowConditionalChildren NodeId, Context, ConditionId, TrueId, FalseId, _
            ResultId, WorkLeft
        If ResultId < 1 Then WorkLeft = -1: Return 0
        Return StringBorrowExpressionState(ResultId, OwnerId, CandidateSlots(), State(), _
            Context, WorkLeft, Depth + 1)
    End If
    Return STRING_BORROW_ABSENT
End Function

Sub StringBorrowCopyState(Source() As UByte, Target() As UByte, _
    ByVal CandidateCount As LongInt, ByRef WorkLeft As LongInt)
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Target(CandidateSlot) = Source(CandidateSlot)
    Next CandidateSlot
End Sub

Sub StringBorrowEvaluate(ByVal NodeId As LongInt, ByVal OwnerId As LongInt, _
    CandidateSlots() As LongInt, ByVal CandidateCount As LongInt, _
    State() As UByte, Findings() As UByte, ByRef Context As StringBorrowAliasContext, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId, ResultId
        StringBorrowConditionalChildren NodeId, Context, ConditionId, TrueId, FalseId, _
            ResultId, WorkLeft
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then WorkLeft = -1: Exit Sub
        StringBorrowEvaluate ConditionId, OwnerId, CandidateSlots(), CandidateCount, _
            State(), Findings(), Context, WorkLeft, Publish, Depth + 1
        Dim As UByte TrueState(), FalseState()
        ReDim TrueState(0 To CandidateCount): ReDim FalseState(0 To CandidateCount)
        StringBorrowCopyState State(), TrueState(), CandidateCount, WorkLeft
        StringBorrowCopyState State(), FalseState(), CandidateCount, WorkLeft
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue, ArmMask = 3
        If MemorySizeInteger(ConditionId, Magnitude, NegativeValue) Then _
            ArmMask = IIf(Magnitude = 0, 2, 1)
        If ArmMask And 1 Then _
            StringBorrowEvaluate TrueId, OwnerId, CandidateSlots(), CandidateCount, _
                TrueState(), Findings(), Context, WorkLeft, Publish, Depth + 1
        If ArmMask And 2 Then _
            StringBorrowEvaluate FalseId, OwnerId, CandidateSlots(), CandidateCount, _
                FalseState(), Findings(), Context, WorkLeft, Publish, Depth + 1
        For CandidateSlot As LongInt = 1 To CandidateCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            If ArmMask = 1 Then
                State(CandidateSlot) = TrueState(CandidateSlot)
            ElseIf ArmMask = 2 Then
                State(CandidateSlot) = FalseState(CandidateSlot)
            Else
                State(CandidateSlot) = TrueState(CandidateSlot) Or FalseState(CandidateSlot)
            End If
        Next CandidateSlot
        Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then WorkLeft = -1: Exit Sub
        StringBorrowEvaluate Schema27Number(EdgeRow, 2), OwnerId, CandidateSlots(), _
            CandidateCount, State(), Findings(), Context, WorkLeft, Publish, Depth + 1
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    With ContractNodes(NodeId)
        Dim As LongInt PointerId
        If Context.Reads(NodeId) Then
            PointerId = StringBorrowPointer(NodeId, WorkLeft)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
            PointerId = StringBorrowPointer(.LeftId, WorkLeft)
        End If
        If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) Then
            Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
            If CandidateSlot > 0 AndAlso Publish AndAlso _
               (State(CandidateSlot) And STRING_BORROW_INVALID) Then Findings(NodeId) = 1
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            PointerId = PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) Then
                Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
                If CandidateSlot > 0 Then _
                    State(CandidateSlot) = StringBorrowExpressionState(.RightId, OwnerId, _
                        CandidateSlots(), State(), Context, WorkLeft)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            PointerId = PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) Then
                Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
                If CandidateSlot > 0 Then State(CandidateSlot) = STRING_BORROW_ABSENT
            End If
        ElseIf .ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT Then
            Dim As LongInt CallId = .ParentId
            Do While CallId > 0 AndAlso CallId <= UBound(ContractNodes) AndAlso _
                     ContractNodes(CallId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Sub
                CallId = ContractNodes(CallId).ParentId
            Loop
            PointerId = PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) AndAlso _
               MemorySemanticByValue(NodeId, CallId, WorkLeft) = 0 Then
                Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
                If CandidateSlot > 0 Then State(CandidateSlot) = STRING_BORROW_ABSENT
            End If
        Else
            Dim As Integer RuntimeKind = StringStorageRuntime(NodeId)
            If RuntimeKind = 1 OrElse RuntimeKind = 2 Then
                Dim As Integer MutatesOwner = _
                    (StringStorageDescriptor(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft) = OwnerId)
                If RuntimeKind = 2 Then _
                    MutatesOwner Or= (StringStorageDescriptor( _
                        MemorySizeArgument(NodeId, 3, WorkLeft), WorkLeft) = OwnerId)
                If MutatesOwner Then
                    For CandidateSlot As LongInt = 1 To CandidateCount
                        WorkLeft -= 1
                        If WorkLeft < 0 Then Exit Sub
                        Dim As UByte CandidateState = State(CandidateSlot)
                        State(CandidateSlot) = CandidateState And STRING_BORROW_ABSENT
                        If CandidateState And (STRING_BORROW_VALID Or STRING_BORROW_INVALID) Then _
                            State(CandidateSlot) Or= STRING_BORROW_INVALID
                    Next CandidateSlot
                End If
            End If
        End If
    End With
End Sub

' -------------------------------------------------------------------------
' Stable local owners and monotone propagation
' -------------------------------------------------------------------------

' Storage IDs are compiler identities; zero is the empty-link sentinel.
' An owner or pointer that crosses an opaque writable interface is excluded
' instead of assigning effects that the current semantic model did not observe.
Sub StringBorrowMarkOwner(ByVal OwnerId As LongInt, ByVal PhaseRow As LongInt, _
    ByRef Context As StringBorrowAliasContext)
    If OwnerId < 1 OrElse OwnerId > UBound(Context.OwnerPhases) OrElse PhaseRow < 1 Then Exit Sub
    If Context.OwnerPhases(OwnerId) = 0 Then
        Context.OwnerPhases(OwnerId) = PhaseRow
    ElseIf Context.OwnerPhases(OwnerId) <> PhaseRow Then
        Context.OwnerEscaped(OwnerId) = 1
    End If
End Sub

Sub StringBorrowCollectOwners(ByVal NodeId As LongInt, ByVal PhaseRow As LongInt, _
    ByRef Context As StringBorrowAliasContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
    Dim As LongInt OwnerId = _
        StringStorageBorrowBase(NodeId, Context.NodeOwners(), WorkLeft)
    If OwnerId > 0 Then
        StringBorrowMarkOwner OwnerId, PhaseRow, Context
        Exit Sub
    End If
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As LongInt ConditionId, TrueId, FalseId, ResultId
            StringBorrowConditionalChildren NodeId, Context, ConditionId, TrueId, FalseId, _
                ResultId, WorkLeft
            If TrueId < 1 OrElse FalseId < 1 Then WorkLeft = -1: Exit Sub
            StringBorrowCollectOwners TrueId, PhaseRow, Context, WorkLeft, Depth + 1
            StringBorrowCollectOwners FalseId, PhaseRow, Context, WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            StringBorrowCollectOwners .RightId, PhaseRow, Context, WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            StringBorrowCollectOwners .LeftId, PhaseRow, Context, WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               (.DataTypeId And &H1E0) <> 0 AndAlso _
               (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
            If .LeftId > 0 AndAlso (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then _
                StringBorrowCollectOwners .LeftId, PhaseRow, Context, WorkLeft, Depth + 1
            If .OperatorText = "add" AndAlso .RightId > 0 AndAlso _
               (ContractNodes(.RightId).DataTypeId And &H1E0) <> 0 Then _
                StringBorrowCollectOwners .RightId, PhaseRow, Context, WorkLeft, Depth + 1
        End If
    End With
End Sub

Function StringBorrowIndexAliases(ByRef Context As StringBorrowAliasContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.CandidatePhases(0 To UBound(ContractSymbols))
    ReDim Context.CandidateUnstable(0 To UBound(ContractSymbols))
    ReDim Context.OwnerPhases(0 To UBound(ContractSymbols))
    ReDim Context.OwnerEscaped(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt SymbolId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
                If SymbolId > 0 Then
                    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                    If PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then
                        If Context.CandidatePhases(SymbolId) = 0 Then
                            Context.CandidatePhases(SymbolId) = PhaseRow
                        ElseIf Context.CandidatePhases(SymbolId) <> PhaseRow Then
                            Context.CandidateUnstable(SymbolId) = 1
                        End If
                    End If
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                If .LeftId > 0 AndAlso .LeftId <= UBound(ContractNodes) AndAlso _
                   (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then
                    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                    If PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then _
                        StringBorrowCollectOwners .RightId, PhaseRow, Context, WorkLeft
                End If
            ElseIf .ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT Then
                Dim As LongInt CallId = .ParentId
                Do While CallId > 0 AndAlso CallId <= UBound(ContractNodes) AndAlso _
                         ContractNodes(CallId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Return 0
                    CallId = ContractNodes(CallId).ParentId
                Loop
                Dim As LongInt OwnerId = StringStorageDescriptor(.LeftId, WorkLeft)
                If OwnerId > 0 AndAlso StringStorageRuntime(CallId) = 0 Then
                    Dim As LongInt ParameterId = .SymbolId
                    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
                       (ContractSymbols(ParameterId).DataTypeId And &H200) = 0 Then _
                        Context.OwnerEscaped(OwnerId) = 1
                End If
            End If
        End With
        If WorkLeft < 0 Then Return 0
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded graph propagation
' -------------------------------------------------------------------------

Function StringBorrowAnalyzeOwner(ByVal OwnerId As LongInt, _
    ByVal BlockCount As LongInt, Findings() As UByte, _
    ByRef Context As StringBorrowAliasContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt PhaseRow = Context.OwnerPhases(OwnerId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.UnknownPhases) OrElse _
       Context.UnknownPhases(PhaseRow) Then Return -1
    Dim As LongInt CandidateSlots()
    ReDim CandidateSlots(0 To UBound(Context.CandidatePhases))
    Dim As LongInt CandidateCount
    For SymbolId As LongInt = 1 To UBound(Context.CandidatePhases)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "string borrow work budget exceeded": Return 0
        If Context.CandidatePhases(SymbolId) = PhaseRow AndAlso _
           Context.CandidateUnstable(SymbolId) = 0 Then
            CandidateCount += 1
            CandidateSlots(SymbolId) = CandidateCount
        End If
    Next SymbolId
    If CandidateCount = 0 Then Return -1
    Dim As LongInt BlockLocal(), PhaseBlockCount
    ReDim BlockLocal(0 To BlockCount)
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot > BlockCount Then _
            FailureText = "string borrow block index is incomplete": Return 0
        PhaseBlockCount += 1
        BlockLocal(Slot) = PhaseBlockCount
        Slot = Context.NextBlocks(Slot)
    Loop
    If PhaseBlockCount = 0 Then Return -1
    Dim As LongInt Stride = CandidateCount + 1
    If Stride > STRING_BORROW_STATE_CELL_LIMIT \ (PhaseBlockCount + 1) Then
        FailureText = "string borrow phase exceeds its state memory limit"
        Return 0
    End If
    Dim As LongInt StateCellCount = Stride * (PhaseBlockCount + 1)
    Dim As UByte Incoming(), State(), Seen(), Queued()
    Dim As LongInt Queue()
    ReDim Incoming(0 To StateCellCount - 1)
    ReDim State(0 To CandidateCount)
    ReDim Seen(0 To BlockCount)
    ReDim Queued(0 To BlockCount)
    ReDim Queue(0 To PhaseBlockCount)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > BlockCount OrElse BlockLocal(EntrySlot) = 0 Then
        FailureText = "string borrow entry block is incomplete"
        Return 0
    End If
    If Context.Reachable(EntrySlot) = 0 Then Return -1
    Dim As LongInt EntryBase = BlockLocal(EntrySlot) * Stride
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "string borrow work budget exceeded": Return 0
        Incoming(EntryBase + CandidateSlot) = STRING_BORROW_ABSENT
    Next CandidateSlot
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Queue(0) = EntrySlot: Queued(EntrySlot) = 1: Seen(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (PhaseBlockCount + 1)
        QueueCount -= 1: Queued(Slot) = 0
        Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
        For CandidateSlot As LongInt = 1 To CandidateCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            State(CandidateSlot) = Incoming(IncomingBase + CandidateSlot)
        Next CandidateSlot
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        StringBorrowEvaluate NodeId, OwnerId, CandidateSlots(), CandidateCount, _
            State(), Findings(), Context, WorkLeft, 0
        If WorkLeft < 0 OrElse Context.Blocks(Slot).Terminates Then Continue Do
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso TargetSlot <= BlockCount AndAlso _
               Context.Blocks(TargetSlot).PhaseRow = PhaseRow AndAlso _
               Context.Reachable(TargetSlot) <> 0 Then
                If BlockLocal(TargetSlot) = 0 Then _
                    FailureText = "string borrow successor block is incomplete": Return 0
                Dim As LongInt TargetBase = BlockLocal(TargetSlot) * Stride
                Dim As Integer Changed = (Seen(TargetSlot) = 0)
                For CandidateSlot As LongInt = 1 To CandidateCount
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit For
                    Dim As UByte Joined = Incoming(TargetBase + CandidateSlot) Or State(CandidateSlot)
                    If Joined <> Incoming(TargetBase + CandidateSlot) Then
                        Incoming(TargetBase + CandidateSlot) = Joined
                        Changed = -1
                    End If
                Next CandidateSlot
                If WorkLeft < 0 Then Exit Do
                Seen(TargetSlot) = 1
                If Changed AndAlso Queued(TargetSlot) = 0 Then
                    If QueueCount >= PhaseBlockCount Then _
                        FailureText = "string borrow work queue overflow": Return 0
                    Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod (PhaseBlockCount + 1)
                    QueueCount += 1: Queued(TargetSlot) = 1
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then FailureText = "string borrow work budget exceeded": Return 0
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "string borrow work budget exceeded": Return 0
        If Seen(Slot) Then
            Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
            For CandidateSlot As LongInt = 1 To CandidateCount
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit For
                State(CandidateSlot) = Incoming(IncomingBase + CandidateSlot)
            Next CandidateSlot
            If WorkLeft < 0 Then FailureText = "string borrow work budget exceeded": Return 0
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            StringBorrowEvaluate NodeId, OwnerId, CandidateSlots(), CandidateCount, _
                State(), Findings(), Context, WorkLeft, -1
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    If WorkLeft < 0 Then FailureText = "string borrow work budget exceeded": Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Local borrowed-buffer diagnostics
' -------------------------------------------------------------------------

Sub RunStringBorrowChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-PTR-017", "ptr") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-addresses"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-dereferences"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-indexes"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed string buffer operations are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As StringBorrowAliasContext Context
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = _
        STRING_BORROW_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If WorkLeft < 0 OrElse ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: string borrow reachability is incomplete for " + RootPath
        Exit Sub
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), BlockCount, Context.Heads(), _
        Tails(), Context.NextEdges(), Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    Dim As UByte Unevaluated()
    StringStorageBorrowIndex Context.NodeOwners(), Unevaluated(), WorkLeft
    StringBorrowReadIndex Unevaluated(), Context.Reads(), WorkLeft
    If WorkLeft < 0 OrElse StringBorrowIndexAliases(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: string borrow index budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As UByte Findings()
    ReDim Findings(0 To UBound(ContractNodes))
    For OwnerId As LongInt = 1 To UBound(Context.OwnerPhases)
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "string borrow work budget exceeded"
            Exit For
        End If
        If Context.OwnerPhases(OwnerId) = 0 OrElse Context.OwnerEscaped(OwnerId) Then Continue For
        If StringBorrowAnalyzeOwner(OwnerId, BlockCount, Findings(), Context, _
           WorkLeft, FailureText) = 0 Then Exit For
    Next OwnerId
    If WorkLeft < 0 OrElse FailureText <> "" Then
        If FailureText = "" Then FailureText = "string borrow work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As UByte Reported(), ReportNodes()
    ReDim Reported(0 To Schema27RowCount)
    ReDim ReportNodes(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(Findings)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Findings(NodeId) = 0 Then Continue For
        Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        If StatementRow < 1 OrElse StatementRow > UBound(Reported) Then
            FailureText = "string borrow statement ownership is incomplete"
            Exit For
        End If
        If Reported(StatementRow) = 0 Then
            Reported(StatementRow) = 1
            ReportNodes(NodeId) = 1
        End If
    Next NodeId
    If WorkLeft < 0 OrElse FailureText <> "" Then
        If FailureText = "" Then FailureText = "string borrow work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For NodeId As LongInt = 1 To UBound(ReportNodes)
        If ReportNodes(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-017", _
            "compiler control flow permits this character-buffer borrow to be read after its local string descriptor may have replaced the buffer; reacquire StrPtr after mutation.", "ptr"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_string_borrow_rules.bi
