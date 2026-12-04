' Project: fb-linter regression fixtures
' File: test_arithmetic_widths.bas
' Purpose: Verify target widths in signed negative-unit remainder warnings.
' Responsibilities: Fixed-width versus native-width operand promotions.
' This file intentionally does NOT run signed-minimum remainder operations.
#cmdline "-target win64"
Const NegativeUnit As Integer = -1
Sub CheckWidths(ByVal NarrowValue As Long, ByVal NativeValue As Integer)
    Dim As Integer NarrowResult = NarrowValue Mod NegativeUnit
    Dim As Integer NativeResult = NativeValue Mod NegativeUnit
    Print NarrowResult, NativeResult
End Sub
' end of test_arithmetic_widths.bas
