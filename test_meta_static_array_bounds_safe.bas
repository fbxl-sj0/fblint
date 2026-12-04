/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_meta_static_array_bounds_safe.bas

    Purpose:

        Verify that the legacy $STATIC metacommand restores fixed allocation
        after $DYNAMIC for a literal-bound DIM declaration.

    Responsibilities:

        * Exercise comment-form array allocation mode reversal.

    This file intentionally does NOT contain:

        * A dynamic or unsized array.
'/

#lang "fblite"

'$dynamic
'$static
dim values(-5 to 5) as integer

print lbound(values), ubound(values)

/' end of test_meta_static_array_bounds_safe.bas '/
