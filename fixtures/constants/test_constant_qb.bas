' Project: fblint regression fixtures
' File: test_constant_qb.bas
' Purpose: Distinguish QB's __IIf intrinsic from a user IIf procedure.
' Responsibilities: Dialect-bound conditional and ordinary-call controls.
' This file intentionally does NOT assume modern keyword spellings in QB.
#lang "qb"
Declare Function IIf(ByVal predicateValue As Integer, ByVal yesValue As Integer, ByVal noValue As Integer) As Integer
Dim resultValue As Integer
resultValue = __IIf(1, 2, 3)
resultValue = IIf(1, 2, 3)
If __True Then resultValue = resultValue + 1
resultValue = (1 = 1)
End
Function IIf(ByVal predicateValue As Integer, ByVal yesValue As Integer, ByVal noValue As Integer) As Integer
    IIf = yesValue + noValue + predicateValue
End Function
' end of test_constant_qb.bas
