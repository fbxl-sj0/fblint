/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_global_file_handle.bas

    Purpose:

        Verify that a module-owned file handle may cross routine boundaries.

    Responsibilities:

        - open one Shared handle in a writer routine
        - close the same Shared handle in a lifecycle routine
        - reject local-scope FBL318 findings for that ownership model

    This file intentionally does NOT contain:

        - a locally owned file handle
        - production file output
'/

#lang "fb"

Dim Shared LogFileNumber As Integer

Sub OpenLog()
    LogFileNumber = FreeFile
    Open "test.log" For Output As #LogFileNumber
End Sub

Sub CloseLog()
    Close #LogFileNumber
End Sub

' end of test_global_file_handle.bas
