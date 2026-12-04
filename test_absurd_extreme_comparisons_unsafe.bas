' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_absurd_extreme_comparisons_unsafe.bas
'
' Purpose:
'
'     Cover compiler-confirmed comparisons fixed by an integer type boundary.
'
' Responsibilities:
'
'     - test signed, unsigned, Boolean, and target-sized integer ranges
'     - test reversed operands with compiler-resolved parameters
'     - exercise decimal, hexadecimal, and 64-bit boundary literals
'
' This file intentionally does NOT contain:
'
'     - named constants whose values are not exported by the semantic model

#lang "fb"

Sub CheckByteBoundaries(ByVal unsignedByte As UByte, _
    ByVal signedByte As Byte)

    If unsignedByte < 0 Then Print "unsigned minimum"
    If unsignedByte >= 0 Then Print "unsigned minimum"
    If 0 > unsignedByte Then Print "reversed unsigned minimum"
    If 0 <= unsignedByte Then Print "reversed unsigned minimum"
    If unsignedByte > 255 Then Print "unsigned maximum"
    If unsignedByte <= 255 Then Print "unsigned maximum"
    If unsignedByte >= &H0 Then Print "hexadecimal minimum"

    If signedByte < -128 Then Print "signed minimum"
    If signedByte >= -128 Then Print "signed minimum"
    If signedByte > 127 Then Print "signed maximum"
    If signedByte <= 127 Then Print "signed maximum"
    If &H7F >= signedByte Then Print "hexadecimal maximum"

End Sub

Sub CheckShortBoundaries(ByVal unsignedShort As UShort, _
    ByVal signedShort As Short)

    If unsignedShort < 0 Then Print "unsigned minimum"
    If unsignedShort >= 0 Then Print "unsigned minimum"
    If unsignedShort > 65535 Then Print "unsigned maximum"
    If unsignedShort <= 65535 Then Print "unsigned maximum"

    If signedShort < -32768 Then Print "signed minimum"
    If signedShort >= -32768 Then Print "signed minimum"
    If signedShort > 32767 Then Print "signed maximum"
    If signedShort <= 32767 Then Print "signed maximum"
End Sub

Sub CheckLongBoundaries(ByVal unsignedLong As ULong, _
    ByVal signedLong As Long)

    If unsignedLong < 0 Then Print "unsigned minimum"
    If unsignedLong >= 0 Then Print "unsigned minimum"
    If unsignedLong > 4294967295UL Then Print "unsigned maximum"
    If unsignedLong <= 4294967295UL Then Print "unsigned maximum"

    If signedLong < -2147483648 Then Print "signed minimum"
    If signedLong >= -2147483648 Then Print "signed minimum"
    If signedLong > 2147483647 Then Print "signed maximum"
    If signedLong <= 2147483647 Then Print "signed maximum"
End Sub

Sub CheckLongIntBoundaries(ByVal unsignedLongInt As ULongInt, _
    ByVal signedLongInt As LongInt)

    If unsignedLongInt < 0 Then Print "unsigned minimum"
    If unsignedLongInt >= 0 Then Print "unsigned minimum"
    If unsignedLongInt > 18446744073709551615ULL Then Print "unsigned maximum"
    If unsignedLongInt <= 18446744073709551615ULL Then Print "unsigned maximum"

    If signedLongInt > 9223372036854775807LL Then Print "signed maximum"
    If signedLongInt <= 9223372036854775807LL Then Print "signed maximum"
End Sub

Sub CheckTargetIntegerBoundaries(ByVal targetInteger As Integer, _
    ByVal targetUnsignedInteger As UInteger)

    If targetInteger < -2147483648 Then Print "target integer minimum"
    If targetInteger >= -2147483648 Then Print "target integer minimum"
    If targetInteger > 2147483647 Then Print "target integer maximum"
    If targetInteger <= 2147483647 Then Print "target integer maximum"

    If targetUnsignedInteger < 0 Then Print "target unsigned minimum"
    If targetUnsignedInteger >= 0 Then Print "target unsigned minimum"
    If targetUnsignedInteger > 4294967295U Then Print "target unsigned maximum"
    If targetUnsignedInteger <= 4294967295U Then Print "target unsigned maximum"
End Sub

Sub CheckBooleanBoundaries(ByVal booleanValue As Boolean)

    ' Mixed Boolean/integer operands are deliberate boundary cases here. FB-LINTER: DISABLE-NEXT-LINE FBL-BOOL-004
    If booleanValue = 1 Then Print "Boolean out of range"
    If booleanValue <> 1 Then Print "Boolean out of range"
End Sub

' end of test_absurd_extreme_comparisons_unsafe.bas
