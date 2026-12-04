' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_compiler_warnings_disabled.bas
'
' Purpose:
'
'     Verify that COMP-003 relies on an explicit compiler directive rather
'     than compiler-command text found in an ordinary string.
'
' Responsibilities:
'
'     - provide a literal #cmdline directive that disables warnings
'     - compile as an ordinary FreeBASIC module
'
' This file intentionally does NOT contain:
'
'     - build-script command analysis
'     - runtime test harness logic
'
#lang "fb"
#cmdline "-w all -w none"

Sub TestCompilerWarningsDisabled()
End Sub

' end of test_compiler_warnings_disabled.bas
