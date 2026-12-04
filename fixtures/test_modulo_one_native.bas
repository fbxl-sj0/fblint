' Project: fb-linter modulo unit tests
' File: test_modulo_one_native.bas
' Purpose: Verify native unit divisors and independent signed-boundary messages.
' Responsibilities: Constants, conversions, compound assignments and false positives.
' This file intentionally does NOT execute potentially overflowing operations.
#lang "fb"
Const UnitValue As LongInt = 1
Const NegativeUnit As LongInt = -1
Const RealUnit As Double = 1.0
Type ModuloObject
    Value As Long
End Type
#if __FB_LANG__ = "fb"
Operator Mod(ByRef LeftValue As ModuloObject, ByVal RightValue As Long) As Long
    Return LeftValue.Value Mod RightValue
End Operator
#endif
Function NextValue() As LongInt
    Return 7
End Function
Function RealValue() As Double
    Return 1.0
End Function
Sub CheckNative(ByVal NumberValue As LongInt, ByVal NarrowValue As Long, _
    ByVal UnsignedValue As ULongInt, ByVal RealNumber As Double, _
    ByVal MutableDivisor As LongInt, ByRef CustomValue As ModuloObject)
    Print NumberValue Mod 1 ' EXPECT-MODULO@23:1
    Print (NumberValue) Mod (1) ' EXPECT-MODULO@25:1
    Print NumberValue Mod +1 ' EXPECT-MODULO@23:1
    Print NumberValue Mod &h1 ' EXPECT-MODULO@23:1
    Print NumberValue Mod &o1 ' EXPECT-MODULO@23:1
    Print NumberValue Mod &b1 ' EXPECT-MODULO@23:1
    Print NumberValue Mod UnitValue ' EXPECT-MODULO@23:1
    Print NumberValue Mod (4 - 3) ' EXPECT-MODULO@23:1
    Print NumberValue Mod RealUnit ' EXPECT-MODULO@23:1
    Print NumberValue Mod 1.4 ' EXPECT-MODULO@23:1
    Print NumberValue Mod -1 ' EXPECT-MODULO@23:3
    Print NumberValue Mod NegativeUnit ' EXPECT-MODULO@23:3
    Print NumberValue Mod -1.4 ' EXPECT-MODULO@23:3
    Print NarrowValue Mod CLngInt(-1) ' EXPECT-MODULO@23:2
    Print CULng(NarrowValue) Mod CLngInt(-1) ' EXPECT-MODULO@30:2
    Print RealNumber Mod 1 ' EXPECT-MODULO@22:1
    Print RealNumber Mod -1.0 ' EXPECT-MODULO@22:3
    Print NextValue() Mod 1 ' EXPECT-MODULO@23:1
    Print NextValue() Mod -1 ' EXPECT-MODULO@23:3
    Print (NumberValue + 1) Mod 1 ' EXPECT-MODULO@29:1
    Print 7 Mod -1 ' EXPECT-MODULO@13:2
    Print -7 Mod -1 ' EXPECT-MODULO@14:2
    Print UnsignedValue Mod 1 ' EXPECT-MODULO@25:1
    Print NumberValue /' Mod 2 '/ Mod 1 ' EXPECT-MODULO@35:1
    Print NumberValue _
        Mod 1 ' EXPECT-MODULO@9:1
    NumberValue Mod= 1 ' EXPECT-MODULO@17:1
    NumberValue Mod= -1 ' EXPECT-MODULO@17:3
    NarrowValue Mod= CLngInt(-1) ' EXPECT-MODULO@17:2
    RealNumber Mod= 1.0 ' EXPECT-MODULO@16:1
    RealNumber Mod= -1.0 ' EXPECT-MODULO@16:3
    If NumberValue Then NumberValue Mod= 1 Else NumberValue Mod= -1 ' EXPECT-MODULO@37:1 EXPECT-MODULO@61:3
    Print NumberValue Mod 1 ' fblint: disable-line FBL-NUM-033 -- intentional unit; EXPECT-MODULO-SUPPRESSED@23:1
    Print NumberValue Mod 2
    Print NumberValue Mod MutableDivisor
    Print NumberValue Mod RealValue()
    Print NumberValue Mod 1.6
    Print NumberValue Mod 4.4
    Print 1 Mod NumberValue
    Print UnsignedValue Mod -1ll
    Print UnsignedValue Mod CULngInt(&hffffffffffffffffull)
#if __FB_LANG__ = "fb"
    Print CustomValue Mod 1
#endif
    Print "Mod 1", NumberValue
#if 0
    Print NumberValue Mod 1
#endif
End Sub
' end of test_modulo_one_native.bas
