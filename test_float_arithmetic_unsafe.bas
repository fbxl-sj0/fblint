' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_float_arithmetic_unsafe.bas
'
' Purpose:
'
'     Cover selected floating-point arithmetic in compiler-confirmed ASTs.
'
' Responsibilities:
'
'     - test Single addition, subtraction, multiplication, and division
'     - keep the rule opt-in to match Clippy's restriction-level default
'
' This file intentionally does NOT contain:
'
'     - constant-folded, power, or unary-only floating-point expressions
'     - integer arithmetic
'
#lang "fb"

Sub CheckFloatArithmetic(ByVal firstValue As Single, _
    ByVal secondValue As Single)

    Print firstValue + secondValue
    Print firstValue - secondValue
    Print firstValue * secondValue
    Print firstValue / secondValue
End Sub

' end of test_float_arithmetic_unsafe.bas
