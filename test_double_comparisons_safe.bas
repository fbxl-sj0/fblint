' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_double_comparisons_safe.bas
'
' Purpose:
'
'     Keep unsafe or unsupported comparison rewrites outside FBL-BOOL-016.
'
' Responsibilities:
'
'     - distinguish different operand pairs and compound expressions
'     - retain unordered floating comparisons and side-effecting operands
'     - reject Boolean relations that have no single equivalent comparison
'     - reject a pair whose normalized relations are already identical
'
' This file intentionally does NOT contain:
'
'     - direct integer comparison pairs covered by the unsafe fixture

#lang "fb"

Function NextLongValue() As Long
    Static nextValue As Long
    nextValue += 1
    Return nextValue
End Function

Sub CheckSafeDoubleComparisons(ByVal firstValue As Long, _
    ByVal secondValue As Long, ByVal thirdValue As Long, _
    ByVal firstFloat As Double, ByVal secondFloat As Double, _
    ByVal firstFlag As Boolean, ByVal secondFlag As Boolean)

    If firstValue = secondValue OrElse firstValue < thirdValue Then Print "different pair"
    If firstValue = secondValue OrElse firstValue + 1 < secondValue Then Print "compound"
    If NextLongValue() = secondValue OrElse firstValue < secondValue Then Print "call"
    ' NaN makes both ordering tests false, while <> would be true.
    If firstFloat < secondFloat OrElse firstFloat > secondFloat Then Print "unordered floating"
    If firstFlag = secondFlag OrElse firstFlag <> secondFlag Then Print "boolean"
    If firstValue < secondValue OrElse secondValue > firstValue Then Print "same relation"
    If firstValue = firstValue OrElse firstValue < firstValue Then Print "same variable"

End Sub

' end of test_double_comparisons_safe.bas
