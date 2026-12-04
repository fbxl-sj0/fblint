' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_string_literal_escape.bas
'
' Purpose:
'     Verify literal boundaries after a source OPTION ESCAPE declaration.
'
' Responsibilities:
'     - cover escaped quotes in plain literals under the deprecated dialect
'     - preserve deliberately separate and explicitly unescaped literals
'
' This file intentionally does NOT contain:
'     - changes to production dialect policy
'     - runtime test harness logic

#lang "deprecated"
Option Escape ' The source establishes the plain-literal escape mode.

Sub TestEscapedLiteralJoins()
    Dim labels(0 To 1) As String = { "left\"" "right", "tail" } ' EXPECT: FBL-STR-018@47 EXPECT-STYLE: FBL-STYLE-007@47
    Dim text As String = "left\"" "right" ' EXPECT-STYLE: FBL-STYLE-007@35
    Dim separateLabels(0 To 1) As String = { "left\"", "right" }
    Dim unescapedText As String = $"left\" & $"right" ' EXPECT-STYLE: FBL-STYLE-009@46
    Print labels(0), text, separateLabels(0), unescapedText
End Sub

' end of test_string_literal_escape.bas
