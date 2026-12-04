/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_meta_dynamic_array_bounds_unsafe.bas

    Purpose:

        Verify that the legacy $DYNAMIC metacommand keeps a literal-bound
        DIM declaration subject to FBL-ARR-004.

    Responsibilities:

        * Exercise the comment-form dynamic allocation metacommand.

    This file intentionally does NOT contain:

        * A ReDim or an empty-array guard.
'/

#lang "fblite"

'$dynamic
dim values(-5 to 5) as integer

print ubound(values)

/' end of test_meta_dynamic_array_bounds_unsafe.bas '/
