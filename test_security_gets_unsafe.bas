' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_gets_unsafe.bas
'
' Purpose:
'
'     Exercise the compiler-backed warning for external declarations that
'     explicitly alias the C gets entry point.
'
' Responsibilities:
'
'     - bind both a matching and a renamed declaration to gets
'     - call each procedure at a marked source location
'
' This file intentionally does NOT contain:
'
'     - a local implementation of gets
'     - runtime input or output

Declare Function gets Cdecl Alias "gets" _
    (ByVal Buffer As ZString Ptr) As ZString Ptr
Declare Function read_unbounded Cdecl Alias "gets" _
    (ByVal Buffer As ZString Ptr) As ZString Ptr

Dim Buffer As ZString * 16
Dim Result As ZString Ptr

Result = gets(@Buffer) ' EXPECT: FBL-SEC-011
Result = read_unbounded(@Buffer) ' EXPECT: FBL-SEC-011

' end of test_security_gets_unsafe.bas
