' Project: fb-linter
' File: fb_linter_divide_zero_rules.bi
' Purpose: Find integer division whose divisor is proven zero on a compiler path.
' Responsibilities: Local integer state, branch refinement and exact source sites.
' This file intentionally does NOT guess through aliases, opaque flow,
' overloaded operators, aggregate storage or floating-point division.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DIVIDE_ZERO_RULES_BI
#Define FB_LINTER_DIVIDE_ZERO_RULES_BI

' The two bits describe every value alternative reaching a program point.
' Their union is unknown; zero denotes an unreachable path.
Const DIVIDE_ZERO_ZERO As UByte = 1
Const DIVIDE_ZERO_NONZERO As UByte = 2
Const DIVIDE_ZERO_UNKNOWN As UByte = DIVIDE_ZERO_ZERO Or DIVIDE_ZERO_NONZERO
Const DIVIDE_ZERO_ARGUMENT_NODE As LongInt = 22

Type DivideZeroContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    DivisorSymbols(Any) As LongInt
    ExpressionRows(Any) As LongInt
    Findings(Any) As UByte
    CandidateSymbols(Any) As UByte
    EscapedSymbols(Any) As UByte
    SymbolPhases(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    UnsafePhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
End Type

Declare Function DivideZeroEvaluate(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal Incoming As UByte, ByRef Context As DivideZeroContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UByte

' -------------------------------------------------------------------------
' Compiler-confirmed scalar storage and values
' -------------------------------------------------------------------------

Function DivideZeroIntegerSymbol(ByVal SymbolId As LongInt, _
    ByVal ModuleOrdinal As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       ModuleOrdinal < 1 Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse .ElementBytes < 1 OrElse .ElementBytes > 8 Then Return 0
        Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP
        If (.Attributes And RejectedAttributes) <> 0 OrElse _
           (.DataTypeId And &H1E0) <> 0 Then Return 0
        Dim As Integer TypeIndex = CInt(.DataTypeId And 31)
        Select Case TypeIndex
        Case 1 To 3, 5, 6, 8 To 14
        Case Else: Return 0
        End Select
        ' FBC stores enum identity in subtype 10. Other scalar subtypes can
        ' represent user-defined behavior and are outside this proof.
        If .SubTypeId <> 0 AndAlso TypeIndex <> 10 Then Return 0
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), _
            LTrim(Str(TypeIndex)))
        Return (TypeRow > 0 AndAlso Schema27Value(TypeRow, 3) = "integer" AndAlso _
            Schema27Number(TypeRow, 4) = .ElementBytes)
    End With
End Function

Function DivideZeroDirectVariable(ByVal NodeId As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 OrElse _
           .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
        Return .SymbolId
    End With
End Function

' Built-in numeric conversion preserves an established zero. This helper is
' used for a divisor value, not for branch guards: a narrowing conversion can
' turn a nonzero value into zero and therefore cannot refine the source symbol.
Function DivideZeroValueVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then _
            Return DivideZeroDirectVariable(NodeId)
        NodeId = ContractNodes(NodeId).LeftId
    Loop
    Return 0
End Function

Function DivideZeroIntegerNodeType(ByVal NodeId As LongInt, _
    ByRef BitWidth As Integer, ByRef IsBoolean As Integer) As Integer
    BitWidth = 0: IsBoolean = 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If (.DataTypeId And &H1E0) <> 0 Then Return 0
        Dim As Integer TypeIndex = CInt(.DataTypeId And 31)
        Select Case TypeIndex
        Case 1 To 3, 5, 6, 8 To 14
        Case Else: Return 0
        End Select
        If .SubTypeId <> 0 AndAlso TypeIndex <> 10 Then Return 0
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 Then Return 0
        Dim As LongInt TypeRow = Schema27Find("Y", _
            LTrim(Str(Schema27Rows(PhaseRow).ModuleOrdinal)), LTrim(Str(TypeIndex)))
        If TypeRow = 0 OrElse Schema27Value(TypeRow, 3) <> "integer" Then Return 0
        Dim As LongInt Bytes = Schema27Number(TypeRow, 4)
        If Bytes < 1 OrElse Bytes > 8 Then Return 0
        BitWidth = CInt(Bytes * 8): IsBoolean = (TypeIndex = 1)
        Return -1
    End With
End Function

' A guard can refine its source only when the conversion is zero-reflecting:
' converted zero implies source zero. Same-width and widening integer
' conversions have that property, as does FreeBASIC Boolean normalization.
Function DivideZeroTruthVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then _
            Return DivideZeroDirectVariable(NodeId)
        Dim As LongInt ChildId = ContractNodes(NodeId).LeftId
        Dim As Integer SourceWidth, TargetWidth, SourceBoolean, TargetBoolean
        If DivideZeroIntegerNodeType(ChildId, SourceWidth, SourceBoolean) = 0 OrElse _
           DivideZeroIntegerNodeType(NodeId, TargetWidth, TargetBoolean) = 0 Then Return 0
        If TargetBoolean = 0 AndAlso TargetWidth < SourceWidth Then Return 0
        NodeId = ChildId
    Loop
    Return 0
End Function

Function DivideZeroConstantState(ByVal NodeId As LongInt) As UByte
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) = 0 Then Return 0
    If Magnitude = 0 Then Return DIVIDE_ZERO_ZERO
    Return DIVIDE_ZERO_NONZERO
End Function

Function DivideZeroValueState(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal Incoming As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As UByte
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return DIVIDE_ZERO_UNKNOWN
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return DIVIDE_ZERO_UNKNOWN
    Dim As UByte ConstantState = DivideZeroConstantState(NodeId)
    If ConstantState Then Return ConstantState
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            If DivideZeroDirectVariable(NodeId) = SymbolId Then Return Incoming
            Return DIVIDE_ZERO_UNKNOWN
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            Dim As UByte InputState = DivideZeroValueState(.LeftId, SymbolId, _
                Incoming, WorkLeft, Depth + 1)
            ' Every built-in numeric conversion maps zero to zero. A nonzero
            ' value can truncate to zero, so no stronger result is asserted.
            If InputState = DIVIDE_ZERO_ZERO Then Return DIVIDE_ZERO_ZERO
            Return DIVIDE_ZERO_UNKNOWN
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_UOP AndAlso _
           (.OperatorText = "unary-plus" OrElse .OperatorText = "negate" OrElse _
            .OperatorText = "absolute-value") Then
            Dim As UByte InputState = DivideZeroValueState(.LeftId, SymbolId, _
                Incoming, WorkLeft, Depth + 1)
            If InputState = DIVIDE_ZERO_ZERO Then Return DIVIDE_ZERO_ZERO
        End If
    End With
    Return DIVIDE_ZERO_UNKNOWN
End Function

Function DivideZeroWriteTarget(ByVal NodeId As LongInt, _
    ByRef ValueId As LongInt) As LongInt
    ValueId = 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            ValueId = .RightId
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               .OperatorOptionsKnown AndAlso (.OperatorOptions And 1) = 0 AndAlso _
               .BranchTargetId = 0 Then
            ' GAS can lower compound assignment without an ASSIGN wrapper.
            Select Case .OperatorText
            Case "add", "subtract", "multiply", "divide", "integer-divide", _
                 "modulo", "shift-left", "shift-right", "and", "or", "xor", _
                 "equivalence", "implication", "power"
                ValueId = NodeId
            End Select
        End If
        If ValueId > 0 Then Return DivideZeroDirectVariable(.LeftId)
    End With
    Return 0
End Function

Function DivideZeroAddressWrite(ByVal NodeId As LongInt, _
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

' -------------------------------------------------------------------------
' Evaluation-order transfer and branch truth
' -------------------------------------------------------------------------

Sub DivideZeroRefineTruth(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal State As UByte, ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt)
    TrueStates = State: FalseStates = State
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           (.OperatorText = "equal" OrElse .OperatorText = "not-equal") Then
            Dim As LongInt VariableId = DivideZeroTruthVariable(.LeftId, WorkLeft)
            Dim As UByte ConstantState = DivideZeroConstantState(.RightId)
            If VariableId <> SymbolId OrElse ConstantState <> DIVIDE_ZERO_ZERO Then
                VariableId = DivideZeroTruthVariable(.RightId, WorkLeft)
                ConstantState = DivideZeroConstantState(.LeftId)
            End If
            If VariableId = SymbolId AndAlso ConstantState = DIVIDE_ZERO_ZERO Then
                If .OperatorText = "equal" Then
                    TrueStates = State And DIVIDE_ZERO_ZERO
                    FalseStates = State And DIVIDE_ZERO_NONZERO
                Else
                    TrueStates = State And DIVIDE_ZERO_NONZERO
                    FalseStates = State And DIVIDE_ZERO_ZERO
                End If
                Exit Sub
            End If
        ElseIf (.ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
                .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV) AndAlso _
               DivideZeroTruthVariable(NodeId, WorkLeft) = SymbolId Then
            TrueStates = State And DIVIDE_ZERO_NONZERO
            FalseStates = State And DIVIDE_ZERO_ZERO
            Exit Sub
        End If
        Dim As UByte ConstantState = DivideZeroConstantState(NodeId)
        If ConstantState = DIVIDE_ZERO_ZERO Then
            TrueStates = 0
        ElseIf ConstantState = DIVIDE_ZERO_NONZERO Then
            FalseStates = 0
        End If
    End With
End Sub

Function DivideZeroMemoryTarget(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_MEM Then Return 0
    Dim As LongInt DestinationId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
    If DestinationId < 1 OrElse DestinationId > UBound(ContractNodes) Then Return 0
    ' The GAS tree names simple local storage directly. GCC places the same
    ' destination below an address-of node. Both forms are compiler-owned MEM
    ' destinations; field, index and dereference trees still return zero.
    Dim As LongInt SymbolId = DivideZeroDirectVariable(DestinationId)
    If SymbolId > 0 Then Return SymbolId
    If ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
        Return DivideZeroDirectVariable(ContractNodes(DestinationId).LeftId)
    Return 0
End Function

Function DivideZeroApplyNode(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal Incoming As UByte, ByRef Context As DivideZeroContext, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer) As UByte
    Dim As UByte State = Incoming
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1
        Return 0
    End If
    If Publish AndAlso Context.DivisorSymbols(NodeId) = SymbolId AndAlso _
       State = DIVIDE_ZERO_ZERO Then
        Dim As LongInt ExpressionRow = Context.ExpressionRows(NodeId)
        If ExpressionRow > 0 Then Context.Findings(Schema27Number(ExpressionRow, 1)) = 1
    End If
    Dim As LongInt ValueId
    Dim As LongInt WrittenSymbol = DivideZeroWriteTarget(NodeId, ValueId)
    If WrittenSymbol = SymbolId Then
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            State = DivideZeroValueState(ValueId, SymbolId, State, WorkLeft)
        Else
            ' Compound arithmetic consumes and replaces the old value. Its
            ' exact result is not reconstructed from source text.
            State = DIVIDE_ZERO_UNKNOWN
        End If
        Return State
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM AndAlso _
       DivideZeroMemoryTarget(NodeId, WorkLeft) = SymbolId Then
        State = DIVIDE_ZERO_UNKNOWN
        With ContractNodes(NodeId)
            If .IsZeroFill AndAlso .FillByte = 0 Then
                Dim As ULongInt Bytes
                Dim As Integer NegativeValue
                If .MemoryBytes = ContractSymbols(SymbolId).ElementBytes Then
                    State = DIVIDE_ZERO_ZERO
                ElseIf MemorySizeInteger(.RightId, Bytes, NegativeValue) AndAlso _
                       NegativeValue = 0 AndAlso _
                       Bytes = CULngInt(ContractSymbols(SymbolId).ElementBytes) Then
                    State = DIVIDE_ZERO_ZERO
                End If
            End If
        End With
    End If
    Return State
End Function

Function DivideZeroEvaluate(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal Incoming As UByte, ByRef Context As DivideZeroContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer) As UByte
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
            EdgeRow = Context.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse ConditionId > UBound(ContractNodes) OrElse _
           TrueId < 1 OrElse TrueId > UBound(ContractNodes) OrElse _
           FalseId < 1 OrElse FalseId > UBound(ContractNodes) Then
            WorkLeft = -1: TrueStates = 0: FalseStates = 0
            Return 0
        End If
        State = DivideZeroEvaluate(ConditionId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = DivideZeroEvaluate(TrueId, SymbolId, TrueInput, _
            Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = DivideZeroEvaluate(FalseId, SymbolId, FalseInput, _
            Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue
        FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    ' EV records the compiler's actual load order. Assignment values therefore
    ' run before their destination write, and lazy conditional arms remain split.
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = DivideZeroEvaluate(ChildId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = DivideZeroApplyNode(NodeId, SymbolId, State, Context, WorkLeft, Publish)
    DivideZeroRefineTruth NodeId, SymbolId, State, TrueStates, FalseStates, WorkLeft
    Return State
End Function

' -------------------------------------------------------------------------
' Bounded graph indexing and propagation
' -------------------------------------------------------------------------

Sub DivideZeroQueue(ByVal TargetSlot As LongInt, ByVal State As UByte, _
    ByRef Context As DivideZeroContext, ByRef WriteIndex As LongInt, _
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

Sub DivideZeroFollowEdges(ByVal Slot As LongInt, ByVal State As UByte, _
    ByVal TrueStates As UByte, ByVal FalseStates As UByte, _
    ByRef Context As DivideZeroContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    If Slot < 1 OrElse Slot > UBound(Context.Blocks) Then WorkLeft = -1: Exit Sub
    If Context.Blocks(Slot).Terminates Then Exit Sub
    Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    If RootId < 1 OrElse RootId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        Dim As UByte EdgeState = State
        If ContractNodes(RootId).BranchTargetId > 0 Then
            If KindText = "conditional-label" Then EdgeState = TrueStates
            If KindText = "fallthrough" Then EdgeState = FalseStates
        End If
        If Schema20Choice(KindText, _
           "|label|conditional-label|fallthrough|case-label|default-label|") <> 0 Then
            DivideZeroQueue Schema27Rows(EdgeRow).WorkValue, EdgeState, Context, _
                WriteIndex, QueueCount, WorkLeft
        End If
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

Sub DivideZeroIndexUses(ByRef Context As DivideZeroContext, _
    ByVal MaxExpressionId As LongInt, ByRef WorkLeft As LongInt)
    ' A source-expression relationship anchors the finding to the original
    ' operator, even when the backend cloned or rewrote surrounding nodes.
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
               ExpressionId > 0 AndAlso ExpressionId <= MaxExpressionId Then
                With ContractNodes(NodeId)
                    If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
                       (.OperatorText = "integer-divide" OrElse .OperatorText = "modulo") Then
                        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
                        If ExpressionRow > 0 AndAlso Schema27Value(ExpressionRow, 11) = "builtin" AndAlso _
                           Schema27Value(ExpressionRow, 10) = .OperatorText Then
                            Dim As LongInt SymbolId = DivideZeroValueVariable(.RightId, WorkLeft)
                            Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                            Dim As LongInt ModuleOrdinal
                            If PhaseRow > 0 Then ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
                            If SymbolId > 0 AndAlso DivideZeroIntegerSymbol(SymbolId, ModuleOrdinal) AndAlso _
                               Schema27Number(PhaseRow, 4) = 1 Then
                                Context.DivisorSymbols(NodeId) = SymbolId
                                Context.ExpressionRows(NodeId) = ExpressionRow
                                Context.CandidateSymbols(SymbolId) = 1
                                If Context.SymbolPhases(SymbolId) = 0 Then
                                    Context.SymbolPhases(SymbolId) = PhaseRow
                                ElseIf Context.SymbolPhases(SymbolId) <> PhaseRow Then
                                    Context.EscapedSymbols(SymbolId) = 1
                                End If
                            End If
                        End If
                    End If
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub DivideZeroIndexEscapes(ByRef Context As DivideZeroContext, _
    ByRef WorkLeft As LongInt)
    ' Taking a local's address, or passing it through a non-ByVal formal,
    ' invalidates every later path claim. Compiler-owned zero fills are writes,
    ' not escapes, and are handled by the transfer function.
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            Dim As LongInt SymbolId = DivideZeroDirectVariable(ContractNodes(NodeId).LeftId)
            If SymbolId > 0 AndAlso Context.CandidateSymbols(SymbolId) AndAlso _
               DivideZeroAddressWrite(NodeId, WorkLeft) = 0 Then
                Context.EscapedSymbols(SymbolId) = 1
            End If
        ElseIf ContractNodes(NodeId).ClassId = DIVIDE_ZERO_ARGUMENT_NODE Then
            Dim As LongInt SymbolId = DivideZeroValueVariable(ContractNodes(NodeId).LeftId, WorkLeft)
            If SymbolId > 0 AndAlso Context.CandidateSymbols(SymbolId) Then
                Dim As LongInt CallId = ContractNodes(NodeId).ParentId
                Do While CallId > 0 AndAlso CallId <= UBound(ContractNodes) AndAlso _
                         ContractNodes(CallId).ClassId = DIVIDE_ZERO_ARGUMENT_NODE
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

Function DivideZeroIndex(ByRef Context As DivideZeroContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt, _
    ByRef MaxExpressionId As LongInt) As Integer
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: divide-zero " + FailureText + " for " + RootPath
        Return 0
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Context.Reachable(), _
       Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: divide-zero reachability is incomplete for " + RootPath
        Return 0
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.DivisorSymbols(0 To UBound(ContractNodes))
    ReDim Context.ExpressionRows(0 To UBound(ContractNodes))
    ReDim Context.CandidateSymbols(0 To UBound(ContractSymbols))
    ReDim Context.EscapedSymbols(0 To UBound(ContractSymbols))
    ReDim Context.SymbolPhases(0 To UBound(ContractSymbols))
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId > MaxExpressionId Then MaxExpressionId = ExpressionId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If MaxExpressionId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then WorkLeft = -1
    ReDim Context.Findings(0 To MaxExpressionId)
    RowIndex = Schema27First("EV")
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
               "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") <> 0 Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    DivideZeroIndexUses Context, MaxExpressionId, WorkLeft
    DivideZeroIndexEscapes Context, WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: divide-zero indexing budget exceeded for " + RootPath
        Return 0
    End If
    Return -1
End Function

Sub DivideZeroAnalyzeSymbol(ByVal SymbolId As LongInt, _
    ByRef Context As DivideZeroContext, ByRef WorkLeft As LongInt)
    Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Context.UnknownPhases(PhaseRow) OrElse Context.UnsafePhases(PhaseRow) Then Exit Sub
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
    Context.Incoming(EntrySlot) = DIVIDE_ZERO_UNKNOWN
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = DivideZeroEvaluate(NodeId, SymbolId, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, WorkLeft, 0)
        DivideZeroFollowEdges Slot, State, TrueStates, FalseStates, Context, _
            WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then Exit Sub
    ' Publish only after the monotone fixed point is complete. Visiting each
    ' reachable block once with its joined input prevents transient warnings.
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = DivideZeroEvaluate(NodeId, SymbolId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

' -------------------------------------------------------------------------
' Atomic entry point and reporting
' -------------------------------------------------------------------------

#Include Once "fb_linter_divide_zero_storage_rules.bi"

Sub RunDivideZeroChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-NUM-046", "num") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    RunDivideStorageChecks RootPath
    Dim As DivideZeroContext Context
    Dim As LongInt WorkLeft, MaxExpressionId
    If DivideZeroIndex(Context, RootPath, WorkLeft, MaxExpressionId) = 0 Then Exit Sub
    For SymbolId As LongInt = 1 To UBound(Context.CandidateSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.CandidateSymbols(SymbolId) AndAlso _
           Context.EscapedSymbols(SymbolId) = 0 Then _
            DivideZeroAnalyzeSymbol SymbolId, Context, WorkLeft
    Next SymbolId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: divide-zero value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Context.Findings(ExpressionId) Then NumericSemanticReport RootPath, _
            Schema27Find("E", LTrim(Str(ExpressionId))), -1, "FBL-NUM-046", _
            "compiler control flow proves that this built-in integer divisor is zero.", "num"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_divide_zero_rules.bi
