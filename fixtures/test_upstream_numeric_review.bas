' Project: fb-linter upstream numeric review
' File: test_upstream_numeric_review.bas
' Purpose: Exercise decimal masks and selected integer remainder policies.
' Responsibilities: Upstream positive cases, wrappers, exemptions and locations.
' This file intentionally does NOT run arithmetic or suggest automatic edits.
#lang "fb"

Const NamedMask As Long = 99
Const NamedNegative As Long = -3
Const NamedZero As Long = 4 - 4
Enum ReviewEnum
    ReviewFlag = 1
End Enum
Type ReviewBox
    Value As Long
End Type
Function ReviewNumber(ByVal Value As Long) As Long
    Return Value
End Function
Function ReviewPlace(ByRef Value As Long) ByRef As Long
    Return Value
End Function
#define ReviewMask(value) ((value) And 99)
#define ReviewLiteral() 99
#define ReviewMod(value) ((value) Mod 3)

Sub ReviewNumeric(ByVal Value As Long, ByVal Wide As LongInt, ByVal Small As UByte, _
    ByVal UnsignedValue As ULong, ByVal RealValue As Double, ByVal Flag As ReviewEnum, _
    ByRef Box As ReviewBox, Values() As Long, ByVal ValuePointer As Long Ptr)
    Dim As Long Result
    Dim As LongInt WideResult
    Dim As ULongInt Bits
    Result = Value And 99 ' EXPECT: 029@99
    Result = 100 Or Value ' EXPECT: 029@100
    Result = Value Xor 101 ' EXPECT: 029@101
    Result = Value And (102) ' EXPECT: 029@102
    Result = Value And CLng(103) ' EXPECT: 029@103
    Result = Value And Cast(Long, 104) ' EXPECT: 029@104
    Result = Value And Not 105 ' EXPECT: 029@105
    Result = Value And -106 ' EXPECT: 029@106
    Result = Value And +107 ' EXPECT: 029@107
    Result = Value And CLng(Not (108)) ' EXPECT: 029@108
    Result = 109 And 110 ' EXPECT: 029@109,029@110
    Result = 111 Or 112 Xor 113 ' EXPECT: 029@111,029@112,029@113
    Result = ReviewNumber(Value) And 114 ' EXPECT: 029@114
    Result = Box.Value And 115 ' EXPECT: 029@115
    Result = Values(ReviewNumber(0)) And 116 ' EXPECT: 029@116
    Result = (*ValuePointer) And 117 ' EXPECT: 029@117
    Result = Flag And 118 ' EXPECT: 029@118
    Result = CBool(Value) And 119 ' EXPECT: 029@119
    Value And= 120 ' EXPECT: 029@120
    Box.Value Or= 121 ' EXPECT: 029@121
    Values(ReviewNumber(0)) Xor= 122 ' EXPECT: 029@122
    *ValuePointer And= 123 ' EXPECT: 029@123
    ReviewPlace(Box.Value) And= 124 ' EXPECT: 029@124
    Result = Value And _
        125 ' EXPECT: 029@125
    Result = Value And CInt(CDbl(126)) ' EXPECT: 029@126
    Bits = CULngInt(Value) And 18446744073709551614ull ' EXPECT: 029@18446744073709551614ull
    Result = Value And 2147483649L ' EXPECT: 029@2147483649L
    Result = Value And CByte(130) ' EXPECT: 029@130
    Result = Value And CShort(131) ' EXPECT: 029@131
    Result = Value And 2147483648L
    Result = Value And 4294967295L
    Result = Value And 0
    Result = Value Or 9
    Result = Value And 16
    Result = Value And 31
    Result = Value And 255
    Result = Value And -32
    Result = Value And Not 63
    Bits = CULngInt(Value) And 18446744073709551615ull
    Result = Value And &H63
    Result = Value And &O143
    Result = Value And &B1100011
    Result = Value And NamedMask
    Result = Value And (98 + 1)
    Result = Value And CLng(99.0)
    Result = Value And ReviewNumber(99)
    Result = ReviewMask(Value)
    Result = Value And ReviewLiteral()
    Result = SizeOf(Value And 99)
    Result = Value + 99

    Result = Value Mod 3 ' EXPECT: 015@Mod
    Result = -7 Mod 3 ' EXPECT: 015@Mod
    Result = 7 Mod -3 ' EXPECT: 015@Mod
    Result = 7 Mod NamedNegative ' EXPECT: 015@Mod
    Result = (4 - 11) Mod (6 - 3) ' EXPECT: 015@Mod
    Result = -7 Mod -3
    Result = 7 Mod 3
    Result = 0 Mod -3 ' EXPECT: 015@Mod
    Result = UnsignedValue Mod 3u
    Result = Small Mod 3 ' EXPECT: 015@Mod
    WideResult = Wide Mod 3 ' EXPECT: 015@Mod
    Result = RealValue Mod 3 ' EXPECT: 015@Mod
    Result = -7.5 Mod 3.5 ' EXPECT: 015@Mod
    Result = -7.5 Mod -3.5
    Result = Flag Mod 3 ' EXPECT: 015@Mod
    Result = ReviewFlag Mod -3 ' EXPECT: 015@Mod
    Result = ReviewFlag Mod 3
    Result = Flag Mod 3u
    Result = ReviewNumber(Value) Mod 3 ' EXPECT: 015@Mod
    Result = Box.Value Mod 3 ' EXPECT: 015@Mod
    Result = Values(ReviewNumber(0)) Mod 3 ' EXPECT: 015@Mod
    Result = (*ValuePointer) Mod 3 ' EXPECT: 015@Mod
    Value Mod= 3 ' EXPECT: 015@Mod
    ReviewPlace(Box.Value) Mod= 3 ' EXPECT: 015@Mod
    Result = ReviewMod(Value) ' EXPECT: 015@ReviewMod
    Result = Value _
        Mod 3 ' EXPECT: 015@Mod
    Result = (Value Mod 3) = 0 ' ZERO: 015@Mod
    Result = 0 <> ((Value Mod 3)) ' ZERO: 015@Mod
    Result = (Value Mod 3) = NamedZero ' ZERO: 015@Mod
    Result = (Value Mod 3) <> (2 - 2) ' ZERO: 015@Mod
    Result = (Value Mod 3) = 0.0 ' ZERO: 015@Mod
    Result = (Value Mod 3) < 0 ' EXPECT: 015@Mod
    Result = (Value Mod 3) = 1 ' EXPECT: 015@Mod
    Result = CLng(Value Mod 3) = 0 ' EXPECT: 015@Mod
    Result = -(Value Mod 3) = 0 ' EXPECT: 015@Mod
    Result = (Value Mod 3) + 0 = 0 ' EXPECT: 015@Mod
    Result = SizeOf(Value Mod 3)
#if 0
    Result = Value And 99
    Result = Value Mod 3
#endif
End Sub

Type ReviewOverload
    Value As Long
End Type
Operator And(ByRef LeftValue As ReviewOverload, ByVal RightValue As Long) As Long
    Return LeftValue.Value + RightValue
End Operator
Operator Or(ByRef LeftValue As ReviewOverload, ByVal RightValue As Long) As Long
    Return LeftValue.Value + RightValue
End Operator
Operator Xor(ByRef LeftValue As ReviewOverload, ByVal RightValue As Long) As Long
    Return LeftValue.Value + RightValue
End Operator
Operator Mod(ByRef LeftValue As ReviewOverload, ByVal RightValue As Long) As Long
    Return LeftValue.Value + RightValue
End Operator
Sub ReviewUserOperators(ByRef Value As ReviewOverload)
    Dim As Long Result = Value And 99
    Result = Value Or 100
    Result = Value Xor 101
    Result = Value Mod 3
End Sub
' end of test_upstream_numeric_review.bas
