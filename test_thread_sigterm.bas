' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_thread_sigterm.bas
'
' Purpose:
'
'     Exercise direct pthread_kill calls with visible signal arguments.
'
' Responsibilities:
'
'     - require a finding for SIGTERM sent to a specific thread
'     - keep other signals and opaque signal values outside this check
'     - ignore comments, strings, and the API declaration
'
' This file intentionally does NOT contain:
'
'     - pthread linkage or a call that sends a real signal
'     - a runnable application entry point

#lang "fb"

Const SIGTERM As Long = 15
Const SIGUSR1 As Long = 10

Declare Function pthread_kill Alias "pthread_kill" ( _
    ByVal threadId As UInteger, ByVal signalNumber As Long) As Long

Sub CheckSignalCalls(ByVal threadId As UInteger, _
    ByVal signalNumber As Long)
    If pthread_kill(threadId, SIGTERM) <> 0 Then Print "signal failed"
    If pthread_kill(threadId, SIGUSR1) <> 0 Then Print "signal failed"
    If pthread_kill(threadId, signalNumber) <> 0 Then Print "signal failed"

    Print "pthread_kill(threadId, SIGTERM)"
    Rem pthread_kill(threadId, SIGTERM)
    ' pthread_kill(threadId, SIGTERM)
End Sub

' end of test_thread_sigterm.bas
