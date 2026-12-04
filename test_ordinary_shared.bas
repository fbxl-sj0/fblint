/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_ordinary_shared.bas

    Purpose:

        Verify that FBL301 remains active for ordinary source that introduces
        undocumented mutable Shared storage.

    This file intentionally does NOT contain:

        - manual-example identification
        - an ownership explanation for the declaration
'/

#lang "fb"

Dim Shared ordinary_shared_counter As Integer

' end of test_ordinary_shared.bas
