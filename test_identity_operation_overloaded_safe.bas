' Project: FBLint regression tests
' --------------------------------
'
' File: test_identity_operation_overloaded_safe.bas
'
' Purpose:
'
'     Keep user-defined arithmetic operators outside the built-in rule.
'
' Responsibilities:
'
'     - verify an overloaded addition on a UDT is not reported
'
' This file intentionally does NOT contain:
'
'     - built-in integer identity expressions

#lang "fb"

Type IdentityValue
    Value As Long
End Type

Operator + (ByRef leftValue As IdentityValue, _
    ByRef rightValue As IdentityValue) As IdentityValue
    Dim As IdentityValue result
    result.Value = leftValue.Value + rightValue.Value
    Return result
End Operator

Sub CheckOverloadedIdentity(ByRef firstValue As IdentityValue, _
    ByRef secondValue As IdentityValue)
    Dim As IdentityValue sum = firstValue + secondValue
    Print sum.Value
End Sub

' end of test_identity_operation_overloaded_safe.bas
