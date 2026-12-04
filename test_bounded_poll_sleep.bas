/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_bounded_poll_sleep.bas

    Purpose:

        Verify that a polling Sleep enclosed by an explicit Timer deadline
        does not produce the unbounded-wait diagnostic.

    Responsibilities:

        - exercise a Do...Loop While deadline

    This file intentionally does NOT contain:

        - a real synchronization primitive
'/

#lang "fb"

Dim As Double deadline

deadline = Timer + 0.01

Do
    Sleep 1
Loop While Timer < deadline

/* end of test_bounded_poll_sleep.bas */
