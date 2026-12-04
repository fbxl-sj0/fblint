' Project: FBLint shell regression fixture
' ---------------------------------------
'
' File: test_shell_rem_comment_safe.bas
'
' Purpose:
'
'     Verify shell diagnostics ignore a REM comment after a statement
'     separator.
'
' Responsibilities:
'
'     - protect FBL-PAIR-006 from comment text
'     - protect FBL-SEC-002 from comment text
'
' This file intentionally does NOT contain:
'
'     - an executable Shell statement
'     - an external process call

#lang "fb"

Print "ignored": REM CALL SHELL("relative-tool.exe")

' end of test_shell_rem_comment_safe.bas
