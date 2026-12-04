/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_routine_code_length_safe.bas

    Purpose:

        Verify that FBL110 measures executable source rather than comments.

    Responsibilities:

        - keep a routine at three code lines
        - include documentation that must not increase routine length

    This file intentionally does NOT contain:

        - a routine exceeding the configured code-line limit
        - compressed multi-statement lines
'/

#lang "fb"

Sub DocumentedRoutine()
    ' This note explains the first stable constraint.
    '
    ' This note explains the second stable constraint.
    Print "documented"
End Sub

' end of test_routine_code_length_safe.bas
