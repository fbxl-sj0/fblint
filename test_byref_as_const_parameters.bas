' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_byref_as_const_parameters.bas
'
' Purpose:
'
'     Exercise compiler-backed detection of private ByRef parameters that
'     are only read through simple built-in scalar expressions.
'
' Responsibilities:
'
'     - report private numeric ByRef parameters with proven read-only use
'     - exclude writes, calls, address-taking, public APIs, and Const params
'
' This file intentionally does NOT contain:
'
'     - pointer or aggregate parameter recommendations
'     - changes to FreeBASIC parameter passing defaults
'
#lang "fb"

Private Sub ReadByRefArithmetic(ByRef value As Integer) ' EXPECT: FBL-API-003
    Dim result As Integer
    result = value + 1
    Print result
End Sub

Private Sub ReadByRefDirectAssignment(ByRef value As Integer) ' EXPECT: FBL-API-003
    Dim result As Integer
    result = value
    Print result
End Sub

Private Sub WriteByRef(ByRef value As Integer)
    value = 10
End Sub

Private Sub PassByRef(ByRef value As Integer)
    ReadByRefArithmetic(value)
End Sub

Private Sub AddressByRef(ByRef value As Integer)
    Dim addressValue As Integer Ptr = @value
    If addressValue = 0 Then Print 0
End Sub

Public Sub PublicReadByRef(ByRef value As Integer)
    Dim result As Integer
    result = value + 1
    Print result
End Sub

Private Sub ReadConstByRef(ByRef value As Const Integer)
    Dim result As Integer
    result = value + 1
    Print result
End Sub

Private Sub ReadOverloadedByRef Overload(ByRef value As Integer)
    Dim result As Integer
    result = value + 1
    Print result
End Sub

Private Sub ReadOverloadedByRef Overload(ByRef value As Double)
    Dim result As Double
    result = value + 1
    Print result
End Sub

' end of test_byref_as_const_parameters.bas
