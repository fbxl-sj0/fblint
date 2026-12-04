' Project: fb-linter native thread regression fixtures
' File: test_native_thread_headers.bi
' Purpose: Declare POSIX imports without executing a native thread operation.
' Responsibilities: Real target argument widths, C aliases and optional defaults.
' This file intentionally does NOT define API bodies or link a pthread library.
#Pragma Once
#If Defined(__FB_DARWIN__)
    Const NativeAsync = 0
    Const NativeDeferred = 2
#ElseIf Defined(__FB_LINUX__) Or Defined(__FB_ANDROID__) Or Defined(__FB_NETBSD__)
    Const NativeAsync = 1
    Const NativeDeferred = 0
#Else
    Const NativeAsync = 2
    Const NativeDeferred = 0
#EndIf
#If Defined(__FB_ANDROID__)
    Type NativeThreadToken As Integer
#ElseIf Defined(__FB_LINUX__)
    Type NativeThreadToken As UInteger
#ElseIf Defined(__FB_SOLARIS__)
    Type NativeThreadToken As ULong
#Else
    Type NativeThreadToken As Any Ptr
#EndIf
Extern "C"
    Declare Function SignalThread Cdecl Alias "pthread_kill" (ByVal Token As NativeThreadToken, ByVal SignalValue As Long) As Long
    Declare Function SetCancellation Cdecl Alias "pthread_setcanceltype" (ByVal KindValue As Long, ByVal OldKind As Long Ptr) As Long
    Declare Function DefaultCancellation Cdecl Alias "pthread_setcanceltype" (ByVal KindValue As Long = NativeAsync, ByVal OldKind As Long Ptr = 0) As Long
End Extern
' end of test_native_thread_headers.bi
