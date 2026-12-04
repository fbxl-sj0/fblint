/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_case_fanout_unsafe.bas

    Purpose:

        Preserve a positive per-selector case-fanout diagnostic.

    Responsibilities:

        - exceed a deliberately small test threshold in one selector
        - require FBL113 from that selector

    This file intentionally does NOT contain:

        - multiple Select Case statements
        - production dispatch logic
'/

#lang "fb"

Sub ExerciseUnsafeCaseFanout(ByVal Value As Integer)
    Select Case Value
    Case 0
        If Value = 0 Then
            If Value <= 0 Then Print "zero"
        End If
    Case 1
        If Value = 1 Then
            If Value >= 1 Then Print "one"
        End If
    Case Else
        If Value > 1 Then Print "other"
    End Select
End Sub

' end of test_case_fanout_unsafe.bas
