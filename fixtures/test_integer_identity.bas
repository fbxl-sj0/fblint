' Project: fb-linter integer identity tests
' File: test_integer_identity.bas
' Purpose: Exercise native integral identities and independent negative controls.
' Responsibilities: Arithmetic, bitwise constants, folding, effects and exact types.
' This file intentionally does NOT implement lint decisions or require execution.
#lang "fb"
Dim NumberValue As Integer = 17
Dim UnsignedValue As UInteger = 17
Dim LongValue As Long = 17
Dim WideValue As LongInt = 17
Dim SmallValue As Short = 17
Dim RealValue As Double = 17
Const ZeroValue As Integer = 0
Const OneValue As Integer = 1
Function NextValue() As Integer
    Return 7
End Function

Print NumberValue + 0 ' EXPECT-IDENTITY@19
Print 0 + NumberValue ' EXPECT-IDENTITY@9
Print NumberValue - 0 ' EXPECT-IDENTITY@19
Print NumberValue * 1 ' EXPECT-IDENTITY@19
Print 1 * NumberValue ' EXPECT-IDENTITY@9
Print NumberValue \ 1 ' EXPECT-IDENTITY@19
Print NumberValue Or 0 ' EXPECT-IDENTITY@19
Print 0 Or NumberValue ' EXPECT-IDENTITY@9
Print NumberValue Xor 0 ' EXPECT-IDENTITY@19
Print 0 Xor NumberValue ' EXPECT-IDENTITY@9
Print NumberValue Shl 0 ' EXPECT-IDENTITY@19
Print NumberValue Shr 0 ' EXPECT-IDENTITY@19
Print NumberValue And -1 ' EXPECT-IDENTITY@19
Print -1 And NumberValue ' EXPECT-IDENTITY@10
Print UnsignedValue And CUInt(-1) ' EXPECT-IDENTITY@21
Print CUInt(-1) And UnsignedValue ' EXPECT-IDENTITY@17
Print NumberValue And CInt(-1) ' EXPECT-IDENTITY@19
Print NumberValue + ZeroValue ' EXPECT-IDENTITY@19
Print NumberValue * OneValue ' EXPECT-IDENTITY@19
Print NumberValue + &H0 ' EXPECT-IDENTITY@19
Print NumberValue * &B1 ' EXPECT-IDENTITY@19
Print NextValue() + 0 ' EXPECT-IDENTITY@19
Print (NumberValue + 2) * 1 ' EXPECT-IDENTITY@25
Print NumberValue + (2 - 2) ' EXPECT-IDENTITY@19
Print NumberValue * (4 \ 4) ' EXPECT-IDENTITY@19
Print CInt(7) Mod CInt(30) ' EXPECT-IDENTITY@15
Print CInt(-7) Mod CInt(-30) ' EXPECT-IDENTITY@16
Print CUInt(7) Mod CUInt(30) ' EXPECT-IDENTITY@16
Print CInt(0) Mod CInt(30) ' EXPECT-IDENTITY@15
Print NumberValue + 0, NumberValue * 1 ' EXPECT-IDENTITY@19 EXPECT-IDENTITY@36

' Deliberate bit-position notation and operations that change the value/type.
Print 1 Shl 0
Print NumberValue + 1, NumberValue * 0, NumberValue \ 2
Print NumberValue And 1, NumberValue Or 1, NumberValue Xor 1
Print NumberValue Shl 1, NumberValue Shr 1, NumberValue Mod 30
Print 0 - NumberValue, 1 \ NumberValue
Print RealValue + 0, RealValue * 1, NumberValue / 1, NumberValue ^ 1
Print SmallValue + 0
Print CInt(30) Mod CInt(7), CInt(7) Mod CInt(7)
Print NumberValue + (NextValue() And 0)
Print NumberValue + IIf(NextValue(), 0, 0)

Print NumberValue + 0 ' fblint: disable-line FBL-NUM-028 -- exact operator site; EXPECT-IDENTITY-SUPPRESSED@19
' fblint: disable-next-line FBL-NUM-028 -- next decoded physical line
Print NumberValue * 1 ' EXPECT-IDENTITY-SUPPRESSED@19
Print "NumberValue + 0"
' NumberValue + 0
/' NumberValue + 0 '/
#if 0
Print NumberValue + 0
#endif
' end of test_integer_identity.bas
