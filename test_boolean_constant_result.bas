' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_boolean_constant_result.bas
'
' Purpose:
'
'     Verify compiler-backed Boolean logical expressions with a fixed result.
'
' Responsibilities:
'
'     - cover built-in And/Or annihilators and complementary operands
'     - verify both operand orders and parenthesized source
'
' This file intentionally does NOT contain:
'
'     - compiler-less rule expectations
'     - short-circuit or side-effecting operands

#lang "fb"

Sub CheckBooleanConstantResult()
    Dim As Boolean Flag
    Dim As Boolean Result

    Result = Flag And False ' EXPECT: FBL-BOOL-023
    Result = False And Flag ' EXPECT: FBL-BOOL-023
    Result = Flag Or True ' EXPECT: FBL-BOOL-023
    Result = True Or Flag ' EXPECT: FBL-BOOL-023
    Result = Flag And Not Flag ' EXPECT: FBL-BOOL-023
    Result = Not Flag And Flag ' EXPECT: FBL-BOOL-023
    Result = Flag Or Not Flag ' EXPECT: FBL-BOOL-023
    Result = Not Flag Or Flag ' EXPECT: FBL-BOOL-023
    Result = (Flag) And Not (Flag) ' EXPECT: FBL-BOOL-023

    If Result Then Flag = True
End Sub

' end of test_boolean_constant_result.bas
