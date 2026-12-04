' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_float_comparisons_unsafe.bas
'
' Purpose:
'
'     Cover exact floating-point equality checks on built-in numeric
'     operands that are not comparisons with numeric zero.
'
' Responsibilities:
'
'     - test Single and Double variables and literal operands
'     - cover decimal, exponent, and floating suffix spellings
'
' This file intentionally does NOT contain:
'
'     - zero comparisons, ordered comparisons, or compound operands
'     - calls and named constants whose semantics are not direct operands

#lang "fb"

Sub CheckFloatComparisons(ByVal singleValue As Single, _
    ByVal otherSingle As Single, ByVal doubleValue As Double)

    If singleValue = otherSingle Then Print "single equality"
    If singleValue <> otherSingle Then Print "single inequality"
    If singleValue = 1.25 Then Print "float variable and decimal literal"
    If 1.25 = singleValue Then Print "decimal literal and float variable"
    If doubleValue = 2D-3 Then Print "double exponent literal"
    If singleValue = 1 Then Print "float variable and integer literal"
    If 1F = 2F Then Print "float suffix literals"
    If 1.0 = 2.0 Then Print "decimal float literals"
    If doubleValue <> .5E+2 Then Print "leading-dot exponent literal"

End Sub

' end of test_float_comparisons_unsafe.bas
