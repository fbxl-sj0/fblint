' Project: fb-linter
' File: fb_linter_shift_range_rules.bi
' Purpose: Prove invalid dynamic shift counts on compiler control-flow paths.
' Responsibilities: Local integer states, guard refinement and exact shift sites.
' This file intentionally does NOT model C/C++ signed-shift undefined behavior,
' aggregate storage, arbitrary arithmetic, opaque flow or writable escapes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SHIFT_RANGE_RULES_BI
#Define FB_LINTER_SHIFT_RANGE_RULES_BI

Type ShiftRangeContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    UseHeads(Any) As LongInt
    Uses(Any) As ShiftCountUse
    Findings(Any) As UByte
    CandidateSymbols(Any) As UByte
    EscapedSymbols(Any) As UByte
    SymbolPhases(Any) As LongInt
    SymbolWidths(Any) As UByte
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    UnsafePhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
End Type

Declare Function ShiftRangeEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal BitWidth As Integer, _
    ByVal Incoming As UByte, ByRef Context As ShiftRangeContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal Depth As Integer = 0) As UByte

' -------------------------------------------------------------------------
' Compiler-confirmed local integer states
' -------------------------------------------------------------------------

Function ShiftRangeTypeState(ByRef NumericType As ConversionNumericType, _
    ByVal BitWidth As Integer) As UByte
    If NumericType.IsFloating OrElse NumericType.BitWidth < 1 OrElse _
       BitWidth < 1 OrElse BitWidth > 64 Then Return 0
    If NumericType.IsBoolean Then Return SHIFT_INPUT_NEGATIVE Or SHIFT_INPUT_VALID
    Dim As UByte State = SHIFT_INPUT_VALID
    If NumericType.IsSigned Then State Or= SHIFT_INPUT_NEGATIVE
    Dim As ULongInt MaximumValue
    If NumericType.IsSigned Then
        MaximumValue = (1ull Shl (NumericType.BitWidth - 1)) - 1ull
    ElseIf NumericType.BitWidth = 64 Then
        MaximumValue = &hffffffffffffffffull
    Else
        MaximumValue = (1ull Shl NumericType.BitWidth) - 1ull
    End If
    If MaximumValue >= CULngInt(BitWidth) Then State Or= SHIFT_INPUT_LARGE
    Return State
End Function

Function ShiftRangeSymbolState(ByVal SymbolId As LongInt, _
    ByVal PhaseRow As LongInt, ByVal BitWidth As Integer) As UByte
    If ShiftInputLocal(SymbolId) = 0 OrElse PhaseRow < 1 OrElse _
       PhaseRow > Schema27RowCount Then Return 0
    Dim As ConversionNumericType NumericType
    If NumericSemanticType(ContractSymbols(SymbolId).DataTypeId, _
       ContractSymbols(SymbolId).SubTypeId, NumericType, _
       Schema27Rows(PhaseRow).ModuleOrdinal) = 0 Then Return 0
    Return ShiftRangeTypeState(NumericType, BitWidth)
End Function

Function ShiftRangeNodeTypeState(ByVal NodeId As LongInt, _
    ByVal BitWidth As Integer) As UByte
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
    If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then Return 0
    Dim As ConversionNumericType NumericType
    With ContractNodes(NodeId)
        If NumericSemanticType(.DataTypeId, .SubTypeId, NumericType, _
           Schema27Rows(PhaseRow).ModuleOrdinal) = 0 Then Return 0
    End With
    Return ShiftRangeTypeState(NumericType, BitWidth)
End Function

Function ShiftRangeConstantState(ByVal NodeId As LongInt, _
    ByVal BitWidth As Integer) As UByte
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) = 0 Then Return 0
    If NegativeValue Then Return SHIFT_INPUT_NEGATIVE
    If Magnitude >= CULngInt(BitWidth) Then Return SHIFT_INPUT_LARGE
    Return SHIFT_INPUT_VALID
End Function

