' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_user_chr_shadow_safe.bas
'
' Purpose:
'
'     Ensure FBL-STR-007 does not identify a user-defined Chr function as
'     FreeBASIC's byte-oriented built-in.
'
' Responsibilities:
'
'     - compare built-in Chr with a namespaced user-defined Chr
'     - preserve only the built-in warning for an out-of-range argument
'
' This file intentionally does NOT contain:
'
'     - compiler implementation details
'     - runtime test harness logic

#lang "fb"

Namespace Custom
    Function Chr(ByVal codePoint As Integer) As String
        Return "A"
    End Function
End Namespace

Sub TestUserDefinedChr()
    Dim builtInText As String = Chr(&H03A9) ' EXPECT: FBL-STR-007
    Dim resultText As String = Custom.Chr(&H03A9)
    Print builtInText
    Print resultText
End Sub

' end of test_user_chr_shadow_safe.bas
