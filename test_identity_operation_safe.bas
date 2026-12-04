' Project: FBLint regression tests
' --------------------------------
'
' File: test_identity_operation_safe.bas
'
' Purpose:
'
'     Keep nonidentity and unsupported arithmetic outside this rule.
'
' Responsibilities:
'
'     - test nonidentities, floating arithmetic, and function-call operands
'
' This file intentionally does NOT contain:
'
'     - simple built-in integer identities

#lang "fb"

Function ReadLong() As Long
    Return 1
End Function

Sub CheckIdentityBoundaries(ByVal number As Long, _
    ByVal increment As Long, ByVal targetSized As Integer, _
    ByVal realValue As Double)

    Dim As Long nonIdentityAdd = number + increment
    Dim As Long nonIdentitySubtract = 0 - number
    Dim As Long nonIdentityDivide = 1 \ number
    Dim As Long floatingDivide = number / 1
    Dim As Long bitMask = number And 0
    Dim As Integer targetSizedAdd = targetSized + 1
    Dim As Double floatingMultiply = realValue * 1
    ' A call has side effects, but adding zero still preserves its selected
    ' result. The identity rule reports it without recommending call removal.
    Dim As Long callOperand = ReadLong() + 0 ' EXPECT: FBL-NUM-028

    Print nonIdentityAdd, nonIdentitySubtract, nonIdentityDivide
    Print floatingDivide, bitMask, targetSizedAdd
    Print floatingMultiply, callOperand
End Sub

' end of test_identity_operation_safe.bas
