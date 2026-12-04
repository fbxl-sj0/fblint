' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_empty_print_string.bas
'
' Purpose:
'
'     Check compiler-confirmed empty text and newline-only output.
'
' Responsibilities:
'
'     - accept Print and ? and file PRINT with constant empty text
'     - reject file output, suppressed newlines, and additional expressions
'
' This file intentionally does NOT contain:
'
'     - unsafe output execution
'     - Print Using or printer output checks

#lang "fb"

Sub CheckEmptyPrintString(ByVal condition As Integer)
    Print "" ' EXPECT: FBL-IO-019
    ? "" ' EXPECT: FBL-IO-019

    Print "";
    Print #1, "" ' EXPECT: FBL-IO-019
    Print "text"
    Print
    Print "" & "text"
    If condition Then Print "" ' EXPECT: FBL-IO-019
    Print "" : Print "" ' EXPECT: FBL-IO-019 x2
    Print """"
End Sub

' end of test_empty_print_string.bas
