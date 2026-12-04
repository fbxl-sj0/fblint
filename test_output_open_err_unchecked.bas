/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_output_open_err_unchecked.bas

    Purpose:

        Verify that the broad non-strict output-file reminder still reports
        an output stream that is used without checking the Open result.

    Responsibilities:

        - open a disposable output file
        - write without testing ERR

    This file intentionally does NOT contain:

        - error handling
'/

#lang "fb"

Dim As Integer file_number = FreeFile

Open "unchecked-output.txt" For Output As #file_number
Print #file_number, "unchecked"
Close #file_number

' end of test_output_open_err_unchecked.bas
