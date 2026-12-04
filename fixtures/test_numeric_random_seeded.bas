' Project: fb-linter regression fixtures
' File: test_numeric_random_seeded.bas
' Purpose: Exercise selected runtime seeds and same-named user procedures.
' Responsibilities: Literal, named, time-based and explicit algorithm inputs.
' This file intentionally does NOT execute random generation.
#lang "fb"
Namespace MockRandom
    Function Rnd() As Double
        Return 0.5
    End Function
    Sub Randomize(ByVal seedValue As Double)
    End Sub
End Namespace
Const As Double fixedSeed = 123
Dim As Double valueResult, secretToken
Randomize 0
Randomize 123f
Randomize fixedSeed
Randomize (123)
Randomize 123, 1
Randomize -1
Randomize
Randomize Timer
Randomize Timer + 1
valueResult = Rnd
secretToken = Rnd
valueResult = MockRandom.Rnd()
MockRandom.Randomize(1)
' end of test_numeric_random_seeded.bas
