' Project: FBLint regression fixtures
' File: test_underscore_digit_names.bas
' Purpose:
'
'     Exercise compiler-confirmed variable and parameter names made only of
'     underscores and digits.
'
' Responsibilities:
'
'     - require findings for unclear compiler-resolved bindings
'     - preserve names that contain letters and non-binding declarations
'
' This file intentionally does NOT contain:
'
'     - runtime behavior; the regression depends only on semantic facts
'
#lang "fb"

Dim As Long _1 ' EXPECT: FBL-NAME-004
Dim As Long ___1 ' EXPECT: FBL-NAME-004
Dim As Long __1___2 ' EXPECT: FBL-NAME-004
Dim As Long __ ' EXPECT: FBL-NAME-004
Dim As Long __name1
Dim As Long value_1
Dim As Long _1value
Dim As Long I

Const __8 As Long = 8

Type NameCarrier
    __5 As Long
End Type

Sub CheckNames(ByVal __4 As Long, ByVal descriptive_value As Double) ' EXPECT: FBL-NAME-004
    Dim As Long __3 = __4 ' EXPECT: FBL-NAME-004
    If __3 < descriptive_value Then Print __3
End Sub

Sub __6()
    Print "procedure names are not variable bindings"
End Sub

' end of test_underscore_digit_names.bas
