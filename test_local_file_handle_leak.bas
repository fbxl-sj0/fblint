/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_local_file_handle_leak.bas

    Purpose:

        Verify that an unclosed routine-local file handle remains visible.

    Responsibilities:

        - open one local handle
        - require an FBL318 resource-lifetime finding

    This file intentionally does NOT contain:

        - a matching close
        - module-owned handle state
'/

#lang "fb"

Sub LeakLocalHandle()
    Dim FileNumber As Integer

    FileNumber = FreeFile
    Open "test.log" For Output As #FileNumber
End Sub

' end of test_local_file_handle_leak.bas
