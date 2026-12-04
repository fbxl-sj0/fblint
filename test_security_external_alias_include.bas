' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_security_external_alias_include.bas
'
' Purpose:
'
'     Verify compiler-bound external C aliases declared in an included
'     header are analyzed at their direct call sites.
'
' Responsibilities:
'
'     - exercise the gets, strcpy, bcmp, bcopy, and bzero aliases
'     - mark each expected warning at the root call site
'
' This file intentionally does NOT contain:
'
'     - local implementations of these external procedures
'     - runtime input or output

#Include Once "test_security_external_alias_include.bi"

Dim Buffer As ZString * 32
Dim OtherBuffer As ZString * 32
Dim StringResult As ZString Ptr
Dim CompareResult As Integer

StringResult = included_gets(@Buffer) ' EXPECT: FBL-SEC-011
StringResult = included_strcpy(@Buffer, @OtherBuffer) ' EXPECT: FBL-SEC-012
CompareResult = included_bcmp(@Buffer, @OtherBuffer, 8) ' EXPECT: FBL-SEC-013
included_bcopy(@Buffer, @OtherBuffer, 8) ' EXPECT: FBL-SEC-013
included_bzero(@Buffer, 8) ' EXPECT: FBL-SEC-013

' end of test_security_external_alias_include.bas
