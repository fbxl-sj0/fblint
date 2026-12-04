/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_shared_clientsmoke.bas

    Purpose:

        Verify that client and server smoke naming variants remain standalone
        compilation-unit boundaries for fixed test storage.

    Responsibilities:

        - exercise a ClientSmoke-style filename

    This file intentionally does NOT contain:

        - reusable public state
'/

#lang "fb"

Dim Shared clientSmokeStorage As Integer

/* end of test_shared_clientsmoke.bas */
