' Project: fb-linter
' File: fb_linter_array_random_ranges.bi
' Purpose: Bound integer indices produced by the selected built-in Rnd contract.
' Responsibilities: Parsed floor/truncation, exact offsets and local assignment dominance.
' This file intentionally does NOT infer random calls from names or follow escaped storage.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_RANDOM_RANGES_BI
#Define FB_LINTER_ARRAY_RANDOM_RANGES_BI

Type ArrayRandomContext
    Inputs(Any) As LongInt
    Assignments(Any) As LongInt
    UseSlots(Any) As LongInt
    Predecessors(Any) As LongInt
    Incoming(Any) As UByte
    OpaquePhases(Any) As UByte
    HasCustomState As Integer
End Type

' Floating floor/truncation results are integral but retain floating storage.
' They may be carried through exact integer arithmetic only within the selected
' format's consecutive-integer range: 2^24 for Single and 2^53 for Double.
Private Function ArrayRandomTypedRange(ByVal ExpressionRow As LongInt, ByRef ValueRange As NumericOperandRange) As Integer
    Dim As ConversionNumericType ValueType
    If NumericSemanticExpressionType(ExpressionRow, ValueType) = 0 Then Return 0
    If ValueType.IsFloating = 0 Then Return ArrayRangeFits(ExpressionRow, ValueRange)
    Dim As ULongInt ExactLimit = 1ull Shl 53
    If ValueType.BitWidth = 32 Then ExactLimit = 1ull Shl 24
    Return (ValueRange.Minimum.Magnitude <= ExactLimit AndAlso ValueRange.Maximum.Magnitude <= ExactLimit)
End Function

Private Function ArrayRandomScale(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef ScaleValue As ULongInt, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    Dim As ConversionNumericType ProductType
    If ExpressionRow = 0 OrElse NumericSemanticExpressionType(ExpressionRow, ProductType) = 0 OrElse _
       ProductType.IsFloating = 0 OrElse ProductType.BitWidth <> 64 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) <> "binary" OrElse Schema27Value(OperandRow, 3) <> "multiply" Then Return 0
    Dim As LongInt RandomRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt ScaleRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ScaleRow, ScaleValue, NegativeValue) = 0 Then
        Swap RandomRow, ScaleRow
        If NumericSemanticInteger(ScaleRow, ScaleValue, NegativeValue) = 0 Then Return 0
    End If
    ' This bound keeps multiplication and all possible results well inside
    ' Double's exact integer range, including the 24-bit QB generator.
    If NegativeValue OrElse ScaleValue < 1 OrElse ScaleValue > (1ull Shl 20) Then Return 0
    RandomRow = ExpressionParsedResult(RandomRow, OriginHeads(), NextOrigins(), WorkLeft)
    RandomRow = NumericUngroup(RandomRow, WorkLeft)
    If Schema27Number(RandomRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       Schema27Number(RandomRow, 12) <> 16 OrElse Schema27Number(RandomRow, 14) <> 0 Then Return 0
    Dim As LongInt ProcedureId = Schema27Number(RandomRow, 13)
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso .OriginText = "runtime" AndAlso _
            .AliasText = "fb_Rnd" AndAlso .ExplicitCount = 1 AndAlso .DataTypeId = 16)
    End With
End Function

