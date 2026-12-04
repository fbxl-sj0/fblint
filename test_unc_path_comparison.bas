'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_unc_path_comparison.bas
'
' Purpose:
'
'     Verify that recognizing a Windows UNC prefix is not mistaken for path
'     construction with a hard-coded separator.
'
' This file intentionally does NOT contain path concatenation.
'

#Lang "fb"

Function IsUncPath(ByVal filename As String) As Integer
    If Left(filename, 2) = "\\" Then Return 1
    Return 0
End Function

' end of test_unc_path_comparison.bas
