' Project: fb-linter native comment probes
' File: test_empty_comment_facts.bas
' Purpose: Measure compiler comment tokens and committed lexical contexts.
' Responsibilities: Line/block boundaries and legacy keyword transitions.
' This file intentionally does NOT contain a linter implementation.
#Lang "fblite"
Dim As Integer Value
'
Rem
Value = 1 '
Value = 2: Rem
/' '/
/'
    /' '/
'/
Option NoKeyword Rem
Dim As Integer Rem
Rem = 3
Value = Rem '
' end of test_empty_comment_facts.bas
