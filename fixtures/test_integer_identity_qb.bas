' Project: fb-linter integer identity tests
' File: test_integer_identity_qb.bas
' Purpose: Exercise QB integer widths and escaped extended shift keywords.
' Responsibilities: Independent integral sites and genuine legacy grammar.
' This file intentionally does NOT use modern declarations or overloads.
#lang "qb"
Dim NumberValue As Integer
NumberValue = 17
Function NextValue() As Integer
    NextValue = 7
End Function
Print NumberValue + 0 ' EXPECT-IDENTITY@19
Print 0 + NumberValue ' EXPECT-IDENTITY@9
Print NumberValue - 0 ' EXPECT-IDENTITY@19
Print NumberValue * 1 ' EXPECT-IDENTITY@19
Print 1 * NumberValue ' EXPECT-IDENTITY@9
Print NumberValue \ 1 ' EXPECT-IDENTITY@19
Print NumberValue Or 0 ' EXPECT-IDENTITY@19
Print NumberValue Xor 0 ' EXPECT-IDENTITY@19
Print NumberValue And -1 ' EXPECT-IDENTITY@19
Print -1 And NumberValue ' EXPECT-IDENTITY@10
Print NumberValue __Shl 0 ' EXPECT-IDENTITY@19
Print NumberValue __Shr 0 ' EXPECT-IDENTITY@19
Print NextValue() + 0 ' EXPECT-IDENTITY@19
Print CInt(7) Mod CInt(30) ' EXPECT-IDENTITY@15
Print NumberValue + (2 - 2) ' EXPECT-IDENTITY@19
Print 1 __Shl 0
Print NumberValue + 1, NumberValue * 0, NumberValue \ 2
Print NumberValue + (NextValue() And 0)
' end of test_integer_identity_qb.bas
