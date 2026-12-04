'
' Project: fb-linter style regression fixtures
' --------------------------------------------
'
' File: test_style_three_space_safe.bas
'
' Purpose:
'
'     Verify automatic detection of a stable three-space indentation policy.
'
' Responsibilities:
'
'     - use three spaces for each block level
'     - remain free of FBL015 through FBL019 with --indent-width auto
'
' This file intentionally does NOT contain:
'
'     - four-space indentation
'     - deliberately inconsistent indentation
'

#lang "fb"

Sub StyleThreeSpaceExample()
   Dim As Integer Value

   If Value = 0 AndAlso _
       Value <> 1 Then
      Print "three,spaces"
   End If
End Sub

StyleThreeSpaceExample

' end of test_style_three_space_safe.bas
