' Project: fb-linter legacy LET regressions
' File: test_let_legacy.bas
' Purpose: Keep ordinary compatibility-dialect LET distinct from destructuring.
' Responsibilities: Real fblite parsing and observable single-target assignment.
' This file intentionally does NOT enable modern LET tuple syntax in fblite.

#Lang "fblite"
Option Explicit

Dim ResultValue As Integer
Let ResultValue = 71
Print ResultValue

' end of test_let_legacy.bas
