' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_multiple_statements.bas
'
' Purpose:
'
'     Verify conservative detection of multiple statements on one line.
'
' Responsibilities:
'
'     - cover colon-separated statements and inline If branches
'     - use semantic bindings to distinguish procedure calls from labels
'     - keep comments, strings, and continuations quiet without sidecar data
'
' This file intentionally does NOT contain:
'
'     - automatic source rewriting
'     - compiler source changes

#lang "deprecated"

Option Escape

Sub NoArgumentStyleCall()
    Print 0
End Sub

Sub CheckStatementStyle()
    Dim As Integer firstValue = 0
    Dim As Integer secondValue = 0

    firstValue = 1 : secondValue = 2 ' EXPECT: FBL-STYLE-004
    If firstValue = 1 Then firstValue = 2 ' EXPECT: FBL-STYLE-004
    If firstValue = 2 Then firstValue = 3 Else firstValue = 4 ' EXPECT: FBL-STYLE-004
    If firstValue = -1 Then
        Goto StatementLabel
    End If
    StatementLabel: firstValue = 5 : secondValue = 6 ' EXPECT: FBL-STYLE-004
    NoArgumentStyleCall: firstValue = 7 ' EXPECT: FBL-STYLE-004
    firstValue = 8:: secondValue = 9 ' EXPECT: FBL-STYLE-004

    Print "colon: literal" ' FB-LINTER: DISABLE-NEXT-LINE FBL-OPT-005
    Print "escaped quote: \" colon: still part of the literal"
    firstValue = 2 /' colon: hidden by a block comment '/
    firstValue = 2 ' colon: comment text
    Rem comment: colon text
    firstValue = 2:

    firstValue = _
        3 : secondValue = 7

    If firstValue = 0 Then
        secondValue = 1
    End If

    Print "first"; : Print "second" ' EXPECT: FBL-STYLE-004
    firstValue = 1 : ' One statement and an empty separator.
    Print secondValue
End Sub

CheckStatementStyle()

' end of test_multiple_statements.bas
