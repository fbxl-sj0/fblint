' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_recurring_malformed.bas
'
' Purpose:
'
'     Exercise safe local analysis when active source is incomplete.
'
' Responsibilities:
'
'     - retain malformed source as lint-only input
'     - keep compiler-backed positive assertions in a separate fixture
'
' This file intentionally does NOT contain:
'
'     - a complete or executable FreeBASIC program
'
#lang "fb"

Sub IncompleteSource()
    Dim
    Open(
    Do Until
    Loop
    Print Iif(
End Sub

' end of test_recurring_malformed.bas
