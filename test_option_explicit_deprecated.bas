' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_option_explicit_deprecated.bas
'
' Purpose:
'
'     Verify that FBL300 recognizes the deprecated dialect explicitly.
'
' Responsibilities:
'
'     - exercise the legacy implicit-variable dialect boundary
'
' This file intentionally does NOT contain:
'
'     - an Option Explicit statement
'     - runtime test harness logic

#lang "deprecated"

Dim itemCount As Integer
itemCount = 1
Print itemCount

' end of test_option_explicit_deprecated.bas
