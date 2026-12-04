' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_bad_bit_mask_unsafe.bas
'
' Purpose:
'
'     Cover integer comparisons whose bit mask forces a constant result.
'
' Responsibilities:
'
'     - test equality, inequality, and ordered comparisons for AND and OR
'     - test decimal, hexadecimal, octal, binary, and suffixed literals
'     - retain signed integer AND cases whose result is nonnegative
'
' This file intentionally does NOT contain:
'
'     - expected findings from compiler-less or overloaded operators

#lang "fb"

Sub CheckBadBitMasks(ByVal flags As UInteger, ByVal signedFlags As LongInt)
    If (flags And 2) = 3 Then Print "never"
    If (flags And 2) <> 3 Then Print "always"
    If (flags Or 2) = 1 Then Print "never"
    If (flags Or 2) <> 1 Then Print "always"
    If (flags And 1) < 2 Then Print "always"
    If (flags And 1) >= 2 Then Print "never"
    If (flags And 3) > 3 Then Print "never"
    If (flags And 3) <= 3 Then Print "always"
    If (flags Or 3) < 2 Then Print "never"
    If (flags Or 3) >= 2 Then Print "always"
    If (flags Or 2) > 1 Then Print "always"
    If (flags Or 2) <= 1 Then Print "never"
    If (signedFlags And 127) < 128 Then Print "always"
    If (flags And &h02) = &b11 Then Print "never"
    If (flags Or &o2) = &h01 Then Print "never"
    If (flags And 2UL) = 3ULL Then Print "never"
End Sub

' end of test_bad_bit_mask_unsafe.bas
