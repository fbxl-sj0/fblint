'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_binary_layout_undocumented.bas
'
' Purpose:
'
'     Verify that application-owned records whose names describe a binary
'     boundary still require a layout comment.
'
' This file intentionally does NOT document the record layout.
'

#Lang "fb"

Type packet_record
    payload(0 To 3) As UByte
End Type

' end of test_binary_layout_undocumented.bas
