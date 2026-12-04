' Project: fb-linter tests
' File: test_conditional_bound_name.bas
' Purpose: Distinguish a bound callable from the disabled IIf keyword.
' Responsibilities: A same-spelled function must not acquire intrinsic claims.
' This file intentionally does NOT exercise built-in conditional simplification.
#Lang "fblite"
Option NoKeyword IIf
Function IIf(ByVal Flag As Boolean, ByVal LeftValue As Boolean, ByVal RightValue As Boolean) As Boolean
    Return LeftValue
End Function

Sub BoundConditionalName(ByVal Flag As Boolean)
    Dim As Boolean Result = IIf(Flag, True, False)
End Sub
' end of test_conditional_bound_name.bas
