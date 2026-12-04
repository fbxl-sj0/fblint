' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_implicit_function_result_fb_safe.bas
'
' Purpose:
'
'     Confirm modern fb mode is outside the legacy implicit-type check.
'
' Responsibilities:
'
'     - compile an explicitly typed modern Function
'     - ensure the legacy-only rule stays quiet
'
' This file intentionally does NOT contain:
'
'     - legacy dialect syntax
'     - application behavior
'
#lang "fb"

Function ExplicitModernResult() As Integer
    Return 7
End Function

Print ExplicitModernResult()

' end of test_implicit_function_result_fb_safe.bas
