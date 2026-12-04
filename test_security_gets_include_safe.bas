' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_gets_include_safe.bas
'
' Purpose:
'
'     Ensure an included local procedure body suppresses the gets review
'     warning for calls bound to that implementation.
'
' Responsibilities:
'
'     - include a procedure implementation from a dependency module
'     - call the compiler-resolved procedure from the root source
'
' This file intentionally does NOT contain:
'
'     - an external C gets declaration
'     - runtime input or output

#Include Once "test_security_gets_include.bi"

Dim Result As Integer
Result = gets(1)

' end of test_security_gets_include_safe.bas
