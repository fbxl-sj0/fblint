' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_call_statement_fblite.bas
'
' Purpose:
'
'     Verify that legacy CALL prefixes are identified using compiler
'     binding references and source statement context.
'
' Responsibilities:
'
'     - cover legacy SUB and FUNCTION calls in supported statement forms
'     - preserve ordinary calls, comments, and strings
'
' This file intentionally does NOT contain:
'
'     - command-line-only dialect evidence
'     - modern fb CALL syntax
'     - runtime test harness logic

#lang "fblite"

Declare Sub ProcessValue(ByVal value As Integer)
Declare Function ResultValue(ByVal value As Integer) As Integer

Sub TestLegacyCallStatements()
    Dim enabled As Integer = 1

    Call ProcessValue(1) ' EXPECT: FBL-COMP-008
    Call ResultValue(2) ' EXPECT: FBL-COMP-008
    ProcessValue(3)
    If enabled Then Call ProcessValue(4) ' EXPECT: FBL-COMP-008
    If enabled = 0 Then ProcessValue(5) Else Call ProcessValue(6) ' EXPECT: FBL-COMP-008
    ProcessValue(7): Call ProcessValue(8) ' EXPECT: FBL-COMP-008
    Call ProcessValue(9): Call ProcessValue(10) ' EXPECT: FBL-COMP-008 x2
    Print "CALL ProcessValue(11)"
End Sub

Sub ProcessValue(ByVal value As Integer)
    Print value
End Sub

Function ResultValue(ByVal value As Integer) As Integer
    Return value
End Function

' end of test_obsolete_call_statement_fblite.bas
