' Project: fb-linter native thread regression fixtures
' File: test_native_thread_calls.bas
' Purpose: Exercise native signal and cancellation findings at independent sites.
' Responsibilities: Includes, constants, macros, defaults and source layouts.
' This file intentionally does NOT run or link these unsafe API calls.
#Lang "fb"
#Include Once "test_native_thread_headers.bi"
Const StopSignal = 15
Const SIGTERM = 10
#Define StopThroughMacro(t) SignalThread(t, (10 + 5))
#Define CancellationThroughMacro() SetCancellation(NativeAsync, 0)
Dim As Long StatusCode, RuntimeSignal, RuntimeKind, OldKind
StatusCode = SignalThread(0, 15) ' THREAD:FBL-THREAD-001:SignalThread:1
StatusCode = SignalThread(0, StopSignal) ' THREAD:FBL-THREAD-001:SignalThread:1
StatusCode = SignalThread(0, CLng(10 + 5)) ' THREAD:FBL-THREAD-001:SignalThread:1
StatusCode = SignalThread(0, CUlngInt(&h10000000f)) ' THREAD:FBL-THREAD-001:SignalThread:1
StatusCode = SignalThread(0, _
    StopSignal) ' THREAD-START:FBL-THREAD-001:SignalThread:1
StatusCode = StopThroughMacro(0) ' THREAD:FBL-THREAD-001:StopThroughMacro:1
StatusCode = SignalThread(0, 15): StatusCode = SignalThread(0, 15) ' THREAD:FBL-THREAD-001:SignalThread:1 THREAD:FBL-THREAD-001:SignalThread:2
StatusCode = SignalThread(0, 15) + SignalThread(0, 15) ' THREAD:FBL-THREAD-001:SignalThread:1 THREAD:FBL-THREAD-001:SignalThread:2
If RuntimeSignal Then StatusCode = SignalThread(0, 15) ' THREAD:FBL-THREAD-001:SignalThread:1
StatusCode = SignalThread(0, SIGTERM)
StatusCode = SignalThread(0, RuntimeSignal)
StatusCode = SignalThread(0, 0)
StatusCode = SetCancellation(NativeAsync, @OldKind) ' THREAD:FBL-THREAD-002:SetCancellation:1
StatusCode = SetCancellation(CLng(NativeAsync + 0), 0) ' THREAD:FBL-THREAD-002:SetCancellation:1
StatusCode = DefaultCancellation() ' THREAD:FBL-THREAD-002:DefaultCancellation:1
StatusCode = CancellationThroughMacro() ' THREAD:FBL-THREAD-002:CancellationThroughMacro:1
StatusCode = SetCancellation( _
    NativeAsync, 0) ' THREAD-START:FBL-THREAD-002:SetCancellation:1
StatusCode = SetCancellation(NativeDeferred, 0)
StatusCode = SetCancellation(RuntimeKind, 0)
StatusCode = SetCancellation(8, 0)
' end of test_native_thread_calls.bas
