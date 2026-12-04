/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_embedded_null_safe.bas

    Purpose:

        Exercise safe escaped-string boundaries for the embedded-null rule.

    Responsibilities:

        - preserve null-only sentinel handling
        - distinguish plain backslashes from explicit escape strings
        - distinguish non-null numeric escapes from null escapes

    This file intentionally does NOT contain:

        - embedded nulls surrounded by payload data
        - runnable application behavior
'/

#lang "fb"

Dim As String NullSentinel = !"\000"
Dim As String LiteralBackslash = "\0"
Dim As String NonNullEscape = !"\001"

' end of test_embedded_null_safe.bas
