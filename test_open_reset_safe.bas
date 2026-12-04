/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_open_reset_safe.bas

    Purpose:

        Verify that the standalone Reset statement releases open BASIC files.

    Responsibilities:

        - exercise a checked file Open
        - prove Reset satisfies the all-handles cleanup contract

    This file intentionally does NOT contain:

        - executable product logic
'/

#lang "fb"

Dim As Integer file_number = FreeFile

Open "reset-safe.txt" For Output As #file_number

If Err <> 0 Then
    End 1
End If

Reset

' end of test_open_reset_safe.bas
