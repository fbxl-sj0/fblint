' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_option_base_nonzero.bas
'
' Purpose:
'
'     Verify that FBL-OPT-004 flags every parsed non-zero default array base.
'
' Responsibilities:
'
'     - cover the standard one-based Option Base value
'
' This file intentionally does NOT contain:
'
'     - runtime array-indexing tests
'     - modern fb dialect syntax

#lang "fblite"

Option Base 1 ' EXPECT: FBL-OPT-004

Dim Shared values(0 To 5) As Integer

Sub TestNonzeroOptionBase()
    Dim directiveText As String = "Option Base 9"
    Print values(0), directiveText
End Sub

' end of test_option_base_nonzero.bas
