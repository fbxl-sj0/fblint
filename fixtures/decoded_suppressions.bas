' Project: fb-linter regression fixtures
' File: decoded_suppressions.bas
' Purpose: Check root and included constant-test suppression coordinates.
' Responsibilities: Real compiler constants and independent physical markers.
' This file intentionally does NOT rely on an enabled security or contract rule.
#Lang "fb"
#Include "decoded_suppressions.bi"

Dim As Integer RootValue
If 1 Then RootValue = 1 ' EXPECT-CONSTANT
If 1 Then RootValue = 2 ' EXPECT-CONSTANT-SUPPRESSED; fblint:disable-line FBL-BOOL-007
If RootValue <> 2 Then End 1

' end of decoded_suppressions.bas
