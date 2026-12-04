'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_hard_path_separator.bas
'
' Purpose:
'
'     Verify that constructing a path with a literal separator remains a
'     selected filesystem-path diagnostic.
'
' This file intentionally does NOT contain a portable path join.
'

#Lang "fb"

Dim rootPath As String
Dim childPath As String
Dim unit As Integer = FreeFile
Open rootPath + "/" + "child.dat" For Input As unit ' EXPECT: FBL-IO-012

' end of test_hard_path_separator.bas
