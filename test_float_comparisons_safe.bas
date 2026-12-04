' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_float_comparisons_safe.bas
'
' Purpose:
'
'     Keep integer, zero and ordered comparisons quiet while recognizing
'     actual floating equality in helpers and computed operands.
'
' Responsibilities:
'
'     - check integer and ordered comparisons
'     - check zero, calls, and compound floating expressions
'     - review equality-named helpers by their selected operand types
'
' This file intentionally does NOT contain:
'
'     - assumptions that function names establish floating equality safety

#lang "fb"

Function NextFloatValue() As Double
    Static As Double value
    value += 1.0
    Return value
End Function

Function CompareEqualValues(ByVal leftValue As Single, _
    ByVal rightValue As Single) As Integer

    If leftValue = rightValue Then Return -1
    Return 0
End Function

Sub CheckSafeFloatComparisons(ByVal floatValue As Double, _
    ByVal firstInteger As Long, ByVal secondInteger As Long)

    If floatValue = 0 Then Print "integer zero"
    If floatValue <> 0.0 Then Print "floating zero"
    If 0.0 = floatValue Then Print "reversed floating zero"
    If firstInteger = secondInteger Then Print "integer equality"
    If floatValue < 1.0 Then Print "ordered floating comparison"
    If NextFloatValue() = NextFloatValue() Then Print "calls"
    If floatValue + 1.0 = floatValue + 1.0 Then Print "compound operands"

End Sub

' end of test_float_comparisons_safe.bas
