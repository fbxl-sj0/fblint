' Project: fb-linter Boolean SELECT acceptance
' File: test_boolean_select.bas
' Purpose: Exercise original selector types and complete clause counts.
' Responsibilities: Positive native Boolean groups and independent quiet controls.
' This file intentionally does NOT run potentially effectful test subjects.
#lang "fb"

Function NativeFlag(ByVal input_value As Long) As Boolean
    NativeFlag = CBool(input_value)
End Function

Sub ReviewBooleanSelect(ByVal flag As Boolean, ByVal mask As Long)
    Dim total As Long
    Dim choices(0 To 1) As Boolean
    Dim flag_ptr As Boolean Ptr
    flag_ptr = @flag
    Select Case flag ' BOOLSELECT: Select
    Case True
        total += 1
    Case False
        total += 2
    End Select
    Select Case (CBool(mask)) ' BOOLSELECT: Select
    Case False
        total += 3
    Case Else
        total += 4
    End Select
    Select Case NativeFlag(mask) ' BOOLSELECT: Select
    Case True
        total += 5
        Exit Select
    Case Else
        total += 6
    End Select
    Select Case CBool(mask) ' BOOLSELECT: Select
    Case CBool(mask + 1)
        total += 7
    Case Else
        total += 8
    End Select
    Select Case choices(mask And 1) ' BOOLSELECT: Select
    Case False
        total += 9
    Case False
        total += 10
    End Select
    Select Case *flag_ptr ' BOOLSELECT: Select
    Case True
        total += 11
    Case Else
        total += 12
    End Select
    Select Case CBool(mask) ' BOOLSELECT: Select
    Case True, False
        total += 13
    Case Else
        total += 14
    End Select
    Select Case As Const CBool(mask) ' BOOLSELECT: Select
    Case False
        total += 15
    Case True
        total += 16
    End Select
    ' Same bit patterns and Boolean-looking comparisons are not native Boolean.
    Select Case mask
    Case 0
        total += 17
    Case -1
        total += 18
    End Select
    Select Case mask > 0
    Case True
        total += 19
    Case Else
        total += 20
    End Select
    Select Case flag
    Case True
        total += 21
    End Select
    Select Case flag
    Case True
        total += 22
    Case False
        total += 23
    Case Else
        total += 24
    End Select
    Print total
End Sub

' end of test_boolean_select.bas
