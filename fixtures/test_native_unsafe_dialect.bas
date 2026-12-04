' Project: fb-linter native unsafe API tests
' File: test_native_unsafe_dialect.bas
' Purpose: Exercise the same C contracts under each compiler dialect.
' Responsibilities: Explicit C ABI, fixed widths and a minimal call surface.
' This file intentionally does NOT select a dialect or execute linked calls.
Extern "C"
    Declare Function ReadText Cdecl Alias "gets" (ByVal Buffer As ZString Ptr) As ZString Ptr
    Declare Function CopyText Cdecl Alias "strcpy" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr) As ZString Ptr
    Declare Function NameOnly Cdecl Alias "mktemp" (ByVal Buffer As ZString Ptr) As ZString Ptr
    Declare Function PasswordRecord Cdecl Alias "getpw" (ByVal UserId As ULong, ByVal Buffer As ZString Ptr) As Long
    Declare Function ShareParent Cdecl Alias "vfork" () As Long
    Declare Function CreateFile Cdecl Alias "mkstemp" (ByVal Buffer As ZString Ptr) As Long
End Extern
Dim Buffer As ZString * 32
Dim UnknownBuffer As ZString Ptr
Dim ResultPointer As ZString Ptr
Dim StatusCode As Long
ResultPointer = ReadText(Buffer) ' UNSAFE:FBL-SEC-011:ReadText:1
ResultPointer = CopyText(UnknownBuffer, "text") ' UNSAFE:FBL-SEC-012:CopyText:1
ResultPointer = CopyText(Buffer, "text")
ResultPointer = NameOnly(Buffer) ' UNSAFE:FBL-SEC-019:NameOnly:1
StatusCode = PasswordRecord(0, Buffer) ' UNSAFE:FBL-SEC-020:PasswordRecord:1
StatusCode = ShareParent() ' UNSAFE:FBL-SEC-021:ShareParent:1
StatusCode = CreateFile("name-XX") ' UNSAFE:FBL-SEC-022:CreateFile:1
' end of test_native_unsafe_dialect.bas
