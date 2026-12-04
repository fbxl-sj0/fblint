' Project: fb-linter Darwin API controls
' File: test_darwin_spinlock_edges.bas
' Purpose: Distinguish native spinlock calls from incompatible and local functions.
' Responsibilities: Real aliases, exact ABI exclusions, macro and physical sites.
' This file intentionally does NOT run locking calls or emulate a scheduler.
#lang "fb"
Declare Sub AcquireSelected Cdecl Alias "OSSpinLockLock"(ByVal storage As Long Ptr)
Declare Function TrySelected Cdecl Alias "OSSpinLockTry"(ByVal storage As Long Ptr) As Boolean
Declare Sub ReleaseSelected Cdecl Alias "OSSpinLockUnlock"(ByVal storage As Long Ptr)
Declare Sub WrongWidth Cdecl Alias "OSSpinLockLock"(ByVal storage As Short Ptr)
Declare Sub WrongDepth Cdecl Alias "OSSpinLockLock"(ByVal storage As Long Ptr Ptr)
Declare Sub WrongUnsigned Cdecl Alias "OSSpinLockLock"(ByVal storage As ULong Ptr)
Declare Sub WrongArity Cdecl Alias "OSSpinLockUnlock"()
Declare Function WrongResult Cdecl Alias "OSSpinLockTry"(ByVal storage As Long Ptr) As Long
Declare Function WrongKind Cdecl Alias "OSSpinLockLock"(ByVal storage As Long Ptr) As Byte
Declare Sub WrongTry Cdecl Alias "OSSpinLockTry"(ByVal storage As Long Ptr)
Declare Sub WrongCase Cdecl Alias "OSSpinlockLock"(ByVal storage As Long Ptr)
Declare Sub ModernLock Cdecl Alias "os_unfair_lock_lock"(ByVal storage As Any Ptr)
Declare Sub VariadicLock Cdecl Alias "OSSpinLockLock"(ByVal storage As Long Ptr, ...)
Declare Sub DescriptorLock Cdecl Alias "OSSpinLockLock"(storage() As Long)
#define AcquireMacro(p) AcquireSelected(p)
#define WrapAcquire(p) AcquireMacro(p)
#define TryMacro(p) TrySelected(p)
#define LockArgument @native_storage

Namespace LocalImplementation
    Sub OSSpinLockLock(ByVal storage As Long Ptr)
        If storage <> 0 Then *storage = 0
    End Sub
End Namespace

Sub ReviewEdges(ByVal storage As Long Ptr, ByVal unknown_call As Sub Cdecl(ByVal As Long Ptr))
    Dim native_storage As Long, pointer_storage As Long Ptr = storage
    Dim small_storage As Short, unsigned_storage As ULong
    Dim descriptor_storage(0 To 1) As Long
    AcquireSelected storage ' SPIN: AcquireSelected
    If TrySelected(storage) Then ReleaseSelected(storage) ' SPIN-TWO: TrySelected ReleaseSelected
    TrySelected storage ' SPIN: TrySelected
    WrapAcquire(storage) ' SPIN: WrapAcquire
    Print TryMacro(storage) ' SPIN: TryMacro
    AcquireSelected(LockArgument) ' SPIN: AcquireSelected
    AcquireSelected(storage): ReleaseSelected(storage) ' SPIN-TWO: AcquireSelected ReleaseSelected
    ' fblint: disable-next-line FBL004; deliberate Unicode source-column control
    Print !"λ🙂"; TrySelected(storage) ' SPIN: TrySelected
    Print SizeOf(TrySelected(storage))
    WrongWidth(@small_storage)
    WrongDepth(@pointer_storage)
    WrongUnsigned(@unsigned_storage)
    WrongArity()
    Print WrongResult(storage), WrongKind(storage)
    WrongTry(storage)
    WrongCase(storage)
    ModernLock(storage)
    VariadicLock(storage, 1)
    DescriptorLock(descriptor_storage())
    LocalImplementation.OSSpinLockLock(storage)
    unknown_call(storage)
End Sub
' end of test_darwin_spinlock_edges.bas
