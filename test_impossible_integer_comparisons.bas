' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_impossible_integer_comparisons.bas
'
' Purpose:
'
'     Verify semantic detection of contradictory selected integer comparisons.
'
' Responsibilities:
'
'     - cover normalized bounds and integer-discrete interval edges
'     - keep floating-point, call-based, mixed-variable, and OR forms quiet
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - production application behavior

#lang "fb"

Function GetComparisonLimit() As Integer
    Return 10
End Function

Sub CheckImpossibleIntegerComparisons()
    Dim status As Integer
    Dim otherStatus As Integer
    Dim fraction As Double
    Dim unsignedStatus As UInteger

    If status <= 400 AndAlso status > 500 Then Print "EXPECTED-001" ' EXPECT: FBL-BOOL-018
    If 400 >= status And status > 500 Then Print "EXPECTED-002" ' EXPECT: FBL-BOOL-018
    If status = 4 AndAlso status <> 4 Then Print "EXPECTED-003" ' EXPECT: FBL-BOOL-018
    If status > 4 AndAlso status < 5 Then Print "EXPECTED-004" ' EXPECT: FBL-BOOL-018
    If -5 > status AndAlso status >= -5 Then Print "EXPECTED-005" ' EXPECT: FBL-BOOL-018

    If status >= 300 AndAlso status <= 400 Then Print "SAFE-001"
    If status < 100 OrElse status > 500 Then Print "SAFE-002"
    If status <= 400 AndAlso otherStatus > 500 Then Print "SAFE-003"
    If fraction <= 400 AndAlso fraction > 500 Then Print "EXPECTED-FLOATING" ' EXPECT: FBL-BOOL-018
    If unsignedStatus < 100 AndAlso unsignedStatus > 400 Then Print "EXPECTED-UNSIGNED" ' EXPECT: FBL-BOOL-018
    If status > GetComparisonLimit() AndAlso status < 5 Then Print "SAFE-006"
End Sub

' end of test_impossible_integer_comparisons.bas
