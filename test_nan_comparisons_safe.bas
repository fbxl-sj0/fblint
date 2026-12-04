' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_nan_comparisons_safe.bas
'
' Purpose:
'
'     Keep unrelated and user-defined NaN-named calls outside the CRT check.
'
' Responsibilities:
'
'     - check a source-defined function named nan
'     - check compound expressions containing a CRT nan call
'
' This file intentionally does NOT contain:
'
'     - calls resolved to the compiler's CRT math.bi declarations

#lang "fb"

Function nan(ByVal tag As ZString Ptr) As Double
    Return Val(*tag)
End Function

Function MakeNaNLikeValue() As Double
    Return 1.0
End Function

Sub CheckSafeNaNComparisons(ByVal value As Double)

    If value = nan("") Then Print "user-defined function"
    If value = MakeNaNLikeValue() Then Print "other call"

End Sub

' end of test_nan_comparisons_safe.bas
