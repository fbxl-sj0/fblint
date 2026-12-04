' Project: fblint regression fixtures
' File: test_constant_safe.bas
' Purpose: Reject runtime values, calls, overloads and literal/comment spelling.
' Responsibilities: Deliberate counterexamples and inactive source.
' This file intentionally does NOT contain constant runtime comparisons.
#lang "fb"
Type RuntimeValue
    amount As Long
End Type
Operator = (ByRef leftValue As RuntimeValue, ByRef rightValue As RuntimeValue) As Long
    Return leftValue.amount = rightValue.amount
End Operator
Private Function ReadValue() As Long
    Return 1
End Function
Private Function CheckRuntime(ByVal incoming As Long) As Long
    Dim As Long initialized = 1
    Dim As RuntimeValue leftValue, rightValue
    initialized = incoming = 1
    initialized = ReadValue() = 1
    initialized = (leftValue = rightValue)
    initialized = IIf(incoming, 1, 0)
    If initialized = 1 Then initialized += 1
    Print $"If 1 Then; IIf(0, 1, 2); 1 = 1"
    /' If 1 Then: initialized = (1 = 1) '/
    Return initialized
End Function
#If 0
If 1 Then Print "inactive"
#EndIf
CheckRuntime 0
' end of test_constant_safe.bas
