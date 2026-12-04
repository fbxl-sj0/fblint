' Project: fb-linter native security API tests
' File: test_native_security_safe.bas
' Purpose: Reject API-name lookalikes without a matching external C contract.
' Responsibilities: Bodies, indirect calls, C++ linkage and incompatible ABIs.
' This file intentionally does NOT execute external APIs during testing.
#lang "fb"

Namespace Implemented
    Function system_ Cdecl Alias "system" (ByVal Text As ZString Ptr) As Long
        Return 0
    End Function
    Sub ZeroBytes Cdecl Alias "bzero" (ByVal Destination As Any Ptr, ByVal Count As UInteger)
    End Sub
End Namespace
Type MethodLookalike
    StateValue As Long
    Declare Function ExecuteMember Cdecl Alias "system" (ByVal Text As ZString Ptr) As Long
End Type
Dim As MethodLookalike MethodApi
Namespace Incompatible
    Extern "C"
        Declare Function WideResult Alias "system" (ByVal Text As ZString Ptr) As LongInt
        Declare Function DeepPointer Alias "popen" (ByVal Text As ZString Ptr Ptr, ByVal Mode As ZString Ptr) As Any Ptr
        Declare Sub Descriptor Alias "bzero" (Destination() As UByte, ByVal Count As UInteger)
        Declare Function SignedSize Alias "bcmp" (ByVal First As Any Ptr, ByVal Second As Any Ptr, ByVal Count As Integer) As Long
        Declare Function DifferentCase Alias "SYSTEM" (ByVal Text As ZString Ptr) As Long
        Declare Function IndirectTarget Alias "system" (ByVal Text As ZString Ptr) As Long
    End Extern
    Extern "C++"
        Declare Function Mangled Alias "system" (ByVal Text As ZString Ptr) As Long
    End Extern
End Namespace
Dim As UByte DataBytes(0 To 7)
Dim As ZString Ptr TextPointer
Dim As Function Cdecl(ByVal As ZString Ptr) As Long Callback = @Incompatible.IndirectTarget
Dim As Long ResultCode
Dim As LongInt WideCode
Dim As Any Ptr StreamHandle
ResultCode = Implemented.system_("anything")
Implemented.ZeroBytes(@DataBytes(0), 8)
WideCode = Incompatible.WideResult("anything")
StreamHandle = Incompatible.DeepPointer(@TextPointer, "r")
Incompatible.Descriptor(DataBytes(), 8)
ResultCode = Incompatible.SignedSize(@DataBytes(0), @DataBytes(4), 4)
ResultCode = Incompatible.DifferentCase("anything")
ResultCode = Incompatible.Mangled("anything")
ResultCode = Callback("anything")
ResultCode = MethodApi.ExecuteMember("anything")
Print "system_(x), popen(x), bcopy(x), Shell(x), Open Pipe"
System 0

' end of test_native_security_safe.bas