Function ShiftRangeValueState(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal BitWidth As Integer, ByVal Incoming As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return SHIFT_INPUT_NEGATIVE Or SHIFT_INPUT_VALID Or SHIFT_INPUT_LARGE
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        Return SHIFT_INPUT_NEGATIVE Or SHIFT_INPUT_VALID Or SHIFT_INPUT_LARGE
    Dim As UByte ConstantState = ShiftRangeConstantState(NodeId, BitWidth)
    If ConstantState Then Return ConstantState
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            If ShiftInputVariable(NodeId) = SymbolId Then Return Incoming
            Return ShiftRangeNodeTypeState(NodeId, BitWidth)
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            Dim As LongInt ChildId = .LeftId
            Dim As UByte ChildState = ShiftRangeValueState(ChildId, SymbolId, _
                BitWidth, Incoming, WorkLeft, Depth + 1)
            If ChildId > 0 AndAlso ChildId <= UBound(ContractNodes) Then
                Dim As ConversionNumericType SourceType, TargetType
                Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                If PhaseRow > 0 AndAlso _
                   NumericSemanticType(ContractNodes(ChildId).DataTypeId, _
                       ContractNodes(ChildId).SubTypeId, SourceType, _
                       Schema27Rows(PhaseRow).ModuleOrdinal) AndAlso _
                   NumericSemanticType(.DataTypeId, .SubTypeId, TargetType, _
                       Schema27Rows(PhaseRow).ModuleOrdinal) AndAlso _
                   SourceType.IsFloating = 0 AndAlso TargetType.IsFloating = 0 AndAlso _
                   TargetType.IsBoolean = 0 AndAlso _
                   ((SourceType.IsSigned = TargetType.IsSigned AndAlso _
                     TargetType.BitWidth >= SourceType.BitWidth) OrElse _
                    (SourceType.IsSigned = 0 AndAlso TargetType.IsSigned AndAlso _
                     TargetType.BitWidth > SourceType.BitWidth)) Then Return ChildState
            End If
        End If
    End With
    Dim As UByte Result = ShiftRangeNodeTypeState(NodeId, BitWidth)
    If Result = 0 Then Result = SHIFT_INPUT_NEGATIVE Or SHIFT_INPUT_VALID Or SHIFT_INPUT_LARGE
    Return Result
End Function

' -------------------------------------------------------------------------
' Branch refinement and ordered evaluation
' -------------------------------------------------------------------------

Sub ShiftRangeGuard(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal BitWidth As Integer, ByVal State As UByte, _
    ByRef TrueState As UByte, ByRef FalseState As UByte, _
    ByRef WorkLeft As LongInt)
    Dim As Integer TrueValue = State, FalseValue = State
    ShiftInputGuard NodeId, SymbolId, BitWidth, State, TrueValue, FalseValue, WorkLeft
    TrueState = CUByte(TrueValue): FalseState = CUByte(FalseValue)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           (.OperatorText <> "equal" AndAlso .OperatorText <> "not-equal") Then Exit Sub
        Dim As LongInt ConstantId = .RightId
        If ShiftInputVariable(.LeftId) <> SymbolId Then
            If ShiftInputVariable(.RightId) <> SymbolId Then Exit Sub
            ConstantId = .LeftId
        End If
        Dim As UByte ConstantState = ShiftRangeConstantState(ConstantId, BitWidth)
        If ConstantState = 0 Then Exit Sub
        If .OperatorText = "equal" Then
            TrueState = State And ConstantState
        Else
            FalseState = State And ConstantState
        End If
    End With
End Sub

Function ShiftRangeEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal BitWidth As Integer, _
    ByVal Incoming As UByte, ByRef Context As ShiftRangeContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal Depth As Integer) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0
        Return 0
    End If
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0
        Return 0
    End If
    Dim As UByte State = Incoming
    Dim As UByte ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Dim As LongInt ChildId, ConditionId, TrueId, FalseId
    If ContractNodes(NodeId).ClassId = 26 Then
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            ChildId = Schema27Number(EdgeRow, 2)
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = ChildId
            Case "true": TrueId = ChildId
            Case "false": FalseId = ChildId
            End Select
            EdgeRow = Context.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse ConditionId > UBound(ContractNodes) OrElse _
           TrueId < 1 OrElse TrueId > UBound(ContractNodes) OrElse _
           FalseId < 1 OrElse FalseId > UBound(ContractNodes) Then
            WorkLeft = -1: TrueStates = 0: FalseStates = 0
            Return 0
        End If
        State = ShiftRangeEvaluate(ConditionId, SymbolId, BitWidth, State, _
            Context, ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = ShiftRangeEvaluate(TrueId, SymbolId, BitWidth, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = ShiftRangeEvaluate(FalseId, SymbolId, BitWidth, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue
        FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = ShiftRangeEvaluate(ChildId, SymbolId, BitWidth, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        End If
        If ChildId = ContractNodes(NodeId).RightId Then
            RightTrue = ChildTrue: RightFalse = ChildFalse
        End If
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    If Publish Then
        Dim As LongInt UseId = Context.UseHeads(NodeId)
        Do While UseId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            With Context.Uses(UseId)
                If .SimpleSymbolId = SymbolId AndAlso .BitWidth = BitWidth AndAlso _
                   (State And SHIFT_INPUT_VALID) = 0 AndAlso _
                   (State And (SHIFT_INPUT_NEGATIVE Or SHIFT_INPUT_LARGE)) <> 0 Then _
                    Context.Findings(Schema27Number(.ExpressionRow, 1)) = 1
                UseId = .NextUse
            End With
        Loop
    End If
    Dim As LongInt ValueId
    If ShiftInputWriteTarget(NodeId, ValueId) = SymbolId Then _
        State = ShiftRangeValueState(ValueId, SymbolId, BitWidth, State, WorkLeft)
    ShiftRangeGuard NodeId, SymbolId, BitWidth, State, TrueStates, FalseStates, WorkLeft
    With ContractNodes(NodeId)
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           (.OperatorText = "equal" OrElse .OperatorText = "not-equal") AndAlso _
           MemorySizeInteger(.RightId, Magnitude, NegativeValue) AndAlso _
           Magnitude = 0 AndAlso ShiftInputVariable(.LeftId) <> SymbolId AndAlso _
           ShiftInputVariable(.RightId) <> SymbolId Then
            TrueStates = IIf(.OperatorText = "equal", LeftFalse, LeftTrue)
            FalseStates = IIf(.OperatorText = "equal", LeftTrue, LeftFalse)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            If ShiftInputVariable(.LeftId) <> SymbolId Then
                TrueStates = RightTrue: FalseStates = RightFalse
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            TrueStates = LeftTrue: FalseStates = LeftFalse
        ElseIf MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
            If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
        End If
    End With
    Return State
End Function

' -------------------------------------------------------------------------
' Bounded graph indexing and fixed-point propagation
' -------------------------------------------------------------------------

Function ShiftRangeAddressWrite(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Return 0
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    Dim As Integer Depth
    Do While ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
             ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        NodeId = ParentId: ParentId = ContractNodes(NodeId).ParentId
    Loop
    If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
       ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM AndAlso _
       ContractNodes(ParentId).LeftId = NodeId Then Return ParentId
    Return 0
End Function

Sub ShiftRangeIndexCandidates(ByRef Context As ShiftRangeContext, _
    ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(Context.UseHeads)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt UseId = Context.UseHeads(NodeId)
        Do While UseId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            With Context.Uses(UseId)
                Dim As LongInt SymbolId = .SimpleSymbolId
                Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                If SymbolId > 0 AndAlso ShiftRangeSymbolState(SymbolId, PhaseRow, _
                   .BitWidth) <> 0 Then
                    Context.CandidateSymbols(SymbolId) = 1
                    Context.SymbolWidths(SymbolId) Or= CUByte(1 Shl (.BitWidth \ 8 - 1))
                    If Context.SymbolPhases(SymbolId) = 0 Then
                        Context.SymbolPhases(SymbolId) = PhaseRow
                    ElseIf Context.SymbolPhases(SymbolId) <> PhaseRow Then
                        Context.EscapedSymbols(SymbolId) = 1
                    End If
                End If
                UseId = .NextUse
            End With
        Loop
    Next NodeId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            Dim As LongInt SymbolId = ShiftInputVariable(ContractNodes(NodeId).LeftId)
            If SymbolId > 0 AndAlso Context.CandidateSymbols(SymbolId) AndAlso _
               ShiftRangeAddressWrite(NodeId, WorkLeft) = 0 Then _
                Context.EscapedSymbols(SymbolId) = 1
        ElseIf ContractNodes(NodeId).ClassId = 22 Then
            Dim As LongInt SymbolId = ShiftInputVariable(ContractNodes(NodeId).LeftId)
            If SymbolId > 0 AndAlso Context.CandidateSymbols(SymbolId) Then
                Dim As LongInt CallId = ContractNodes(NodeId).ParentId
                Do While CallId > 0 AndAlso CallId <= UBound(ContractNodes) AndAlso _
                         ContractNodes(CallId).ClassId = 22
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit Do
                    CallId = ContractNodes(CallId).ParentId
                Loop
                If MemorySemanticByValue(NodeId, CallId, WorkLeft) = 0 Then _
                    Context.EscapedSymbols(SymbolId) = 1
            End If
        End If
    Next NodeId
End Sub

Function ShiftRangeIndex(ByRef Context As ShiftRangeContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt, _
    ByRef MaxExpressionId As LongInt) As Integer
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: shift-range " + FailureText + " for " + RootPath
        Return 0
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Context.Reachable(), _
       Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: shift-range reachability is incomplete for " + RootPath
        Return 0
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.UseHeads(0 To UBound(ContractNodes))
    ReDim Context.Findings(0 To FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES)
    ReDim Context.CandidateSymbols(0 To UBound(ContractSymbols))
    ReDim Context.EscapedSymbols(0 To UBound(ContractSymbols))
    ReDim Context.SymbolPhases(0 To UBound(ContractSymbols))
    ReDim Context.SymbolWidths(0 To UBound(ContractSymbols))
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(Context.Heads) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then WorkLeft = -1: Exit Do
        If Context.Heads(ParentId) = 0 Then
            Context.Heads(ParentId) = RowIndex
        Else
            Context.NextEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then _
            WorkLeft = -1: Exit For
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
        If Context.Blocks(Slot).HasOpaqueFlow OrElse _
           Context.Blocks(Slot).HasEmbeddedAssembly Then Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    Dim As LongInt OriginHeads(), NextOrigins(), ExpressionNodes(), Aliases()
    Dim As UByte Unevaluated(), PhaseUses()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), _
        NextOrigins(), WorkLeft
    If MaxExpressionId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then WorkLeft = -1
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: shift-range expression index exceeded for " + RootPath
        Return 0
    End If
    ReDim Preserve Context.Findings(0 To MaxExpressionId)
    ReDim ExpressionNodes(0 To MaxExpressionId)
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim PhaseUses(0 To Schema27RowCount)
    ShiftInputBindingIndex ExpressionNodes(), Aliases(), WorkLeft
    Dim As LongInt ExpressionUses(), UseCount, NodeUseCount
    Dim As ShiftCountUse SourceUses()
    ReDim ExpressionUses(0 To MaxExpressionId)
    ShiftCountExpressionUses Unevaluated(), Aliases(), OriginHeads(), NextOrigins(), _
        ExpressionUses(), SourceUses(), UseCount, WorkLeft
    ShiftCountNodeUses ExpressionUses(), SourceUses(), Context.UseHeads(), _
        Context.Uses(), NodeUseCount, PhaseUses(), WorkLeft
    Erase SourceUses: Erase ExpressionUses: Erase Unevaluated
    ShiftRangeIndexCandidates Context, WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: shift-range indexing budget exceeded for " + RootPath
        Return 0
    End If
    Return -1
End Function

Sub ShiftRangeQueue(ByVal TargetSlot As LongInt, ByVal State As UByte, _
    ByRef Context As ShiftRangeContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse State = 0 OrElse TargetSlot < 1 OrElse _
       TargetSlot > UBound(Context.Incoming) Then Exit Sub
    Dim As UByte Joined = Context.Incoming(TargetSlot) Or State
    If Joined = Context.Incoming(TargetSlot) Then Exit Sub
    Context.Incoming(TargetSlot) = Joined
    If Context.Queued(TargetSlot) Then Exit Sub
    If QueueCount > UBound(Context.Queue) Then WorkLeft = -1: Exit Sub
    Context.Queue(WriteIndex) = TargetSlot
    WriteIndex = (WriteIndex + 1) Mod (UBound(Context.Queue) + 1)
    QueueCount += 1: Context.Queued(TargetSlot) = 1
End Sub

Sub ShiftRangeAnalyzeSymbol(ByVal SymbolId As LongInt, ByVal BitWidth As Integer, _
    ByRef Context As ShiftRangeContext, ByRef WorkLeft As LongInt)
    Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Context.UnknownPhases(PhaseRow) OrElse Context.UnsafePhases(PhaseRow) Then Exit Sub
    Dim As UByte InitialState = ShiftRangeSymbolState(SymbolId, PhaseRow, BitWidth)
    If InitialState = 0 Then Exit Sub
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Context.Blocks) Then Exit Sub
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Context.Incoming(EntrySlot) = InitialState
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = ShiftRangeEvaluate(NodeId, SymbolId, BitWidth, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, WorkLeft, 0)
        If Context.Blocks(Slot).Terminates Then Continue Do
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As String KindText = Schema27Value(EdgeRow, 4)
            Dim As UByte EdgeState = State
            If ContractNodes(NodeId).BranchTargetId > 0 Then
                If KindText = "conditional-label" Then EdgeState = TrueStates
                If KindText = "fallthrough" Then EdgeState = FalseStates
            End If
            If Schema20Choice(KindText, _
               "|label|conditional-label|fallthrough|case-label|default-label|") Then _
                ShiftRangeQueue Schema27Rows(EdgeRow).WorkValue, EdgeState, Context, _
                    WriteIndex, QueueCount, WorkLeft
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then Exit Sub
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = ShiftRangeEvaluate(NodeId, SymbolId, BitWidth, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

' -------------------------------------------------------------------------
' Atomic entry point and reporting
' -------------------------------------------------------------------------

Sub RunShiftRangeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-NUM-006", "num") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "selected-numeric-operands"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected numeric operands are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ShiftRangeContext Context
    Dim As LongInt WorkLeft, MaxExpressionId
    If ShiftRangeIndex(Context, RootPath, WorkLeft, MaxExpressionId) = 0 Then Exit Sub
    For SymbolId As LongInt = 1 To UBound(Context.CandidateSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.CandidateSymbols(SymbolId) AndAlso _
           Context.EscapedSymbols(SymbolId) = 0 Then
            For BitWidth As Integer = 8 To 64 Step 8
                If (Context.SymbolWidths(SymbolId) And _
                   CUByte(1 Shl (BitWidth \ 8 - 1))) Then _
                    ShiftRangeAnalyzeSymbol SymbolId, BitWidth, Context, WorkLeft
            Next BitWidth
        End If
    Next SymbolId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: shift-range value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Context.Findings(ExpressionId) Then NumericSemanticReport RootPath, _
            Schema27Find("E", LTrim(Str(ExpressionId))), -1, "FBL-NUM-006", _
            "compiler control flow proves that this built-in shift count is negative or outside the selected operand width.", "num"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_shift_range_rules.bi
