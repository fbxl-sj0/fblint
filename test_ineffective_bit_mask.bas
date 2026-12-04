' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_ineffective_bit_mask.bas
'
' Purpose:
'
'     Exercise compiler-backed bit masks that do not affect comparison
'     outcomes at power-of-two boundaries.
'
' Responsibilities:
'
'     - cover unsigned Or/Xor and signed low-mask comparisons
'     - retain cases with zero, high, named, or non-boundary masks
'     - verify compiler-less analysis does not report the rule
'
' This file intentionally does NOT contain:
'
'     - overloaded bitwise operators
'     - masks inferred from variables or constant expressions

#lang "fb"

Sub CheckIneffectiveBitMasks(ByVal flags As UInteger, _
    ByVal signedFlags As LongInt, ByVal namedMask As UInteger)

    If (flags Or 2) > 3 Then Print "same" ' EXPECT: FBL-NUM-035
    If (flags Or 2) <= 3 Then Print "same" ' EXPECT: FBL-NUM-035
    If (flags Xor 1) < 4 Then Print "same" ' EXPECT: FBL-NUM-035
    If (flags Xor 1) >= 4 Then Print "same" ' EXPECT: FBL-NUM-035
    If (signedFlags Or 2) > 3 Then Print "same" ' EXPECT: FBL-NUM-035
    If (signedFlags Xor 1) < 4 Then Print "same" ' EXPECT: FBL-NUM-035

    If (flags Or 0) > 3 Then Print "zero mask"
    If (flags Or 5) > 3 Then Print "mask reaches boundary"
    If (flags Xor 2) > 4 Then Print "non-power boundary"
    If (flags And 1) < 4 Then Print "and mask"
    If (flags Or namedMask) > 3 Then Print "named mask"
End Sub

' end of test_ineffective_bit_mask.bas
