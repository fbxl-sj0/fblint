' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_let_statement_fblite.bas
'
' Purpose:
'
'     Verify that optional LET assignments are identified by syntax context.
'
' Responsibilities:
'
'     - exercise direct, inline, colon-separated, and numeric-label forms
'     - preserve identifiers, strings, and ordinary assignments
'
' This file intentionally does NOT contain:
'
'     - modern-only UDT assignment operators
'     - runtime test harness logic

#lang "fblite"

Sub TestLegacyLetAssignments()
    Dim total As Integer
    Dim letValue As Integer

    Let total = 1 ' EXPECT: FBL-COMP-007
    Let total = total + 1 ' EXPECT: FBL-COMP-007
    total = 2
    If total > 0 Then Let total = 2 ' EXPECT: FBL-COMP-007
    If total = 0 Then total = 1 Else Let total = 3 ' EXPECT: FBL-COMP-007
    If total = -1 Then Goto 100
    100 Let total = 4 ' EXPECT: FBL-COMP-007
    total = 0: Let total = 5 ' EXPECT: FBL-COMP-007
    Let total = _ ' EXPECT: FBL-COMP-007
        6
    letValue = total
    Print letValue
    Print "LET total = 6"
End Sub

' end of test_obsolete_let_statement_fblite.bas
