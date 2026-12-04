' Project: FBLint regression tests
' --------------------------------
'
' File: test_manual_range_patterns.bas
'
' Purpose:
'
'     Verify the compiler-backed contiguous Select Case range check.
'
' Responsibilities:
'
'     - accept contiguous integer lists in Select Case As Const
'     - reject ordinary, nested, named-constant, and incomplete cases
'
' This file intentionally does NOT contain:
'
'     - non-FreeBASIC compilation paths
'     - source rewrites
'
#lang "fb"

Dim As Integer Choice
Dim As Double RealChoice
Dim As String TextChoice
Const NamedChoice = 10

Select Case As Const Choice
Case 9, 7, 8 ' EXPECT: FBL-CASE-011
    Print "integer"
Case 1, 2
    Print "pair"
Case 12, 13, 15
    Print "sparse"
Case NamedChoice, 70, 71
    Print "named"
Case Else
    Print "finished"
End Select

Select Case RealChoice
Case 20, 21, 22
    Print "real"
Case Else
    Print "finished"
End Select

Select Case TextChoice
Case "alpha", "beta", "gamma"
    Print "text"
Case Else
    Print "finished"
End Select

Select Case As Const Choice
Case 100
    Select Case Choice
    Case 201, 202, 203
        Print "nested"
    Case Else
        Print "nested"
    End Select
Case 302, 300, 301 ' EXPECT: FBL-CASE-011
    Print "outer"
Case Else
    Print "finished"
End Select

' end of test_manual_range_patterns.bas
