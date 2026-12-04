/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_string_append_reset.bas

    Purpose:

        Verify the per-iteration string-reset boundary for FBL503.

    Responsibilities:

        - reset a string immediately before its loop append
        - reject cumulative-growth diagnostics for that append

    This file intentionally does NOT contain:

        - a string that grows across loop iterations
        - conditional string reset logic
'/

#lang "fb"

Sub ExerciseStringAppendReset()
    Dim As String ResultText

    For I As Integer = 0 To 3
        ResultText = Str(I)

        ' Comments documenting the append do not change the reset boundary.
        ResultText += " ready"
        ResultText += " now"
    Next I
End Sub

' end of test_string_append_reset.bas
