' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_option_explicit_qb_conditional.bas
'
' Purpose:
'
'     Verify that an inactive Option Explicit does not enable checking.
'
' Responsibilities:
'
'     - exercise conditional directive depth around a legacy option
'
' This file intentionally does NOT contain:
'
'     - an unconditional Option Explicit statement
'     - runtime test harness logic

#lang "fblite"

#if 0
Option Explicit
#endif

Dim itemCount As Integer
itemCount = 1
Print itemCount

' end of test_option_explicit_qb_conditional.bas
