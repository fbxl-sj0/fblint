' Project: fb-linter native conversion tests
' File: test_unnecessary_cast_native.bas
' Purpose: Independently mark exact same-type casts and necessary conversions.
' Responsibilities: Original values, computed results, storage, macros and queries.
' This file intentionally does NOT execute narrowing or arbitrary pointer inputs.
#lang "fb"
Type IntegerAlias As Integer
Type NumberRecord
    NumberValue As Integer
End Type
Function NumberCall(ByVal NumberValue As Integer) As Integer
    Return NumberValue
End Function
Sub TakeNumber(ByRef NumberValue As Integer)
    NumberValue += 1
End Sub
Sub ScalarCasts(ByVal NumberValue As Integer, ByVal ByteValue As Byte, ByVal UnsignedValue As UInteger, _
    ByVal LongValue As Long, ByVal RealValue As Double, ByRef RecordValue As NumberRecord, Items() As Integer, _
    ByVal AddressValue As Integer Ptr)
    Dim As IntegerAlias AliasValue
#if __FB_LANG__ = "fb"
    Dim As Const Integer ConstValue = 1
#endif
    Print CInt(NumberValue) ' EXPECT-CAST@11
    Print CByte(ByteValue) ' EXPECT-CAST@11
    Print CUInt(UnsignedValue) ' EXPECT-CAST@11
    Print CLng(LongValue) ' EXPECT-CAST@11
    Print CDbl(RealValue) ' EXPECT-CAST@11
    Print Cast(Integer, NumberValue) ' EXPECT-CAST@11
    Print CInt<32>(LongValue) ' EXPECT-CAST@11
    Print CSign(NumberValue) ' EXPECT-CAST@11
    Print CUnsg(UnsignedValue) ' EXPECT-CAST@11
    Print CInt(RecordValue.NumberValue) ' EXPECT-CAST@11
    Print CInt(Items(0)) ' EXPECT-CAST@11
    Print CInt(*AddressValue) ' EXPECT-CAST@11
    Print CInt(NumberCall(NumberValue)) ' EXPECT-CAST@11
    Print CInt((NumberValue)) ' EXPECT-CAST@11
    Print CInt(NumberValue + 1) ' EXPECT-CAST@11
    Print CInt(1) ' EXPECT-CAST@11
    Print CInt(Len("value")) ' EXPECT-CAST@11
    Print CInt(AliasValue) ' EXPECT-CAST@11
    Print Cast(IntegerAlias, AliasValue) ' EXPECT-CAST@11
    Print CInt(CInt(NumberValue)) ' EXPECT-CAST@11 EXPECT-CAST@16
    Print CInt(NumberValue) ' fblint: disable-line FBL-NUM-037 -- intentional; EXPECT-CAST-SUPPRESSED@11
    TakeNumber(CInt(NumberValue)) ' EXPECT-CAST@16
    TakeNumber(Cast(Integer, NumberValue)) ' EXPECT-CAST@16
    TakeNumber(CInt(NumberCall(NumberValue))) ' EXPECT-CAST@16
    Print CInt( _ ' EXPECT-CAST@11
        NumberValue) ' marker belongs to the cast's preceding line
#if __FB_LANG__ = "fb"
    Print CInt(ConstValue)
#endif
    Print CInt<SizeOf(Integer) * 8>(NumberValue)
    Print CLng(NumberValue)
    Print CByte(NumberValue)
    Print CSign(UnsignedValue)
    Print CInt(RealValue)
    Print CInt(Fix(RealValue))
    Print CInt(Int(RealValue))
    Print SizeOf(CInt(NumberValue)) ' EXPECT-CAST@18
    Dim As TypeOf(CInt(NumberValue)) TypedValue ' EXPECT-CAST@19
    Print TypedValue
#if 0
    Print CInt(NumberValue)
#endif
End Sub
Sub OtherScalarCasts()
    Dim As Boolean BooleanValue
    Dim As UByte UByteValue
    Dim As Short ShortValue
    Dim As UShort UShortValue
    Dim As ULong ULongValue
    Dim As LongInt LongIntValue
    Dim As ULongInt ULongIntValue
    Dim As Single SingleValue
    Print CBool(BooleanValue) ' EXPECT-CAST@11
    Print CUByte(UByteValue) ' EXPECT-CAST@11
    Print CShort(ShortValue) ' EXPECT-CAST@11
    Print CUShort(UShortValue) ' EXPECT-CAST@11
    Print CULng(ULongValue) ' EXPECT-CAST@11
    Print CLngInt(LongIntValue) ' EXPECT-CAST@11
    Print CULngInt(ULongIntValue) ' EXPECT-CAST@11
    Print CSng(SingleValue) ' EXPECT-CAST@11
    Print CSng(1!) ' EXPECT-CAST@11
    Print CDbl(1#) ' EXPECT-CAST@11
    Print CLngInt(9223372036854775807ll) ' EXPECT-CAST@11
    Print CULngInt(&hffffffffffffffffull) ' EXPECT-CAST@11
End Sub
#define SameCast(x) CInt(x)
#define TwiceCast(x) (CInt(x) + CInt(x))
Dim As Integer NumberValue
Print SameCast(NumberValue) ' EXPECT-CAST@7
Print TwiceCast(NumberValue) ' EXPECT-CAST@7
Print SameCast(NumberValue) ' fblint: disable-line FBL-NUM-037 -- caller intent; EXPECT-CAST-SUPPRESSED@7
#if __FB_LANG__ = "fb"
Enum NativeState
    NativeReady = 1
End Enum
Enum OtherNativeState
    OtherReady = 1
End Enum
Sub EnumCasts(ByVal StateValue As NativeState)
    Print Cast(NativeState, StateValue) ' EXPECT-CAST-FB@11
    Print Cast(OtherNativeState, StateValue)
    Print Cast(NativeState, Cast(NativeState, StateValue)) ' EXPECT-CAST-FB@11 EXPECT-CAST-FB@29
    Print Cast(NativeState, Cast(NativeState, 1)) ' EXPECT-CAST-FB@11
End Sub
Type PointerAlias As Integer Ptr
Type CallbackType As Function(ByVal NumberValue As Integer) As Integer
Sub PointerCasts(ByVal AddressValue As Integer Ptr, ByVal ConstAddress As Const Integer Ptr, _
    ByVal CallbackValue As CallbackType)
    Print CPtr(Integer Ptr, AddressValue) ' EXPECT-CAST-FB@11
    Print Cast(Integer Ptr, AddressValue) ' EXPECT-CAST-FB@11
    Print CPtr(Const Integer Ptr, ConstAddress) ' EXPECT-CAST-FB@11
    Print CPtr(PointerAlias, AddressValue) ' EXPECT-CAST-FB@11
    Print CPtr(CallbackType, CallbackValue) ' EXPECT-CAST-FB@11
    TakeNumber(ByVal CPtr(Integer Ptr, AddressValue)) ' EXPECT-CAST-FB@22
    Print CPtr(Const Integer Ptr, AddressValue)
    Print CPtr(Integer Ptr, ConstAddress)
    Print CPtr(Any Ptr, AddressValue)
End Sub
#endif
' end of test_unnecessary_cast_native.bas
