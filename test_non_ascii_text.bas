'
' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_non_ascii_text.bas
'
' Purpose:
'
'     Verify that ordinary Unicode source text receives an encoding-portability
'     warning rather than an error.
'
' Responsibilities:
'
'     - retain a non-ASCII UTF-8 string literal for FBL004 coverage
'
' This file intentionally does NOT contain:
'
'     - encoding conversion code
'     - platform-specific output handling
'

#lang "fb"

Print "FreeBASIC: μ"

' end of test_non_ascii_text.bas
