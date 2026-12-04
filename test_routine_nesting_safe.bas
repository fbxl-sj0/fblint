/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_routine_nesting_safe.bas

    Purpose:

        Confirm the configured nesting threshold accepts routines at or below
        the limit and ignores text in inline statements and literals.

    Responsibilities:

        - contain two nested block If statements
        - include a single-line If and non-control text containing keywords

    This file intentionally does NOT contain:

        - a procedure exceeding the tested nesting limit
'/

#lang "fb"

Sub RoutineNestingSafe()
    Dim outerValue As Integer = 1
    Dim innerValue As Integer = 1

    If _
        outerValue > 0 Then
        If innerValue > 0 Then
            Print "DO WHILE WITH SCOPE SELECT CASE"
        End If
    End If

    If outerValue > 0 Then Print "single-line IF": End If
End Sub

' end of test_routine_nesting_safe.bas
