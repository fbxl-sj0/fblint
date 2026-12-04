' Project: fb-linter integer erasing tests
' File: test_integer_erasing.bas
' Purpose: Exercise native integral zero operations and independent boundaries.
' Responsibilities: Signedness, promotions, constants, effects and division faults.
' This file intentionally does NOT execute possibly trapping expressions.
#lang "fb"
Dim NumberValue As Integer = 17
Dim UnsignedValue As UInteger = 17
Dim LongValue As Long = 17
Dim WideValue As LongInt = 17
Dim SmallValue As Short = 17
Dim RealValue As Double = 17
Dim RuntimeZero As Integer = 0
Const ZeroValue As Integer = 0
Function NextValue() As Integer
    Return 7
End Function

Print NumberValue * 0 ' EXPECT-ERASING@19
Print 0 * NumberValue ' EXPECT-ERASING@9
Print NumberValue And 0 ' EXPECT-ERASING@19
Print 0 And NumberValue ' EXPECT-ERASING@9
Print 0 \ NumberValue ' EXPECT-ERASING@9
Print UnsignedValue * CUInt(0) ' EXPECT-ERASING@21
Print CUInt(0) And UnsignedValue ' EXPECT-ERASING@16
Print LongValue * 0 ' EXPECT-ERASING@17
Print WideValue * 0 ' EXPECT-ERASING@17
Print SmallValue And 0 ' EXPECT-ERASING@18
Print NumberValue * ZeroValue ' EXPECT-ERASING@19
Print NumberValue And (2 - 2) ' EXPECT-ERASING@19
Print (3 - 3) \ NumberValue ' EXPECT-ERASING@15
Print NumberValue * &H0 ' EXPECT-ERASING@19
Print NumberValue And &O0 ' EXPECT-ERASING@19
Print NextValue() * 0 ' EXPECT-ERASING@19
Print 0 And NextValue() ' EXPECT-ERASING@9
Print 0 \ NextValue() ' EXPECT-ERASING@9
Print (1 \ NumberValue) * 0 ' EXPECT-ERASING@25
Print 0 And (1 \ NumberValue) ' EXPECT-ERASING@9
Print NumberValue * 0, 0 And NumberValue ' EXPECT-ERASING@19 EXPECT-ERASING@26
Print 17 * 0 ' EXPECT-ERASING@10
Print 0 \ 17 ' EXPECT-ERASING@9
Print NumberValue And CInt(0.4) ' EXPECT-ERASING@19
Print 0.4 \ NumberValue ' EXPECT-ERASING@11

' Initializer values, floating multiplication, divisor zero and identities
' are not native evidence for this erasing-operation proposition.
Print NumberValue * RuntimeZero, NumberValue And RuntimeZero
Print NumberValue * 1, NumberValue And -1, NumberValue \ 1
Print NumberValue \ RuntimeZero, RealValue * 0, 0 * RealValue
Print NumberValue / RuntimeZero, 0 / NumberValue, NumberValue ^ 0
Print 0 Shl NumberValue, 0 Mod NumberValue
Print NumberValue * IIf(NextValue(), 0, 0)
Print NumberValue + (NextValue() And 0) ' EXPECT-ERASING@34
Print NumberValue * 0 ' fblint: disable-line FBL-NUM-031 -- value review; EXPECT-ERASING-SUPPRESSED@19
' fblint: disable-next-line FBL-NUM-031 -- decoded next line
Print 0 And NumberValue ' EXPECT-ERASING-SUPPRESSED@9
Print "NumberValue * 0"
' NumberValue * 0
/' NumberValue * 0 '/
#if 0
Print NumberValue * 0
#endif
' end of test_integer_erasing.bas
