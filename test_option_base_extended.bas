' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_option_base_extended.bas
'
' Purpose:
'
'     Cover FreeBASIC's non-zero Option Base values beyond VBA's range.
'
' Responsibilities:
'
'     - review a base greater than one even with explicit array bounds
'     - exercise whitespace between the directive's language tokens
'
' This file intentionally does NOT contain:
'
'     - runtime array-indexing tests
'     - modern fb dialect syntax

#lang "fblite"

OPTION    BASE    5 ' EXPECT: FBL-OPT-004

Dim Shared values(0 To 5) As Integer

Sub TestExtendedOptionBase()
    Print values(0)
End Sub

' end of test_option_base_extended.bas
