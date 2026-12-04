' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_printf_format_arguments_safe.bas
'
' Purpose:
'
'     Keep complete, dynamic, positional, and C-permitted extra-argument
'     printf calls outside FBL-FMT-004.
'
' Responsibilities:
'
'     - cover complete format directives and escaped percent signs
'     - ensure unsupported format forms are skipped conservatively
'
' This file intentionally does NOT contain:
'
'     - invalid C format strings
'     - runtime output assertions

#lang "fb"

#include once "crt/stdio.bi"

Sub TestCrtPrintfFormatSafeCases()
    Dim As ZString Ptr runtimeFormat = @"%d %s"

    printf("value %d", 7)
    printf("literal %% only")
    printf("value %d", 7, 8)
    printf(runtimeFormat, 7)
    printf("value %2$d", 7)
End Sub

' end of test_printf_format_arguments_safe.bas
