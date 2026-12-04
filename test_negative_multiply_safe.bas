' Project: FBLint regression tests
' --------------------------------
'
' File: test_negative_multiply_safe.bas
'
' Purpose:
'
'     Distinguish selected numeric multiplication from unsupported unsigned forms.
'
' Responsibilities:
'
'     - cover unsigned, floating, promoted, computed, cast, and call operands
'
' This file intentionally does NOT contain:
'
'     - execution of exceptional or overflowing arithmetic

#lang "fb"

Function ReadLong() As Long
    Return 2
End Function

Sub CheckNegativeMultiplyBoundaries(ByVal number As Long, _
    ByVal smallNumber As Byte, ByVal unsignedNumber As ULong, _
    ByVal realNumber As Double)
    Dim As Long promotedResult = smallNumber * -1 ' EXPECT: FBL-NUM-036
    Dim As ULong unsignedResult = unsignedNumber * -1 ' EXPECT: FBL-NUM-036 (linux-64)
    Dim As Double floatingResult = realNumber * -1 ' EXPECT: FBL-NUM-036
    Dim As Long computedResult = number * (0 - 1) ' EXPECT: FBL-NUM-036
    Dim As Long castResult = number * CLng(-1) ' EXPECT: FBL-NUM-036
    Dim As Long callResult = ReadLong() * -1 ' EXPECT: FBL-NUM-036

    Print promotedResult, unsignedResult, floatingResult
    Print computedResult, castResult, callResult
End Sub

' end of test_negative_multiply_safe.bas
