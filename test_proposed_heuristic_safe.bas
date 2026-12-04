/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_proposed_heuristic_safe.bas

    Purpose:

        Verify that scalar arithmetic and a pointer type cast are not
        confused with a large static array or pointer-size truncation.

    Responsibilities:

        * Exercise the safe boundaries for FBL524 and FBL752.

    This file intentionally does NOT contain:

        * A large fixed array.
        * A pointer converted to an Integer value.
'/

#lang "fb"

Dim As Any Ptr raw_pointer
Dim As Integer Ptr integer_pointer = Cast(Integer Ptr, raw_pointer)
Dim As Double result = (100000# + 1) / 2

Print integer_pointer, result

/' end of test_proposed_heuristic_safe.bas '/
