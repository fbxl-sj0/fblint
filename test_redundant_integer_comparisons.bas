' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_redundant_integer_comparisons.bas
'
' Purpose:
'
'     Verify compiler-grounded detection of redundant selected integer
'     comparisons joined by one logical operator.
'
' Responsibilities:
'
'     - cover implication in And, AndAlso, Or, and OrElse expressions
'     - keep unrelated, mixed-type, call-based, and different-variable pairs quiet
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - general path-sensitive range analysis

#lang "fb"

Function GetComparisonLimit() As Long
    Return 10
End Function

Sub CheckRedundantIntegerComparisons()
    Dim status As Long
    Dim otherStatus As Long
    Dim fraction As Double
    Dim unsignedStatus As UInteger

    If status <= 400 AndAlso status < 500 Then Print "EXPECTED-001" ' EXPECT: FBL-BOOL-019
    If status = 4 And status >= 4 Then Print "EXPECTED-002" ' EXPECT: FBL-BOOL-019
    If status > 500 OrElse status > 400 Then Print "EXPECTED-003" ' EXPECT: FBL-BOOL-019
    If status < -10 Or status <= -5 Then Print "EXPECTED-004" ' EXPECT: FBL-BOOL-019
    If status > 4 AndAlso status > 4 Then Print "EXPECTED-005" ' EXPECT: FBL-BOOL-019
    If 400 >= status And status < 500 Then Print "EXPECTED-006" ' EXPECT: FBL-BOOL-019
    If status <> 5 OrElse status > 5 Then Print "EXPECTED-007" ' EXPECT: FBL-BOOL-019

    If status > 0 AndAlso status < 10 Then Print "SAFE-001"
    If status <= 400 AndAlso status > 500 Then Print "SAFE-002"
    If status > 500 OrElse status < 100 Then Print "SAFE-003"
    If status <= 400 AndAlso otherStatus < 500 Then Print "SAFE-004"
    If fraction <= 400 AndAlso fraction < 500 Then Print "EXPECTED-FLOATING" ' EXPECT: FBL-BOOL-019
    If unsignedStatus <= 400 AndAlso unsignedStatus < 500 Then Print "EXPECTED-UNSIGNED" ' EXPECT: FBL-BOOL-019
    If status > GetComparisonLimit() AndAlso status > 5 Then Print "SAFE-007"
End Sub

' end of test_redundant_integer_comparisons.bas
