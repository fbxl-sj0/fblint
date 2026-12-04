' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_option_explicit_qb_safe.bas
'
' Purpose:
'
'     Verify that a real QB Option Explicit statement satisfies FBL300.
'
' Responsibilities:
'
'     - declare a legacy dialect and explicit variable checking
'
' This file intentionally does NOT contain:
'
'     - implicit-variable examples
'     - runtime test harness logic

#lang "qb"

Option Explicit

Dim itemCount As Integer
itemCount = 1
Print itemCount

' end of test_option_explicit_qb_safe.bas
