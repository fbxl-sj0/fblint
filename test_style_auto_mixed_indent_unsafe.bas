'
' Project: fb-linter style regression fixtures
' --------------------------------------------
'
' File: test_style_auto_mixed_indent_unsafe.bas
'
' Purpose:
'
'     Ensure automatic indentation selection does not hide conflicting
'     space-based indentation policies in one source file.
'
' Responsibilities:
'
'     - combine two- and three-space statement indentation
'     - retain an FBL015 diagnostic with --indent-width auto
'
' This file intentionally does NOT contain:
'
'     - a stable indentation policy
'     - runtime application behavior
'

#lang "fb"

Sub StyleAutoMixedIndentExample()
  Dim As Integer Value
   Value += 1
End Sub

StyleAutoMixedIndentExample

' end of test_style_auto_mixed_indent_unsafe.bas
