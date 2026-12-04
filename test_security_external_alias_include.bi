' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_external_alias_include.bi
'
' Purpose:
'
'     Provide external procedure declarations in a physical include file.
'
' Responsibilities:
'
'     - declare imported procedures with exact C aliases
'
' This file intentionally does NOT contain:
'
'     - procedure implementations
'     - calls into the declared procedures

#Ifndef TEST_SECURITY_EXTERNAL_ALIAS_INCLUDE_BI
#Define TEST_SECURITY_EXTERNAL_ALIAS_INCLUDE_BI

Declare Function included_gets Cdecl Alias "gets" _
    (ByVal Buffer As ZString Ptr) As ZString Ptr
Declare Function included_strcpy Cdecl Alias "strcpy" _
    (ByVal Destination As ZString Ptr, _
     ByVal Source As ZString Ptr) As ZString Ptr
Declare Function included_bcmp Cdecl Alias "bcmp" _
    (ByVal LeftValue As Any Ptr, ByVal RightValue As Any Ptr, _
     ByVal Count As UInteger) As Integer
Declare Sub included_bcopy Cdecl Alias "bcopy" _
    (ByVal Source As Any Ptr, ByVal Destination As Any Ptr, _
     ByVal Count As UInteger)
Declare Sub included_bzero Cdecl Alias "bzero" _
    (ByVal Destination As Any Ptr, ByVal Count As UInteger)

#Endif

' end of test_security_external_alias_include.bi
