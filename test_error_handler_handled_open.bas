'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_error_handler_handled_open.bas
'
' Purpose:
'
'     Verify that an active legacy error handler satisfies the error path for
'     an Open statement without a redundant immediate Err check.
'
' This file intentionally does NOT perform file I/O during a test run.
'

#lang "fblite"

Sub OpenWithHandler()
    Dim error_number As Integer
    Dim file_number As Integer

    ' The test compiler command enables -ex for this accepted legacy syntax. FB-LINTER: DISABLE-NEXT-LINE FBL-ERR-004 FBL-ERR-005
    On Local Error GoTo failed
    file_number = FreeFile
    Open "fixture.txt" For Input As #file_number
    Close #file_number
    On Local Error GoTo 0
    Exit Sub

failed:
    error_number = Err
End Sub

' end of test_error_handler_handled_open.bas
