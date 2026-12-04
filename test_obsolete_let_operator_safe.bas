' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_let_operator_safe.bas
'
' Purpose:
'
'     Keep the modern assignment operator named Let distinct from the
'     legacy optional LET statement prefix.
'
' Responsibilities:
'
'     - declare and use a compiler-supported UDT assignment operator
'
' This file intentionally does NOT contain:
'
'     - the legacy LET statement syntax
'     - runtime test harness logic

#lang "fb"

Type LetAssignmentTarget
    Value As Integer
    Declare Operator Let(ByRef rhs As LetAssignmentTarget)
End Type

Operator LetAssignmentTarget.Let(ByRef rhs As LetAssignmentTarget)
    This.Value = rhs.Value
End Operator

Dim leftValue As LetAssignmentTarget
Dim rightValue As LetAssignmentTarget
leftValue = rightValue

' end of test_obsolete_let_operator_safe.bas
