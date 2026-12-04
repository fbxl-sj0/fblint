'
' Project: fb-linter
' ------------------
'
' File: test_parser_builtin_comments.bas
'
' Purpose:
'
'     Exercise parser treatment of legacy REM comments and FreeBASIC builtins.
'
' Responsibilities:
'
'     - ensure REM comment text does not become parser symbols
'     - ensure Dir is recognized as a FreeBASIC runtime builtin
'
' This file intentionally does NOT contain:
'
'     - application behavior
'     - parser implementation details
'
#lang "fb"

Sub TestParserBuiltinComments()
    Dim As String EntryName

    REM This legacy comment contains words that are not source identifiers.
    EntryName = Dir(".")
End Sub

' end of test_parser_builtin_comments.bas
