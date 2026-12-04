'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_almost_swapped_unsafe.bas
'
' Purpose:
'
'     Verify that reciprocal straight-line assignments are reported when
'     they overwrite the original values instead of exchanging them.
'
' Responsibilities:
'
'     - cover separate and colon-separated assignment statements
'     - verify comments do not break an executable statement sequence
'
' This file intentionally does NOT contain:
'
'     - an actual Swap operation
'     - a branch-sensitive assignment sequence
'

#Lang "fb"

Sub ExerciseReciprocalAssignments()
    Dim As Integer leftValue = 1
    Dim As Integer rightValue = 2
    Dim As Integer otherLeft = 3
    Dim As Integer otherRight = 4

    leftValue = rightValue
    ' Comments do not change the executable assignment sequence.
    rightValue = leftValue

    otherLeft = otherRight : otherRight = otherLeft
End Sub

' end of test_almost_swapped_unsafe.bas
