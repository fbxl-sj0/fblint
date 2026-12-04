' Project: fb-linter midpoint boundary fixtures
' File: midpoint_boundaries.bas
' Purpose: Distinguish risky selected sums from safe promotions and formulas.
' Responsibilities: Bound operands, conversions, source locations and effects.
' This file intentionally does NOT execute subjects or rewrite arithmetic.
#lang "fb"
Const SCALE_VALUE As ULongInt = 2
Type NumberPair
    FirstValue As ULongInt
    SecondValue As ULongInt
End Type
Function NextUnsigned() As ULongInt
    Static As ULongInt Counter
    Counter += 1
    Return Counter
End Function
Function LiteralOffset(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + 5) \ 2 ' MIDPOINT: \
End Function
Function ZeroOffset(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + 0) \ 2
End Function
Function SafeSignedCasts(ByVal FirstValue As UByte, ByVal SecondValue As UByte) As LongInt
    Return (CLngInt(FirstValue) + CLngInt(SecondValue)) \ 2
End Function
Function SafeFloatCasts(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As Double
    Return (CDbl(FirstValue) + CDbl(SecondValue)) / 2.0
End Function
Function SafeSignedFloatCasts(ByVal FirstValue As LongInt, ByVal SecondValue As LongInt) As Double
    Return (CDbl(FirstValue) + CDbl(SecondValue)) / 2.0
End Function
Function NarrowedInputs(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As Double
    Return (CULng(FirstValue) + CULng(SecondValue)) / 2 ' MIDPOINT-WIN32: /
End Function
Function NestedGroups(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return ((FirstValue + SecondValue)) \ &H2 ' MIDPOINT: \
End Function
Function NamedScale(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + SecondValue) \ SCALE_VALUE
End Function
Function ComputedScale(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + SecondValue) \ (1 + 1)
End Function
Function OtherDivision(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + SecondValue) \ 3
End Function
Function OtherProduct(ByVal FirstValue As Double, ByVal SecondValue As Double) As Double
    Return (FirstValue + SecondValue) * 0.25
End Function
Function Subtraction(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue - SecondValue) \ 2
End Function
Function DirectCall(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (NextUnsigned() + SecondValue) \ 2 ' MIDPOINT: \
End Function
Function MixedIntegerDomains(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + CUByte(SecondValue)) \ 2 ' MIDPOINT: \
End Function
Function SplitFormula(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return FirstValue \ 2 + SecondValue \ 2
End Function
Function FloatConstantOffset(ByVal FirstValue As Double, ByVal SecondValue As Double) As Double
    Return (FirstValue + 5.0) / 2.0
End Function
Function KnownNegativeOffset(ByVal FirstValue As LongInt, ByVal SecondValue As LongInt) As LongInt
    Return (FirstValue + -5) \ 2 ' MIDPOINT: \
End Function
Function FieldAverage(ByRef Values As NumberPair) As ULongInt
    Return (Values.FirstValue + Values.SecondValue) \ 2 ' MIDPOINT: \
End Function
Function ArrayAverage(Values() As ULongInt) As ULongInt
    Return (Values(0) + Values(1)) Shr 1 ' MIDPOINT: Shr
End Function
#Define MAKE_SUM(a,b) ((a) + (b))
#Define TWO_VALUE 2
#Define SOURCE_VALUE(x) (x)
Function MacroSum(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return MAKE_SUM(FirstValue, SecondValue) \ 2
End Function
Function MacroScale(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + SecondValue) \ TWO_VALUE
End Function
Function MacroOperands(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (SOURCE_VALUE(FirstValue) + SOURCE_VALUE(SecondValue)) \ 2 ' MIDPOINT: \
End Function
Function SingleDivide(ByVal FirstValue As Single, ByVal SecondValue As Single) As Double
    Return (FirstValue + SecondValue) / 2.0 ' MIDPOINT: /
End Function
Function SingleHalf(ByVal FirstValue As Single, ByVal SecondValue As Single) As Double
    Return (FirstValue + SecondValue) * 0.5 ' MIDPOINT: *
End Function
Function WidenedSingle(ByVal FirstValue As Single, ByVal SecondValue As Single) As Double
    Return (CDbl(FirstValue) + CDbl(SecondValue)) / 2.0
End Function
' end of midpoint_boundaries.bas
