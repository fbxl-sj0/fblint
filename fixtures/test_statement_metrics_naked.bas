' Project: fb-linter statement metrics regression tests
' File: test_statement_metrics_naked.bas
' Purpose: Check compiler-accepted transfers in a Naked procedure body.
' Responsibilities: Written return and exit facts from the current front end.
' This file intentionally does NOT link or execute the emitted C backend.
'
' The current front end accepts these transfers and preserves their owners.
' Its C backend emits their high-level branches outside the Naked function,
' so this separate fixture is exported with -r, not used as native-run proof.
#Lang "fb"

Sub NakedTransfers Naked() ' EXPECT-METRICS: 2 2
    Exit Sub
    Return
End Sub

' end of test_statement_metrics_naked.bas
