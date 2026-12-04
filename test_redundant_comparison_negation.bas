' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redundant_comparison_negation.bas
'
' Purpose:
'
'     Verify compiler-backed detection of negated built-in integer comparisons.
'
' Responsibilities:
'
'     - cover inverse forms of all six integer comparison operators
'     - cover signed, unsigned, and unparenthesized source expressions
'
' This file intentionally does NOT contain:
'
'     - compiler-less expectations
'     - floating-point or overloaded-operator cases
'
#lang "fb"

Sub CheckNegatedIntegerComparisons(ByVal LeftValue As Integer, _
    ByVal RightValue As Integer, ByVal UnsignedLeft As UInteger, _
    ByVal UnsignedRight As UInteger)

    Dim As Boolean Result

    Result = Not (LeftValue < RightValue) ' EXPECT: FBL-BOOL-021
    Result = Not (LeftValue <= RightValue) ' EXPECT: FBL-BOOL-021
    Result = Not (LeftValue > RightValue) ' EXPECT: FBL-BOOL-021
    Result = Not (LeftValue >= RightValue) ' EXPECT: FBL-BOOL-021
    Result = Not (LeftValue = RightValue) ' EXPECT: FBL-BOOL-021
    Result = Not (LeftValue <> RightValue) ' EXPECT: FBL-BOOL-021
    Result = Not UnsignedLeft < UnsignedRight ' EXPECT: FBL-BOOL-021

End Sub

' end of test_redundant_comparison_negation.bas
