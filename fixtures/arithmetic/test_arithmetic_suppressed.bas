' Project: fb-linter regression fixtures
' File: test_arithmetic_suppressed.bas
' Purpose: Separate suppression of independent numeric and loop claims.
' Responsibilities: Line and next-line directives on real compiler facts.
' This file intentionally does NOT silence the complete rule family.
Sub CheckSuppressed(ByVal InputValue As Integer, ByVal RealValue As Double)
    Dim As Integer ResultValue = InputValue Mod 1 ' fblint: disable-line FBL-NUM-033 -- intentional fixture control
    ' fblint: disable-next-line FBL-NUM-017 -- intentional fixture control
    ResultValue = RealValue \ 2
    For Counter As Integer = 1 To 2 Step (3 - 3) ' fblint: disable-line FBL-LOOP-002 -- intentional fixture control
        Exit For
    Next
    Print ResultValue
End Sub
' end of test_arithmetic_suppressed.bas
