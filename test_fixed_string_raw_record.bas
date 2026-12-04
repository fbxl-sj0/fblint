/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_fixed_string_raw_record.bas

    Purpose:

        Verify that a fixed-length String in a UDT used by raw Random file I/O
        retains the compiler-version layout warning.

    Responsibilities:

        - define a fixed-length String UDT field
        - write the UDT through a checked Random file handle

    This file intentionally does NOT contain:

        - a compiler-version layout policy
        - product file-format logic
'/

#lang "fb"

Type raw_record
    text As String * 6
End Type

Dim As raw_record record_value
Dim As Integer file_number = FreeFile

Open "fixed-string-record.dat" For Random As #file_number Len = Len(raw_record)

If Err <> 0 Then
    End 1
End If

Put #file_number, 1, record_value
Close #file_number

' end of test_fixed_string_raw_record.bas
