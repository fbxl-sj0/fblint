/'
    Project: FreeBASIC Linter
    -------------------------

    File: test_binary_open_lock_only.bas

    Purpose:

        Verify that a binary handle used only for Lock and Unlock does not
        establish a serialized file-format boundary.

    Responsibilities:

        - exercise a checked binary Open
        - exercise the Lock and Unlock statements
        - close the acquired file handle

    This file intentionally does NOT contain:

        - raw Put or Get operations
        - a binary file-format contract
'/

#lang "fb"

Dim As Integer file_number = FreeFile

Open "lock-only.bin" For Binary As #file_number

If Err <> 0 Then
    End 1
End If

Lock #file_number, 1 To 1
Unlock #file_number, 1 To 1
Close #file_number

' end of test_binary_open_lock_only.bas
