' Project: fb-linter regression tests
' File: test_conversion_shadowed.bas
' Purpose: Reject name-only cast recognition in a compatible dialect.
' Responsibilities: OPTION NOKEYWORD functions with cast-like names.
' This file intentionally does NOT implement intrinsic numeric conversions.

#lang "deprecated"
Option NoKeyword CByte
Option NoKeyword Cast

Function CByte(ByVal Wide As LongInt) As Byte
    Return Wide And 127
End Function

Function Cast(ByVal Kind As Integer, ByVal Wide As LongInt) As LongInt
    Return Wide + Kind
End Function

Sub ShadowedCalls(ByVal Wide As LongInt)
    Print CByte(Wide)
    Print Cast(1, Wide)
End Sub

' end of test_conversion_shadowed.bas
