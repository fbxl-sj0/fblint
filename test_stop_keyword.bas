' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_stop_keyword.bas
'
' Purpose:
'
'     Verify that FBL-CF-012 identifies executable built-in Stop statements.
'
' Responsibilities:
'
'     - require compiler-backed recognition of one Stop statement
'     - keep comments and string contents quiet
'
' This file intentionally does NOT contain:
'
'     - a runnable test program
'     - any changes to the FreeBASIC compiler

#lang "fb"

Sub TestStopKeyword()
    Dim message As String = "Stop"
    ' Stop in a comment is not executable.
    Stop ' EXPECT: FBL-CF-012
    Print message
End Sub

' end of test_stop_keyword.bas
