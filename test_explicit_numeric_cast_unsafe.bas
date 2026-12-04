' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_explicit_numeric_cast_unsafe.bas
'
' Purpose:
'
'     Cover compiler-confirmed explicit casts that may lose numeric values.
'
' Responsibilities:
'
'     - test integer range and sign changes
'     - test integer-to-floating precision loss
'     - test floating-to-integer conversion
'     - test a byte calculation promoted before a narrowing cast
'
' This file intentionally does NOT contain:
'
'     - target-sized Integer width assumptions

#lang "fb"

Sub CheckExplicitCastWarnings(ByVal wideSigned As LongInt, _
    ByVal wideUnsigned As ULongInt, ByVal wideFloat As Double, ByVal narrowByte As Byte)

    Dim As Byte narrowedByte = CByte(wideSigned)
    Dim As Double precisionLoss = CDbl(wideUnsigned)
    Dim As Long narrowedUnsigned = CLng(wideUnsigned)
    Dim As ULong wrappedSigned = CULng(wideSigned)
    Dim As Long castNarrowed = Cast(Long, wideUnsigned)
    Dim As LongInt integerFromFloat = CLngInt(wideFloat)
    ' A Byte can hold 127; adding one promotes the calculation before CByte.
    Dim As Byte expressionCast = CByte(narrowByte + 1)

    Print narrowedByte, precisionLoss, narrowedUnsigned, wrappedSigned, _
        castNarrowed, integerFromFloat, expressionCast
End Sub

' end of test_explicit_numeric_cast_unsafe.bas
