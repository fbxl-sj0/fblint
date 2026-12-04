' Project: fb-linter regression fixtures
' File: test_numeric_random_unseeded.bas
' Purpose: Verify observed runtime calls without inferred seed-helper effects.
' Responsibilities: Same-named user calls, inactive code and absent seeding.
' This file intentionally does NOT execute random generation.
#lang "fb"
Sub EnsureRandomSeed()
End Sub
Namespace MockRandom
    Sub Randomize(ByVal seedValue As Double)
    End Sub
End Namespace
Dim As Double valueResult
EnsureRandomSeed()
MockRandom.Randomize(1)
valueResult = Rnd
#if 0
    Randomize 5
#endif
' end of test_numeric_random_unseeded.bas
