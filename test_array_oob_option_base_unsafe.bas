/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_array_oob_option_base_unsafe.bas

    Purpose:

        Verify that legacy OPTION BASE applies to an implicit array lower
        bound during constant-index analysis.

    Responsibilities:

        - exercise a lower-bound violation under OPTION BASE 1

    This file intentionally does NOT contain:

        - explicit array lower bounds
'/

#lang "fblite"

Option Base 1
Dim values(2) As Integer

Print values(0)

/' end of test_array_oob_option_base_unsafe.bas '/
