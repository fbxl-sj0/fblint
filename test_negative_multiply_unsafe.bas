' Project: FBLint regression tests
' --------------------------------
'
' File: test_negative_multiply_unsafe.bas
'
' Purpose:
'
'     Cover compiler-confirmed signed integer multiplication by negative one.
'
' Responsibilities:
'
'     - exercise both operand orders and harmless grouping parentheses
'
' This file intentionally does NOT contain:
'
'     - unsigned, floating-point, promoted, or overloaded multiplication

#lang "fb"

Sub CheckNegativeMultiply(ByVal number As Long, _
    ByVal extendedNumber As LongInt, ByVal targetSizedNumber As Integer)
    Dim As Long result = number * -1 ' EXPECT: FBL-NUM-036
    Dim As Long reverseResult = -1 * number ' EXPECT: FBL-NUM-036
    Dim As Long groupedResult = (number) * (-1) ' EXPECT: FBL-NUM-036
    Dim As LongInt extendedResult = extendedNumber * -1 ' EXPECT: FBL-NUM-036
    Dim As Integer targetSizedResult = targetSizedNumber * -1 ' EXPECT: FBL-NUM-036

    Print result, reverseResult, groupedResult, extendedResult
    Print targetSizedResult
End Sub

' end of test_negative_multiply_unsafe.bas
