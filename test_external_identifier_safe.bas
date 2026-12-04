'
' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_external_identifier_safe.bas
'
' Purpose:
'
'     Verify that an identifier containing EXTERN does not look like an
'     external-linkage declaration modifier.
'
' Responsibilities:
'
'     - retain an ExternalHandle parameter for FBL-DECL-013 coverage
'
' This file intentionally does NOT contain:
'
'     - an EXTERN declaration modifier
'     - an external implementation requirement
'

#lang "fb"

declare function ExternalHandleProbe ( byval externalHandle as any ptr ) as integer

' end of test_external_identifier_safe.bas
