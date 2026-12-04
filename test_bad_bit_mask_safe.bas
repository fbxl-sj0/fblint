' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_bad_bit_mask_safe.bas
'
' Purpose:
'
'     Keep uncertain, nonconstant, and precedence-sensitive expressions out
'     of the bit-mask comparison warning.
'
' Responsibilities:
'
'     - test representable values on either side of each bit operation
'     - test signed OR ordering and a variable mask
'     - exclude overloaded operators from compiler-confirmed built-ins
'     - verify FreeBASIC's lower-precedence AND is not mistaken for a mask
'
' This file intentionally does NOT contain:
'
'     - an impossible comparison using a built-in literal mask and value

#lang "fb"

Type OverloadedMask
    value As Integer
End Type

Operator And(ByVal lhs As OverloadedMask, ByVal rhs As Integer) As Integer
    Return lhs.value And rhs
End Operator

Sub CheckSafeBitMasks(ByVal flags As UInteger, ByVal signedFlags As LongInt, _
    ByVal maskValue As UInteger)

    Dim As OverloadedMask customMask

    If (flags And 3) = 2 Then Print "possible"
    If (flags Or 1) = 3 Then Print "possible"
    If (flags And 3) < 3 Then Print "possible"
    If (signedFlags Or 1) > 0 Then Print "not always"
    If (flags And maskValue) = 2 Then Print "variable mask"
    If (customMask And 2) = 3 Then Print "overloaded operator"
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-NUM-008
    If flags And 1 = 2 Then Print "FreeBASIC precedence"
End Sub

' end of test_bad_bit_mask_safe.bas
