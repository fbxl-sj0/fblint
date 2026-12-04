/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_common_array_bounds_unsafe.bas

    Purpose:

        Verify that a COMMON array remains subject to FBL-ARR-004 after it
        has been allocated with ReDim.

    Responsibilities:

        * Exercise the always-dynamic COMMON array form.

    This file intentionally does NOT contain:

        * An empty-array guard.
'/

#lang "fb"

common shared values() as integer
redim values(-5 to 5)

print ubound(values)

/' end of test_common_array_bounds_unsafe.bas '/
