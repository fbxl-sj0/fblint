' Project: fb-linter encoded byte policy fixtures
' File: wide_signed_byte.bas
' Purpose: Preserve widening advice for the current 128-bit integer types.
' Responsibilities: Direct values, one cast and quiet conversion boundaries.
' This file intentionally does NOT execute its negative-index expressions.
#lang "fb"

Sub WidenBytes(ByVal SignedValue As Byte, ByVal UnsignedValue As UByte)
    Dim As Integer<128> SignedWide = SignedValue ' BYTE: Dim
    Dim As UInteger<128> UnsignedWide = SignedValue ' BYTE: Dim
    SignedWide = SignedValue ' BYTE: SignedWide
    UnsignedWide = Cast(UInteger<128>, SignedValue) ' BYTE: UnsignedWide
    SignedWide = Cast(Integer<128>, SignedValue) ' BYTE: SignedWide
    Dim As Long TableValue(0 To 2)
    SignedWide = TableValue(Cast(Integer<128>, SignedValue)) ' BYTE: SignedWide
    SignedWide = (Cast(Integer<128>, SignedValue) = UnsignedValue) ' BYTE: SignedWide

    ' These inputs already chose an unsigned byte, a nonnegative constant,
    ' another arithmetic operation or more than one explicit conversion.
    SignedWide = CUByte(SignedValue)
    UnsignedWide = CUByte(SignedValue)
    SignedWide = 127
    SignedWide = Cast(Integer<128>, CShort(SignedValue))
    SignedWide = SignedValue + 1
    Dim As Long OrdinaryWide = Cast(Long, SignedValue) ' BYTE: Dim
End Sub

' end of wide_signed_byte.bas
