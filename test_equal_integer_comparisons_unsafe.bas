' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_equal_integer_comparisons_unsafe.bas
'
' Purpose:
'
'     Cover comparisons that use the same compiler-confirmed integer
'     variable on both sides.
'
' Responsibilities:
'
'     - test all six comparison operators for a compiler-typed integer
'     - verify FreeBASIC's case-insensitive identifier matching
'
' This file intentionally does NOT contain:
'
'     - floating-point operands, where NaN changes comparison behavior
'     - function calls or overloaded operators

#lang "fb"

Sub CheckSignedIntegerComparisons(ByVal signedValue As Long)

    If signedValue = signedValue Then Print "equal"
    If signedValue <> signedValue Then Print "not equal"
    If signedValue < signedValue Then Print "less"
    If signedValue <= signedValue Then Print "less or equal"
    If signedValue > signedValue Then Print "greater"
    If signedValue >= SIGNEDVALUE Then Print "greater or equal"

End Sub

' end of test_equal_integer_comparisons_unsafe.bas
