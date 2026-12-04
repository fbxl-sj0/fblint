' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_gets_safe.bas
'
' Purpose:
'
'     Keep ordinary text and user-defined lookalike procedures outside the
'     compiler-backed external gets warning.
'
' Responsibilities:
'
'     - define a local procedure with the same source identifier
'     - exercise comment, string, and longer-identifier boundaries
'
' This file intentionally does NOT contain:
'
'     - an external C gets declaration
'     - runtime input or output

Function gets(ByVal Value As Integer) As Integer
    Return Value
End Function

Dim Result As Integer
Dim GetsValue As Integer
Dim Buffer As ZString * 16
Dim TextResult As ZString Ptr

Declare Function gets_lookalike Cdecl Alias "gets_safe" _
    (ByVal TextBuffer As ZString Ptr) As ZString Ptr

Result = gets(1)
GetsValue = 2
TextResult = gets_lookalike(@Buffer)
Print "gets(1)"
' gets(1)

' end of test_security_gets_safe.bas
