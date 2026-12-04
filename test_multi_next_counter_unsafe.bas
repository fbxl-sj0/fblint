/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_multi_next_counter_unsafe.bas

    Purpose:

        Verify that a combined NEXT still reports a counter that does not
        match the corresponding nested FOR block.

    Responsibilities:

        - open two nested FOR blocks
        - provide an invalid outer counter in the combined terminator

    This file intentionally does NOT contain:

        - a valid combined NEXT statement
'/

#lang "fb"

For outer_index As Integer = 1 To 2
    For inner_index As Integer = 1 To 2
        Print outer_index; inner_index
Next inner_index, wrong_outer_index

' end of test_multi_next_counter_unsafe.bas
