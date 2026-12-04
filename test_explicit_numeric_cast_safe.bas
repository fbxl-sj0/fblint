' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_explicit_numeric_cast_safe.bas
'
' Purpose:
'
'     Keep value-preserving explicit conversions outside the loss warning.
'
' Responsibilities:
'
'     - test value-preserving direct numeric casts
'     - test exactly representable computed and literal values
'     - test widening conversions using actual target-sized Integer width
'
' This file intentionally does NOT contain:
'
'     - direct casts whose compiler-resolved types may lose values

#lang "fb"

Sub CheckExplicitCastSafe(ByVal narrowByte As Byte, _
    ByVal smallUnsigned As UByte, ByVal singleValue As Single)

    Dim As Long widenedInteger = CLng(narrowByte)
    Dim As Double widenedFloat = CDbl(singleValue)
    Dim As LongInt largeInteger = Cast(LongInt, smallUnsigned)
    Dim As Byte sameType = CByte(narrowByte)
    Dim As Single exactSingle = CSng(smallUnsigned)
    Dim As Long targetSized = CInt(narrowByte)
    Dim As Byte expressionCast = CByte(1 + 2)
    Dim As Byte literalCast = CByte(1)

    Print widenedInteger, widenedFloat, largeInteger, sameType, _
        exactSingle, targetSized, expressionCast, literalCast
End Sub

' end of test_explicit_numeric_cast_safe.bas
