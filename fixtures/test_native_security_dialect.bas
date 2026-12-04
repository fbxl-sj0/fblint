' Project: fb-linter native security API tests
' File: test_native_security_dialect.bas
' Purpose: Exercise portable C prototypes under each supported dialect.
' Responsibilities: Explicit parameter modes, fixed C int and native size_t.
' This file intentionally does NOT select a dialect or execute the calls.
Extern "C"
    Declare Function ExecuteText Cdecl Alias "system" (ByVal Text As ZString Ptr) As Long
    Declare Function CompareOld Cdecl Alias "bcmp" (ByVal First As Any Ptr, ByVal Second As Any Ptr, ByVal Count As UInteger) As Long
    Declare Sub ZeroOld Cdecl Alias "bzero" (ByVal Destination As Any Ptr, ByVal Count As UInteger)
End Extern
Dim As UByte DataBytes(0 To 7)
Dim As Long StatusCode
StatusCode = ExecuteText("echo hello") ' SECURITY:FBL-SEC-009:ExecuteText:1
StatusCode = ExecuteText(0)
StatusCode = CompareOld(@DataBytes(0), @DataBytes(4), 4) ' SECURITY:FBL-SEC-013:CompareOld:1
ZeroOld @DataBytes(0), 4 ' SECURITY:FBL-SEC-013:ZeroOld:1

' end of test_native_security_dialect.bas
