/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_option_private_unsafe.bas

    Purpose:

        Verify that a QB compatibility module with routines reports when it
        has not selected private defaults.

    Responsibilities:

        * Exercise the positive FBL-OPT-008 path.

    This file intentionally does NOT contain:

        * An Option Private declaration.
'/

#lang "qb"

Sub legacy_helper()
End Sub

/' end of test_option_private_unsafe.bas '/
