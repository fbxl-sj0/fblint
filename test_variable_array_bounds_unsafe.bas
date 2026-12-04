/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_variable_array_bounds_unsafe.bas

    Purpose:

        Verify that a DIM declaration with a runtime bound retains the
        empty-array check required by FBL-ARR-004.

    Responsibilities:

        * Exercise a variable-length DIM declaration.

    This file intentionally does NOT contain:

        * An empty-array guard.
'/

#lang "fb"

dim upperBound as integer = 5
dim values(0 to upperBound) as integer

print ubound(values)

/' end of test_variable_array_bounds_unsafe.bas '/
