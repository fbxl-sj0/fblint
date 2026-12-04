' Project: fb-linter regression fixtures
' -------------------------------------
'
' File: test_unused_private_field.bas
'
' Purpose:
'
'     Check compiler-backed detection of unreferenced private TYPE fields.
'
' Responsibilities:
'
'     - flag an unreferenced private field
'     - accept public, referenced, and write-only fields
'
' This file intentionally does NOT contain:
'
'     - runtime test entry points
'     - source-repair examples

#lang "fb"

Type PrivateFieldExample
    Private:
        unusedField As Integer ' EXPECT: FBL-DATA-007
        writtenField As Integer
        usedField As Integer
    Public:
        publicField As Integer
        Declare Sub SetValues()
        Declare Function ReadUsed() As Integer
End Type

Sub PrivateFieldExample.SetValues()
    This.writtenField = 2
    This.usedField = 3
End Sub

Function PrivateFieldExample.ReadUsed() As Integer
    Return This.usedField
End Function

' end of test_unused_private_field.bas
