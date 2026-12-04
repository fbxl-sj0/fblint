' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_call_statement_qb_safe.bas
'
' Purpose:
'
'     Preserve CALL in QB compatibility code. CALL also permits undeclared
'     forward calls; declared calls share the usual argument parser.
'
' Responsibilities:
'
'     - verify the rule does not recommend a compatibility edit
'
' This file intentionally does NOT contain:
'
'     - expected FBL-COMP-008 findings
'     - modern fb CALL syntax
'     - runtime test harness logic

#lang "qb"

Option Private

Declare Sub IncrementValue(ByRef value As Integer)

Dim value As Integer
value = 1
Call IncrementValue(value)
Print value

Sub IncrementValue(ByRef value As Integer)
    value += 1
End Sub

' end of test_obsolete_call_statement_qb_safe.bas
