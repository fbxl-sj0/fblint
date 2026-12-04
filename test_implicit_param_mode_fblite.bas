' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_implicit_param_mode_fblite.bas
'
' Purpose:
'
'     Verify that compiler warning 15 follows legacy dialect and Option
'     ByVal rules instead of assuming a FreeBASIC modern-dialect default.
'
' Responsibilities:
'
'     - exercise an omitted parameter mode in fblite with Option ByVal
'
' This file intentionally does NOT contain:
'
'     - source-token inference of a parameter's effective passing mode
'
#Lang "fblite"
Option ByVal

Sub LegacyImplicitMode(value As Integer) ' EXPECT: FBL-API-002
    Print value
End Sub

' end of test_implicit_param_mode_fblite.bas
