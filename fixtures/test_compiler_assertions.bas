' Project: fb-linter assertion regression tests
' File: test_compiler_assertions.bas
' Purpose: Qualify independent builtin assertion propositions.
' Responsibilities: Constants, runtime controls, wrappers and original sites.
' This file intentionally does NOT execute the assertions.
#lang "fb"

Const NamedFalse As Boolean = False
Const NamedTrue As Boolean = True
#define VerifyCondition(value) Assert(value)

Sub ReviewAssertions(ByVal RuntimeValue As Integer)
    Assert(True) ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    Assert(False) ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-TEST-007:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    Assert(NamedFalse) ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-TEST-007:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    Assert(NamedTrue) ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    Assert(2 + 2 = 4) ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    Assert(3 - 3) ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-TEST-007:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    Assert(SizeOf(Long) = 4) ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    Assert("same" = "same") ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    AssertWarn(&H0) ' ASSERTION:FBL-TEST-006:AssertWarn:1 ASSERTION:FBL-TEST-007:AssertWarn:1 ASSERTION:FBL-SEC-023:AssertWarn:1
    VerifyCondition((8 - 8)) ' ASSERTION:FBL-TEST-006:VerifyCondition:1 ASSERTION:FBL-TEST-007:VerifyCondition:1 ASSERTION:FBL-SEC-023:VerifyCondition:1
    Assert(RuntimeValue > 0) ' ASSERTION:FBL-SEC-023:Assert:1
    Assert(False AndAlso RuntimeValue) ' ASSERTION:FBL-TEST-007:Assert:1 ASSERTION:FBL-SEC-023:Assert:1
    If RuntimeValue Then
        Assert(0): Assert(1) ' ASSERTION:FBL-TEST-006:Assert:1 ASSERTION:FBL-TEST-007:Assert:1 ASSERTION:FBL-SEC-023:Assert:1 ASSERTION:FBL-TEST-006:Assert:2 ASSERTION:FBL-SEC-023:Assert:2
    End If
    Assert( _
        NamedFalse) ' ASSERTION-START:FBL-TEST-006:Assert:1 ASSERTION-START:FBL-TEST-007:Assert:1 ASSERTION-START:FBL-SEC-023:Assert:1
    Print "Assert(False)"
    ' Assert(False)
End Sub

#if 0
    Assert(False)
#endif
#assert SizeOf(Long) = 4

' end of test_compiler_assertions.bas
