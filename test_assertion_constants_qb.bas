' Project: fb-linter regression tests
' ----------------------------------
'
' File: test_assertion_constants_qb.bas
'
' Purpose:
'
'     Keep a user-defined QB-mode Assert separate from FreeBASIC macros.
'
' Responsibilities:
'
'     - ensure QB calls to Assert are not treated as the built-in macro
'
' This file intentionally does NOT contain:
'
'     - runtime assertion checks
'     - compiler-enabled assertion macros

#lang "qb"

Option Private

Function Assert(ByVal Value As Integer) As Integer
    Assert = Value
End Function

Sub CheckQbAssert()
    Dim Flag As Integer
    ' In QB mode this is a user function, not the FreeBASIC assertion macro.
    ' QB dialect has no Boolean variable type, so semantic analysis must not
    ' treat an Integer comparison as a Boolean comparison.
    Assert(Flag = -1)
End Sub

Sub CheckQbBuiltinAssert()
    Dim Flag As Integer
    ' QB uses integer truth values; do not introduce an implicit TRUE variable.
    __ASSERT(Flag = -1)
End Sub

' end of test_assertion_constants_qb.bas
