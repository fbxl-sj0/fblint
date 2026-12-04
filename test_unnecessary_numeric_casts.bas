' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_unnecessary_numeric_casts.bas
'
' Purpose:
'
'     Cover redundant numeric conversions confirmed by the compiler.
'
' Responsibilities:
'
'     - check built-in conversions whose input and result types match
'     - preserve conversions that change the actual compiler type
'     - distinguish native Integer promotions from fixed-width Long operands
'
' This file intentionally does NOT contain:
'
'     - pointer conversions
'     - conversions whose semantic output is incomplete

#lang "fb"

Sub CheckRedundantNumericCasts(ByVal byteValue As Byte, _
    ByVal uByteValue As UByte, ByVal longValue As Long, _
    ByVal uLongIntValue As ULongInt, ByVal singleValue As Single, _
    ByVal doubleValue As Double, ByVal integerValue As Integer)

    byteValue = CByte(byteValue)
    uByteValue = CUByte(uByteValue)
    longValue = CLng(longValue)
    uLongIntValue = CULngInt(uLongIntValue)
    singleValue = CSng(singleValue)
    doubleValue = CDbl(doubleValue)
    integerValue = CInt(integerValue)
    longValue = Cast(Long, longValue)
    longValue = CLng(integerValue)
    longValue = CLng(longValue + 1)
    longValue = CLng(7)
End Sub

' end of test_unnecessary_numeric_casts.bas
