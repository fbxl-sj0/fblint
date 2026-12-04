' Project: fb-linter
' File: fb_linter_shift_count_rules.bi
' Purpose: Review shift counts selected by the compiler before normalization.
' Responsibilities: Native input identities, local value histories and bounds.
' This file intentionally does NOT infer input sources from names or text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SHIFT_COUNT_RULES_BI
#Define FB_LINTER_SHIFT_COUNT_RULES_BI

' Separate alternatives allow both lower and upper guards to refine an
' external value. A trusted history has no observed external input source.
Const SHIFT_INPUT_TRUSTED As Integer = 1
Const SHIFT_INPUT_NEGATIVE As Integer = 2
Const SHIFT_INPUT_VALID As Integer = 4
Const SHIFT_INPUT_LARGE As Integer = 8
Const SHIFT_INPUT_EXTERNAL As Integer = 14

Type ShiftCountUse
    ExpressionRow As LongInt
    BitWidth As Integer
    SimpleSymbolId As LongInt
    NextUse As LongInt
End Type

' Each association is a small fixed record. This separate limit bounds the
' extra indexes even when a valid compiler model contains a very large tree.
Const SHIFT_COUNT_USE_LIMIT As LongInt = 131072

Declare Function ShiftInputExpressionExternal(ByVal ExpressionRow As LongInt, ByVal SymbolId As LongInt, _
    ByVal State As Integer, ExpressionNodes() As LongInt, Aliases() As LongInt, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer

' -------------------------------------------------------------------------
' Selected input interfaces and original argument expressions
' -------------------------------------------------------------------------

Function ShiftInputRuntime(ByVal ProcedureId As LongInt) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "runtime" Then Return 0
        Select Case .AliasText
        Case "fb_Command", "fb_GetEnviron": Return 1
        Case "fb_VAL", "fb_VALINT", "fb_VALUINT", "fb_VALLNG", "fb_VALULNG", _
             "fb_StrLen", "fb_WstrLen", "fb_UStrLen": Return 2
        End Select
    End With
    Return 0
End Function

Function ShiftInputLocal(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse .ArrayRank <> 0 OrElse _
           (.Attributes And (&H1 Or &H2 Or &H10 Or &H4000 Or &H10000 Or &H40000)) <> 0 Then Return 0
        If (.DataTypeId And &H1E0) <> 0 OrElse .SubTypeId <> 0 Then Return 0
        Select Case .DataTypeId And 31
        Case 1, 2, 3, 5, 6, 8, 9, 11 To 16: Return -1
        End Select
    End With
    Return 0
End Function

Function ShiftInputVariable(ByVal NodeId As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 Then Return 0
        If ShiftInputLocal(.SymbolId) Then Return .SymbolId
    End With
    Return 0
End Function

Function ShiftInputNodeExternal(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal State As Integer, ExpressionNodes() As LongInt, Aliases() As LongInt, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            Return (SymbolId > 0 AndAlso .SymbolId = SymbolId AndAlso (State And SHIFT_INPUT_EXTERNAL) <> 0)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_BOP, 4
            If ShiftInputNodeExternal(.LeftId, SymbolId, State, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) Then Return -1
            Return ShiftInputNodeExternal(.RightId, SymbolId, State, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
        Case 15 ' LINK has a selected value edge; its other edge supplies effects.
            Dim As String ResultEdge = Schema27Property(LTrim(Str(NodeId)), "result-edge")
            If ResultEdge = "left" Then Return ShiftInputNodeExternal(.LeftId, SymbolId, State, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
            If ResultEdge = "right" Then Return ShiftInputNodeExternal(.RightId, SymbolId, State, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            Dim As Integer RuntimeKind = ShiftInputRuntime(.SymbolId)
            If .CallKind <> "runtime" OrElse RuntimeKind = 0 Then Return 0
            If RuntimeKind = 1 Then Return -1
            Dim As LongInt ArgumentId = .RightId
            Do While ArgumentId > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                Dim As LongInt InputRow = Schema27Find("K", "node", LTrim(Str(ArgumentId)), "call-argument-expression")
                If ShiftInputExpressionExternal(Schema27Find("E", Schema27Value(InputRow, 4)), SymbolId, State, _
                    ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) Then Return -1
                ArgumentId = ContractNodes(ArgumentId).RightId
            Loop
        End Select
    End With
    Return 0
End Function

Function ShiftInputExpressionExternal(ByVal ExpressionRow As LongInt, ByVal SymbolId As LongInt, _
    ByVal State As Integer, ExpressionNodes() As LongInt, Aliases() As LongInt, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If ExpressionRow = 0 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1)
    Dim As LongInt Operands = Schema27Find("EX", LTrim(Str(Identity)))
    If Operands > 0 Then
        If ShiftInputExpressionExternal(Schema27Find("E", Schema27Value(Operands, 4)), SymbolId, State, _
            ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) Then Return -1
        Return ShiftInputExpressionExternal(Schema27Find("E", Schema27Value(Operands, 5)), SymbolId, State, _
            ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
    End If
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Return (SymbolId > 0 AndAlso ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft) = SymbolId AndAlso _
            (State And SHIFT_INPUT_EXTERNAL) <> 0)
    End If
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
        Dim As LongInt ProcedureId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft)
        If ShiftInputRuntime(ProcedureId) = 1 Then Return -1
        If Identity > 0 AndAlso Identity <= UBound(ExpressionNodes) Then _
            Return ShiftInputNodeExternal(ExpressionNodes(Identity), SymbolId, State, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
    End If
    Return 0
End Function

' -------------------------------------------------------------------------
' Exact parsed bounds before the compiler masks a shift count
' -------------------------------------------------------------------------

Function ShiftCountBounded(ByVal ExpressionRow As LongInt, ByVal BitWidth As Integer, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If ExpressionRow = 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then Return (NegativeValue = 0 AndAlso Magnitude < CULngInt(BitWidth))
    If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt Operands = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(Operands, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(Operands, 5))
    Dim As ConversionNumericType ResultType
    If Schema27Value(Operands, 2) = "group" Then Return ShiftCountBounded(LeftRow, BitWidth, WorkLeft, Depth + 1)
    If NumericSemanticExpressionType(ExpressionRow, ResultType) = 0 OrElse ResultType.IsFloating Then Return 0
    If Schema27Value(Operands, 2) = "cast" Then
        ' Counts below the operand width fit these integer destinations. A
        ' Boolean conversion instead normalizes true to -1 and is excluded.
        If ResultType.BitWidth >= 8 Then Return ShiftCountBounded(LeftRow, BitWidth, WorkLeft, Depth + 1)
    End If
    If Schema27Value(Operands, 2) <> "binary" OrElse Schema27Value(Operands, 3) <> "and" Then Return 0
    If NumericSemanticInteger(RightRow, Magnitude, NegativeValue) = 0 Then
        If NumericSemanticInteger(LeftRow, Magnitude, NegativeValue) = 0 Then Return 0
    End If
    Return (NegativeValue = 0 AndAlso Magnitude < CULngInt(BitWidth))
End Function

' -------------------------------------------------------------------------
' Actual comparison guards and ordered local writes
' -------------------------------------------------------------------------

Function ShiftInputWriteTarget(ByVal NodeId As LongInt, ByRef ValueId As LongInt) As LongInt
    ValueId = 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            ValueId = .RightId
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .OperatorOptionsKnown AndAlso _
               (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then
            ' AST_OPOPT_ALLOCRES requests a separate result. GAS backends
            ' clear it for compound writes and can remove the ASSIGN wrapper.
            ' Pointer-arithmetic flags alone do not describe these writes.
            Select Case .OperatorText
            Case "add", "subtract", "multiply", "divide", "integer-divide", "modulo", _
                 "shift-left", "shift-right", "and", "or", "xor", "equivalence", "implication", "power"
                ValueId = NodeId
            End Select
        End If
        If ValueId > 0 Then Return ShiftInputVariable(.LeftId)
    End With
    Return 0
End Function

Sub ShiftInputGuard(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, ByVal BitWidth As Integer, _
    ByVal State As Integer, ByRef TrueState As Integer, ByRef FalseState As Integer, ByRef WorkLeft As LongInt)
    TrueState = State: FalseState = State
    If NodeId < 1 OrElse SymbolId = 0 Then Exit Sub
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Exit Sub
        Dim As String OperationText = .OperatorText
        Dim As LongInt ConstantId = .RightId
        If ShiftInputVariable(.LeftId) <> SymbolId Then
            If ShiftInputVariable(.RightId) <> SymbolId Then Exit Sub
            ConstantId = .LeftId: OperationText = NumericReverseComparison(OperationText)
        End If
        Dim As ConversionNumericType VariableType
        Dim As LongInt ModuleOrdinal = Schema27Rows(MemorySemanticPhase(NodeId)).ModuleOrdinal
        If NumericSemanticType(ContractSymbols(SymbolId).DataTypeId, 0, VariableType, ModuleOrdinal) = 0 OrElse VariableType.IsFloating Then Exit Sub
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(ConstantId, Magnitude, NegativeValue) = 0 Then Exit Sub
        Dim As Integer TrueMask, FalseMask
        If NegativeValue = 0 AndAlso Magnitude = 0 Then
            If OperationText = "greater-or-equal" Then TrueMask = 12: FalseMask = 2
            If OperationText = "less-than" Then TrueMask = 2: FalseMask = 12
        ElseIf NegativeValue = 0 Then
            If OperationText = "less-or-equal" OrElse OperationText = "greater-than" Then
                If Magnitude = &HFFFFFFFFFFFFFFFFull Then Exit Sub
                Magnitude += 1
                If OperationText = "less-or-equal" Then OperationText = "less-than" Else OperationText = "greater-or-equal"
            End If
            If OperationText = "less-than" OrElse OperationText = "greater-or-equal" Then
                TrueMask = 6: FalseMask = 8
                If Magnitude < CULngInt(BitWidth) Then FalseMask Or= SHIFT_INPUT_VALID
                If Magnitude > CULngInt(BitWidth) Then TrueMask Or= SHIFT_INPUT_LARGE
                If OperationText = "greater-or-equal" Then Swap TrueMask, FalseMask
            End If
        End If
        If TrueMask = 0 Then Exit Sub
        ' Trusted values have no observed input origin. Guards refine only
        ' alternatives whose count is being reviewed by this rule.
        TrueState = (State And SHIFT_INPUT_TRUSTED) Or (State And TrueMask)
        FalseState = (State And SHIFT_INPUT_TRUSTED) Or (State And FalseMask)
    End With
End Sub

Function ShiftInputNodeBounded(ByVal NodeId As LongInt, ByVal BitWidth As Integer, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then Return (NegativeValue = 0 AndAlso Magnitude < CULngInt(BitWidth))
    With ContractNodes(NodeId)
        Dim As ConversionNumericType NumericType
        Dim As LongInt ModuleOrdinal = Schema27Rows(MemorySemanticPhase(NodeId)).ModuleOrdinal
        If NumericSemanticType(.DataTypeId, .SubTypeId, NumericType, ModuleOrdinal) = 0 OrElse NumericType.IsFloating Then Return 0
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV AndAlso NumericType.BitWidth >= 8 Then _
            Return ShiftInputNodeBounded(.LeftId, BitWidth, WorkLeft, Depth + 1)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse .OperatorText <> "and" Then Return 0
        If MemorySizeInteger(.RightId, Magnitude, NegativeValue) = 0 Then
            If MemorySizeInteger(.LeftId, Magnitude, NegativeValue) = 0 Then Return 0
        End If
        Return (NegativeValue = 0 AndAlso Magnitude < CULngInt(BitWidth))
    End With
End Function

Function ShiftInputEvaluate(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, ByVal BitWidth As Integer, _
    ByVal Incoming As Integer, ExpressionNodes() As LongInt, Aliases() As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, Heads() As LongInt, NextEdges() As LongInt, UseHeads() As LongInt, Uses() As ShiftCountUse, _
    Findings() As UByte, ByRef TrueState As Integer, ByRef FalseState As Integer, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As Integer
    TrueState = Incoming: FalseState = Incoming
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse Incoming = 0 Then Return Incoming
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As Integer State = Incoming
    Dim As Integer ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow = Heads(NodeId)
    If ContractNodes(NodeId).ClassId = 26 Then
        Dim As LongInt ConditionId, TrueId, FalseId
        Do While EdgeRow > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
            Case "true": TrueId = Schema27Number(EdgeRow, 2)
            Case "false": FalseId = Schema27Number(EdgeRow, 2)
            End Select
            EdgeRow = NextEdges(EdgeRow)
        Loop
        State = ShiftInputEvaluate(ConditionId, SymbolId, BitWidth, State, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), _
            Heads(), NextEdges(), UseHeads(), Uses(), Findings(), ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As Integer TrueInput = State
        Dim As Integer FalseInput = State
        ' IIF's condition branches to its false arm. Preserve the result's
        ' truth alternatives when a surrounding comparison tests that result.
        If ConditionId > 0 AndAlso ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As Integer TrueOutput = ShiftInputEvaluate(TrueId, SymbolId, BitWidth, TrueInput, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), _
            Heads(), NextEdges(), UseHeads(), Uses(), Findings(), LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As Integer FalseOutput = ShiftInputEvaluate(FalseId, SymbolId, BitWidth, FalseInput, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), _
            Heads(), NextEdges(), UseHeads(), Uses(), Findings(), RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueState = LeftTrue Or RightTrue: FalseState = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    Do While EdgeRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ChildId = Schema27Number(EdgeRow, 2)
        State = ShiftInputEvaluate(ChildId, SymbolId, BitWidth, State, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), _
            Heads(), NextEdges(), UseHeads(), Uses(), Findings(), ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = NextEdges(EdgeRow)
    Loop
    If Publish Then
        Dim As LongInt UseId = UseHeads(NodeId)
        Do While UseId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            With Uses(UseId)
                If .BitWidth = BitWidth AndAlso ShiftInputNodeExternal(NodeId, SymbolId, State, ExpressionNodes(), Aliases(), _
                    OriginHeads(), NextOrigins(), WorkLeft) Then
#Ifdef FBLINT_SHIFT_TRACE
                    TraceLog "shift use node=" + Str(NodeId) + " symbol=" + Str(SymbolId) + " width=" + Str(BitWidth) + " state=" + Str(State) + " simple=" + Str(.SimpleSymbolId)
#EndIf
                    If .SimpleSymbolId = 0 OrElse (State And (SHIFT_INPUT_NEGATIVE Or SHIFT_INPUT_LARGE)) Then _
                        Findings(Schema27Number(.ExpressionRow, 1)) = 1
                End If
                UseId = .NextUse
            End With
        Loop
    End If
    Dim As LongInt ValueId
    Dim As LongInt WrittenSymbolId = ShiftInputWriteTarget(NodeId, ValueId)
    With ContractNodes(NodeId)
        If SymbolId > 0 AndAlso WrittenSymbolId = SymbolId Then
            If ShiftInputNodeExternal(ValueId, SymbolId, State, ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft) Then
                State = SHIFT_INPUT_EXTERNAL
                Dim As ConversionNumericType TargetType
                Dim As LongInt ModuleOrdinal = Schema27Rows(MemorySemanticPhase(NodeId)).ModuleOrdinal
                If NumericSemanticType(ContractSymbols(SymbolId).DataTypeId, 0, TargetType, ModuleOrdinal) AndAlso _
                   TargetType.IsFloating = 0 AndAlso TargetType.IsSigned = 0 Then State = SHIFT_INPUT_VALID Or SHIFT_INPUT_LARGE
                If ShiftInputNodeBounded(ValueId, BitWidth, WorkLeft) Then State = SHIFT_INPUT_VALID
#Ifdef FBLINT_SHIFT_TRACE
                TraceLog "shift assignment node=" + Str(NodeId) + " symbol=" + Str(SymbolId) + " width=" + Str(BitWidth) + " state=" + Str(State)
#EndIf
            Else
                State = SHIFT_INPUT_TRUSTED
            End If
        End If
    End With
    ShiftInputGuard NodeId, SymbolId, BitWidth, State, TrueState, FalseState, WorkLeft
    With ContractNodes(NodeId)
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           (.OperatorText = "equal" OrElse .OperatorText = "not-equal") AndAlso _
           MemorySizeInteger(.RightId, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then
            TrueState = IIf(.OperatorText = "equal", LeftFalse, LeftTrue)
            FalseState = IIf(.OperatorText = "equal", LeftTrue, LeftFalse)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            If ShiftInputVariable(.LeftId) <> SymbolId Then TrueState = RightTrue: FalseState = RightFalse
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            TrueState = LeftTrue: FalseState = LeftFalse
        ElseIf MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
            If Magnitude = 0 Then TrueState = 0 Else FalseState = 0
        End If
    End With
    Return State
End Function

' -------------------------------------------------------------------------
' Shift input sites and bounded control-flow propagation
' -------------------------------------------------------------------------

Sub ShiftCountAddUse(ByVal KeyId As LongInt, ByVal ExpressionRow As LongInt, ByVal BitWidth As Integer, _
    ByVal SimpleSymbolId As LongInt, UseHeads() As LongInt, Uses() As ShiftCountUse, ByRef UseCount As LongInt, _
    ByRef WorkLeft As LongInt)
    If KeyId < 1 OrElse KeyId > UBound(UseHeads) Then Exit Sub
    If UseCount >= SHIFT_COUNT_USE_LIMIT Then WorkLeft = -1: Exit Sub
    UseCount += 1
    If UseCount > UBound(Uses) Then
        Dim As LongInt Capacity = IIf(UBound(Uses) < 1, 128, UBound(Uses) * 2)
        If Capacity > SHIFT_COUNT_USE_LIMIT Then Capacity = SHIFT_COUNT_USE_LIMIT
        ReDim Preserve Uses(0 To Capacity)
    End If
    With Uses(UseCount)
        .ExpressionRow = ExpressionRow: .BitWidth = BitWidth: .SimpleSymbolId = SimpleSymbolId
        .NextUse = UseHeads(KeyId): UseHeads(KeyId) = UseCount
    End With
End Sub

Sub ShiftCountSourceUses(ByVal InputRow As LongInt, ByVal ExpressionRow As LongInt, ByVal BitWidth As Integer, _
    ByVal SimpleSymbolId As LongInt, UseHeads() As LongInt, Uses() As ShiftCountUse, ByRef UseCount As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    InputRow = ExpressionParsedResult(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
    If InputRow = 0 Then Exit Sub
    Dim As LongInt Operands = Schema27Find("EX", Schema27Value(InputRow, 1))
    If Operands > 0 Then
        ShiftCountSourceUses Schema27Find("E", Schema27Value(Operands, 4)), ExpressionRow, BitWidth, SimpleSymbolId, _
            UseHeads(), Uses(), UseCount, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
        ShiftCountSourceUses Schema27Find("E", Schema27Value(Operands, 5)), ExpressionRow, BitWidth, SimpleSymbolId, _
            UseHeads(), Uses(), UseCount, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    Else
        ShiftCountAddUse Schema27Number(InputRow, 1), ExpressionRow, BitWidth, SimpleSymbolId, UseHeads(), Uses(), UseCount, WorkLeft
    End If
End Sub

Sub ShiftInputBindingIndex(ExpressionNodes() As LongInt, Aliases() As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If ContractNodes(NodeId).ClassId <> 22 Then ExpressionNodes(ExpressionId) = NodeId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub ShiftCountExpressionUses(Unevaluated() As UByte, Aliases() As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ExpressionUses() As LongInt, Uses() As ShiftCountUse, ByRef UseCount As LongInt, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        Dim As String OperationText = Schema27Value(RowIndex, 3)
        If Unevaluated(ExpressionId) = 0 AndAlso Schema27Value(RowIndex, 2) = "binary" AndAlso _
           (OperationText = "shift-left" OrElse OperationText = "shift-right") Then
            Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
            Dim As ConversionNumericType LeftType
            Dim As LongInt InputRow = Schema27Find("E", Schema27Value(RowIndex, 5))
            If Schema27Value(ExpressionRow, 11) <> "overloaded" AndAlso NumericSemanticExpressionType(NumericSelectedOperand(ExpressionId, 0), LeftType) AndAlso _
               LeftType.IsFloating = 0 AndAlso ShiftCountBounded(InputRow, LeftType.BitWidth, WorkLeft) = 0 Then
                Dim As LongInt SimpleRow = NumericUngroup(InputRow, WorkLeft)
                SimpleRow = ExpressionParsedResult(SimpleRow, OriginHeads(), NextOrigins(), WorkLeft)
                Dim As LongInt SimpleSymbolId
                If Schema27Number(SimpleRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then _
                    SimpleSymbolId = ContractResolveSymbol(Schema27Number(SimpleRow, 13), Aliases(), WorkLeft)
                ShiftCountSourceUses InputRow, ExpressionRow, LeftType.BitWidth, SimpleSymbolId, ExpressionUses(), Uses(), UseCount, _
                    OriginHeads(), NextOrigins(), WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub ShiftCountNodeUses(ExpressionUses() As LongInt, Uses() As ShiftCountUse, UseHeads() As LongInt, _
    NodeUses() As ShiftCountUse, ByRef NodeUseCount As LongInt, PhaseUses() As UByte, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If ContractNodes(NodeId).ClassId <> 22 Then
                Dim As LongInt UseId = ExpressionUses(Schema27Number(RowIndex, 4))
                Do While UseId > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1
                    With Uses(UseId)
                        ShiftCountAddUse NodeId, .ExpressionRow, .BitWidth, .SimpleSymbolId, UseHeads(), NodeUses(), NodeUseCount, WorkLeft
                        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                        If PhaseRow > 0 Then PhaseUses(PhaseRow) Or= CUByte(1 Shl (.BitWidth \ 8 - 1))
                        UseId = .NextUse
                    End With
                Loop
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub ShiftInputCandidateIndex(Phases() As LongInt, Escaped() As UByte, ExpressionNodes() As LongInt, _
    Aliases() As LongInt, OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractNodes(NodeId)
            Dim As LongInt ValueId
            Dim As LongInt SymbolId = ShiftInputWriteTarget(NodeId, ValueId)
            If SymbolId > 0 Then
                If ShiftInputNodeExternal(ValueId, 0, SHIFT_INPUT_TRUSTED, ExpressionNodes(), Aliases(), _
                    OriginHeads(), NextOrigins(), WorkLeft) Then Phases(SymbolId) = MemorySemanticPhase(NodeId)
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                Dim As LongInt SymbolId = ShiftInputVariable(.LeftId)
                If SymbolId > 0 Then Escaped(SymbolId) = 1
            End If
        End With
    Next NodeId
End Sub

Sub ShiftInputEvaluationIndex(Heads() As LongInt, Tails() As LongInt, NextEdges() As LongInt, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        If Heads(ParentId) = 0 Then Heads(ParentId) = RowIndex Else NextEdges(Tails(ParentId)) = RowIndex
        Tails(ParentId) = RowIndex: RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

#Include Once "fb_linter_shift_range_rules.bi"

Sub RunShiftInputChecks(ByRef RootPath As String)
    RunShiftRangeChecks RootPath
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL430", "numeric") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-numeric-operands"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original shift inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, WorkLeft
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    PointerFlowConditionalBlocks Blocks(), BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: shift input control-flow budget exceeded for " + RootPath: Exit Sub
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins(), ExpressionNodes(), Aliases()
    Dim As UByte Unevaluated(), Findings(), Escaped(), PhaseUses()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim ExpressionNodes(0 To MaxExpressionId): ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim Findings(0 To MaxExpressionId): ReDim Escaped(0 To UBound(ContractSymbols))
    ReDim PhaseUses(0 To Schema27RowCount)
    Dim As LongInt ExpressionUses(), UseHeads(), UseCount, NodeUseCount, Phases(), Heads(), Tails(), NextEdges()
    Dim As ShiftCountUse Uses(), NodeUses()
    ReDim ExpressionUses(0 To MaxExpressionId): ReDim UseHeads(0 To UBound(ContractNodes))
    ReDim Phases(0 To UBound(ContractSymbols)): ReDim Heads(0 To UBound(ContractNodes))
    ReDim Tails(0 To UBound(ContractNodes)): ReDim NextEdges(0 To Schema27RowCount)
    ShiftInputBindingIndex ExpressionNodes(), Aliases(), WorkLeft
    ShiftCountExpressionUses Unevaluated(), Aliases(), OriginHeads(), NextOrigins(), ExpressionUses(), Uses(), UseCount, WorkLeft
    ShiftCountNodeUses ExpressionUses(), Uses(), UseHeads(), NodeUses(), NodeUseCount, PhaseUses(), WorkLeft
    Erase Uses: Erase ExpressionUses: Erase Unevaluated
    ShiftInputCandidateIndex Phases(), Escaped(), ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As LongInt FirstBlocks(), NextBlocks(), Queue()
    Dim As UByte Incoming(), Queued()
    ReDim FirstBlocks(0 To Schema27RowCount): ReDim NextBlocks(0 To BlockCount)
    ReDim Incoming(0 To BlockCount): ReDim Queued(0 To BlockCount): ReDim Queue(0 To BlockCount)
    For Slot As LongInt = 1 To BlockCount
        Dim As LongInt PhaseRow = Blocks(Slot).PhaseRow
        NextBlocks(Slot) = FirstBlocks(PhaseRow): FirstBlocks(PhaseRow) = Slot
    Next Slot
    ShiftInputEvaluationIndex Heads(), Tails(), NextEdges(), WorkLeft
    For SymbolId As LongInt = 0 To UBound(Phases)
        If SymbolId > 0 AndAlso (Phases(SymbolId) = 0 OrElse Escaped(SymbolId)) Then Continue For
        Dim As LongInt PhaseIndex = Schema27First("PH")
        Do While PhaseIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As LongInt PhaseRow = PhaseIndex
            PhaseIndex = Schema27Rows(PhaseIndex).NextTag
            If PhaseUses(PhaseRow) = 0 OrElse UnknownPhases(PhaseRow) Then Continue Do
            If SymbolId > 0 AndAlso Phases(SymbolId) <> PhaseRow Then Continue Do
            For BitWidth As Integer = 8 To 64 Step 8
                If (PhaseUses(PhaseRow) And CUByte(1 Shl (BitWidth \ 8 - 1))) = 0 Then Continue For
                Dim As LongInt EntrySlot = Schema27Rows(Schema27Alias(Schema27Key("block-ordinal", Schema27Value(PhaseRow, 1), "0"))).WorkOrdinal
                If EntrySlot = 0 Then Continue For
                Dim As LongInt Slot = FirstBlocks(PhaseRow)
                Do While Slot > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1: Incoming(Slot) = 0: Queued(Slot) = 0: Slot = NextBlocks(Slot)
                Loop
                Incoming(EntrySlot) = SHIFT_INPUT_TRUSTED
                Dim As LongInt ReadIndex
                Dim As LongInt WriteIndex = 1
                Dim As LongInt QueueCount = 1
                Queue(0) = EntrySlot: Queued(EntrySlot) = 1
                Do While QueueCount > 0 AndAlso WorkLeft >= 0
                    Slot = Queue(ReadIndex): ReadIndex = (ReadIndex + 1) Mod (BlockCount + 1)
                    QueueCount -= 1: Queued(Slot) = 0
                    Dim As LongInt NodeId = Schema27Number(Blocks(Slot).NodeRow, 1)
                    Dim As Integer TrueState, FalseState
                    Dim As Integer State = ShiftInputEvaluate(NodeId, SymbolId, BitWidth, Incoming(Slot), ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), _
                        Heads(), NextEdges(), UseHeads(), NodeUses(), Findings(), TrueState, FalseState, WorkLeft, 0)
                    If Blocks(Slot).Terminates Then Continue Do
                    Dim As LongInt EdgeRow = Blocks(Slot).FirstEdge
                    Do While EdgeRow > 0 AndAlso WorkLeft >= 0
                        WorkLeft -= 1
                        Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                        Dim As Integer EdgeState = State
                        If ContractNodes(NodeId).BranchTargetId > 0 Then
                            If Schema27Value(EdgeRow, 4) = "conditional-label" Then EdgeState = TrueState
                            If Schema27Value(EdgeRow, 4) = "fallthrough" Then EdgeState = FalseState
                        End If
                        If TargetSlot > 0 Then
                            Dim As Integer Joined = Incoming(TargetSlot) Or EdgeState
                            If Joined <> Incoming(TargetSlot) Then
                                Incoming(TargetSlot) = Joined
                                If Queued(TargetSlot) = 0 Then
                                    If QueueCount > BlockCount Then WorkLeft = -1: Exit Do
                                    Queue(WriteIndex) = TargetSlot: WriteIndex = (WriteIndex + 1) Mod (BlockCount + 1)
                                    QueueCount += 1: Queued(TargetSlot) = 1
                                End If
                            End If
                        End If
                        EdgeRow = Schema27Rows(EdgeRow).WorkCount
                    Loop
                Loop
                Slot = FirstBlocks(PhaseRow)
                Do While Slot > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1
                    If Incoming(Slot) Then
                        Dim As Integer TrueState, FalseState
                        Dim As Integer State = ShiftInputEvaluate(Schema27Number(Blocks(Slot).NodeRow, 1), SymbolId, BitWidth, Incoming(Slot), _
                            ExpressionNodes(), Aliases(), OriginHeads(), NextOrigins(), Heads(), NextEdges(), UseHeads(), NodeUses(), Findings(), _
                            TrueState, FalseState, WorkLeft, -1)
                    End If
                    Slot = NextBlocks(Slot)
                Loop
            Next BitWidth
        Loop
    Next SymbolId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: shift input work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To UBound(Findings)
        If Findings(ExpressionId) Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), -1, "FBL430", _
            "compiler control flow permits an observed command or environment input to reach this shift without both bounds for its selected operand width.", "numeric"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_shift_count_rules.bi
