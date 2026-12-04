'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_rnd_seed_after.bas
'
' Purpose:
'
'     Verify that a main-program seed applies to Rnd calls in routines whose
'     definitions appear earlier in the source file.
'
' Responsibilities:
'
'     - place Rnd before Randomize in source order
'     - preserve the actual runtime order of Randomize before the routine call
'
' This file intentionally does NOT contain:
'
'     - an unseeded random-number use
'     - nondeterministic test behavior
'

#Lang "fb"

Function NextSample() As Single
    Return Rnd
End Function

Randomize 1
Print NextSample()

' end of test_rnd_seed_after.bas
