' Project: fb-linter native string repetition
' File: fb_linter_string_repeat_inputs.bi
' Purpose: Prove one-byte append values and representable FOR iteration counts.
' Responsibilities: Descriptor versus NUL termination, selected steps and count ABI.
' This file intentionally does NOT parse literals, allocate repeated strings or rewrite loops.
#Ifndef FB_LINTER_STRING_REPEAT_INPUTS_BI
#Define FB_LINTER_STRING_REPEAT_INPUTS_BI
#Include Once "fb_linter_semantic_string_values.bi"

Type StringRepeatSite
    Path As String
    LineNumber As Integer
    ColumnNumber As Integer
End Type

' FBC symbols/symb.bi: an explicit ANY initializer suppresses initialization.
Const STRING_REPEAT_DONTINIT As LongInt = &H800

Private Function StringRepeatCharacterVariable(ByRef Fact As SemanticExpressionFact, ByRef ByteText As String, _
    ByRef CharacterSymbol As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Current = Fact
    Dim As SemanticStringIntrinsic Intrinsic
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If SemanticExpressionGetStringIntrinsic(Current, Intrinsic) Then Exit For
        Dim As SemanticExpressionFact Previous
        If Current.OperatorRow > 0 OrElse SemanticExpressionPredecessor(Current, Previous) = 0 OrElse _
           SemanticExpressionSameType(Current, Previous) = 0 OrElse Current.ClassId <> Previous.ClassId OrElse _
           Current.SymbolId <> Previous.SymbolId Then Return 0
        Current = Previous
    Next Depth
    If Intrinsic.Kind <> "chr" OrElse Intrinsic.ArgumentCount <> 1 OrElse Current.ClassId <> 9 Then Return 0
    If Current.SymbolId < 1 OrElse Current.SymbolId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(Current.SymbolId).OriginText <> "runtime" OrElse _
       UCase(ContractSymbols(Current.SymbolId).AliasText) <> "FB_CHR" Then Return 0
    Dim As SemanticExpressionFact ArgumentFact
    If SemanticStringIntrinsicArgument(Intrinsic, 1, ArgumentFact) = 0 Then Return 0
    Dim As LongInt ArgumentRow = NumericUngroup(ArgumentFact.RowIndex, WorkLeft)
    If Schema27Number(ArgumentRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       Schema27Find("EX", Schema27Value(ArgumentRow, 1)) > 0 Then Return 0
    Dim As ConversionNumericType ArgumentType
    If NumericComparisonType(ArgumentRow, ArgumentType) = 0 OrElse ArgumentType.IsFloating OrElse _
       ArgumentType.BitWidth < 1 OrElse ArgumentType.BitWidth > 64 Then Return 0
    CharacterSymbol = Schema27Number(ArgumentRow, 13)
    If CharacterSymbol < 1 OrElse CharacterSymbol > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(CharacterSymbol)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
           (.DataTypeId And &H1E0) <> 0 OrElse (.Attributes And Rejected) <> 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) = 0 Then Return 0
        ' A skipped FOR need not read its character input. String$ evaluates
        ' that argument even for a nonpositive count. Refuse an ANY local;
        ' ordinary locals initialize by default and ByVal inputs already exist.
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) = 0 AndAlso _
           (.StatusFlags And STRING_REPEAT_DONTINIT) <> 0 Then Return 0
        ByteText = "CUByte(" + .NameText + ")"
    End With
    Return -1
End Function

