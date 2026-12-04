/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_fixed_array_bounds_safe.bas

    Purpose:

        Verify that a fixed array's declared bounds are not treated as an
        empty dynamic-array traversal.

    Responsibilities:

        * Exercise the fixed-array boundary for FBL-ARR-004.

    This file intentionally does NOT contain:

        * A dynamic or unsized array.
'/

#lang "fb"

dim values(-5 to 5) as integer

print lbound(values), ubound(values)

/' end of test_fixed_array_bounds_safe.bas '/
