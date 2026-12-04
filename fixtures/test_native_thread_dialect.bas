' Project: fb-linter native thread dialect fixture
' File: test_native_thread_dialect.bas
' Purpose: Exercise accepted legacy grammar using explicit C import aliases.
' Responsibilities: Fixed C int widths and native unsigned thread tokens.
' This file intentionally does NOT select a dialect or execute a thread call.
Declare Function SignalThread Cdecl Alias "pthread_kill" (ByVal Token As UInteger, ByVal SignalValue As Long) As Long
Declare Function SetCancellation Cdecl Alias "pthread_setcanceltype" (ByVal KindValue As Long, ByVal OldKind As Long Ptr) As Long
Dim As Long StatusCode
StatusCode = SignalThread(0, 15) ' THREAD:FBL-THREAD-001:SignalThread:1
StatusCode = SetCancellation(1, 0) ' THREAD:FBL-THREAD-002:SetCancellation:1
' end of test_native_thread_dialect.bas
