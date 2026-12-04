'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_error_handler_reset.bas
'
' Purpose:
'
'     Verify that removing an error handler restores unchecked-I/O diagnostics.
'
' Responsibilities:
'
'     - use accepted legacy error syntax
'     - leave one deliberately unchecked OPEN after handler removal
'
' This file intentionally does NOT contain:
'
'     - a runtime test of a filesystem operation
'
#lang "fblite"
On Error GoTo handler
On Error GoTo 0
Dim h As Integer
h = FreeFile
Open "fixture.txt" For Input As #h
Print "unchecked result"
Close #h
End
handler:
End

' end of test_error_handler_reset.bas
