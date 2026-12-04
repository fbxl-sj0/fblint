' Project: fb-linter regression tests
' File: test_branch_metrics_naked.bas
' Purpose: Verify accepted branch arms in a Naked routine.
' Responsibilities: Front-end ownership; assembly helpers are not branches.
' This file intentionally does NOT link or execute high-level Naked transfers.
' The C backend does not support those transfers inside the emitted function.
#Lang "fb"
Sub NakedBranches Naked() ' EXPECT-BRANCHES: 2
    If 0 Then Return Else Exit Sub
End Sub
' end of test_branch_metrics_naked.bas
