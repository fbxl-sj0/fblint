' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_lossy_float_literal_safe.bas
'
' Purpose:
'
'     Keep exactly representable literals and unsupported expression forms
'     outside the lossy floating-literal diagnostic.
'
' Responsibilities:
'
'     - test exact values at and above the Single and Double precision limits
'     - accept exact exponent notation and reject fractional or computed values
'
' This file intentionally does NOT contain:
'
'     - whole-number floating literals that lose binary precision
'
#lang "fb"

Sub CheckSafeFloatLiterals()
    Dim As Single exactSingle = 16777218.0
    Dim As Single exactSinglePower = 33554432.0
    Dim As Double exactDouble = 9007199254740994.0
    Dim As Double exactSingleSuffix = 16777216.0!
    Dim As Single integerLiteral = 16777217
    Dim As Single fractionalLiteral = 16777217.5
    Dim As Single exponentLiteral = 1.6777216E7
    Dim As Single arithmeticExpression = 16777217.0 + 0.0
    Dim As Long integerDestination = 16777217.0

    Print exactSingle, exactSinglePower, exactDouble, exactSingleSuffix, _
        integerLiteral, fractionalLiteral, exponentLiteral, _
        arithmeticExpression, integerDestination
End Sub

' end of test_lossy_float_literal_safe.bas
