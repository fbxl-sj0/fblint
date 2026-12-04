/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_tracked_todo.bas

    Purpose:

        Verify that externally tracked maintenance work is not reported again.

    Responsibilities:

        - preserve URL-based tracker recognition for FBL006
        - recognize conventional bracketed tracker identifiers
        - inspect tracker identifiers beyond the diagnostic display limit
        - keep the marker and its tracker reference on one source line

    This file intentionally does NOT contain:

        - untracked maintenance markers
        - runnable application behavior
'/

#lang "fb"

' TODO: replace the compatibility shim; tracked at https://example.invalid/issues/17
' TODO: [FBC-17] replace the second compatibility shim
' TODO: replace the long compatibility description whose tracker is intentionally placed after enough explanatory text to exceed the diagnostic display limit while remaining visible to the maintenance scanner [FBC-18]
' FIXME:
' [FBC-19] replace the multiline compatibility shim

' end of test_tracked_todo.bas
