' Project: fb-linter native unsafe API tests
' File: test_native_unsafe_crt.bas
' Purpose: Verify actual installed CRT declarations, including ByRef char forms.
' Responsibilities: Real C header linkage and native call ownership.
' This file intentionally does NOT run its potentially unsafe operations.
#lang "fb"
#include once "crt/stdio.bi"
#include once "crt/string.bi"
#include once "crt/io.bi"
Dim As ZString * 32 Buffer
Dim As ZString Ptr UnknownBuffer, ResultPointer
ResultPointer = gets(Buffer) ' UNSAFE:FBL-SEC-011:gets:1
ResultPointer = strcpy(UnknownBuffer, "text") ' UNSAFE:FBL-SEC-012:strcpy:1
ResultPointer = strcpy(Buffer, "text")
ResultPointer = strcat(Buffer, "text") ' UNSAFE:FBL-SEC-012:strcat:1
ResultPointer = _mktemp(Buffer) ' UNSAFE:FBL-SEC-019:_mktemp:1
' end of test_native_unsafe_crt.bas
