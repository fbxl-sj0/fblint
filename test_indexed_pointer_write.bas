'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_indexed_pointer_write.bas
'
' Purpose:
'
'     Verify that square-bracket pointer indexing reads the destination pointer
'     even when the indexed expression is used as an assignment target.
'
' Responsibilities:
'
'     - initialize a local pointer from a callback-style parameter
'     - write through that pointer with FreeBASIC's bracket syntax
'
' This file intentionally does NOT contain:
'
'     - an unread local pointer
'     - a parenthesized array access
'

#Lang "fb"

Sub FillFirst(ByVal OutputBuffer As Any Ptr)
    Dim As Integer Ptr Values = OutputBuffer
    Values[0] = 1
End Sub

' end of test_indexed_pointer_write.bas
