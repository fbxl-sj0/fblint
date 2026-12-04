' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_deftype_statement_deprecated.bas
'
' Purpose:
'
'     Verify opt-in semantic recognition of default types in the deprecated
'     dialect.
'
' Responsibilities:
'
'     - cover traditional numeric and String defaults
'
' This file intentionally does NOT contain:
'
'     - modern-dialect declarations
'
#lang "deprecated"

DEFLNG A-Z ' EXPECT: FBL-DECL-017
DEFSTR S-Z ' EXPECT: FBL-DECL-017

Sub TestDefaultTypes()
    Print "default types"
End Sub

' end of test_deftype_statement_deprecated.bas
