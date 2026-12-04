' Project: FBLint regression tests
' --------------------------------
'
' File: test_abs_to_unsigned_safe.bas
'
' Purpose:
'
'     Separate safe promoted Abs inputs from unconstrained calculations.
'
' Responsibilities:
'
'     - test narrow signed types promoted beyond their own range
'     - keep floating, unsigned and signed targets quiet
'     - retain minimum-value risk for unconstrained same-width calls and sums
'
' This file intentionally does NOT contain:
'
'     - runtime assertions or interprocedural range analysis

#lang "fb"

Function GetAbsInput() As Long
    Return 1
End Function

Sub CheckAbsToUnsignedSafe(ByVal byteValue As Byte, _
    ByVal shortValue As Short, ByVal doubleValue As Double, _
    ByVal unsignedValue As ULong, ByVal longValue As Long)

    Dim As ULong promotedByte = CULng(Abs(byteValue))
    Dim As ULong promotedShort = CULng(Abs(shortValue))
    Dim As ULong noFloatMinimum = CULng(Abs(doubleValue))
    Dim As ULong noUnsignedMinimum = CULng(Abs(unsignedValue))
    Dim As ULong noExpressionMatch = CULng(Abs(longValue + 1)) ' EXPECT: FBL-NUM-025
    Dim As ULong noCallMatch = CULng(Abs(GetAbsInput())) ' EXPECT: FBL-NUM-025
    Dim As Long noUnsignedCast = CLng(Abs(longValue))

    Print promotedByte, promotedShort, noFloatMinimum, _
        noUnsignedMinimum, noExpressionMatch, noCallMatch, noUnsignedCast
End Sub

' end of test_abs_to_unsigned_safe.bas
