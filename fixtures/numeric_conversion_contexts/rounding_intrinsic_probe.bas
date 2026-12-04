' Project: fb-linter intrinsic rounding gap probe
' File: rounding_intrinsic_probe.bas
' Purpose: Measure original numeric inputs to native intrinsic operations.
' Responsibilities: Accepted integer coercion contexts and no subject execution.
' This file intentionally does NOT execute the values under investigation.
#lang "fb"
Sub Review(ByVal fraction As Double)
    Dim text As String
    Dim values(0 To 8) As Long
    text = Chr(fraction + 0.5)
    text = Hex(fraction + 0.5)
    text = Oct(fraction + 0.5)
    text = Bin(fraction + 0.5)
    text = Space(fraction + 0.5)
    text = String(fraction + 0.5, 65)
    text = Mid("sample", fraction + 0.5)
    text = Left("sample", fraction + 0.5)
    text = Right("sample", fraction + 0.5)
    values(fraction + 0.5) = 1
End Sub
' end of rounding_intrinsic_probe.bas
