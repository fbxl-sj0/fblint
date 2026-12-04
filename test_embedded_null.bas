/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_embedded_null.bas

    Purpose:

        Confirm that an embedded null in a dynamic string assignment is not
        treated as a C-string truncation bug.

    Responsibilities:

        - preserve a dynamic string value containing an embedded null
        - distinguish assignment from an unproven C-string API boundary

    This file intentionally does NOT contain:

        - a C-string API call
        - runnable application behavior
'/

#lang "fb"

Dim As String PacketText = !"prefix\000suffix"

' end of test_embedded_null.bas
