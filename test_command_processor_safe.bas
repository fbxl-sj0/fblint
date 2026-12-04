' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_command_processor_safe.bas
'
' Purpose:
'
'     Exercise non-executing and non-command-processor boundaries.
'
' Responsibilities:
'
'     - exempt system_ null-pointer availability probes
'     - distinguish the FreeBASIC System statement from the CRT system API
'     - ignore command-processor names in declarations, strings, and comments
'
' This file intentionally does NOT contain:
'
'     - CRT linkage or calls that execute a command during the test
'     - a runnable application entry point

#lang "fb"

Declare Function system_ Cdecl Alias "system" (ByVal command As ZString Ptr) As Long
Declare Function popen Cdecl Alias "popen" (ByVal command As ZString Ptr, _
    ByVal mode As ZString Ptr) As Any Ptr

Sub CheckSafeCalls(ByVal commandText As ZString Ptr)
    If system_(NULL) <> 0 Then Print "shell is available"
    If system_(0) <> 0 Then Print "shell is available"

    Print "system_(commandText) popen(commandText, r)"
    Print !"popen(commandText, \"r\") system_(commandText)"
    Rem system_(commandText) popen(commandText, "r")
    ' system_(commandText)
    System 0
End Sub

' end of test_command_processor_safe.bas
