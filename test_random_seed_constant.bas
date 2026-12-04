' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_random_seed_constant.bas
'
' Purpose:
'
'     Exercise the conservative literal-seed check for FreeBASIC Randomize.
'
' Responsibilities:
'
'     - require findings for direct integer and floating-point seeds
'     - protect variable, timer, and explicit-algorithm calls from this subset
'
' This file intentionally does NOT contain:
'
'     - a production random-number generator
'     - claims about cryptographic suitability
'
#Lang "fb"

Dim As Double VariableSeed = 17.5

Randomize 12345 ' EXPECT: FBL-NUM-034
Randomize -1.25 ' EXPECT: FBL-NUM-034
Randomize &H2A ' EXPECT: FBL-NUM-034
Randomize Timer
Randomize VariableSeed
Randomize , 5
Randomize 123, 5
' Randomize 0
Print "Randomize 0"

Namespace ScopedRng
    Sub Randomize(ByVal Seed As Double)
    End Sub

    Sub UseLocalRandomize()
        Randomize 7
    End Sub
End Namespace

' end of test_random_seed_constant.bas
