' Project: fb-linter operator rounding qualification
' File: rounding_operators.bas
' Purpose: Exercise original floating inputs converted inside builtin operators.
' Responsibilities: Selected operand domains and deliberate quiet controls.
' This file intentionally does NOT execute the arithmetic under investigation.
#lang "fb"
Sub Review(ByVal fraction As Double, ByVal offset_value As Double)
    Dim value As Long
    Dim truth As Boolean
    value = (fraction + 0.5) And 1 ' ROUND: (fraction
    value = 1 And (0.5 + fraction) ' ROUND: (0.5
    value = (fraction + 0.5) Or 1 ' ROUND: (fraction
    value = 1 Xor (0.5 + fraction) ' ROUND: (0.5
    value = Not(fraction + 0.5) ' ROUND: (fraction
    value = (fraction + 0.5) \ 2 ' ROUND: (fraction
    value = 2 \ (fraction + 0.5) ' ROUND: (fraction
    value = (fraction + 0.5) Mod 2 ' ROUND: (fraction
    value = 2 Mod (fraction + 0.5) ' ROUND: (fraction
    value = (fraction + 0.5) Shl 1 ' ROUND: (fraction
    value = 1 Shl (fraction + 0.5) ' ROUND: (fraction
    value = (fraction + 0.5) Shr 1 ' ROUND: (fraction
    value = 1 Shr (fraction + 0.5) ' ROUND: (fraction
    truth = (fraction + 0.5) < 1.0
    truth = (fraction + 0.5) = 1.0
    truth = (fraction + 0.5) AndAlso 1
    truth = (fraction + 0.5) OrElse 0
    truth = fraction + 0.5
    truth = CBool(fraction + 0.5)
    value = Int(fraction + 0.5)
    value = Fix(fraction + 0.5)
    value = CLng(1.0 + (fraction + 0.5))
    value = (fraction + 0.4999) And 1
    value = (fraction + 0.5001) And 1
    value = (fraction + offset_value) And 1
    value = Not(fraction - 0.5)
End Sub
' end of rounding_operators.bas
