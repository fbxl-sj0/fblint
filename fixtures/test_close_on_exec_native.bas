' Project: fb-linter native descriptor fixtures
' File: test_close_on_exec_native.bas
' Purpose: Exercise native flag proofs and independent reporting markers.
' Responsibilities: Bindings, conversions, constant modes and physical sites.
' This file intentionally does NOT run or link its external calls.
#lang "fb"
#Include Once "../test_cloexec_api.bi"

Namespace NativeBindings
Extern "C"
Declare Function Acquire Cdecl Alias !"o\x70en" (ByVal FileText As Const ZString Ptr, ByVal Flags As Long, ...) As Long
End Extern
End Namespace
Namespace LocalBindings
Extern "C"
Function Acquire Cdecl Alias "open" (ByVal FileText As Const ZString Ptr, ByVal Flags As Long) As Long
    Return Flags
End Function
End Extern
End Namespace
Namespace WrongBindings
Extern "C"
Declare Function Acquire Cdecl Alias "open" (ByVal FileText As Const ZString Ptr, ByVal Flags As Long) As LongInt
Declare Function DescriptorArray Cdecl Alias "pipe" (Values() As Long) As Long
Declare Function WideFlags Cdecl Alias "open" (ByVal FileText As Const ZString Ptr, ByVal Flags As LongInt) As Long
End Extern
Extern "C++"
Declare Function CppAcquire Cdecl Alias "open" (ByVal FileText As Const ZString Ptr, ByVal Flags As Long) As Long
End Extern
End Namespace

Const AtomicBit As Long = &h80000
Const O_CLOEXEC As Long = 0
Const ModeSafe = !"r\x65"
Const ModeUnsafe = "r" + "b"
#define AcquireUnsafe NativeBindings.Acquire("macro", 0)
#define AcquireSafe NativeBindings.Acquire("macro", AtomicBit)
Dim As Long RuntimeFlags, Descriptor
Dim As Long WrongPair(0 To 1)
Dim As Any Ptr Stream
Dim As String RuntimeMode
Dim As Function Cdecl (ByVal As Const ZString Ptr, ByVal As Long) As Long IndirectAcquire
Descriptor = NativeBindings.Acquire("input", 0) ' CLOEXEC:Acquire:1
Descriptor = (NativeBindings.Acquire("group", 0)) ' CLOEXEC:Acquire:1
Descriptor = CLng(NativeBindings.Acquire("cast", 0)) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", O_CLOEXEC) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", RuntimeFlags) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", RuntimeFlags Or AtomicBit)
Descriptor = NativeBindings.Acquire("input", RuntimeFlags And Not AtomicBit) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", (RuntimeFlags Or AtomicBit) Xor AtomicBit) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", (RuntimeFlags Or AtomicBit) And AtomicBit)
Descriptor = NativeBindings.Acquire("input", RuntimeFlags Imp AtomicBit)
Descriptor = NativeBindings.Acquire("input", Not (RuntimeFlags And Not AtomicBit))
Descriptor = NativeBindings.Acquire("input", Not (RuntimeFlags Or AtomicBit)) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", (RuntimeFlags Or AtomicBit) Eqv AtomicBit)
Descriptor = NativeBindings.Acquire("input", (RuntimeFlags Or AtomicBit) Eqv 0) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", CShort(AtomicBit)) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", CULngInt(&h800080000ULL))
Descriptor = NativeBindings.Acquire("input", &h800000000ULL) ' CLOEXEC:Acquire:1
Descriptor = NativeBindings.Acquire("input", -1)
Descriptor = NativeBindings.Acquire( _
    "continued", _
    0) ' CLOEXEC-START:Acquire:1
Descriptor = AcquireUnsafe ' CLOEXEC:AcquireUnsafe:1
Descriptor = AcquireSafe
Descriptor = NativeBindings.Acquire("one", 0): Descriptor = NativeBindings.Acquire("two", 0) ' CLOEXEC:Acquire:1 CLOEXEC:Acquire:2
Descriptor = NativeBindings.Acquire("suppressed", 0) ' CLOEXEC-SUPPRESSED:Acquire:1 fblint: disable-line FBL-SEC-008
Descriptor = LocalBindings.Acquire("local", 0)
Descriptor = WrongBindings.Acquire("wrong", 0)
Descriptor = WrongBindings.CppAcquire("cpp", 0)
Descriptor = WrongBindings.DescriptorArray(WrongPair())
Descriptor = WrongBindings.WideFlags("wide", 0)
Descriptor = IndirectAcquire("indirect", 0)
#if 0
Descriptor = NativeBindings.Acquire("inactive", 0)
#endif
Print "NativeBindings.Acquire(""string"", 0)"
' NativeBindings.Acquire("comment", 0)
Stream = fopen("input", "r") ' CLOEXEC:fopen:1
Stream = fopen("input", ModeUnsafe) ' CLOEXEC:fopen:1
Stream = fopen("input", ModeSafe)
Stream = fopen("input", "r" + "e")
Stream = fopen("input", !"r\x65")
Stream = fopen("input", !"r\000e") ' CLOEXEC:fopen:1
Stream = fopen("input", !"re\000")
Stream = fopen("input", Chr(114, 0, 101)) ' CLOEXEC:fopen:1
Stream = fopen("input", Chr(114, 101, 0))
Stream = fopen("input", "rE") ' CLOEXEC:fopen:1
Stream = fopen("input", RuntimeMode)
Stream = fopen64("input", "r") ' CLOEXEC:fopen64:1
Descriptor = socket_(2, RuntimeFlags Or AtomicBit, 0)
Descriptor = accept4(0, 0, 0, RuntimeFlags And Not AtomicBit) ' CLOEXEC:accept4:1
Descriptor = memfd_create("memory", RuntimeFlags Or 1)
Descriptor = memfd_create("memory", RuntimeFlags And Not 1) ' CLOEXEC:memfd_create:1

Type DescriptorMethodLookalike
    StateValue As Long
    Declare Function Acquire Cdecl Alias "open" (ByVal Text As Const ZString Ptr, ByVal Flags As Long) As Long
End Type
Dim As DescriptorMethodLookalike MethodApi
Dim As Long MethodDescriptor
MethodDescriptor = MethodApi.Acquire("input", 0)

' end of test_close_on_exec_native.bas
