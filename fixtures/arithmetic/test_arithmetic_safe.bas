' Project: fb-linter regression fixtures
' File: test_arithmetic_safe.bas
' Purpose: Reject lookalikes, overloads and unsupported constant assumptions.
' Responsibilities: Rename independence and runtime-versus-constant controls.
' This file intentionally does NOT model dynamic division guards.

Type ArithmeticValue
    Value As Integer
End Type
Operator Mod(ByRef LeftValue As ArithmeticValue, ByVal RightValue As Integer) As Integer
    Return LeftValue.Value + RightValue
End Operator
Operator \(ByRef LeftValue As ArithmeticValue, ByVal RightValue As Double) As Integer
    Return LeftValue.Value
End Operator
Operator /(ByRef LeftValue As ArithmeticValue, ByVal RightValue As Double) As Double
    Return LeftValue.Value
End Operator

Sub CheckSafe(ByRef CustomValue As ArithmeticValue, ByVal InputValue As Integer, ByVal DynamicDivisor As Integer)
    Dim As Integer InitializedUnit = 1
    Dim As Double InitializedZero = 0.0
    Dim As Double Denom = 2.0
    Dim As Double OtherDivisor = 2.0
    Dim As Integer ResultValue
    Dim As Integer RealDivisionInteger
    Dim As Double RealResult
    ResultValue = CustomValue Mod 1
    ResultValue = CustomValue \ 2.5
    RealResult = CustomValue / 0.0
    RealResult = InputValue / Denom
    RealResult = InputValue / OtherDivisor
    RealDivisionInteger = InputValue / OtherDivisor
    RealResult = InitializedZero / InitializedZero
    ResultValue = InputValue + InitializedUnit
    Print "Denom \ 2.5 and Mod 1", ResultValue, RealResult
End Sub

' end of test_arithmetic_safe.bas
