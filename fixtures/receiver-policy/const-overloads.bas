' Project: fb-linter receiver policy fixtures
' File: const-overloads.bas
' Purpose: Separate receiver constness from explicit overload parameter types.
' Responsibilities: Const methods and distinct compiler-accepted overloads.
' This file intentionally does NOT infer overloads from physical headers.

#Lang "fb"
Type DualView
    StateValue As Long
    Declare Function Paired(ByVal InputValue As Long) As Long
    Declare Function Different(ByVal InputValue As Long) As Long
    Declare Const Function Different(ByVal InputValue As Double) As Long
End Type

Function DualView.Paired(ByVal InputValue As Long) As Long ' EXPECT: Paired
    Return InputValue + 1
End Function
Function DualView.Different(ByVal InputValue As Long) As Long
    Return InputValue + StateValue
End Function
Const Function DualView.Different(ByVal InputValue As Double) As Long ' EXPECT: Different
    Return CLng(InputValue) + 3
End Function

' end of const-overloads.bas
