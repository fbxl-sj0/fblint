'
' Project: fb-linter style regression fixtures
' --------------------------------------------
'
' File: test_style_layout_unsafe.bas
'
' Purpose:
'
'     Provide one focused positive example for each layout and comma rule.
'
' Responsibilities:
'
'     - trigger FBL015 through FBL019
'     - remain valid FreeBASIC despite deliberately inconsistent presentation
'
' This file intentionally does NOT contain:
'
'     - runtime application behavior
'     - unrelated unsafe programming examples
'

#lang "fb"

Sub StyleAcceptPair(ByVal LeftValue As Integer, ByVal RightValue As Integer)
    Print LeftValue; RightValue
End Sub

Sub StyleUnsafeExamples()
  Dim As Integer PartialIndent
        Dim As Integer ExcessIndent

    If PartialIndent = ExcessIndent Then
        Print "same"
        End If

    StyleAcceptPair(1 , 2)
    StyleAcceptPair(1,2)
End Sub

StyleUnsafeExamples

' end of test_style_layout_unsafe.bas
