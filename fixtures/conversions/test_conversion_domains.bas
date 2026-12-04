' Project: fb-linter numeric conversion regression
' File: test_conversion_domains.bas
' Purpose: Check Boolean normalization, enum identity and user conversions.
' Responsibilities: Real compiler types rather than matching cast spellings.
' This file intentionally does NOT execute values outside narrow ranges.
#lang "fb"
Enum FirstState
    FirstReady = 1
End Enum
Enum SecondState
    SecondReady = 1
End Enum
Type Convertible
    StoredValue As LongInt
    Declare Operator Cast() As LongInt
End Type
Operator Convertible.Cast() As LongInt
    Return StoredValue
End Operator
Sub DomainControls(ByVal Flag As Boolean, ByVal FirstValue As FirstState, ByRef BoxValue As Convertible)
    Print CBool(Flag)
    Print CUByte(Flag)
    Print CByte(Flag)
    Print CSng(Flag)
    Print Cast(FirstState, FirstValue)
    Print Cast(SecondState, FirstValue)
    Print CByte(FirstValue)
    Print CByte(FirstReady)
    Print CLngInt(BoxValue)
    Print CLngInt(CLngInt(FirstValue))
End Sub
' end of test_conversion_domains.bas
