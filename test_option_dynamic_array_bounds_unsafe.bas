/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_option_dynamic_array_bounds_unsafe.bas

    Purpose:

        Verify that OPTION DYNAMIC keeps a literal-bound DIM declaration
        subject to FBL-ARR-004.

    Responsibilities:

        * Exercise the module-level dynamic array allocation mode.

    This file intentionally does NOT contain:

        * A ReDim or an empty-array guard.
'/

#lang "fblite"

option dynamic
dim values(-5 to 5) as integer

print ubound(values)

/' end of test_option_dynamic_array_bounds_unsafe.bas '/
