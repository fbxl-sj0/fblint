' Project: FBLint regression tests
' --------------------------------
'
' File: test_abs_to_unsigned_unsafe.bas
'
' Purpose:
'
'     Cover signed minimum overflow in an absolute-value-to-unsigned cast.
'
' Responsibilities:
'
'     - test fixed-width and target-sized signed source variables
'     - test intrinsic and CAST-based unsigned conversions
'
' This file intentionally does NOT contain:
'
'     - constant-range inference or compiler-less cases

#lang "fb"

Sub CheckAbsToUnsigned(ByVal longValue As Long, _
    ByVal longIntValue As LongInt, ByVal integerValue As Integer)

    Dim As ULong absLong = CULng(Abs(longValue))
    Dim As ULongInt absLongInt = CULngInt(Abs(longIntValue))
    Dim As UInteger absInteger = Cast(UInteger, Abs(integerValue))
    Dim As UInteger absUnsigned = CUNSG(Abs(integerValue))

    Print absLong, absLongInt, absInteger, absUnsigned
End Sub

' end of test_abs_to_unsigned_unsafe.bas
