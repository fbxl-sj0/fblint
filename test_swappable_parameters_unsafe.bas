'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_swappable_parameters_unsafe.bas
'
' Purpose:
'
'     Verify that adjacent parameters with identical compiler-resolved types
'     are reported as an API design risk.
'
' Responsibilities:
'
'     - exercise named, same-mode scalar parameters
'     - keep the warning tied to authoritative compiler type facts
'
' This file intentionally does NOT contain:
'
'     - multiline or nested procedure parameter declarations
'

#Lang "fb"

Sub SetItemOptions(ByVal itemId As Integer, ByVal optionBits As Integer)
    Print itemId, optionBits
End Sub

Sub SetPairOptions(ByVal value1 As Integer, ByVal value2 As Integer)
    Print value1, value2
End Sub

' end of test_swappable_parameters_unsafe.bas
