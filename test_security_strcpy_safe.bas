' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_strcpy_safe.bas
'
' Purpose:
'
'     Keep local lookalike procedures and differently aliased imports out of
'     the compiler-resolved C strcpy/strcat warning.
'
' Responsibilities:
'
'     - define a local procedure with the familiar strcpy source name
'     - call a separate external procedure with a non-dangerous alias
'
' This file intentionally does NOT contain:
'
'     - an external declaration aliased to C strcpy or strcat
'     - runtime input or output

Function strcpy(ByVal Value As Integer) As Integer
    Return Value
End Function

Declare Function copy_text Cdecl Alias "copy_text_safe" _
    (ByVal Destination As ZString Ptr, _
     ByVal Source As ZString Ptr) As ZString Ptr

Dim Destination As ZString * 32
Dim Source As ZString * 8
Dim Result As ZString Ptr

Result = strcpy(1)
Result = copy_text(@Destination, @Source)
Print "strcpy(@destination, @source)"
' strcpy(@destination, @source)

' end of test_security_strcpy_safe.bas
