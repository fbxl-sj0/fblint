/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_option_static_array_bounds_safe.bas

    Purpose:

        Verify that OPTION STATIC restores fixed allocation for a
        literal-bound DIM declaration after OPTION DYNAMIC.

    Responsibilities:

        * Exercise the array allocation mode transition.

    This file intentionally does NOT contain:

        * A dynamic or unsized array.
'/

#lang "fblite"

option dynamic
option static
dim values(-5 to 5) as integer

print lbound(values), ubound(values)

/' end of test_option_static_array_bounds_safe.bas '/
