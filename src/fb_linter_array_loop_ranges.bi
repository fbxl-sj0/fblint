' Project: fb-linter
' File: fb_linter_array_loop_ranges.bi
' Purpose: Bound stable scalar FOR counters used as array indices.
' Responsibilities: Exact reached endpoints, typed offsets and mutation exclusion.
' This file intentionally does NOT approximate floating counters or guarded accesses.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_LOOP_RANGES_BI
#Define FB_LINTER_ARRAY_LOOP_RANGES_BI

Private Function ArrayRangeAdd(ByRef LeftValue As NumericRangeValue, ByRef RightValue As NumericRangeValue, _
    ByRef ResultValue As NumericRangeValue) As Integer
    Dim As Integer LeftNegative = (LeftValue.NegativeValue AndAlso LeftValue.Magnitude <> 0)
    Dim As Integer RightNegative = (RightValue.NegativeValue AndAlso RightValue.Magnitude <> 0)
    If LeftNegative = RightNegative Then
        If LeftValue.Magnitude > &HFFFFFFFFFFFFFFFFull - RightValue.Magnitude Then Return 0
        ResultValue.Magnitude = LeftValue.Magnitude + RightValue.Magnitude
        ResultValue.NegativeValue = LeftNegative
    ElseIf LeftValue.Magnitude >= RightValue.Magnitude Then
        ResultValue.Magnitude = LeftValue.Magnitude - RightValue.Magnitude
        ResultValue.NegativeValue = LeftNegative
    Else
        ResultValue.Magnitude = RightValue.Magnitude - LeftValue.Magnitude
        ResultValue.NegativeValue = RightNegative
    End If
    If ResultValue.Magnitude = 0 Then ResultValue.NegativeValue = 0
    Return -1
End Function

Private Function ArrayRangeFits(ByVal ExpressionRow As LongInt, ByRef ValueRange As NumericOperandRange) As Integer
    Dim As ConversionNumericType SelectedType
    If NumericSemanticExpressionType(ExpressionRow, SelectedType) = 0 OrElse SelectedType.IsFloating Then Return 0
    Return (ConversionIntegerFits(ValueRange.Minimum.Magnitude, ValueRange.Minimum.NegativeValue, SelectedType) AndAlso _
        ConversionIntegerFits(ValueRange.Maximum.Magnitude, ValueRange.Maximum.NegativeValue, SelectedType))
End Function

