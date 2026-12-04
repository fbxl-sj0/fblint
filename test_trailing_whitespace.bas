'
' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_trailing_whitespace.bas
'
' Purpose:
'
'     Verify that trailing whitespace remains visible as a formatting warning
'     without becoming a build-blocking linter error.
'
' Responsibilities:
'
'     - retain one deliberate trailing space for FBL001 coverage
'
' This file intentionally does NOT contain:
'
'     - syntax or runtime errors
'

#lang "fb"

Print "trailing whitespace" 

' end of test_trailing_whitespace.bas
