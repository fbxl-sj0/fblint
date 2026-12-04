'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: external_layout.bi
'
' Purpose:
'
'     Model an external include declaration whose name resembles a binary
'     protocol record without asserting that FreeBASIC serializes it.
'
' This file intentionally does NOT contain application-owned file I/O.
'

#Lang "fb"

Type external_protocol_layout
    label As String
    opaque_context As Any Ptr
End Type

' end of external_layout.bi
