' Project: fb-linter numeric traversal regression
' File: widening_deep_quiet.bas
' Purpose: Exercise an ordinary additive chain at an integer destination.
' Responsibilities: A valid deep tree with no directly widened product.
' This file intentionally does NOT execute the arithmetic under investigation.
' The continued expression retains a deep additive tree without a long physical line.
#lang "fb"
Sub Review(ByVal value As Long)
    Dim wide As LongInt = value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value + _
        value + value + value + value + value + value + value + value
End Sub
' end of widening_deep_quiet.bas
