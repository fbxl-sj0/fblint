/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_loop_keyword_tracking.bas

    Purpose:

        Verify that identifier prefixes do not close an active loop.

    Responsibilities:

        - keep a Next-prefixed assignment inside a real loop
        - preserve the later loop-concatenation diagnostic

    This file intentionally does NOT contain:

        - a Next statement before the string append
        - production string-building code
'/

#lang "fb"

Sub ExerciseLoopKeywordTracking()
    Dim As Integer NextIndex
    Dim As String ResultText

    For I As Integer = 0 To 1
        NextIndex = I
        ResultText += "x"
    Next I
End Sub

' end of test_loop_keyword_tracking.bas
