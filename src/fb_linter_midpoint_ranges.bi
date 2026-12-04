' Project: fb-linter manual midpoint analysis
' File: fb_linter_midpoint_ranges.bi
' Purpose: Bound the selected addition without overflowing the analyzer.
' Responsibilities: Native integer ranges, finite float bounds and safe casts.
' This file intentionally does NOT infer caller ranges or assume finite inputs.
#Ifndef FB_LINTER_MIDPOINT_RANGES_BI
#Define FB_LINTER_MIDPOINT_RANGES_BI

Type MidpointRange
    LowMagnitude As ULongInt
    HighMagnitude As ULongInt
    LowNegative As Integer
    HighNegative As Integer
    NegativeBound As Double
    PositiveBound As Double
    Floating As Integer
    Nonfinite As Integer
End Type

Type MidpointContext
    ConstantStates(Any) As UByte
    Epoch As ULongInt
End Type

Private Function MidpointFloatLimit(ByVal BitWidth As Integer) As Double
    Dim As ConversionFloat64 LimitValue
    If BitWidth = 32 Then
        ' Largest finite binary32 represented exactly as binary64.
        LimitValue.Bits = &H47EFFFFFE0000000ULL
    Else
        LimitValue.Bits = &H7FEFFFFFFFFFFFFFULL
    End If
    Return LimitValue.Value
End Function

Private Sub MidpointTypeRange(ByRef NumericType As ConversionNumericType, ByRef Bounds As MidpointRange)
    Dim As MidpointRange EmptyRange
    Bounds = EmptyRange
    If NumericType.IsFloating Then
        Bounds.Floating = -1
        Bounds.NegativeBound = MidpointFloatLimit(NumericType.BitWidth)
        Bounds.PositiveBound = Bounds.NegativeBound
    ElseIf NumericType.IsSigned Then
        Bounds.LowMagnitude = 1ULL Shl (NumericType.BitWidth - 1)
        Bounds.LowNegative = -1
        Bounds.HighMagnitude = Bounds.LowMagnitude - 1
    ElseIf NumericType.BitWidth = 64 Then
        Bounds.HighMagnitude = &HFFFFFFFFFFFFFFFFULL
    Else
        Bounds.HighMagnitude = (1ULL Shl NumericType.BitWidth) - 1
    End If
End Sub

Private Sub MidpointFloatBounds(ByRef Bounds As MidpointRange)
    If Bounds.Floating Then Exit Sub
    If Bounds.LowNegative Then Bounds.NegativeBound = CDbl(Bounds.LowMagnitude)
    If Bounds.HighNegative = 0 Then Bounds.PositiveBound = CDbl(Bounds.HighMagnitude)
    Bounds.Floating = -1
End Sub

Private Function MidpointRangeFits(ByRef Bounds As MidpointRange, ByRef NumericType As ConversionNumericType) As Integer
    If NumericType.IsFloating Then
        Dim As MidpointRange FloatingBounds = Bounds
        MidpointFloatBounds FloatingBounds
        Dim As Double LimitValue = MidpointFloatLimit(NumericType.BitWidth)
        Return FloatingBounds.Nonfinite = 0 AndAlso FloatingBounds.NegativeBound <= LimitValue AndAlso FloatingBounds.PositiveBound <= LimitValue
    End If
    If Bounds.Floating Then Return 0
    Return ConversionIntegerFits(Bounds.LowMagnitude, Bounds.LowNegative, NumericType) AndAlso _
        ConversionIntegerFits(Bounds.HighMagnitude, Bounds.HighNegative, NumericType)
End Function

Private Function MidpointReadRange(ByRef Fact As SemanticExpressionFact, ByRef Bounds As MidpointRange, _
    ByRef Context As MidpointContext, ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As ConversionNumericType NumericType
    If NumericSemanticExpressionType(Fact.RowIndex, NumericType) = 0 Then Return 0
    MidpointTypeRange NumericType, Bounds
    If Fact.ValueRow > 0 Then
        Dim As Integer Pure
        If SemanticConstantPure(Fact, Context.ConstantStates(), Context.Epoch, Pure, WorkLeft, FailureText) = 0 Then Return 0
        If Pure Then
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If NumericSemanticInteger(Fact.RowIndex, Magnitude, NegativeValue) Then
                If NumericType.IsFloating = 0 AndAlso ConversionIntegerFits(Magnitude, NegativeValue, NumericType) Then
                    Bounds.LowMagnitude = Magnitude: Bounds.HighMagnitude = Magnitude
                    Bounds.LowNegative = NegativeValue: Bounds.HighNegative = NegativeValue
                    Return -1
                End If
            ElseIf NumericType.IsFloating AndAlso Fact.ValueKind = "float64-bits" Then
                Dim As ConversionFloat64 Value
                If ConversionFloatBits(Fact.ValueText, Value.Bits) = 0 Then FailureText = "midpoint floating constant is incomplete": Return 0
                If (Value.Bits And &H7FF0000000000000ULL) = &H7FF0000000000000ULL Then
                    Bounds.Nonfinite = -1: Return -1
                End If
                If Abs(Value.Value) <= MidpointFloatLimit(NumericType.BitWidth) Then
                    If NumericType.BitWidth = 32 Then Value.Value = CDbl(CSng(Value.Value))
                    Bounds.NegativeBound = 0: Bounds.PositiveBound = 0
                    If Value.Value < 0 Then Bounds.NegativeBound = -Value.Value Else Bounds.PositiveBound = Value.Value
                    Return -1
                End If
            End If
        End If
    End If
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) Then
        If Operation.Family = "group" OrElse Operation.Family = "cast" Then
            If Schema27Value(Fact.RowIndex, 11) = "overloaded" Then Return -1
            Dim As MidpointRange ChildRange
            If MidpointReadRange(Operation.OriginalLeft, ChildRange, Context, WorkLeft, FailureText, Depth + 1) Then
                ' Only range-preserving conversions refine the full result
                ' domain. Narrowing and signed reinterpretation keep that domain.
                If MidpointRangeFits(ChildRange, NumericType) Then
                    Bounds = ChildRange
                    If NumericType.IsFloating Then MidpointFloatBounds Bounds
                End If
            End If
        End If
    End If
    Return WorkLeft >= 0 AndAlso Len(FailureText) = 0
