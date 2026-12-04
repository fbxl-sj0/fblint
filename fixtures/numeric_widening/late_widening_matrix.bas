' Project: fb-linter numeric widening qualification
' File: late_widening_matrix.bas
' Purpose: Describe independent operation and destination cases for both targets.
' Responsibilities: Explicit casts, implicit destinations, safe controls and provenance.
' This file intentionally does NOT execute potentially overflowing arithmetic.
#lang "fb"
Type BitTargets
    As ULong low_bits : 8
    As ULong equal_bits : 32
#ifdef __FB_64BIT__
    As ULongInt wide_bits : 40
    As ULongInt full_bits : 64
#endif
End Type
Enum Ordinal
    FirstValue
    SecondValue
End Enum
Declare Sub Consume(ByVal value As LongInt)
Declare Sub ConsumeWide(ByVal value As Integer<128>)
#define CALCULATION(x, y) ((x) * (y))
#define WIDE_CALCULATION(x, y) CLngInt((x) * (y))
Function Returned(ByVal a As Long, ByVal b As Long) As LongInt
    Return CLngInt(a * b) ' expect-explicit32
End Function
Function ImplicitReturned(ByVal a As Long, ByVal b As Long) As LongInt
    Return a * b ' expect-implicit32
End Function
Sub Probe(ByVal a As Long, ByVal b As Long, ByVal small_a As Byte, _
    ByVal small_b As Byte, ByVal count As Long, ByVal big_a As LongInt, _
    ByVal big_b As LongInt, ByVal native_a As Integer, ByVal native_b As Integer, _
    ByVal enum_a As Ordinal, ByVal enum_b As Ordinal)
    Dim As LongInt value
    Dim As Integer<128> wide
    Dim As BitTargets fields
    value = CLngInt(a + b) ' expect-explicit32
    value = CLngInt(a - b) ' expect-explicit32
    value = CLngInt(a * b) ' expect-explicit32
    value = CLngInt(a Shl count) ' expect-explicit-both
    ' FreeBASIC promotes the shift using both operand types, including the count.
    value = CLngInt(a Shl big_b)
    wide = CInt<128>(a Shl big_b) ' expect-explicit-both
    value = CLngInt(Not a) ' expect-explicit-both
    value = CLngInt(small_a * small_b)
    value = CLngInt(small_a + small_b)
    value = CLngInt(small_a - small_b)
    value = CLngInt(small_a Shl 8)
    value = CLngInt(small_a Shl 24)
    value = CLngInt(small_a Shl 25) ' expect-explicit32
    value = CLngInt(a Shl 0)
    value = CLngInt(a Shl 32)
    value = CLngInt(a Shl 64)
    value = CLngInt(a Shl 128)
    value = CLngInt(a Shl -32)
    value = CLngInt(a Shl -64)
    value = CLngInt(a Shl -1) ' expect-explicit-both
    value = CLngInt(small_a Shl 32)
    value = CLngInt(small_a Shl -32)
    value = CLngInt(small_a Shl -1) ' expect-explicit-both
    value = CLngInt(CShort(a * b))
    value = CLngInt(CLngInt(a * b)) ' expect-explicit32
    value = CLngInt(a) * b
    value = CLngInt(big_a * big_b)
    value = CLngInt(big_a Shl count)
    value = CLngInt(Not big_a)
    value = CLngInt(native_a * native_b) ' expect-explicit-both
    wide = CInt<128>(big_a * big_b) ' expect-explicit-both
    wide = CInt<128>(big_a Shl count) ' expect-explicit-both
    wide = CInt<128>(Not big_a) ' expect-explicit-both
    wide = CInt<128>(big_a) * big_b
    wide = CInt<128>(CShort(big_a * big_b))
    wide = CInt<128>(CLngInt(a * b)) ' expect-explicit32
    value = CLngInt((a Mod 16) * (b Mod 16))
    value = CLngInt((a Mod 16) Shl 4)
    value = CLngInt(CULng(small_a) * CULng(small_b)) ' expect-explicit32
    value = CLngInt(enum_a * enum_b) ' expect-explicit32
    Consume(CLngInt(a * b)) ' expect-explicit32
    Consume(a * b) ' expect-implicit32
    ConsumeWide(big_a * big_b) ' expect-implicit-both
    If CLngInt(a * b) = big_a Then value = 1 ' expect-explicit32
    If a * b = big_a Then value = 1 ' expect-implicit32
    fields.low_bits = CLngInt(a * b)
    fields.equal_bits = CLngInt(a * b)
    fields.low_bits = a * b
    fields.equal_bits = a * b
#ifdef __FB_64BIT__
    ' Arithmetic is already 64-bit on this target. These stores do not widen it.
    fields.wide_bits = CLngInt(a * b)
    fields.full_bits = CLngInt(a * b)
    fields.wide_bits = a * b
    fields.full_bits = a * b
    fields.wide_bits = big_a * big_b
    fields.full_bits = big_a * big_b
#endif
    value = a * b ' expect-implicit32
    wide = big_a * big_b ' expect-implicit-both
    Dim As Double floating_value = CDbl(a * b)
    value = CLngInt(CALCULATION(a, b))
    value = WIDE_CALCULATION(a, b)
    value = SizeOf(CLngInt(a * b))
    value = CLngInt( _
        a * b) ' expect-multiline32
End Sub
' end of late_widening_matrix.bas
