' Project: fb-linter native thread header fixture
' File: test_native_thread_crt.bas
' Purpose: Verify actual translated CRT types and cancellation constants.
' Responsibilities: Compiler-resolved pthread_t and the real header declaration.
' This file intentionally does NOT execute or link a native thread call.
#Lang "fb"
#Include Once "crt/pthread.bi"
Declare Function SignalThread Cdecl Alias "pthread_kill" (ByVal Token As pthread_t, ByVal SignalValue As Long) As Long
Dim As Long StatusCode, OldKind
StatusCode = SignalThread(0, 15) ' THREAD:FBL-THREAD-001:SignalThread:1
StatusCode = pthread_setcanceltype(PTHREAD_CANCEL_ASYNCHRONOUS, @OldKind) ' THREAD:FBL-THREAD-002:pthread_setcanceltype:1
StatusCode = pthread_setcanceltype(PTHREAD_CANCEL_DEFERRED, @OldKind)
' end of test_native_thread_crt.bas