End Function

' Selected conversion observations need not contain another source EX node.
' Bound the original operand, then retain it only when the selected numeric
' domain contains both endpoints. This preserves compiler promotions without
' interpreting a provenance edge as an arbitrary value-preserving cast.
Private Function MidpointConvertedRange(ByRef Original As SemanticExpressionFact, ByRef Selected As SemanticExpressionFact, _
    ByRef Bounds As MidpointRange, ByRef Context As MidpointContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As ConversionNumericType NumericType
    If NumericSemanticExpressionType(Selected.RowIndex, NumericType) = 0 Then Return 0
    If MidpointReadRange(Original, Bounds, Context, WorkLeft, FailureText) = 0 Then Return 0
    If Bounds.Nonfinite Then Return NumericType.IsFloating
    If MidpointRangeFits(Bounds, NumericType) = 0 Then MidpointTypeRange NumericType, Bounds
    If NumericType.IsFloating Then MidpointFloatBounds Bounds
    Return -1
End Function

Private Function MidpointIntegerSumFits(ByVal FirstMagnitude As ULongInt, ByVal FirstNegative As Integer, _
    ByVal SecondMagnitude As ULongInt, ByVal SecondNegative As Integer, ByRef NumericType As ConversionNumericType) As Integer
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If (FirstNegative <> 0) = (SecondNegative <> 0) Then
        If FirstMagnitude > &HFFFFFFFFFFFFFFFFULL - SecondMagnitude Then Return 0
        Magnitude = FirstMagnitude + SecondMagnitude: NegativeValue = FirstNegative
    ElseIf FirstMagnitude >= SecondMagnitude Then
        Magnitude = FirstMagnitude - SecondMagnitude: NegativeValue = FirstNegative
    Else
        Magnitude = SecondMagnitude - FirstMagnitude: NegativeValue = SecondNegative
    End If
    If Magnitude = 0 Then NegativeValue = 0
    Return ConversionIntegerFits(Magnitude, NegativeValue, NumericType)
End Function

Private Function MidpointSumCanOverflow(ByRef Addition As SemanticExpressionOperation, ByRef Context As MidpointContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As ConversionNumericType NumericType
    If NumericSemanticExpressionType(Addition.Result.RowIndex, NumericType) = 0 Then Return 0
    Dim As MidpointRange FirstRange, SecondRange
    If MidpointConvertedRange(Addition.OriginalLeft, Addition.SelectedLeft, FirstRange, Context, WorkLeft, FailureText) = 0 OrElse _
       MidpointConvertedRange(Addition.OriginalRight, Addition.SelectedRight, SecondRange, Context, WorkLeft, FailureText) = 0 Then Return 0
    If FirstRange.Nonfinite OrElse SecondRange.Nonfinite Then Return 0
    If NumericType.IsFloating Then
        MidpointFloatBounds FirstRange: MidpointFloatBounds SecondRange
        Dim As Double LimitValue = MidpointFloatLimit(NumericType.BitWidth)
        ' Subtract finite bounds instead of adding values near DBL_MAX in the
        ' linter. Input NaN/Infinity are not claimed to be finite overflow.
        Return FirstRange.PositiveBound > LimitValue - SecondRange.PositiveBound OrElse _
            FirstRange.NegativeBound > LimitValue - SecondRange.NegativeBound
    End If
    Return MidpointIntegerSumFits(FirstRange.LowMagnitude, FirstRange.LowNegative, SecondRange.LowMagnitude, SecondRange.LowNegative, NumericType) = 0 OrElse _
        MidpointIntegerSumFits(FirstRange.HighMagnitude, FirstRange.HighNegative, SecondRange.HighMagnitude, SecondRange.HighNegative, NumericType) = 0
End Function

#EndIf
' end of fb_linter_midpoint_ranges.bi
