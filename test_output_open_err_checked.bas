/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_output_open_err_checked.bas

    Purpose:

        Verify that the broad non-strict output-file reminder accepts an
        immediate check of the ERR value produced by Open.

    Responsibilities:

        - open a disposable output file
        - check the associated ERR value before writing

    This file intentionally does NOT contain:

        - real application file output
'/

#lang "fb"

Dim As Integer file_number = FreeFile

Open "checked-output.txt" For Output As #file_number

If Err <> 0 Then
    End 1
End If

Print #file_number, "checked"
Close #file_number

' end of test_output_open_err_checked.bas
