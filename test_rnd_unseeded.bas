'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_rnd_unseeded.bas
'
' Purpose:
'
'     Verify that FBL-NUM-011 remains active when a source file uses Rnd but
'     never initializes the random-number generator.
'
' Responsibilities:
'
'     - provide one unsuppressed Rnd call
'     - omit every supported random seed boundary
'
' This file intentionally does NOT contain:
'
'     - deterministic random-number initialization
'     - application behavior beyond the minimal lint fixture
'

#Lang "fb"

Function NextSample() As Single
    Return Rnd
End Function

Print NextSample()

' end of test_rnd_unseeded.bas
