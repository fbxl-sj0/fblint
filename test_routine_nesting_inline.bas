/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_routine_nesting_inline.bas

    Purpose:

        Verify that nested single-line If statements contribute to routine
        nesting depth.

    Responsibilities:

        - require a finding for nested single-line If bodies

    This file intentionally does NOT contain:

        - multiline block nesting
'/

#lang "fb"

Sub RoutineNestingInline()
    Dim outerValue As Integer = 1
    Dim innerValue As Integer = 1

    If outerValue > 0 Then If innerValue > 0 Then Print "nested" ' EXPECT: FBL114
End Sub

' end of test_routine_nesting_inline.bas