Private Sub ArrayLoopWrite(ByVal StatementRow As LongInt, ByVal SymbolId As LongInt, _
    Counters() As LongInt, UnsafeLoops() As UByte, ByRef WorkLeft As LongInt)
    If SymbolId < 1 OrElse StatementRow < 1 Then Exit Sub
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Exit Sub
        If Schema27Value(BlockRow, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            If Counters(HeaderRow) = SymbolId AndAlso HeaderRow <> StatementRow Then UnsafeLoops(HeaderRow) = 1
        End If
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
End Sub

' Some backends clear an uninitialized scalar through ADDROF under a DECL
' node. That address belongs to compiler initialization and never leaves the
' declaration. Ordinary CLEAR statements and calls have different parents.
Private Function ArrayLoopInitializationAddress(ByVal AddressId As LongInt, ByVal SymbolId As LongInt) As Integer
    Dim As LongInt MemoryId = ContractNodes(AddressId).ParentId
    If MemoryId < 1 OrElse ContractNodes(MemoryId).ClassId <> 12 OrElse _
       ContractNodes(MemoryId).LeftId <> AddressId OrElse ContractNodes(MemoryId).MemoryOperation <> "fill" OrElse _
       ContractNodes(MemoryId).FillByte <> 0 Then Return 0
    Dim As LongInt DeclarationId = ContractNodes(MemoryId).ParentId
    If DeclarationId < 1 Then Return 0
    Return (ContractNodes(DeclarationId).ClassId = 24 AndAlso ContractNodes(DeclarationId).SymbolId = SymbolId)
End Function

Private Sub ArrayLoopIndex(Counters() As LongInt, UnsafeLoops() As UByte, Escapes() As UByte, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt)
    ReDim Counters(0 To Schema27RowCount): ReDim UnsafeLoops(0 To Schema27RowCount)
    ReDim Escapes(0 To UBound(ContractSymbols)): ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Mid(Schema27Value(RowIndex, 3), 13))
            Counters(HeaderRow) = ContractResolveSymbol(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "write" OrElse Schema27Value(RowIndex, 2) = "read-write" Then
            Dim As LongInt BindingRow = Schema27Find("B", Schema27Value(RowIndex, 1))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", Schema27Value(RowIndex, 1)), 3))
            ArrayLoopWrite StatementRow, ContractResolveSymbol(Schema27Number(BindingRow, 1), Aliases(), WorkLeft), Counters(), UnsafeLoops(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As LongInt TargetId, SymbolId
        With ContractNodes(NodeId)
            If .ClassId = 23 Then
                SymbolId = ContractResolveSymbol(.SymbolId, Aliases(), WorkLeft)
                If SymbolId > 0 Then Escapes(SymbolId) = 1
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                TargetId = MemorySemanticUnwrap(.LeftId, WorkLeft)
                If TargetId > 0 AndAlso ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                    SymbolId = ContractResolveSymbol(ContractNodes(TargetId).SymbolId, Aliases(), WorkLeft)
                    If SymbolId > 0 AndAlso ArrayLoopInitializationAddress(NodeId, SymbolId) = 0 Then Escapes(SymbolId) = 1
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                TargetId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .OperatorOptionsKnown AndAlso _
                   (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then
                TargetId = .LeftId
            End If
        End With
        If TargetId < 1 OrElse ContractNodes(TargetId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If Schema27Number(StatementRow, 9) = 283 Then Continue For
        ArrayLoopWrite StatementRow, ContractResolveSymbol(ContractNodes(TargetId).SymbolId, Aliases(), WorkLeft), Counters(), UnsafeLoops(), WorkLeft
    Next NodeId
End Sub

' Compute the final reached value rather than the written inclusive limit.
' A skipped endpoint is harmless. NEXT must also fit the counter; a wrapping
' loop cannot supply a finite iteration range to this pass.
Private Function ArrayLoopCounterRange(ByVal HeaderRow As LongInt, ByVal CounterId As LongInt, _
    ByRef CounterRange As NumericOperandRange) As Integer
    Dim As String CounterText = LTrim(Str(CounterId))
    Dim As String StatementText = Schema27Value(HeaderRow, 1)
    Dim As LongInt StartRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", CounterText, "for-start-expression:" + StatementText), 4))
    Dim As LongInt LimitRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", CounterText, "for-limit-expression:" + StatementText), 4))
    Dim As LongInt StepRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", CounterText, "for-step-selected-expression:" + StatementText), 4))
    Dim As NumericRangeValue StartValue, LimitValue, StepValue, Distance, NegativeStart, Remainder, LastValue, NextValue
    Dim As ConversionNumericType CounterType
    If NumericSemanticInteger(StartRow, StartValue.Magnitude, StartValue.NegativeValue) = 0 OrElse _
       NumericSemanticInteger(LimitRow, LimitValue.Magnitude, LimitValue.NegativeValue) = 0 OrElse _
       NumericSemanticInteger(StepRow, StepValue.Magnitude, StepValue.NegativeValue) = 0 OrElse StepValue.Magnitude = 0 OrElse _
       ForSemanticCounterType(CounterId, Schema27Rows(HeaderRow).ModuleOrdinal, CounterType) = 0 OrElse CounterType.IsFloating Then Return 0
    If ConversionIntegerFits(StartValue.Magnitude, StartValue.NegativeValue, CounterType) = 0 OrElse _
       ConversionIntegerFits(LimitValue.Magnitude, LimitValue.NegativeValue, CounterType) = 0 Then Return 0
    Dim As Integer Ordering = NumericRangeCompare(StartValue, LimitValue)
    If (StepValue.NegativeValue AndAlso Ordering < 0) OrElse (StepValue.NegativeValue = 0 AndAlso Ordering > 0) Then Return 0
    NegativeStart = StartValue: NegativeStart.NegativeValue = Not NegativeStart.NegativeValue
    If ArrayRangeAdd(LimitValue, NegativeStart, Distance) = 0 Then Return 0
    Remainder.Magnitude = Distance.Magnitude Mod StepValue.Magnitude
    Remainder.NegativeValue = Not StepValue.NegativeValue
    If ArrayRangeAdd(LimitValue, Remainder, LastValue) = 0 OrElse ArrayRangeAdd(LastValue, StepValue, NextValue) = 0 OrElse _
       ConversionIntegerFits(NextValue.Magnitude, NextValue.NegativeValue, CounterType) = 0 Then Return 0
    If StepValue.NegativeValue Then
        CounterRange.Minimum = LastValue: CounterRange.Maximum = StartValue
    Else
        CounterRange.Minimum = StartValue: CounterRange.Maximum = LastValue
    End If
    Return -1
End Function

Private Function ArrayLoopVariableRange(ByVal ExpressionRow As LongInt, ByVal StatementRow As LongInt, _
    Counters() As LongInt, UnsafeLoops() As UByte, Escapes() As UByte, Aliases() As LongInt, _
    ByRef ValueRange As NumericOperandRange, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt CounterId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft)
    If CounterId < 1 OrElse CounterId > UBound(ContractSymbols) OrElse Escapes(CounterId) Then Return 0
    With ContractSymbols(CounterId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0 Then Return 0
        If .OwnerId < 1 OrElse ContractSymbols(.OwnerId).BodyHasOpaqueCode Then Return 0
    End With
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        Dim As String BlockKind = Schema27Value(BlockRow, 5)
        If BlockKind <> "scope" AndAlso BlockKind <> "for" Then Return 0
        If Schema27Value(BlockRow, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            If Counters(HeaderRow) = CounterId Then
                If UnsafeLoops(HeaderRow) Then Return 0
                Return ArrayLoopCounterRange(HeaderRow, CounterId, ValueRange)
            End If
        End If
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function ArrayLoopExpressionRange(ByVal ExpressionRow As LongInt, ByVal StatementRow As LongInt, _
    Counters() As LongInt, UnsafeLoops() As UByte, Escapes() As UByte, Aliases() As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef ValueRange As NumericOperandRange, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then _
        Return ArrayLoopVariableRange(ExpressionRow, StatementRow, Counters(), UnsafeLoops(), Escapes(), Aliases(), ValueRange, WorkLeft)
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2)
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If KindText = "group" OrElse KindText = "cast" Then
        If ArrayLoopExpressionRange(LeftRow, StatementRow, Counters(), UnsafeLoops(), Escapes(), Aliases(), OriginHeads(), NextOrigins(), ValueRange, WorkLeft, Depth + 1) = 0 Then Return 0
        Return ArrayRangeFits(ExpressionRow, ValueRange)
    End If
    If KindText <> "binary" OrElse (OperationText <> "add" AndAlso OperationText <> "subtract") Then Return 0
    Dim As NumericRangeValue OffsetValue, LowValue, HighValue
    If NumericSemanticInteger(RightRow, OffsetValue.Magnitude, OffsetValue.NegativeValue) = 0 Then Return 0
    If OperationText = "subtract" Then OffsetValue.NegativeValue = (Not OffsetValue.NegativeValue)
    If ArrayLoopExpressionRange(LeftRow, StatementRow, Counters(), UnsafeLoops(), Escapes(), Aliases(), OriginHeads(), NextOrigins(), ValueRange, WorkLeft, Depth + 1) = 0 OrElse _
       ArrayRangeAdd(ValueRange.Minimum, OffsetValue, LowValue) = 0 OrElse ArrayRangeAdd(ValueRange.Maximum, OffsetValue, HighValue) = 0 Then Return 0
    ValueRange.Minimum = LowValue: ValueRange.Maximum = HighValue
    Return ArrayRangeFits(ExpressionRow, ValueRange)
End Function

#EndIf
' end of fb_linter_array_loop_ranges.bi
