'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_bool_constant_condition_safe.bas
'
' Purpose:
'
'     Verify dynamic If predicates are not treated as constant.
'
' Responsibilities:
'
'     - retain comparisons involving local values
'     - retain predicates containing calls or only constant subexpressions
'
' This file intentionally does NOT contain:
'
'     - module-scope runtime behavior
'     - diagnostic suppressions
'
#lang "fb"

Const FixedLimit As Integer = 4

Function ReadDynamicValue() As Integer
    Return 1
End Function

Sub DynamicPredicates(ByVal value As Integer)
    If value = 1 Then
        Print "variable comparison"
    ElseIf FixedLimit = value Then
        Print "constant and variable"
    End If

    If ReadDynamicValue() = 1 Then
        Print "function call"
    End If

    If (1 = 1) AndAlso value = 2 Then
        Print "constant subexpression"
    End If
End Sub

' end of test_bool_constant_condition_safe.bas
