/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_binary_udt_marker_unsafe.bas

    Purpose:

        Verify that an opaque raw UDT transfer reports FBL-DOC-BIN-001.

    Responsibilities:

        - exercise raw UDT output without an access-site layout marker

    This file intentionally does NOT contain:

        - executable product logic
'/

#lang "fb"

' Binary layout: bytes 0-3 contain one signed 32-bit value.
Type BinaryFixture
    value As Long
End Type

Dim payload As BinaryFixture
Dim fileNumber As Integer
fileNumber = FreeFile
Put #fileNumber, , payload ' Raw UDT transfer.

' end of test_binary_udt_marker_unsafe.bas
