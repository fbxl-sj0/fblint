' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_option_explicit_fblite.bas
'
' Purpose:
'
'     Verify that legacy Option Explicit advice uses active source evidence.
'
' Responsibilities:
'
'     - identify an explicit FBLite dialect
'     - keep a comment mentioning Option Explicit from suppressing the rule
'
' This file intentionally does NOT contain:
'
'     - conditional compiler configuration
'     - runtime test harness logic

#lang "fblite"

' Option Explicit in this comment must not count as a declaration.
Dim itemCount As Integer
itemCount = 1
Print itemCount
Print "Option Explicit in a string is not a declaration."

' end of test_option_explicit_fblite.bas
