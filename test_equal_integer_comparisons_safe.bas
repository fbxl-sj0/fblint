' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_equal_integer_comparisons_safe.bas
'
' Purpose:
'
'     Keep unrelated and semantically unsafe-to-fold comparisons outside
'     FBL-NUM-021.
'
' Responsibilities:
'
'     - test distinct integer operands
'     - test floating-point self-comparison, which is not reflexive for NaN
'     - test calls and compound expressions with repeated source text
'
' This file intentionally does NOT contain:
'
'     - direct same-identifier integer comparisons

#lang "fb"

Function NextIntegerValue() As Long
    Static sequenceValue As Long
    sequenceValue += 1
    Return sequenceValue
End Function

Sub CheckSafeComparisons(ByVal firstValue As Long, _
    ByVal secondValue As Long, ByVal floatingValue As Double, _
    ByRef textValue As String)

    If firstValue = secondValue Then Print "distinct integer variables"
    If floatingValue = floatingValue Then Print "floating self-comparison"
    If firstValue + 1 = firstValue + 1 Then Print "compound operands"
    If NextIntegerValue() = NextIntegerValue() Then Print "function calls"
    If textValue = textValue Then Print "string self-comparison"

End Sub

' end of test_equal_integer_comparisons_safe.bas
