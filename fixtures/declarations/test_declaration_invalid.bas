' Project: fb-linter declaration-policy tests
' File: test_declaration_invalid.bas
' Purpose: Preserve compiler rejection of static managed-string initializers.
' Responsibilities: Negative language proof, not linter policy expectations.
' This file intentionally does NOT define a runnable program.
#Lang "fb"

Private Dim Shared HiddenText As String = ""
Public Dim Shared VisibleText As String = ""
Sub InvalidStaticInitializer()
    Static StaticText As String = ""
End Sub
' end of test_declaration_invalid.bas
