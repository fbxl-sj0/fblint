/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_case_fanout_safe.bas

    Purpose:

        Verify that case fanout is measured per Select Case statement.

    Responsibilities:

        - exercise multiple small selectors in one routine
        - reject a warning based on their combined case count

    This file intentionally does NOT contain:

        - a selector exceeding the configured fanout
        - production dispatch logic
'/

#lang "fb"

Sub ExerciseSafeCaseFanout(ByVal LeftValue As Integer, _
    ByVal RightValue As Integer)

    Select Case LeftValue
    Case 0
    Case Else
    End Select

    Select Case RightValue
    Case 0
    Case Else
    End Select
End Sub

' end of test_case_fanout_safe.bas
