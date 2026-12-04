' Project: fb-linter native security API tests
' File: test_native_security_crt.bas
' Purpose: Exercise the installed FreeBASIC CRT declarations.
' Responsibilities: C char-pointer ABI and the SYSTEM exit distinction.
' This file intentionally does NOT execute a command during testing.
#lang "fb"
#include once "crt/stdlib.bi"
#include once "crt/stdio.bi"
Dim As Long StatusCode
StatusCode = system_("echo hello") ' SECURITY:FBL-SEC-009:system_:1
StatusCode = system_(NULL)
System 0

' end of test_native_security_crt.bas
