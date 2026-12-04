/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_fixed_string_memory_record.bas

    Purpose:

        Verify that an in-memory UDT with a fixed-length String field does not
        imply a raw file-format contract.

    Responsibilities:

        - define a fixed-length String UDT field
        - use the record only as in-memory data

    This file intentionally does NOT contain:

        - raw Binary or Random file I/O
        - a compiler-version layout policy
'/

#lang "fb"

Type memory_record
    text As String * 6
End Type

Dim As memory_record record_value

record_value.text = "memory"

' end of test_fixed_string_memory_record.bas
