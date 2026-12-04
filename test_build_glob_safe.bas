/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_build_glob_safe.bas

    Purpose:

        Verify that an ordinary directory-enumeration glob is not treated as
        a release package input.

    Responsibilities:

        * Exercise the safe FBL-BUILD-003 context boundary.

    This file intentionally does NOT contain:

        * A package or release operation.
'/

#lang "fb"

Dim As String entry_name = Dir("*.*")
Print entry_name

/' end of test_build_glob_safe.bas '/
