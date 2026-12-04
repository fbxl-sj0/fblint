' Project: fb-linter Darwin API controls
' File: source_interposer.bas
' Purpose: Exercise all three real spinlock exports through arbitrary BASIC names.
' Responsibilities: Typed pointer/ByRef contracts and result/statement contexts.
' This file intentionally does NOT execute imported locking calls.
#lang "fb"
Type NativeLock As Long
Declare Sub AcquireNative Cdecl Alias "OSSpinLockLock"(ByVal lock_value As NativeLock Ptr)
Declare Function TryNative Cdecl Alias "OSSpinLockTry"(ByVal lock_value As NativeLock Ptr) As Byte
Declare Sub ReleaseNative Cdecl Alias "OSSpinLockUnlock"(ByVal lock_value As NativeLock Ptr)
Declare Sub AcquireReference Cdecl Alias "OSSpinLockLock"(ByRef lock_value As NativeLock)
Declare Function TryReference Cdecl Alias "OSSpinLockTry"(ByRef lock_value As NativeLock) As UByte
Declare Sub ReleaseReference Cdecl Alias "OSSpinLockUnlock"(ByRef lock_value As NativeLock)

Sub ReviewNativeLocks(ByVal storage As NativeLock Ptr)
    AcquireNative(storage) ' SPIN: AcquireNative
    Print TryNative(storage) ' SPIN: TryNative
    ReleaseNative(storage) ' SPIN: ReleaseNative
    AcquireReference(*storage) ' SPIN: AcquireReference
    Print TryReference(*storage) ' SPIN: TryReference
    ReleaseReference(*storage) ' SPIN: ReleaseReference
    TryNative(storage) ' SPIN: TryNative
End Sub

Sub ProjectLock Cdecl Alias "OSSpinLockLock"(ByVal storage As Long Ptr)
    If storage <> 0 Then *storage = 0
End Sub
' end of source_interposer.bas
