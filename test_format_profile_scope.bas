/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_format_profile_scope.bas

    Purpose:

        Verify that broad presentation findings are restricted to the style
        profile rather than the strict correctness profile.

    Responsibilities:

        * Exercise FBL009 and FBL010 profile selection.

    This file intentionally does NOT contain:

        * A semantic safety defect.
'/

#lang "fb"

Sub profile_scope_fixture()
    	Print "mixed indentation"
End Sub




profile_scope_fixture()

/' end of test_format_profile_scope.bas '/
