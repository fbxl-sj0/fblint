' Project: fb-linter regression tests
' File: test_call_argument_order_safe.bas
' Purpose: Reject signature-cache reuse from a different root module.
' Responsibilities: Call the same procedure name with a different formal order.
' This file intentionally does NOT contain suspicious positional permutations.

#lang "fb"

Sub StorePair(ByVal secondValue As Long, ByVal firstValue As Long)
    Print secondValue, firstValue
End Sub

Sub TestSafeOrder()
    Dim As Long firstValue = 1, secondValue = 2
    StorePair(secondValue, firstValue)
End Sub

' end of test_call_argument_order_safe.bas
