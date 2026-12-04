' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_option_explicit_include_safe.bas
'
' Purpose:
'
'     Verify that the compiler accepts explicit checking from an include.
'
' Responsibilities:
'
'     - declare a legacy dialect and include a possible option statement
'
' This file intentionally does NOT contain:
'
'     - a repeated Option Explicit statement
'     - runtime test harness logic

#lang "fblite"
#include once "test_option_explicit_include.bi"

Dim itemCount As Integer
itemCount = 1
Print itemCount

' end of test_option_explicit_include_safe.bas
