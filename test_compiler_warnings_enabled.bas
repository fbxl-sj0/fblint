' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_compiler_warnings_enabled.bas
'
' Purpose:
'
'     Verify that COMP-003 respects later warning flags and ignores
'     conditional, comment, and out-of-stage directive text.
'
' Responsibilities:
'
'     - ensure a later -w all clears an earlier -w none
'     - ensure inactive or ignored directive text does not trigger the rule
'     - compile as an ordinary FreeBASIC module
'
' This file intentionally does NOT contain:
'
'     - build-script command analysis
'     - runtime test harness logic
'
#lang "fb"
#cmdline "-w none -w all"

' #cmdline "-w none" is comment text, not a compiler directive.
#if 0
#cmdline "-w none"
#endif

Sub TestCompilerWarningsEnabled()
End Sub

' FBC ignores #cmdline directives after module parsing has started.
#cmdline "-w none"

' end of test_compiler_warnings_enabled.bas
