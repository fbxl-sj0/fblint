' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_absurd_extreme_comparisons_safe.bas
'
' Purpose:
'
'     Keep comparisons with remaining representable values out of the warning.
'
' Responsibilities:
'
'     - test non-boundary comparisons for signed and unsigned integers
'     - test mixed signedness, floating-point, and overloaded comparisons
'     - verify Boolean comparisons that can produce either result
'
' This file intentionally does NOT contain:
'
'     - built-in integer comparisons fixed by a type boundary

#lang "fb"

Type CustomComparable
    value As Integer
End Type

Operator <=(ByVal lhs As CustomComparable, ByVal rhs As Integer) As Integer
    Return lhs.value <= rhs
End Operator

Function ReadSignedByte() As Byte
    Return 1
End Function

Sub CheckSafeExtremeComparisons(ByVal unsignedByte As UByte, _
    ByVal signedByte As Byte, ByVal unsignedLong As ULong, _
    ByVal signedLong As LongInt, ByVal booleanValue As Boolean, _
    ByVal customValue As CustomComparable)

    If unsignedByte = 0 Then Print "zero is representable"
    If unsignedByte > 0 Then Print "positive unsigned value"
    If signedByte < 0 Then Print "negative signed value"
    If signedByte > 0 Then Print "positive signed value"
    If signedByte = -128 Then Print "minimum is reachable"
    If signedByte = 127 Then Print "maximum is reachable"
    If signedByte < 127 Then Print "below maximum"
    If signedByte > -128 Then Print "above minimum"
    If unsignedLong = 4294967295UL Then Print "unsigned max is reachable"
    If unsignedLong < 4294967295UL Then Print "below unsigned max"
    If signedLong >= 0 Then Print "signed value may be nonnegative"
    If booleanValue = -1 Then Print "Boolean true"
    If booleanValue <> 0 Then Print "Boolean true"
    If ReadSignedByte() < 0 Then Print "function result varies"
    If customValue <= 127 Then Print "overloaded comparison"
End Sub

' end of test_absurd_extreme_comparisons_safe.bas
