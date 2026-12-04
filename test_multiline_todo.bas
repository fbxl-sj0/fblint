/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_multiline_todo.bas

    Purpose:

        Verify maintenance debt described on a continuation line.

    Responsibilities:

        - preserve FBL006 when an untracked marker has later action text
        - avoid FBL011 when that continuation makes the work actionable

    This file intentionally does NOT contain:

        - tracker references
        - runnable application behavior
'/

#lang "fb"

' FIXME:
' replace the compatibility shim

' end of test_multiline_todo.bas
