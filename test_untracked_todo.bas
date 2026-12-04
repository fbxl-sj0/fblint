/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_untracked_todo.bas

    Purpose:

        Verify that malformed ticket text does not hide maintenance debt.

    Responsibilities:

        - preserve FBL006 for ticket references without a numeric identifier
        - exercise the bracketed tracker parser's rejection path

    This file intentionally does NOT contain:

        - valid maintenance tracker references
        - runnable application behavior
'/

#lang "fb"

' TODO: [FBC-next] replace the compatibility shim

' end of test_untracked_todo.bas
