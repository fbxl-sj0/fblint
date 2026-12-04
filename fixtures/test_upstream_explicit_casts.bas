' Project: fb-linter upstream audit
' File: test_upstream_explicit_casts.bas
' Purpose: Exercise the independent all-explicit-cast restriction policy.
' Responsibilities: Numeric, pointer, nominal, overloaded and unevaluated casts.
' This file intentionally does NOT execute unsafe pointer conversions.
#lang "fb"

Enum ReviewKind Explicit
    First = 1
End Enum
Type ReviewBox
    Value As Long
    Declare Operator Cast() As Long
End Type
Operator ReviewBox.Cast() As Long
    Return Value
End Operator
Function ReviewValue() As Long
    Return 11
End Function
Type ReviewCallback As Function() As Long
#define ReviewConvert(argument) CInt(argument)
#define ReviewNested(argument) ReviewConvert(argument)
#define ReviewPair(argument) (CLng(argument) + CInt(argument))

Sub ReviewCasts(ByVal Value As Long, ByVal RealValue As Double, ByVal Address As Any Ptr)
    Dim As Long Result, Elements(0 To 1)
    Dim As ReviewBox Box
    Dim As ReviewKind Kind = ReviewKind.First
    Dim As Long Ptr PointerValue
    Dim As ReviewCallback Ptr Callback = @ReviewValue
    Result = CBool(Value) ' EXPECT:@CBool
    Result = CByte(Value) ' EXPECT:@CByte
    Result = CUByte(Value) ' EXPECT:@CUByte
    Result = CShort(Value) ' EXPECT:@CShort
    Result = CUShort(Value) ' EXPECT:@CUShort
    Result = CInt(Value) ' EXPECT:@CInt
    Result = CUInt(Value) ' EXPECT:@CUInt
    Result = CLng(Value) ' EXPECT:@CLng
    Result = CULng(Value) ' EXPECT:@CULng
    Result = CLngInt(Value) ' EXPECT:@CLngInt
    Result = CULngInt(Value) ' EXPECT:@CULngInt
    Result = CSng(RealValue) ' EXPECT:@CSng
    Result = CDbl(RealValue) ' EXPECT:@CDbl
    Result = CSign(Value) ' EXPECT:@CSign
    Result = CUnsg(Value) ' EXPECT:@CUnsg
    Result = Cast(Long, Value) ' EXPECT:@Cast
    PointerValue = CPtr(Long Ptr, Address) ' EXPECT:@CPtr
    Address = Cast(Any Ptr, PointerValue) ' EXPECT:@Cast
    Result = CInt(PointerValue) ' EXPECT:@CInt
    Callback = CPtr(ReviewCallback Ptr, Address) ' EXPECT:@CPtr
    Result = CUInt(Callback) ' EXPECT:@CUInt
    Kind = Cast(ReviewKind, Value) ' EXPECT:@Cast
    Result = CLng(Kind) ' EXPECT:@CLng
    Result = CInt<32>(Value) ' EXPECT:@CInt
    Result = CUInt<SizeOf(Long) * 8>(Value) ' EXPECT:@CUInt
    Result = CLng(11) ' EXPECT:@CLng
    Result = CLng(11 + 1) ' EXPECT:@CLng
    Result = CLng(ReviewValue()) ' EXPECT:@CLng
    Result = CLng(Box.Value) ' EXPECT:@CLng
    Result = CLng(Elements(0)) ' EXPECT:@CLng
    Result = CLng(*PointerValue) ' EXPECT:@CLng
    Result = CLng(Box) ' EXPECT:@CLng
    Result = Cast(Long, Box) ' EXPECT:@Cast
    Result = CInt("11") ' EXPECT:@CInt
    Result = CLng(CInt(Value)) ' EXPECT:@CLng,@CInt
    Result = CLng( _
        Value) ' EXPECT-PREVIOUS:@CLng
    Result = ReviewConvert(Value) ' EXPECT:@ReviewConvert
    Result = ReviewNested(Value) ' EXPECT:@ReviewNested
    Result = ReviewPair(Value) ' EXPECT:@ReviewPair
    Result = SizeOf(CInt(Value)) ' EXPECT:@CInt
    Dim As TypeOf(CInt(Value)) QueryValue ' EXPECT:@CInt
    Result = Value
    RealValue = Value
    Box.Value = Value
    Result = Int(RealValue)
    Result = Len(Str(Value))
    Result = QueryValue
End Sub
#if 0
    Dim As Long Inactive = CInt(1)
#endif
' end of test_upstream_explicit_casts.bas
