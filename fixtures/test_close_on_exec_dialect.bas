' Project: fb-linter portable descriptor fixtures
' File: test_close_on_exec_dialect.bas
' Purpose: Verify native C call analysis independently of modern FB syntax.
' Responsibilities: Fixed ABI types, flags and compiler-selected dialects.
' This file intentionally does NOT use namespaces or execute its API calls.
Extern "C"
Declare Function AcquireNative Cdecl Alias "open" (ByVal FileText As ZString Ptr, ByVal Flags As Long, ...) As Long
End Extern
Dim RuntimeFlags As Long
Dim Descriptor As Long
Descriptor = AcquireNative("unsafe", 0) ' CLOEXEC:AcquireNative:1
Descriptor = AcquireNative("unknown", RuntimeFlags) ' CLOEXEC:AcquireNative:1
Descriptor = AcquireNative("safe", RuntimeFlags Or 524288)
' end of test_close_on_exec_dialect.bas
