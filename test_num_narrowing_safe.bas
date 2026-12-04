' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_num_narrowing_safe.bas
'
' Purpose:
'
'     Keep value-preserving numeric conversions outside FBL-NUM-003.
'
' Responsibilities:
'
'     - test widening integer and floating-point conversions
'     - test an explicit narrowing conversion
'     - test representable numeric literals
'
' This file intentionally does NOT contain:
'
'     - implicit conversion from a wider variable
'     - target-sized Integer width assumptions

#lang "fb"

Sub CheckSafeConversions(ByVal narrowByte As Byte, _
    ByVal narrowShort As Short, ByVal smallUnsigned As UByte, _
    ByVal singleValue As Single)

    Dim As LongInt widenedInteger = narrowByte
    Dim As Double exactDouble = narrowShort
    Dim As Double widenedFloat = singleValue
    Dim As Single exactSingle = smallUnsigned
    Dim As Byte explicitCast = CByte(narrowByte)
    Dim As Byte smallLiteral = 1
    Dim As Single floatLiteral = 1.0

    Print widenedInteger, exactDouble, widenedFloat, exactSingle, _
        explicitCast, smallLiteral, floatLiteral
End Sub

' end of test_num_narrowing_safe.bas
