'
' Project: fb-linter occurrence fixtures
' --------------------------------------
'
' File: test_comprehensive_occurrences.bas
'
' Purpose:
'     Ensure comprehensive diagnostics retain distinct source locations.
'
' Responsibilities:
'     - suppress one deliberate finding by rule and line
'     - retain two later findings with the same rule identifier
'
' This file intentionally does NOT contain:
'     - production random seeding policy or executable fixture calls
'

#lang "fb"

Sub SuppressedSeed()
    Randomize Timer ' FB-LINTER: DISABLE-LINE FBL-NUM-012
End Sub

Sub FirstReportedSeed()
    Randomize Timer
End Sub

Sub SecondReportedSeed()
    Randomize Timer
End Sub

' end of test_comprehensive_occurrences.bas
