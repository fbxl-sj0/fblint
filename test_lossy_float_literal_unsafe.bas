' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_lossy_float_literal_unsafe.bas
'
' Purpose:
'
'     Cover integer-valued floating literals that lose exactness when
'     represented by Single or Double.
'
' Responsibilities:
'
'     - test precision-boundary losses in both built-in float types
'     - test explicit Single and Double literal suffixes
'
' This file intentionally does NOT contain:
'
'     - exponent-form literals or arithmetic expressions
'     - implicit integer-literal conversions
'
#lang "fb"

Sub CheckLossyFloatLiterals()
    Dim As Single lossySingle = 16777217.0
    Dim As Single exactSingle = 16777218.0
    Dim As Double lossyDouble = 9007199254740993.0
    Dim As Double exactDouble = 9007199254740994.0
    Dim As Double lossySingleLiteral = 16777217.0!
    Dim As Double lossySingleLetterSuffix = 16777217.0F
    Dim As Single lossyDoubleLiteral = 16777217.0#
    Dim As Single assignedSingle
    assignedSingle = 16777217.0

    Print lossySingle, exactSingle, lossyDouble, exactDouble, _
        lossySingleLiteral, lossySingleLetterSuffix, lossyDoubleLiteral, _
        assignedSingle
End Sub

' end of test_lossy_float_literal_unsafe.bas
