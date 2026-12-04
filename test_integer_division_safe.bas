' Project: FBLint regression tests
' --------------------------------
'
' File: test_integer_division_safe.bas
'
' Purpose:
'
'     Keep floating division, remainder, and overloaded operators distinct.
'
' Responsibilities:
'
'     - test floating division and Mod without built-in integer division
'     - test a user-defined integer-division operator call
'
' This file intentionally does NOT contain:
'
'     - built-in integer-division operations

#lang "fb"

Type DivisionValue
    Value As Long
End Type

Operator \ (ByRef leftValue As DivisionValue, _
    ByRef rightValue As DivisionValue) As DivisionValue
    Return leftValue
End Operator

Sub CheckNonIntegerDivision(ByVal firstValue As Long, _
    ByVal secondValue As Long, ByVal floatFirst As Double, _
    ByVal floatSecond As Double, ByRef customFirst As DivisionValue, _
    ByRef customSecond As DivisionValue)

    Dim As Double floatQuotient = floatFirst / floatSecond
    Dim As Long remainder = firstValue Mod secondValue
    Dim As DivisionValue customQuotient = customFirst \ customSecond

    Print floatQuotient, remainder, customQuotient.Value
    Print "backslashes in text are not integer division: \="
    Rem a compound-looking token in a comment: dividend \= divisor
End Sub

' end of test_integer_division_safe.bas
