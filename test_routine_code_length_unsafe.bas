/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_routine_code_length_unsafe.bas

    Purpose:

        Preserve a positive FBL110 code-line diagnostic.

    Responsibilities:

        - exceed a deliberately small code-line limit
        - keep every counted line executable

    This file intentionally does NOT contain:

        - comments inside the tested routine
        - compressed multi-statement lines
'/

#lang "fb"

Sub LongCodeRoutine()
    Print "one"
    Print "two"
    Print "three"
End Sub

' end of test_routine_code_length_unsafe.bas
