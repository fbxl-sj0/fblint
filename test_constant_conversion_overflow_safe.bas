' Project: FBLint regression tests
' --------------------------------
'
' File: test_constant_conversion_overflow_safe.bas
'
' Purpose:
'
'     Keep valid in-range constant conversions outside the overflow rule.
'
' Responsibilities:
'
'     - cover safe floating-to-integer conversions at ordinary magnitudes
'
' This file intentionally does NOT contain:
'
'     - out-of-range, NaN, or infinity conversions

#lang "fb"

Dim As Long smallValue = CInt(42.0)
Dim As Integer boundaryValue = CInt(32767.0)
Dim As Long finiteValue = CLng(2147483.0)

Print smallValue, boundaryValue, finiteValue

' end of test_constant_conversion_overflow_safe.bas
