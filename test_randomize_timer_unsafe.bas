/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_randomize_timer_unsafe.bas

    Purpose:

        Verify that deterministic test sources do not seed the random number
        generator from the wall clock.

    Responsibilities:

        * Exercise FBL-NUM-012 in a test-named source file.

    This file intentionally does NOT contain:

        * A deterministic random seed.
'/

#lang "fb"

randomize timer

/' end of test_randomize_timer_unsafe.bas '/
