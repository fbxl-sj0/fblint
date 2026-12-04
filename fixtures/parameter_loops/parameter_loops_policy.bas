' Project: fb-linter parameter-loop suppression
' File: parameter_loops_policy.bas
' Purpose: Suppress at the loop target, not at an unrelated formal declaration.
' Responsibilities: Repeated counters and independent policy sites.
' This file intentionally does NOT change source through an autofix.
#Lang "fb"
Sub Policy(ByVal position As Long)
    ' fblint: disable-next-line FBL-DATA-009
    For position = 1 To 0 ' EXPECT: position
    Next position
End Sub
' end of parameter_loops_policy.bas
