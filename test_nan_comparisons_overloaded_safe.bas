' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_nan_comparisons_overloaded_safe.bas
'
' Purpose:
'
'     Keep overloaded user-defined comparisons outside the CRT NaN check.
'
' Responsibilities:
'
'     - compare a UDT to the CRT nan result through a custom operator
'
' This file intentionally does NOT contain:
'
'     - built-in comparisons with a CRT NaN constructor

#lang "fb"
#include once "crt/math.bi"

Type FloatBox
    value As Double
End Type

Operator = (ByRef leftValue As FloatBox, _
    ByVal rightValue As Double) As Boolean
    Return leftValue.value = rightValue
End Operator

Sub CheckOverloadedNaNComparison()
    Dim As FloatBox value
    If value = nan("") Then Print "overloaded comparison"
End Sub

' end of test_nan_comparisons_overloaded_safe.bas
