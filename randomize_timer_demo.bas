/'
    Project: fb-linter regression tests
    -----------------------------------

    File: randomize_timer_demo.bas

    Purpose:

        Verify that an interactive, non-test source can deliberately seed its
        random generator from the wall clock.

    Responsibilities:

        * Exercise the non-test boundary of FBL-NUM-012.

    This file intentionally does NOT contain:

        * Test assertions or deterministic behavior.
'/

#lang "fb"

randomize timer

/' end of randomize_timer_demo.bas '/
