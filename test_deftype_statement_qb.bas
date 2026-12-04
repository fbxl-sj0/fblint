' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_deftype_statement_qb.bas
'
' Purpose:
'
'     Verify opt-in semantic recognition of QB-compatible default types.
'
' Responsibilities:
'
'     - cover QB DEFINT and DEFSTR statements
'
' This file intentionally does NOT contain:
'
'     - unsupported FreeBASIC-only default-type keywords
'
#lang "qb"
Option Private

DEFINT A-Z ' EXPECT: FBL-DECL-017
DEFSTR S-Z ' EXPECT: FBL-DECL-017

Sub TestDefaultTypes()
    Print "default types"
End Sub

' end of test_deftype_statement_qb.bas
