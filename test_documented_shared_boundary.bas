/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_documented_shared_boundary.bas

    Purpose:

        Verify that a block comment can document the intentional module
        boundary for a fixed-capacity shared runtime record.

    Responsibilities:

        - exercise block-comment shared-state documentation
        - keep an otherwise broad shared declaration in the fixture

    This file intentionally does NOT contain:

        - unbounded shared state without an ownership note
'/

#lang "fb"

Type documented_shared_fixture
    payload(0 To 15) As Integer
End Type

/'
    The runtime owns this fixed-capacity record.  It has static lifetime
    because placing the record on the process stack is unsafe for the test.
'/
Dim Shared documentedSharedState As documented_shared_fixture

/* end of test_documented_shared_boundary.bas */
