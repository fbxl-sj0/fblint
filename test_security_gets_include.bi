' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_gets_include.bi
'
' Purpose:
'
'     Provide an included local procedure that shares the gets source name.
'
' Responsibilities:
'
'     - define a procedure body in a dependency module
'
' This file intentionally does NOT contain:
'
'     - an external C gets declaration
'     - calls into the procedure

#Ifndef TEST_SECURITY_GETS_INCLUDE_BI
#Define TEST_SECURITY_GETS_INCLUDE_BI

Function gets(ByVal Value As Integer) As Integer
    Return Value
End Function

#Endif

' end of test_security_gets_include.bi
