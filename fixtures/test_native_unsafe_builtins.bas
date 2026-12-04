' Project: fb-linter native unsafe API tests
' File: test_native_unsafe_builtins.bas
' Purpose: Check documented GCC builtins without guessing external identities.
' Responsibilities: Builtin equivalence, fixed-capacity copies and lookalikes.
' This file intentionally does NOT execute the calls during testing.
#lang "fb"

Extern "C"
    Declare Function BuiltinCopy Alias "__builtin_strcpy" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr) As ZString Ptr
    Declare Function BuiltinAppend Alias "__builtin_strcat" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr) As ZString Ptr
    Declare Function BuiltinCheckedCopy Alias "__builtin___strcpy_chk" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr, ByVal Size As UInteger) As ZString Ptr
    Declare Function BuiltinCheckedAppend Alias "__builtin___strcat_chk" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr, ByVal Size As UInteger) As ZString Ptr
    Declare Function BuiltinCompare Alias "__builtin_bcmp" (ByVal LeftBuffer As Const Any Ptr, ByVal RightBuffer As Const Any Ptr, ByVal Size As UInteger) As Long
    Declare Sub BuiltinLegacyCopy Alias "__builtin_bcopy" (ByVal SourceBuffer As Const Any Ptr, ByVal DestinationBuffer As Any Ptr, ByVal Size As UInteger)
    Declare Sub BuiltinClear Alias "__builtin_bzero" (ByVal Buffer As Any Ptr, ByVal Size As UInteger)
    Declare Function PrefixOnly Alias "__builtin_vfork" () As Long
    Declare Function DifferentCase Alias "__builtin_STRCPY" (ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr) As ZString Ptr
End Extern
Dim As ZString * 8 Buffer
Dim As ZString Ptr UnknownBuffer, ResultPointer
Dim As Long StatusCode
ResultPointer = BuiltinCopy(UnknownBuffer, "text") ' UNSAFE:FBL-SEC-012:BuiltinCopy:1
ResultPointer = BuiltinCopy(Buffer, "text")
ResultPointer = BuiltinCopy(Buffer, "too much text") ' UNSAFE:FBL-SEC-012:BuiltinCopy:1
ResultPointer = BuiltinAppend(Buffer, "text") ' UNSAFE:FBL-SEC-012:BuiltinAppend:1
ResultPointer = BuiltinCheckedCopy(Buffer, "text", 8)
ResultPointer = BuiltinCheckedCopy(Buffer, "text", 4) ' UNSAFE:FBL-SEC-012:BuiltinCheckedCopy:1
ResultPointer = BuiltinCheckedCopy(UnknownBuffer, "text", 8) ' UNSAFE:FBL-SEC-012:BuiltinCheckedCopy:1
ResultPointer = BuiltinCheckedAppend(Buffer, "text", 8) ' UNSAFE:FBL-SEC-012:BuiltinCheckedAppend:1
StatusCode = BuiltinCompare(@Buffer, UnknownBuffer, 8) ' UNSAFE:FBL-SEC-013:BuiltinCompare:1
BuiltinLegacyCopy(@Buffer, @Buffer, 8) ' UNSAFE:FBL-SEC-013:BuiltinLegacyCopy:1
BuiltinClear(@Buffer, 8) ' UNSAFE:FBL-SEC-013:BuiltinClear:1
StatusCode = PrefixOnly()
ResultPointer = DifferentCase(UnknownBuffer, "text")

' end of test_native_unsafe_builtins.bas
