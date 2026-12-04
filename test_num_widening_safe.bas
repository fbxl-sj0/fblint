' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_num_widening_safe.bas
'
' Purpose:
'
'     Keep same-width multiplication outside the widening warning.
'
' Responsibilities:
'
'     - test a Long product stored as Long
'
' This file intentionally does NOT contain:
'
'     - a wider result type
'     - multiplication inside a pointer offset or return expression

#lang "fb"

Sub StoreSameWidthProduct(ByVal leftValue As Long, ByVal rightValue As Long)
    Dim As Long productResult = leftValue * rightValue
    Print productResult
End Sub

' end of test_num_widening_safe.bas
