' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_call_statement_deprecated.bas
'
' Purpose:
'
'     Verify the obsolete CALL advisory in the deprecated dialect.
'
' Responsibilities:
'
'     - exercise a compiler-resolved legacy procedure call
'
' This file intentionally does NOT contain:
'
'     - QB forward-call compatibility
'     - modern fb CALL syntax
'     - runtime test harness logic

#lang "deprecated"

Declare Sub ProcessValue(ByVal value As Integer)

Call ProcessValue(1) ' EXPECT: FBL-COMP-008

Sub ProcessValue(ByVal value As Integer)
    Print value
End Sub

' end of test_obsolete_call_statement_deprecated.bas
