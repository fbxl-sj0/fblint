' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_option_explicit_cmdline_dialect.bas
'
' Purpose:
'
'     Verify that FBL300 consumes the dialect actually selected by #cmdline.
'
' Responsibilities:
'
'     - exercise command-line-only QB selection without an explicit #lang
'
' This file intentionally does NOT contain:
'
'     - an explicit legacy dialect directive
'     - runtime test harness logic

#cmdline "-lang qb"

Dim itemCount As Integer
itemCount = 1
Let itemCount = 2 ' EXPECT: FBL-COMP-007
Print itemCount

' end of test_option_explicit_cmdline_dialect.bas
