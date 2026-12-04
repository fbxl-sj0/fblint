'
' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_duplicate_declarations_unsafe.bas
'
' Purpose:
'
'     Retain an unguarded overload-like declaration error for FBL-DECL-014.
'
' Responsibilities:
'
'     - prove the duplicate-declaration rule remains active outside #if blocks
'
' This file intentionally does NOT contain:
'
'     - an OVERLOAD declaration
'     - a compilable public API
'

#lang "fb"

declare function DuplicateApi ( byval value as integer ) as integer
declare function DuplicateApi ( byval value as string ) as integer

' end of test_duplicate_declarations_unsafe.bas
