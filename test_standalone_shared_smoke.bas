/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_standalone_shared_smoke.bas

    Purpose:

        Verify that a standalone smoke executable provides a compilation-unit
        ownership boundary for fixed test storage.

    Responsibilities:

        - exercise smoke-program shared-state handling

    This file intentionally does NOT contain:

        - reusable public state
'/

#lang "fb"

Dim Shared smokeFixtureStorage As Integer

/* end of test_standalone_shared_smoke.bas */
