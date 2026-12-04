' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_num_widening_already_wide_safe.bas
'
' Purpose:
'
'     Keep an already-wide integer multiplication clear when its result is
'     assigned without another widening conversion.
'
' Responsibilities:
'
'     - test LongInt operands and a LongInt destination
'
' This file intentionally does NOT contain:
'
'     - a narrow intermediate product
'     - a wider destination type

#lang "fb"

Sub StoreAlreadyWideProduct()
    Dim As LongInt leftValue = 2
    Dim As LongInt rightValue = 3
    Dim As LongInt productResult = leftValue * rightValue
    Print productResult
End Sub

' end of test_num_widening_already_wide_safe.bas
