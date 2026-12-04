' Project: fb-linter parameter-write fixtures
' File: parameter_writes_policy.bas
' Purpose: Check suppression at the actual parameter declaration.
' Responsibilities: Stable physical names and one diagnostic per written input.
' This file intentionally does NOT contain any automatic calling-mode fix.
Sub Suppressed(ByVal value As Long) ' FB-LINTER: DISABLE-LINE FBL-DATA-004
    value = 1
    value += 2
End Sub
' end of parameter_writes_policy.bas