Private Function StringRepeatByte(ByVal CallId As LongInt, ByVal CounterId As LongInt, ByRef ByteText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    CallId = StringAppendSourceCall(CallId, WorkLeft)
    If CallId = 0 Then Return 0
    Dim As String AliasText = ContractSymbols(ContractNodes(CallId).SymbolId).AliasText
    Dim As LongInt Ordinal = IIf(AliasText = "fb_StrConcat", 3, 2)
    Dim As LongInt ExpressionRow = MemorySemanticArgumentExpression(CallId, Ordinal, WorkLeft)
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 Then Return 0
    Dim As ULong Units()
    Dim As Integer UnitCount, Known
    If SemanticStringConstantUnits(Fact, 0, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known = 0 Then
        If AliasText = "fb_WstrConcatAW" Then Return 0
        Dim As LongInt CharacterSymbol
        If StringRepeatCharacterVariable(Fact, ByteText, CharacterSymbol, WorkLeft) = 0 OrElse CharacterSymbol = CounterId Then ByteText = "": Return 0
        If CounterId < 1 OrElse CounterId > UBound(ContractSymbols) Then ByteText = "": Return 0
        With ContractSymbols(CounterId)
            ' An independent direct counter cannot mutate this scalar CHR
            ' input. A ByRef/field/dereference counter could alias it.
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ArrayRank <> 0 OrElse _
               (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0 Then ByteText = "": Return 0
        End With
        Return -1
    End If
    If AliasText <> "fb_WstrConcatAW" Then
        Dim As LongInt SizeId = MemorySemanticUnwrap(MemorySizeArgument(CallId, Ordinal + 1, WorkLeft), WorkLeft)
        Dim As ULongInt SizeMagnitude
        Dim As Integer NegativeSize
        If MemorySizeInteger(SizeId, SizeMagnitude, NegativeSize) = 0 Then Return 0
        If NegativeSize = 0 OrElse SizeMagnitude <> 1 Then
            ' FB_STRSETUP_FIX uses strlen for a ZString input. Only the -1
            ' descriptor mode retains embedded NUL bytes as actual content.
            If NegativeSize Then Return 0 ' Unknown fixed-buffer flag domain.
            For Index As Integer = 0 To UnitCount - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Units(Index) = 0 Then UnitCount = Index: Exit For
            Next Index
        End If
    End If
    If UnitCount <> 1 OrElse Units(0) > 255 Then Return 0
    ByteText = LTrim(Str(Units(0))): Return -1
End Function

Private Function StringRepeatOrderedValue(ByVal ExpressionRow As LongInt, ByRef CounterType As ConversionNumericType, _
    ByRef KeyValue As ULongInt, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) = 0 OrElse _
       ConversionIntegerFits(Magnitude, NegativeValue, CounterType) = 0 Then Return 0
    Dim As ULongInt Mask = &HFFFFFFFFFFFFFFFFULL Shr (64 - CounterType.BitWidth)
    KeyValue = Magnitude
    If NegativeValue AndAlso Magnitude > 0 Then KeyValue = Not(Magnitude - 1)
    KeyValue And= Mask
    ' Flipping the signed sign bit makes the keys monotonically ordered,
    ' without signed subtraction at either native integer endpoint.
    If CounterType.IsSigned Then KeyValue Xor= CULngInt(1) Shl (CounterType.BitWidth - 1)
    Return -1
End Function

Private Function StringRepeatRuntimeCount(ByVal LimitRow As LongInt, ByVal CounterId As LongInt, _
    ByRef CounterType As ConversionNumericType, ByRef CountType As ConversionNumericType, _
    ByRef CountText As String, ByRef WorkLeft As LongInt) As Integer
    LimitRow = NumericUngroup(LimitRow, WorkLeft)
    If Schema27Number(LimitRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       Schema27Find("EX", Schema27Value(LimitRow, 1)) > 0 Then Return 0
    Dim As LongInt SymbolId = Schema27Number(LimitRow, 13)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse SymbolId = CounterId Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
           (.Attributes And Rejected) <> 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) = 0 Then Return 0
    End With
    Dim As ConversionNumericType LimitType
    If NumericComparisonType(LimitRow, LimitType) = 0 OrElse LimitType.IsFloating OrElse LimitType.IsBoolean OrElse _
       LimitType.BitWidth < 1 OrElse LimitType.BitWidth > 64 Then Return 0
    Dim As ULongInt Maximum = &HFFFFFFFFFFFFFFFFULL Shr (64 - LimitType.BitWidth)
    If LimitType.IsSigned Then Maximum Shr= 1
    If ConversionIntegerFits(Maximum, 0, CountType) = 0 OrElse ConversionIntegerFits(Maximum, 0, CounterType) = 0 Then Return 0
    If LimitType.IsSigned Then
        Dim As ULongInt MinimumMagnitude = CULngInt(1) Shl (LimitType.BitWidth - 1)
        If ConversionIntegerFits(MinimumMagnitude, -1, CountType) = 0 OrElse ConversionIntegerFits(MinimumMagnitude, -1, CounterType) = 0 Then Return 0
    End If
    If Maximum = &HFFFFFFFFFFFFFFFFULL OrElse ConversionIntegerFits(Maximum + 1, 0, CounterType) = 0 Then Return 0
    ' The loop tests its bound once. The one-statement, constant append body
    ' cannot mutate it. Signed counts <= 0 skip both FOR and fb_StrFill1.
    CountText = ContractSymbols(SymbolId).NameText
    Return Len(CountText) > 0
End Function

Private Function StringRepeatTripCount(ByVal BlockRow As LongInt, ByVal CounterId As LongInt, _
    ByRef CountText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Value(BlockRow, 5) <> "for" OrElse CounterId < 1 OrElse CounterId > UBound(ContractSymbols) Then Return 0
    Dim As String CounterText = LTrim(Str(CounterId)), HeaderText = Schema27Value(BlockRow, 3)
    Dim As LongInt StartRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", CounterText, "for-start-expression:" + HeaderText), 4))
    Dim As LongInt LimitRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", CounterText, "for-limit-expression:" + HeaderText), 4))
    Dim As LongInt StepRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", CounterText, "for-step-selected-expression:" + HeaderText), 4))
    Dim As ConversionNumericType CounterType, CountType
    Dim As LongInt ModuleOrdinal = Schema27Rows(BlockRow).ModuleOrdinal
    If ForSemanticCounterType(CounterId, ModuleOrdinal, CounterType) = 0 OrElse CounterType.IsFloating OrElse CounterType.IsBoolean OrElse _
       CounterType.BitWidth < 1 OrElse CounterType.BitWidth > 64 Then Return 0
    If NumericSemanticType(8, 0, CountType, ModuleOrdinal) = 0 OrElse CountType.IsFloating OrElse CountType.IsSigned = 0 OrElse _
       CountType.BitWidth < 2 OrElse CountType.BitWidth > 64 Then Return 0
    ' String$ takes a signed target-sized count: one bit is reserved for sign.
    Dim As ULongInt CountMaximum = &HFFFFFFFFFFFFFFFFULL Shr (65 - CountType.BitWidth)
    Dim As ULongInt StepMagnitude
    Dim As Integer NegativeStep
    If NumericSemanticInteger(StepRow, StepMagnitude, NegativeStep) = 0 OrElse StepMagnitude = 0 Then Return 0
    If ConversionIntegerFits(StepMagnitude, NegativeStep, CounterType) = 0 Then Return 0
    Dim As ULongInt StartKey, LimitKey
    If StringRepeatOrderedValue(StartRow, CounterType, StartKey, WorkLeft) = 0 Then Return 0
    If StringRepeatOrderedValue(LimitRow, CounterType, LimitKey, WorkLeft) = 0 Then
        If ForSemanticOne(StartRow) = 0 OrElse NegativeStep OrElse StepMagnitude <> 1 Then Return 0
        Return StringRepeatRuntimeCount(LimitRow, CounterId, CounterType, CountType, CountText, WorkLeft)
    End If
    Dim As ULongInt Distance, Quotient, Count, LastKey, Mask = &HFFFFFFFFFFFFFFFFULL Shr (64 - CounterType.BitWidth)
    If NegativeStep Then
        If StartKey < LimitKey Then Return 0
        Distance = StartKey - LimitKey
    Else
        If StartKey > LimitKey Then Return 0
        Distance = LimitKey - StartKey
    End If
    Quotient = Distance \ StepMagnitude
    If Quotient >= CountMaximum Then Return 0
    Count = Quotient + 1
    If Count < 2 Then Return 0
    Dim As LongInt EntryRow = Schema27Find("K", "symbol", CounterText, "for-entry-result:" + HeaderText)
    If EntryRow = 0 Then FailureText = "string repetition FOR entry result is unavailable": Return 0
    ' The compiler chooses direction after the STEP conversion. In particular,
    ' an unsigned conversion must not turn a skipped descending loop into an
    ' invented positive-count fill in this independent magnitude calculation.
    If Schema27Value(EntryRow, 4) <> "enter" Then Return 0
    ' Quotient * step cannot overflow: it is bounded by Distance. The final
    ' NEXT value must still fit the counter instead of wrapping into re-entry.
    If NegativeStep Then
        LastKey = StartKey - Quotient * StepMagnitude
        If LastKey < StepMagnitude Then Return 0
    Else
        LastKey = StartKey + Quotient * StepMagnitude
        If StepMagnitude > Mask - LastKey Then Return 0
    End If
    CountText = LTrim(Str(Count)): Return -1
End Function

Private Function StringRepeatLocation(ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As String Identity = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Identity, "opening-token")
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "statement", Identity, "start"), 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If MacroRow = 0 Then Exit For
        LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Next Depth
    If MacroRow > 0 Then WorkLeft = -1: Return 0
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Return LocationRow
End Function

Private Sub StringRepeatReadSite(ByVal LocationRow As LongInt, ByRef Site As StringRepeatSite)
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Site.Path = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
    Site.LineNumber = Schema27Number(LocationRow, 5)
    Site.ColumnNumber = Schema27Number(LocationRow, 6) + 1
End Sub

Private Function StringRepeatMessage(ByRef ByteText As String, ByRef CountText As String) As String
    Return "accepted FOR body repeats byte " + ByteText + " with count " + CountText + _
        "; append String$(count, byte) once, preserving observable counter state."
End Function
#EndIf
' end of fb_linter_string_repeat_inputs.bi
