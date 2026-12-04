'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_bool_constant_condition.bas
'
' Purpose:
'
'     Verify literal and compiler-folded constant If conditions.
'
' Responsibilities:
'
'     - detect constant If and ElseIf predicates
'     - reject constant subexpressions inside dynamic conditions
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

Sub ConstantPredicates()
    If 1 = 1 Then ' EXPECT: FBL-BOOL-007
        Print "first"
    ElseIf 2 < 1 Then ' EXPECT: FBL-BOOL-007
        Print "second"
    End If

    If FixedLimit = 4 Then ' EXPECT: FBL-BOOL-007
        Print "named constant"
    End If

    If False Then ' NOSEM: FBL-BOOL-007 EXPECT: FBL-BOOL-007
        Print "false literal"
    End If

    If 0 Then ' NOSEM: FBL-BOOL-007 EXPECT: FBL-BOOL-007
        Print "zero literal"
    End If

    If -1 Then ' NOSEM: FBL-BOOL-007 EXPECT: FBL-BOOL-007
        Print "true integer literal"
    End If

    If 1 Then ' NOSEM: FBL-BOOL-007 EXPECT: FBL-BOOL-007
        Print "one literal"
    End If

    If True Then ' NOSEM: FBL-BOOL-007 EXPECT: FBL-BOOL-007
        Print "true literal"
    End If
End Sub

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

' end of test_bool_constant_condition.bas
