' Project: fblint regression fixtures
' File: test_constant_suppressed.bas
' Purpose: Verify independent constant-test and comparison suppressions.
' Responsibilities: Current-line and next-line rule-specific controls.
' This file intentionally does NOT disable the complete rule family.
#lang "fb"
Private Sub SuppressedConstants()
    If 1 = 1 Then ' fblint: disable-line FBL-BOOL-007
        Print "active"
    End If
    Dim As Long resultValue
    resultValue = (1 = 1) ' fblint: disable-line FBL-BOOL-027
    resultValue = IIf(0, 1, 2) ' fblint: disable-line FBL-BOOL-007
    ' fblint: disable-next-line FBL-BOOL-027
    resultValue = (2 > 1)
End Sub
SuppressedConstants()
' end of test_constant_suppressed.bas
