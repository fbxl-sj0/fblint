'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_return_empty_string.bas
'
' Purpose:
'
'     Verify that an empty string literal is recognized as a real function
'     return expression after code-string normalization.
'
' Responsibilities:
'
'     - return an empty string from a guard path
'     - return an empty string from the normal path
'
' This file intentionally does NOT contain:
'
'     - a missing function result
'     - function-name assignment return style
'

#Lang "fb"

Function DescribeValue(ByVal Value As Integer Ptr) As String
    If Value = 0 Then Return ""
    Print *Value
    Return ""
End Function

' end of test_return_empty_string.bas
