' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_incorrect_rounding_safe.bas
'
' Purpose:
'
'     Keep direct CInt rounding and string contents outside the warning.
'
' Responsibilities:
'
'     - test CInt without a preceding half offset
'     - ensure code-like text in a string is ignored
'
' This file intentionally does NOT contain:
'
'     - a CInt call with a half offset in its argument

#lang "fb"

Dim As Double sampleValue = 0.25
Dim As Integer roundedValue

roundedValue = CInt(sampleValue)
roundedValue = CInt(sampleValue + 0.51)
Print "CInt(sampleValue + 0.5)"
Print roundedValue

' end of test_incorrect_rounding_safe.bas
