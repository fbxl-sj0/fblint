' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_option_base_zero.bas
'
' Purpose:
'
'     Preserve the default zero lower bound as a quiet Option Base case.
'
' Responsibilities:
'
'     - compile under the fblite dialect
'     - verify Option Base 0 does not trigger FBL-OPT-004
'
' This file intentionally does NOT contain:
'
'     - runtime array-indexing tests
'     - non-zero implicit lower bounds

#lang "fblite"

Option Base 0

Dim Shared values(0 To 5) As Integer

Sub TestZeroOptionBase()
    Print values(0)
End Sub

' end of test_option_base_zero.bas
