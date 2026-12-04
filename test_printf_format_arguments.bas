' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_printf_format_arguments.bas
'
' Purpose:
'
'     Verify compiler-bound C printf-style format arity checks for supported
'     CRT stdio declarations.
'
' Responsibilities:
'
'     - check printf, fprintf, sprintf, and snprintf argument positions
'     - require width and precision stars to consume arguments
'
' This file intentionally does NOT contain:
'
'     - target-specific format extensions
'     - runtime output assertions

#lang "fb"

#include once "crt/stdio.bi"

Sub TestCrtPrintfFormatArguments()
    Dim As FILE Ptr fileHandle
    Dim As ZString * 80 outputBuffer

    printf("%d %s", 7) ' EXPECT: FBL-FMT-004
    printf("%*.*f", 8) ' EXPECT: FBL-FMT-004
    fprintf(fileHandle, "%d %s", 7) ' EXPECT: FBL-FMT-004
    sprintf(@outputBuffer, "%d %s", 7) ' EXPECT: FBL-FMT-004
    snprintf(@outputBuffer, 80, "%d %s", 7) ' EXPECT: FBL-FMT-004
End Sub

' end of test_printf_format_arguments.bas
