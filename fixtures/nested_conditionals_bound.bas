' Project: fb-linter regression fixtures
' File: nested_conditionals_bound.bas
' Purpose: Keep compiler-bound ordinary IIf functions out of intrinsic checks.
' Responsibilities: OPTION NOKEYWORD and nested ordinary calls.
' This file intentionally does NOT use the builtin conditional expression.
#Lang "fblite"
Option NoKeyword IIf

Function IIf(ByVal Condition As Integer, ByVal LeftValue As Integer, ByVal RightValue As Integer) As Integer
    Return LeftValue + RightValue + Condition
End Function

Dim As Integer Result = IIf(1, IIf(2, 3, 4), 5)

' end of nested_conditionals_bound.bas
