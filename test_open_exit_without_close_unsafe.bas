'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_open_exit_without_close_unsafe.bas
'
' Purpose:
'
'     Verify that the file-handle lifetime tracker still reports a successful
'     Open that can leave its routine without Close.
'
' This file intentionally does NOT execute its fixture routine.
'

#lang "fb"

Sub OpenAndExit()
    Dim file_number As Integer = FreeFile

    Open "fixture.txt" For Input As #file_number
    Exit Sub
End Sub

' end of test_open_exit_without_close_unsafe.bas
