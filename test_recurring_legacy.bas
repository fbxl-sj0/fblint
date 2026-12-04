'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_recurring_legacy.bas
'
' Purpose:
'
'     Cover QB file syntax and the unsupported VB error-handling spelling.
'
' Responsibilities:
'
'     - mark expected diagnostics on source intended for linting only
'     - distinguish handler removal from handler installation
'
' This file intentionally does NOT contain:
'
'     - runnable application behavior
'
#lang "qb"
Dim h As Integer, value As Integer
h = FreeFile
Open "I", #h, "fixture.txt"
Write #h, value ' The rejected handler syntax prevents an accepted I/O model.
Close #h
On Error Resume Next ' EXPECT: FBL-ERR-011
On Error GoTo 0

' end of test_recurring_legacy.bas
