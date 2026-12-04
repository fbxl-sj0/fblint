' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_incorrect_rounding_unsafe.bas
'
' Purpose:
'
'     Cover rounding bias introduced before FreeBASIC's CInt conversion.
'
' Responsibilities:
'
'     - test exact and trailing-zero forms of the 0.5 offset
'
' This file intentionally does NOT contain:
'
'     - a direct CInt conversion without an offset

#lang "fb"

Dim As Double sampleValue = 0.25
Dim As Integer roundedValue

roundedValue = CInt(sampleValue + 0.5)
roundedValue = CInt(sampleValue + 0.50#)
roundedValue = CInt(sampleValue + .5)
Print roundedValue

' end of test_incorrect_rounding_unsafe.bas
