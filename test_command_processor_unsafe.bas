' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_command_processor_unsafe.bas
'
' Purpose:
'
'     Exercise direct FreeBASIC CRT command-processor calls.
'
' Responsibilities:
'
'     - require findings for system_, popen, and _popen calls
'     - ensure declaration text, comments, strings, and Shell do not create
'       duplicate FBL-SEC-009 findings
'
' This file intentionally does NOT contain:
'
'     - CRT linkage or calls that execute a command during the test
'     - a runnable application entry point

#lang "fb"

Declare Function system_ Cdecl Alias "system" (ByVal command As ZString Ptr) As Long
Declare Function popen Cdecl Alias "popen" (ByVal command As ZString Ptr, _
    ByVal mode As ZString Ptr) As Any Ptr
Declare Function _popen Cdecl Alias "_popen" (ByVal command As ZString Ptr, _
    ByVal mode As ZString Ptr) As Any Ptr

Sub CheckUnsafeCalls(ByVal commandText As ZString Ptr)
    If system_(commandText) <> 0 Then Print "system failed"
    If system_(!"echo,hello") <> 0 Then Print "system failed"
    If popen(commandText, "r") = 0 Then Print "popen failed"
    If _popen(commandText, "r") = 0 Then Print "_popen failed"

    Print "system_(commandText) popen(commandText, r) _popen(commandText, r)"
    Rem system_(commandText)
    ' popen(commandText, "r")
    Shell "echo test"
End Sub

' end of test_command_processor_unsafe.bas
