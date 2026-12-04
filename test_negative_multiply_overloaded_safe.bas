' Project: FBLint regression tests
' --------------------------------
'
' File: test_negative_multiply_overloaded_safe.bas
'
' Purpose:
'
'     Ensure an overloaded user-defined multiplication is never treated as
'     built-in integer negation.
'
' Responsibilities:
'
'     - exercise a UDT multiplication overload whose operand is literal -1
'
' This file intentionally does NOT contain:
'
'     - built-in signed integer multiplication by -1

#lang "fb"

Type MultiplyValue
    Value As Long
End Type

Operator * (ByRef leftValue As MultiplyValue, _
    ByVal rightValue As Long) As MultiplyValue
    Dim As MultiplyValue result
    result.Value = leftValue.Value * rightValue
    Return result
End Operator

Sub CheckOverloadedNegativeMultiply(ByRef value As MultiplyValue)
    Dim As MultiplyValue result = value * -1
    Print result.Value
End Sub

' end of test_negative_multiply_overloaded_safe.bas
