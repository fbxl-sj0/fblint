' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redundant_comparison_negation_safe.bas
'
' Purpose:
'
'     Protect comparison-negation cases that lack a safe inverse rewrite.
'
' Responsibilities:
'
'     - retain IEEE floating comparisons, which may be unordered
'     - retain overloaded and non-comparison NOT expressions
'
' This file intentionally does NOT contain:
'
'     - expected diagnostics
'     - integer comparison rewrites
'
#lang "fb"

Type ComparableValue
    Value As Integer
End Type

Operator < (ByRef LeftValue As ComparableValue, _
    ByRef RightValue As ComparableValue) As Boolean
    Return LeftValue.Value < RightValue.Value
End Operator

Sub CheckSafeNegations(ByVal FloatingLeft As Double, _
    ByVal FloatingRight As Double, ByVal Flag As Boolean, _
    ByRef LeftValue As ComparableValue, _
    ByRef RightValue As ComparableValue)

    Dim As Boolean Result

    Result = Not (FloatingLeft < FloatingRight)
    Result = Not (LeftValue < RightValue)
    Result = Not Flag
    Result = Not Not Flag

End Sub

' end of test_redundant_comparison_negation_safe.bas