Private Sub ArrayRandomIndex(ByRef Context As ArrayRandomContext, Blocks() As CompilerControlBlock, _
    Aliases() As LongInt, ByVal MaxExpressionId As LongInt, ByRef WorkLeft As LongInt)
    ReDim Context.Inputs(0 To UBound(ContractSymbols))
    ReDim Context.Assignments(0 To UBound(ContractSymbols))
    ReDim Context.UseSlots(0 To MaxExpressionId)
    ReDim Context.Predecessors(0 To UBound(Blocks))
    ReDim Context.Incoming(0 To UBound(Blocks))
    ReDim Context.OpaquePhases(0 To Schema27RowCount)
    Dim As LongInt StatementInputs()
    ReDim StatementInputs(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "assignment-target-dtype" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 2)), 3))
            If StatementInputs(StatementRow) = 0 Then
                StatementInputs(StatementRow) = Schema27Find("E", Schema27Value(RowIndex, 2))
            Else
                StatementInputs(StatementRow) = -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To UBound(Blocks)
        WorkLeft -= 1
        If Blocks(Slot).HasOpaqueFlow Then Context.OpaquePhases(Blocks(Slot).PhaseRow) = 1
    Next Slot
    RowIndex = Schema27First("CE")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt SourceSlot = Schema27Rows(Schema27Find("CB", Schema27Value(RowIndex, 2))).WorkOrdinal
        Dim As LongInt TargetSlot = Schema27Rows(RowIndex).WorkValue
        If Schema20Choice(Schema27Value(RowIndex, 4), "|unknown-indirect|unknown-assembly|subroutine-return|subroutine-call|") Then _
            Context.OpaquePhases(Blocks(SourceSlot).PhaseRow) = 1
        If SourceSlot > 0 AndAlso TargetSlot > 0 Then
            If Context.Incoming(TargetSlot) = 0 Then
                Context.Predecessors(TargetSlot) = SourceSlot: Context.Incoming(TargetSlot) = 1
            ElseIf Context.Predecessors(TargetSlot) <> SourceSlot Then
                Context.Incoming(TargetSlot) = 2
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
            If ProcedureId > 0 AndAlso ContractSymbols(ProcedureId).AliasText = "fb_RndGetState" Then Context.HasCustomState = -1
        End If
        Dim As LongInt TargetId
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                TargetId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .OperatorOptionsKnown AndAlso _
                   (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then
                TargetId = .LeftId
            End If
        End With
        If TargetId < 1 OrElse ContractNodes(TargetId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = ContractResolveSymbol(ContractNodes(TargetId).SymbolId, Aliases(), WorkLeft)
        If SymbolId < 1 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        Dim As LongInt InputRow = StatementInputs(StatementRow)
        If InputRow = 0 AndAlso ContractNodes(NodeId).InitializationFlag Then Continue For
        If InputRow < 1 OrElse Context.Assignments(SymbolId) <> 0 Then
            Context.Assignments(SymbolId) = -1
        Else
            Context.Assignments(SymbolId) = NodeId: Context.Inputs(SymbolId) = InputRow
        End If
    Next NodeId
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If Schema27Find("K", "expression", Schema27Value(RowIndex, 4), "array-subscript-symbol") > 0 Then
                Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
                Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
                If Schema27Number(MemorySemanticPhase(NodeId), 4) = 1 AndAlso Slot > 0 Then
                    If Context.UseSlots(ExpressionId) = 0 OrElse Context.UseSlots(ExpressionId) = Slot Then
                        Context.UseSlots(ExpressionId) = Slot
                    Else
                        Context.UseSlots(ExpressionId) = -1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' A unique predecessor chain proves the one observed assignment dominates this
' use. Merges, back edges, unresolved transfers and opaque phases stay unknown.
' The context also rejects every second write anywhere in the variable's body.
Private Function ArrayRandomLocalInput(ByVal ExpressionRow As LongInt, ByVal AccessId As LongInt, _
    ByRef Context As ArrayRandomContext, Blocks() As CompilerControlBlock, Escapes() As UByte, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft)
    If SymbolId < 1 OrElse SymbolId > UBound(Context.Inputs) OrElse Escapes(SymbolId) OrElse Context.Assignments(SymbolId) < 1 Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0 Then Return 0
        If .OwnerId < 1 OrElse ContractSymbols(.OwnerId).BodyHasOpaqueCode Then Return 0
    End With
    Dim As LongInt AssignmentSlot = Schema27Rows(Schema27Find("N", LTrim(Str(Context.Assignments(SymbolId))))).WorkOrdinal
    Dim As LongInt Slot = Context.UseSlots(AccessId)
    If AssignmentSlot < 1 OrElse Slot < 1 OrElse AssignmentSlot = Slot OrElse _
       Blocks(AssignmentSlot).PhaseRow <> Blocks(Slot).PhaseRow OrElse Context.OpaquePhases(Blocks(Slot).PhaseRow) Then Return 0
    Dim As LongInt AssignmentStatement = Blocks(AssignmentSlot).OwnerRow
    Dim As LongInt UseStatement = Blocks(Slot).OwnerRow
    If AssignmentStatement < 1 OrElse UseStatement < 1 OrElse _
       Schema27Value(AssignmentStatement, 3) <> Schema27Value(UseStatement, 3) Then Return 0
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot < 1 OrElse Context.Incoming(Slot) <> 1 Then Return 0
        Slot = Context.Predecessors(Slot)
        If Slot = AssignmentSlot Then Return Context.Inputs(SymbolId)
    Next Depth
    Return 0
End Function

Private Function ArrayRandomExpressionRange(ByVal ExpressionRow As LongInt, ByVal AccessId As LongInt, _
    ByRef Context As ArrayRandomContext, Blocks() As CompilerControlBlock, Escapes() As UByte, Aliases() As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef ValueRange As NumericOperandRange, _
    ByRef WorkLeft As LongInt, ByVal AllowLocal As Integer = -1, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If Context.HasCustomState Then Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    If AllowLocal AndAlso Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As LongInt InputRow = ArrayRandomLocalInput(ExpressionRow, AccessId, Context, Blocks(), Escapes(), Aliases(), WorkLeft)
        If InputRow = 0 OrElse ArrayRandomExpressionRange(InputRow, AccessId, Context, Blocks(), Escapes(), Aliases(), _
            OriginHeads(), NextOrigins(), ValueRange, WorkLeft, 0, Depth + 1) = 0 Then Return 0
        Return ArrayRangeFits(ExpressionRow, ValueRange)
    End If
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2)
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If KindText = "group" OrElse KindText = "cast" Then
        If ArrayRandomExpressionRange(LeftRow, AccessId, Context, Blocks(), Escapes(), Aliases(), OriginHeads(), NextOrigins(), _
            ValueRange, WorkLeft, AllowLocal, Depth + 1) = 0 Then Return 0
        Return ArrayRandomTypedRange(ExpressionRow, ValueRange)
    End If
    If KindText = "intrinsic-unary" AndAlso (OperationText = "floor" OrElse OperationText = "truncate") Then
        Dim As ULongInt ScaleValue
        If ArrayRandomScale(LeftRow, OriginHeads(), NextOrigins(), ScaleValue, WorkLeft) = 0 Then Return 0
        ' Every standard Rnd generator in rtlib/math_rnd.c returns [0,1).
        ' Positive multiplication followed by floor or truncation therefore
        ' produces integral values from zero through scale minus one.
        ValueRange.Minimum.Magnitude = 0: ValueRange.Minimum.NegativeValue = 0
        ValueRange.Maximum.Magnitude = ScaleValue - 1: ValueRange.Maximum.NegativeValue = 0
        Return ArrayRandomTypedRange(ExpressionRow, ValueRange)
    End If
    If KindText <> "binary" OrElse (OperationText <> "add" AndAlso OperationText <> "subtract") Then Return 0
    Dim As NumericRangeValue OffsetValue, LowValue, HighValue
    If NumericSemanticInteger(RightRow, OffsetValue.Magnitude, OffsetValue.NegativeValue) = 0 Then Return 0
    If OperationText = "subtract" Then OffsetValue.NegativeValue = (Not OffsetValue.NegativeValue)
    If ArrayRandomExpressionRange(LeftRow, AccessId, Context, Blocks(), Escapes(), Aliases(), OriginHeads(), NextOrigins(), _
        ValueRange, WorkLeft, AllowLocal, Depth + 1) = 0 OrElse _
       ArrayRangeAdd(ValueRange.Minimum, OffsetValue, LowValue) = 0 OrElse ArrayRangeAdd(ValueRange.Maximum, OffsetValue, HighValue) = 0 Then Return 0
    ValueRange.Minimum = LowValue: ValueRange.Maximum = HighValue
    Return ArrayRandomTypedRange(ExpressionRow, ValueRange)
End Function

#EndIf
' end of fb_linter_array_random_ranges.bi
