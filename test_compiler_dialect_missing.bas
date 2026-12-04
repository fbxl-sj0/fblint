' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_compiler_dialect_missing.bas
'
' Purpose:
'
'     Preserve a no-dialect fixture and guard against restoring the retired
'     compiler-family inference as a project claim.
'
' Responsibilities:
'
'     - keep comments and string literals from impersonating #lang metadata
'     - verify that compiler mentions do not establish a dialect finding
'
'
' This file intentionally does NOT contain:
'
'     - compiler command-line analysis
'     - runtime test harness logic

Sub TestCompilerDialectMissing()
    ' #lang "fb" in a comment does not configure this module.
    Dim directiveText As String = "#lang qb"
    Dim itemCount As Integer = 1
    Print directiveText, itemCount
End Sub

' end of test_compiler_dialect_missing.bas
