'
' Project: fb-linter recurring dialect fixtures
' ----------------------------------------------
'
' File: test_recurring_dialect.bas
'
' Purpose:
'     Preserve conservative behavior when array defaults depend on dialect.
'
' Responsibilities:
'     - exercise an omitted lower bound under Option Base 1
'     - reject an assumed zero lower bound in ReDim Preserve analysis
'
' This file intentionally does NOT contain:
'     - modern-mode syntax or an expected lint finding
'

#lang "fblite"

Option Base 1 ' FB-LINTER: DISABLE-LINE FBL-OPT-004 -- dialect-boundary fixture

Sub ImplicitLowerBoundRemainsUnknown()
    Dim values() As Integer
    Dim index As Integer

    ReDim values(8)
    ReDim Preserve values(1 To 10)

    For index = LBound(values) To UBound(values)
        values(index) = index
    Next index
End Sub

' end of test_recurring_dialect.bas
