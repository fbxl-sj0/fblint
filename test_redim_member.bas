'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redim_member.bas
'
' Purpose:
'
'     Verify that ReDim on a UDT member is not treated as assignment to a
'     routine-local symbol.
'
' Responsibilities:
'
'     - resize a dynamic member through This
'     - consume that member from a separate method
'
' This file intentionally does NOT contain:
'
'     - an assigned but unread local array
'     - global mutable state
'

#Lang "fb"

Type NumberBuffer
    Declare Sub Reserve(ByVal LastIndex As Integer)
    Declare Function FirstValue() As Integer

    Values(Any) As Integer
End Type

Sub NumberBuffer.Reserve(ByVal LastIndex As Integer)
    ReDim Preserve This.Values(0 To LastIndex)
End Sub

Function NumberBuffer.FirstValue() As Integer
    Return This.Values(0)
End Function

' end of test_redim_member.bas
