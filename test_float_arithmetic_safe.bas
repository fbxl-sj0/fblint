' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_float_arithmetic_safe.bas
'
' Purpose:
'
'     Keep floating comparisons and integer arithmetic outside the rule.
'
' Responsibilities:
'
'     - verify an explicit opt-in is required
'     - distinguish floating comparisons from arithmetic
'
' This file intentionally does NOT contain:
'
'     - nonconstant Single or Double arithmetic
'
#lang "fb"

Sub CheckWithoutFloatArithmetic(ByVal integerValue As Long, _
    ByVal otherInteger As Long, ByVal floatingValue As Double)

    Print integerValue + otherInteger
    If floatingValue < 1.0 Then Print "floating comparison"
    Print floatingValue

End Sub

' end of test_float_arithmetic_safe.bas
