' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_double_comparisons_unsafe.bas
'
' Purpose:
'
'     Cover compiler-confirmed comparison pairs that reduce to one relation.
'
' Responsibilities:
'
'     - test the six comparison combinations handled by FBL-BOOL-016
'     - verify both short-circuit and ordinary Boolean operators
'     - verify operand-order normalization and comparison grouping
'
' This file intentionally does NOT contain:
'
'     - floating, overloaded, or side-effecting operands
'     - multiline expressions

#lang "fb"

Sub CheckDoubleComparisons(ByVal firstValue As Long, _
    ByVal secondValue As Long)

    If (firstValue = secondValue) OrElse (firstValue < secondValue) Then Print "less or equal" ' EXPECT: FBL-BOOL-016
    If firstValue > secondValue Or secondValue = firstValue Then Print "greater or equal" ' EXPECT: FBL-BOOL-016
    If firstValue < secondValue OrElse secondValue < firstValue Then Print "not equal" ' EXPECT: FBL-BOOL-016
    If firstValue <= secondValue AndAlso firstValue >= secondValue Then Print "equal" ' EXPECT: FBL-BOOL-016
    If firstValue <> secondValue And firstValue >= secondValue Then Print "greater" ' EXPECT: FBL-BOOL-016
    If firstValue <> secondValue AndAlso firstValue <= secondValue Then Print "less" ' EXPECT: FBL-BOOL-016

End Sub

' end of test_double_comparisons_unsafe.bas
