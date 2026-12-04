/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_binary_udt_marker_safe.bas

    Purpose:

        Verify that explicitly named binary records satisfy FBL-DOC-BIN-001.

    Responsibilities:

        - exercise raw UDT output with an access-site record marker

    This file intentionally does NOT contain:

        - executable product logic
'/

#lang "fb"

' Binary layout: bytes 0-3 contain one signed 32-bit value.
Type BinaryFixture
    value As Long
End Type

Dim binaryRecord As BinaryFixture
Dim fileNumber As Integer
fileNumber = FreeFile
Put #fileNumber, , binaryRecord ' UDT layout documented above.

' end of test_binary_udt_marker_safe.bas
