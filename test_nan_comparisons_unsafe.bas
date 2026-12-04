' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_nan_comparisons_unsafe.bas
'
' Purpose:
'
'     Cover direct comparisons with compiler-resolved CRT NaN constructors.
'
' Responsibilities:
'
'     - exercise each built-in comparison operator with nan, nanf, or nanl
'     - cover NaN calls on either side and simple parenthesized calls
'
' This file intentionally does NOT contain:
'
'     - indirect NaN values or compound NaN expressions
'     - user-defined routines with CRT math names

#lang "fb"
#include once "crt/math.bi"

Sub CheckNaNComparisons(ByVal value As Double)

    If value = nan("") Then Print "equality" ' EXPECT: FBL-NUM-038
    If value <> nanf("") Then Print "inequality" ' EXPECT: FBL-NUM-038
    If value > nanl("") Then Print "greater-than" ' EXPECT: FBL-NUM-038
    If nan("") < value Then Print "less-than" ' EXPECT: FBL-NUM-038
    If value >= nanf("") Then Print "greater-or-equal" ' EXPECT: FBL-NUM-038
    If value <= (nanl("")) Then Print "less-or-equal" ' EXPECT: FBL-NUM-038
    If (nan("")) = value Then Print "parenthesized reversed equality" ' EXPECT: FBL-NUM-038

    If value = (nan("") + 1.0) Then Print "compound call"

End Sub

' end of test_nan_comparisons_unsafe.bas
