/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_unicode_optin_safe.bas

    Purpose:

        Verify that a source selecting FreeBASIC Unicode mode may contain a
        Unicode literal without a generic encoding warning.

    Responsibilities:

        * Exercise the Unicode opt-in boundary for FBL004.

    This file intentionally does NOT contain:

        * An unreviewed non-ASCII source encoding.
'/

#lang "fb"
#define unicode

Dim As WString * 16 greeting = "Grüße"
Print greeting

/' end of test_unicode_optin_safe.bas '/
