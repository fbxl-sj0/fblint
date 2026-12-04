' Project: fb-linter trivial SELECT acceptance
' File: test_trivial_select.bas
' Purpose: Separate labels, source clauses and native comparison domains.
' Responsibilities: Three diagnostic classes and structurally nontrivial controls.
' This file intentionally does NOT execute the test procedures.
#lang "fb"

Function SelectedNumber(ByVal input_value As Long) As Long
    SelectedNumber = input_value
End Function

Sub ReviewTrivialSelect(ByVal value As Long, ByVal decimal_value As Double, ByRef text_value As String)
    Select Case SelectedNumber(value) ' TRIVIAL: Select|default
    Case Else
        Print 1
    End Select
    Select Case value ' TRIVIAL: Select|single
    Case 1
        Print 2
    End Select
    Select Case value ' TRIVIAL: Select|pair
    Case 1
        Print 3
    Case Else
        Print 4
    End Select
    Select Case value ' TRIVIAL: Select|single
    Case 1 To 3
        Print 5
    End Select
    Select Case value ' TRIVIAL: Select|pair
    Case Is > 3
        Print 6
    Case Else
        Print 7
    End Select
    Select Case text_value ' TRIVIAL: Select|single
    Case "ready"
        Print 8
    End Select
    Select Case decimal_value ' TRIVIAL: Select|pair
    Case 1.5
        Print 9
    Case Else
        Print 10
    End Select
    Select Case As Const value ' TRIVIAL: Select|single
    Case 1 To 3
        Print 11
    End Select
    Select Case As Const value ' TRIVIAL: Select|pair
    Case 1
        Print 12
    Case Else
        Print 13
    End Select
    ' A comma list has multiple labels even though it is one source clause.
    Select Case value
    Case 1, 2
        Print 14
    End Select
    Select Case value
    Case 1, 2
        Print 15
    Case Else
        Print 16
    End Select
    Select Case value
    Case 1
        Print 17
    Case 2
        Print 18
    End Select
    Select Case value
    Case 1
        Print 19
    Case 2
        Print 20
    Case Else
        Print 21
    End Select
End Sub

' end of test_trivial_select.bas
