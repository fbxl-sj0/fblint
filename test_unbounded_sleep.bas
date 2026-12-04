/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_unbounded_sleep.bas

    Purpose:

        Verify that a loop with an unexplained Sleep still produces the
        synchronization-review diagnostic.

    Responsibilities:

        - exercise an unbounded Do loop

    This file intentionally does NOT contain:

        - a deadline or condition variable
'/

#lang "fb"

Do
    Sleep 1
Loop

/* end of test_unbounded_sleep.bas */
