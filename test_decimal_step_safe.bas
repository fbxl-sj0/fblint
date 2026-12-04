/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_decimal_step_safe.bas

    Purpose:

        Verify that a nonzero decimal loop step is not mistaken for STEP 0.

    Responsibilities:

        * Exercise the decimal boundary of FBL-LOOP-002.

    This file intentionally does NOT contain:

        * A zero loop step.
'/

#lang "fb"

For value As Double = 0 To 1 Step 0.1
    Print value
Next

/' end of test_decimal_step_safe.bas '/
