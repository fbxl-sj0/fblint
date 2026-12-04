' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_let_statement_deprecated.bas
'
' Purpose:
'
'     Verify LET compatibility under the deprecated dialect.
'
' Responsibilities:
'
'     - exercise a compiler-supported legacy assignment prefix
'
' This file intentionally does NOT contain:
'
'     - modern dialect syntax
'     - runtime test harness logic

#lang "deprecated"

Dim total As Integer
Let total = 1 ' EXPECT: FBL-COMP-007
total = total + 1
Print total

' end of test_obsolete_let_statement_deprecated.bas
