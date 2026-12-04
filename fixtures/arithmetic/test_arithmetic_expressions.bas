' Project: fb-linter regression fixtures
' File: test_arithmetic_expressions.bas
' Purpose: Exercise physical compiler-valued arithmetic in runtime source.
' Responsibilities: Named/computed constants, typed operands and continuations.
' This file intentionally does NOT execute unsafe division or alter source.

Const UnitValue As Integer = 4 - 3
Const NegativeUnit As Integer = -UnitValue
Const ZeroValue As Double = 8.0 - 8.0

Function ReadInteger() As Integer
    Return 7
End Function

Function ReadReal() As Double
    Return 7.0
End Function

Sub CheckArithmetic(ByVal InputValue As Integer, ByVal RealValue As Double, ByVal NarrowValue As Long, ByVal UnsignedValue As UInteger)
    Dim As Integer ResultValue
    Dim As Double RealResult
    ResultValue = InputValue \ UnitValue
    ResultValue = (9 + 3) \ (2 + 1)
    ResultValue = InputValue Mod UnitValue
    ResultValue = InputValue Mod (3 - 2)
    ResultValue = ReadInteger() Mod UnitValue
    ResultValue = InputValue Mod NegativeUnit
    ResultValue = NarrowValue Mod NegativeUnit
    ResultValue = 7 Mod NegativeUnit
    ResultValue = UnsignedValue Mod UnitValue
    ResultValue = UnsignedValue Mod NegativeUnit
    ResultValue = RealValue \ 2
    ResultValue = InputValue \ ReadReal()
    ResultValue = (2.5 + 0.5) \ UnitValue
    RealResult = ZeroValue / (-ZeroValue)
    RealResult = (1.0 - 1.0) / (2.0 - 2.0)
    RealResult = -0.0 / +0.0
    ResultValue = (InputValue \ 2) \ 3
    ResultValue = InputValue Mod 2: ResultValue = InputValue Mod UnitValue
    ResultValue = InputValue _
        Mod _
        UnitValue
    RealResult = ZeroValue _
        / _
        ZeroValue
    ResultValue \= UnitValue
    ResultValue Mod= UnitValue
    ResultValue \= ReadReal()
    If InputValue > 0 Then ResultValue Mod= UnitValue Else ResultValue \= 2
    RealResult = InputValue / 2
    ResultValue = InputValue Mod ReadInteger()
    Print ResultValue, RealResult
End Sub

#define HiddenRemainder(x) ((x) Mod UnitValue)
Sub CheckNonphysical(ByVal InputValue As Integer)
    Dim As Integer ResultValue = HiddenRemainder(InputValue)
#if 0
    ResultValue = InputValue Mod UnitValue
#endif
    Print "InputValue Mod UnitValue", ResultValue
End Sub

' end of test_arithmetic_expressions.bas
