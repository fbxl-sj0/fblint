'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_const_input_prototype_unsafe.bas
'
' Purpose:
'
'     Verify that an application-owned external declaration still receives
'     constness guidance for a clearly named text input pointer.
'
' This file intentionally does NOT define the external function.
'

#Lang "fb"

Declare Function external_text cdecl Alias "external_text" (ByVal text As ZString Ptr) As Long

' end of test_const_input_prototype_unsafe.bas
