/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_dynamic_array_bounds_unsafe.bas

    Purpose:

        Verify that an unallocated dynamic array still requires an empty-array
        guard before its bounds are used.

    Responsibilities:

        * Exercise the dynamic-array positive case for FBL-ARR-004.

    This file intentionally does NOT contain:

        * A ReDim or an empty-array guard.
'/

#lang "fb"

dim values() as integer

print ubound(values)

/' end of test_dynamic_array_bounds_unsafe.bas '/
