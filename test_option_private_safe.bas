/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_option_private_safe.bas

    Purpose:

        Verify that a QB compatibility module may put Option Private after
        its #lang directive.

    Responsibilities:

        * Exercise the whole-file FBL-OPT-008 decision.

    This file intentionally does NOT contain:

        * A public routine API.
'/

#lang "qb"
Option Private

Sub legacy_helper()
End Sub

/' end of test_option_private_safe.bas '/
