' Project: fb-linter native security API tests
' File: test_native_security_calls.bas
' Purpose: Exercise resolved command processors and BSD memory routines.
' Responsibilities: Native call sites, aliases, null probes and lookalikes.
' This file intentionally does NOT execute any external API during testing.
#lang "fb"

Extern "C"
    Declare Function ExecuteText Alias !"s\x79stem" (ByVal Text As Const ZString Ptr) As Long
    Declare Function ExecuteWide Alias "_wsystem" (ByVal Text As Const WString Ptr) As Long
    Declare Function StartPipe Alias "popen" (ByVal Text As Const ZString Ptr, ByVal Mode As Const ZString Ptr) As Any Ptr
    Declare Function StartWindowsPipe Alias "_popen" (ByVal Text As Const ZString Ptr, ByVal Mode As Const ZString Ptr) As Any Ptr
    Declare Function StartWidePipe Alias "_wpopen" (ByVal Text As Const WString Ptr, ByVal Mode As Const WString Ptr) As Any Ptr
    Declare Function CompareOld Alias !"b\x63mp" (ByVal First As Const Any Ptr, ByVal Second As Const Any Ptr, ByVal Count As UInteger) As Long
    Declare Sub CopyOld Alias !"b\x63opy" (ByVal Source As Const Any Ptr, ByVal Destination As Any Ptr, ByVal Count As UInteger)
    Declare Sub ZeroOld Alias !"b\x7aero" (ByVal Destination As Any Ptr, ByVal Count As UInteger)
End Extern

Namespace NativeBindings
    Declare Function ExecuteAlias Cdecl Alias "system" (ByVal Text As Const ZString Ptr) As Long
    Declare Function ProbeDefault Cdecl Alias "system" (ByVal Text As Const ZString Ptr = 0) As Long
End Namespace

Dim As UByte DataBytes(0 To 15)
Dim As ZString Ptr RuntimeCommand
Dim As Long StatusCode
Dim As Any Ptr StreamHandle

StatusCode = ExecuteText("echo hello") ' SECURITY:FBL-SEC-009:ExecuteText:1
StatusCode = ExecuteText(RuntimeCommand) ' SECURITY:FBL-SEC-009:ExecuteText:1
StatusCode = ExecuteText(0)
StatusCode = ExecuteText(CPtr(Const ZString Ptr, (CLng(2) - 2)))
StatusCode = ExecuteWide(WStr("echo hello")) ' SECURITY:FBL-SEC-009:ExecuteWide:1
StatusCode = ExecuteWide(CPtr(Const WString Ptr, 0))
StreamHandle = StartPipe("echo hello", "r") ' SECURITY:FBL-SEC-009:StartPipe:1
StreamHandle = StartWindowsPipe("echo hello", "r") ' SECURITY:FBL-SEC-009:StartWindowsPipe:1
StreamHandle = StartWidePipe(WStr("echo hello"), WStr("r")) ' SECURITY:FBL-SEC-009:StartWidePipe:1
StatusCode = CompareOld(@DataBytes(0), @DataBytes(8), 4) ' SECURITY:FBL-SEC-013:CompareOld:1
CopyOld @DataBytes(0), @DataBytes(8), 4 ' SECURITY:FBL-SEC-013:CopyOld:1
ZeroOld(@DataBytes(0), 4) ' SECURITY:FBL-SEC-013:ZeroOld:1
ZeroOld _
    (@DataBytes(0), 4) ' SECURITY-START:FBL-SEC-013:ZeroOld:1
#define OLD_ZERO(p) ZeroOld(p, 4)
OLD_ZERO(@DataBytes(0)) ' SECURITY:FBL-SEC-013:OLD_ZERO:1
StatusCode = Shell("echo hello") ' SECURITY:FBL-SEC-009:Shell:1
Open Pipe "echo hello" For Input As #1 ' SECURITY:FBL-SEC-009:Open:1
StatusCode = NativeBindings.ExecuteAlias _
    ("echo hello") ' SECURITY-START:FBL-SEC-009:ExecuteAlias:1
StatusCode = NativeBindings.ProbeDefault()
StatusCode = CLng((ExecuteText("echo hello"))) ' SECURITY:FBL-SEC-009:ExecuteText:1
CompareOld(@DataBytes(0), @DataBytes(8), 4) ' SECURITY:FBL-SEC-013:CompareOld:1
If StatusCode = 0 Then ZeroOld(@DataBytes(0), 4) Else CopyOld(@DataBytes(0), @DataBytes(8), 4) ' SECURITY:FBL-SEC-013:ZeroOld:1 SECURITY:FBL-SEC-013:CopyOld:1
ZeroOld(@DataBytes(0), 4): ZeroOld(@DataBytes(8), 4) ' SECURITY:FBL-SEC-013:ZeroOld:1 SECURITY:FBL-SEC-013:ZeroOld:2

' end of test_native_security_calls.bas
