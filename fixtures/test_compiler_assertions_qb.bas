' Project: fb-linter assertion regression tests
' File: test_compiler_assertions_qb.bas
' Purpose: Separate QB builtin macros from an ordinary Assert function.
' Responsibilities: Compiler identities, QB constants and runtime controls.
' This file intentionally does NOT execute the assertions.
#lang "qb"

Const NamedFalse = 0

Function Assert(ByVal Value As Integer) As Integer
    Assert = Value
End Function

Sub CheckBuiltinAssertions(ByVal RuntimeValue As Integer)
    __ASSERT(0) ' ASSERTION:FBL-TEST-006:__ASSERT:1 ASSERTION:FBL-TEST-007:__ASSERT:1 ASSERTION:FBL-SEC-023:__ASSERT:1
    __ASSERT(1) ' ASSERTION:FBL-TEST-006:__ASSERT:1 ASSERTION:FBL-SEC-023:__ASSERT:1
    __ASSERT(NamedFalse) ' ASSERTION:FBL-TEST-006:__ASSERT:1 ASSERTION:FBL-TEST-007:__ASSERT:1 ASSERTION:FBL-SEC-023:__ASSERT:1
    __ASSERTWARN(&H0) ' ASSERTION:FBL-TEST-006:__ASSERTWARN:1 ASSERTION:FBL-TEST-007:__ASSERTWARN:1 ASSERTION:FBL-SEC-023:__ASSERTWARN:1
    __ASSERT(RuntimeValue) ' ASSERTION:FBL-SEC-023:__ASSERT:1
    Assert(0)
End Sub

' end of test_compiler_assertions_qb.bas
