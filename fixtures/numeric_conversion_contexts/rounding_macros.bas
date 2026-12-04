' Project: fb-linter rounding macro qualification
' File: rounding_macros.bas
' Purpose: Preserve physical rounding sites through generated expressions.
' Responsibilities: Macro ancestry, expansion constants and decoded suppression.
' This file intentionally does NOT execute subject arithmetic.
#lang "fb"
#define HALF_ROUND(x) CLng((x) + 0.5)
#define NESTED_ROUND(x) HALF_ROUND(x)
#define EXACT_HALF 0.5
Sub Review(ByVal fraction As Double)
    Dim value As Long
    value = HALF_ROUND(fraction) ' ROUND: HALF_ROUND
    value = NESTED_ROUND(fraction) ' ROUND: NESTED_ROUND
    value = CLng(fraction + EXACT_HALF) ' ROUND: CLng
    value = HALF_ROUND(fraction) ' fblint: disable-line FBL-NUM-018
End Sub
' end of rounding_macros.bas
