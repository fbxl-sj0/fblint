' Project: FBLint regression tests
' --------------------------------
'
' File: test_constant_conversion_overflow_unsafe.bas
'
' Purpose:
'
'     Cover compiler-confirmed overflow when constants are converted to integers.
'
' Responsibilities:
'
'     - test NaN and infinity constant conversions
'     - test invalid floating constants from intrinsic functions
'     - test enum constants narrowed below their defined value range
'
' This file intentionally does NOT contain:
'
'     - runtime-dependent conversions or proposed automatic fixes

#lang "fb"

Enum ConstantConversionEnum
    SmallValue = 1
    LargeValue = 256
End Enum

Dim As Long nanFromZeroDivision = CInt(0.0 / 0.0)
Dim As Long nanFromSquareRoot = CInt(Sqr(-1.0))
Dim As Long nanFromLogarithm = CInt(Log(-1.0))
Dim As Long infinityFromDivision = CInt(1.0 / 0.0)
Dim As UByte narrowedEnumValue = CByte(ConstantConversionEnum.LargeValue)

' end of test_constant_conversion_overflow_unsafe.bas
