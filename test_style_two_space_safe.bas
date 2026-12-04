'
' Project: fb-linter style regression fixtures
' --------------------------------------------
'
' File: test_style_two_space_safe.bas
'
' Purpose:
'
'     Verify the configurable two-space indentation policy.
'
' Responsibilities:
'
'     - use two spaces for each block level
'     - remain free of FBL015 through FBL019 with --indent-width 2
'
' This file intentionally does NOT contain:
'
'     - four-space indentation
'     - deliberately unsafe examples
'

#lang "fb"

Sub StyleTwoSpaceExample()
  Dim As Integer Value

  If Value = 0 Then
    Print "two,spaces"
  End If
End Sub

StyleTwoSpaceExample

' end of test_style_two_space_safe.bas
