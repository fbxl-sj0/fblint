' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_strcpy_unsafe.bas
'
' Purpose:
'
'     Verify that exact external C aliases for strcpy and strcat are found
'     through compiler-resolved calls, even when one source name differs.
'
' Responsibilities:
'
'     - exercise the two buffer-copy APIs checked by FBL-SEC-012
'     - mark the call lines where diagnostics are expected
'
' This file intentionally does NOT contain:
'
'     - local implementations of either external API
'     - runtime input or output

Declare Function strcpy Cdecl Alias "strcpy" _
    (ByVal Destination As ZString Ptr, _
     ByVal Source As ZString Ptr) As ZString Ptr
Declare Function append_text Cdecl Alias "strcat" _
    (ByVal Destination As ZString Ptr, _
     ByVal Source As ZString Ptr) As ZString Ptr

Dim Destination As ZString * 32
Dim Source As ZString * 8
Dim Result As ZString Ptr

Result = strcpy(@Destination, @Source) ' EXPECT: FBL-SEC-012
Result = append_text(@Destination, @Source) ' EXPECT: FBL-SEC-012

' end of test_security_strcpy_unsafe.bas
