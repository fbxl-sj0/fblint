' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_deftype_statement_fb_safe.bas
'
' Purpose:
'
'     Keep name fragments, comments, and string contents from resembling
'     legacy default-type statements.
'
' Responsibilities:
'
'     - verify lexical lookalikes stay quiet in modern fb mode
'
' This file intentionally does NOT contain:
'
'     - active legacy DEFxxx statements
'
#lang "fb"

Sub TestLookalikes()
    Dim defintSuffix As Integer = 1
    Dim captionText As String = "DEFINT A-Z"
    ' DEFSTR A-Z
    Print defintSuffix, captionText
End Sub

' end of test_deftype_statement_fb_safe.bas
