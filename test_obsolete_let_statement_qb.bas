' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_let_statement_qb.bas
'
' Purpose:
'
'     Verify the QB dialect mapping for the optional assignment prefix.
'
' Responsibilities:
'
'     - exercise a compiler-supported LET assignment under QB mode
'
' This file intentionally does NOT contain:
'
'     - modern dialect syntax
'     - runtime test harness logic

#lang "qb"

Dim total As Integer
Let total = 1 ' EXPECT: FBL-COMP-007
total = total + 1
Print total

' end of test_obsolete_let_statement_qb.bas
