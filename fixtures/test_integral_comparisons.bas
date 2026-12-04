' Project: fb-linter integer comparison tests
' File: test_integral_comparisons.bas
' Purpose: Exercise native relations without relying on fixture identifier names.
' Responsibilities: Full-width values, evaluation, casts and negative controls.
' This file intentionally does NOT execute undefined arithmetic or invalid pointers.
#lang "fb"
Type PayloadRecord
    Count As UByte
End Type
Type NarrowAlias As UByte
Type WideAlias As LongInt
Dim As Byte SignedSmall
Dim As UByte OctetValue
Dim As Short ShortValue
Dim As UShort UnsignedShort
Dim As Long LongValue
Dim As ULong UnsignedLong
Dim As LongInt SignedWide
Dim As ULongInt UnsignedWide
Dim As PayloadRecord Payload
Dim As NarrowAlias AliasValue
Dim As UByte Elements(0 To 1)
Dim As UByte Ptr Address = @OctetValue
Const OctetLimit As Integer = 255
Const FoldedLimit As Integer = 100 * 3
Const SignedMinimum As LongInt = Cast(LongInt, &h8000000000000000ull)
Const UnsignedMaximum As ULongInt = &hffffffffffffffffull
Function FetchOctet() As UByte
    Return 17
End Function
#define BeyondOctet(value) (CLng(value) > 300)
Print CLng(OctetValue) > 300 ' EXPECT:043=F
Print CLng(OctetValue) >= 300 ' EXPECT:043=F
Print CLng(OctetValue) < 300 ' EXPECT:043=T
Print CLng(OctetValue) <= 300 ' EXPECT:043=T
Print CLng(OctetValue) = 300 ' EXPECT:043=F
Print CLng(OctetValue) <> 300 ' EXPECT:043=T
Print 300 < CLng(OctetValue) ' EXPECT:043=F
Print 300 <= CLng(OctetValue) ' EXPECT:043=F
Print 300 > CLng(OctetValue) ' EXPECT:043=T
Print 300 >= CLng(OctetValue) ' EXPECT:043=T
Print 300 = CLng(OctetValue) ' EXPECT:043=F
Print 300 <> CLng(OctetValue) ' EXPECT:043=T
Print (CLng((OctetValue))) > FoldedLimit ' EXPECT:043=F
Print Cast(WideAlias, AliasValue) > FoldedLimit ' EXPECT:043=F
Print CLng(FetchOctet()) > 300 ' EXPECT:043=F
Print CLng(Payload.Count) > 300 ' EXPECT:043=F
Print CLng(Elements(0)) > 300 ' EXPECT:043=F
Print CLng(*Address) > 300 ' EXPECT:043=F
Print CLngInt(ShortValue) < -32768 ' EXPECT:043=F
Print CLngInt(UnsignedShort) >= 65536 ' EXPECT:043=F
Print CLngInt(LongValue) < Cast(LongInt, -2147483648LL) ' EXPECT:043=F
Print CULngInt(UnsignedLong) > &hffffffffull ' EXPECT:043=F
Print CLng(SignedSmall) > Cast(ULongInt, 300) ' UNKNOWN: negative values wrap high
Print CULngInt(SignedSmall) > 300 ' UNKNOWN: two disconnected ranges
Print CULngInt(SignedSmall) = 300 ' EXPECT:043=F
Print CULngInt(SignedSmall) <> 300 ' EXPECT:043=T
Print CULngInt(SignedSmall) <= UnsignedMaximum ' EXPECT:043=T; BOUNDARY-ONLY:T
Print CULngInt(SignedSmall) < UnsignedMaximum ' UNKNOWN: -1 reaches maximum
Print CLng(OctetValue) > Cast(ULongInt, 300) ' EXPECT:043=F
Print CLng(OctetValue) <= OctetLimit ' EXPECT:043=T
Print CLng(OctetValue) = OctetLimit ' UNKNOWN: equality remains possible
Print CLng(OctetValue) > 100 ' UNKNOWN: ordinary comparison
Print CLng(OctetValue) > 300.0 ' UNKNOWN: floating comparison
Print CByte(OctetValue) > 10 ' UNKNOWN: same-width signedness is not an upcast
Print CShort(LongValue) > 10 ' UNKNOWN: narrowing is not an upcast
Print CLngInt(CShort(3)) > 300 ' EXPECT:043=F
Print CLngInt(CShort(300)) > 300 ' EXPECT:043=F
Print SignedSmall > 127 ' EXPECT:020=F
Print SignedSmall <= 127 ' EXPECT:020=T
Print SignedSmall >= 127 ' EXPECT:020=E
Print SignedSmall < -128 ' EXPECT:020=F
Print SignedSmall >= -128 ' EXPECT:020=T
Print SignedSmall <= -128 ' EXPECT:020=E
Print OctetValue < 0 ' EXPECT:020=F
Print OctetValue >= 0 ' EXPECT:020=T
Print OctetValue <= 0 ' EXPECT:020=E
Print OctetValue > OctetLimit ' EXPECT:020=F
Print OctetValue <= OctetLimit ' EXPECT:020=T
Print OctetValue >= OctetLimit ' EXPECT:020=E
Print 127 < SignedSmall ' EXPECT:020=F
Print 127 >= SignedSmall ' EXPECT:020=T
Print 127 <= SignedSmall ' EXPECT:020=E
Print Payload.Count > 255 ' EXPECT:020=F
Print Elements(0) >= 0 ' EXPECT:020=T
Print FetchOctet() <= 0 ' EXPECT:020=E
Print *Address > 255 ' EXPECT:020=F
Print SignedWide < SignedMinimum ' EXPECT:020=F
Print SignedWide >= SignedMinimum ' EXPECT:020=T
Print SignedWide <= SignedMinimum ' EXPECT:020=E
Print UnsignedWide > UnsignedMaximum ' EXPECT:020=F
Print UnsignedWide <= UnsignedMaximum ' EXPECT:020=T
Print UnsignedWide >= UnsignedMaximum ' EXPECT:020=E
Print UnsignedMaximum < UnsignedWide ' EXPECT:020=F
Print UnsignedMaximum >= UnsignedWide ' EXPECT:020=T
Print UnsignedMaximum <= UnsignedWide ' EXPECT:020=E
Print SignedSmall = 127 ' UNKNOWN: endpoint equality is meaningful
Print OctetValue < 255 ' UNKNOWN: strict ordering may differ
Print OctetValue > 0 ' UNKNOWN: strict ordering may differ
Print SignedWide > SignedMinimum ' UNKNOWN: strict ordering may differ
Print UnsignedWide < UnsignedMaximum ' UNKNOWN: strict ordering may differ
Print BeyondOctet(OctetValue) ' EXPECT:043=F; ANCHOR:BeyondOctet
Print CLng(OctetValue) _
    > 300 ' EXPECT:043=F
#include "integral_comparisons.bi"
' end of test_integral_comparisons.bas
