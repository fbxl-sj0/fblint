/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_rem_dynamic_array_bounds_unsafe.bas

    Purpose:

        Verify that the REM $DYNAMIC metacommand keeps a literal-bound DIM
        declaration subject to FBL-ARR-004.

    Responsibilities:

        * Exercise the REM-form dynamic allocation metacommand.

    This file intentionally does NOT contain:

        * A ReDim or an empty-array guard.
'/

#lang "fblite"

rem $dynamic
dim values(-5 to 5) as integer

print ubound(values)

/' end of test_rem_dynamic_array_bounds_unsafe.bas '/
