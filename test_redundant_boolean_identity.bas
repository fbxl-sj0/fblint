' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_redundant_boolean_identity.bas
'
' Purpose:
'
'     Verify compiler-grounded detection of neutral Boolean operands.
'
' Responsibilities:
'
'     - cover And, AndAlso, Or, and OrElse in conditions and expressions
'     - retain side-effecting operands and nested logical expressions
'     - verify both operand orders and parenthesized literals
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - compiler-less rule expectations

#lang "fb"

Function SideEffectFlag(ByRef CallCount As Integer) As Boolean
    CallCount += 1
    Return True
End Function

Sub CheckBooleanIdentity(ByVal Flag As Boolean, _
    ByVal OtherFlag As Boolean, ByRef CallCount As Integer)

    Dim As Boolean Result

    If Flag And True Then Result = True ' EXPECT: FBL-BOOL-020
    If True And Flag Then Result = True ' EXPECT: FBL-BOOL-020
    If Flag AndAlso True Then Result = True ' EXPECT: FBL-BOOL-020
    If True AndAlso Flag Then Result = True ' EXPECT: FBL-BOOL-020
    If Flag Or False Then Result = True ' EXPECT: FBL-BOOL-020
    If False Or Flag Then Result = True ' EXPECT: FBL-BOOL-020
    If Flag OrElse False Then Result = True ' EXPECT: FBL-BOOL-020
    If False OrElse Flag Then Result = True ' EXPECT: FBL-BOOL-020

    Result = Flag And True ' EXPECT: FBL-BOOL-020
    Result = True And Flag ' EXPECT: FBL-BOOL-020
    Result = Flag AndAlso True ' EXPECT: FBL-BOOL-020
    Result = True AndAlso Flag ' EXPECT: FBL-BOOL-020
    Result = Flag Or False ' EXPECT: FBL-BOOL-020
    Result = False Or Flag ' EXPECT: FBL-BOOL-020
    Result = Flag OrElse False ' EXPECT: FBL-BOOL-020
    Result = False OrElse Flag ' EXPECT: FBL-BOOL-020
    Result = (Flag = OtherFlag) And True ' EXPECT: FBL-BOOL-020

    Result = SideEffectFlag(CallCount) And True ' EXPECT: FBL-BOOL-020
    Result = True AndAlso SideEffectFlag(CallCount) ' EXPECT: FBL-BOOL-020
    Result = SideEffectFlag(CallCount) Or False ' EXPECT: FBL-BOOL-020
    Result = False OrElse SideEffectFlag(CallCount) ' EXPECT: FBL-BOOL-020

    Result = (Flag And True) AndAlso OtherFlag ' EXPECT: FBL-BOOL-020
    Result = Flag And True AndAlso OtherFlag ' EXPECT: FBL-BOOL-020
    Result = Flag And (True) ' EXPECT: FBL-BOOL-020
End Sub

Function ReturnBooleanIdentity(ByVal Flag As Boolean) As Boolean
    Return Flag Or (False) ' EXPECT: FBL-BOOL-020
End Function

' end of test_redundant_boolean_identity.bas
