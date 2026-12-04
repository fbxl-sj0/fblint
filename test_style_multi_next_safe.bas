/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_style_multi_next_safe.bas

    Purpose:

        Verify that a combined NEXT closes nested FOR blocks at the outer
        loop's indentation level.

    Responsibilities:

        - open two nested FOR blocks
        - close both counters with one documented NEXT statement

    This file intentionally does NOT contain:

        - an indentation mismatch
        - a one-counter NEXT substitute
'/

#lang "fb"

For outer_index As Integer = 1 To 2
    For inner_index As Integer = 1 To 2
        Print outer_index; inner_index
Next inner_index, outer_index

' end of test_style_multi_next_safe.bas
