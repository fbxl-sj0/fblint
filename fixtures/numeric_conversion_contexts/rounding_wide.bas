' Project: fb-linter extended integer rounding qualification
' File: rounding_wide.bas
' Purpose: Review rounding independently of the 64-bit range-math helpers.
' Responsibilities: Explicit and implicit signed and unsigned 128-bit targets.
' This file intentionally does NOT execute any converted arithmetic.
#lang "fb"
Declare Sub TakeWide(ByVal number As Integer<128>)
Function WideResult(ByVal value As Double) As UInteger<128>
    Return value + 0.5 ' ROUND: value
End Function
Sub Review(ByVal value As Double)
    Dim signed_value As Integer<128> = value + 0.5 ' ROUND: value@2
    Dim unsigned_value As UInteger<128> = value + 0.5 ' ROUND: value@2
    signed_value = Cast(Integer<128>, value + 0.5) ' ROUND: Cast
    unsigned_value = Cast(UInteger<128>, value + 0.5) ' ROUND: Cast
    TakeWide(value + 0.5) ' ROUND: (value
End Sub
' end of rounding_wide.bas
