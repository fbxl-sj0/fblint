/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_binary_open_undocumented.bas

    Purpose:

        Verify that an application-owned binary file reports one
        binary-format documentation finding.

    Responsibilities:

        - exercise a binary Open followed by scalar raw I/O
        - ensure repeated transfers report one file-format finding
        - ensure the former duplicate I/O diagnostic remains absent

    This file intentionally does NOT contain:

        - a documented binary file contract
        - executable product logic
'/

#lang "fb"

Dim As Integer file_number = FreeFile
Dim As UByte payload = 1

Open "undocumented.bin" For Binary As #file_number

Put #file_number, , payload
Get #file_number, , payload
Close #file_number

' end of test_binary_open_undocumented.bas
