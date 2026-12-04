' Project: fb-linter manual midpoint fixtures
' File: manual_midpoint.bas
' Purpose: Mark averaging operations with an overflowing selected sum domain.
' Responsibilities: Native promotions, scaling forms and rounding boundaries.
' This file intentionally does NOT execute subject routines or rewrite formulas.
#lang "fb"
Function UnsignedDivide(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + SecondValue) \ 2 ' MIDPOINT: \
End Function
Function SignedDivide(ByVal FirstValue As LongInt, ByVal SecondValue As LongInt) As LongInt
    Return (FirstValue + SecondValue) \ 2 ' MIDPOINT: \
End Function
Function FloatingDivide(ByVal FirstValue As Double, ByVal SecondValue As Double) As Double
    Return (FirstValue + SecondValue) / 2.0 ' MIDPOINT: /
End Function
Function FloatingMultiply(ByVal FirstValue As Double, ByVal SecondValue As Double) As Double
    Return (FirstValue + SecondValue) * 0.5 ' MIDPOINT: *
End Function
Function LeftHalf(ByVal FirstValue As Double, ByVal SecondValue As Double) As Double
    Return 0.5 * (FirstValue + SecondValue) ' MIDPOINT: *
End Function
Function UnsignedShift(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt) As ULongInt
    Return (FirstValue + SecondValue) Shr 1 ' MIDPOINT: Shr
End Function
Function PromotedLong(ByVal FirstValue As ULong, ByVal SecondValue As ULong) As Double
    Return (FirstValue + SecondValue) / 2 ' MIDPOINT-WIN32: /
End Function
Function PromotedBytes(ByVal FirstValue As UByte, ByVal SecondValue As UByte) As UByte
    Return (FirstValue + SecondValue) \ 2
End Function
Function SignedShift(ByVal FirstValue As LongInt, ByVal SecondValue As LongInt) As LongInt
    Return (FirstValue + SecondValue) Shr 1
End Function
Function CeilingPattern(ByVal FirstValue As ULongInt) As ULongInt
    Return (FirstValue + 1) \ 2
End Function
Function MoreTerms(ByVal FirstValue As ULongInt, ByVal SecondValue As ULongInt, ByVal ThirdValue As ULongInt) As ULongInt
    Return (FirstValue + SecondValue + ThirdValue) \ 2
End Function
Function KnownSafe() As ULongInt
    Return (8ULL + 8ULL) \ 2
End Function
' end of manual_midpoint.bas
