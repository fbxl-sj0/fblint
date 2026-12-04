' Project: fb-linter statement metrics regression tests
' File: test_statement_metrics_legacy.bas
' Purpose: Distinguish GOSUB returns using the effective statement context.
' Responsibilities: QB procedure exits and a later OPTION NOGOSUB snapshot.
' This file intentionally does NOT use modern-only declarations or scopes.
#Lang "qb"

Sub LegacyMetrics(Value As Integer) ' EXPECT-METRICS: 2 5
    Gosub Helper
    If Value = 0 Then Exit Sub
    Exit Sub
Helper:
    Return
End Sub

Option Nogosub
Sub OrdinaryLegacyReturn(Value As Integer) ' EXPECT-METRICS: 2 3
    Value += 1
    Return
    Return
End Sub

LegacyMetrics 1
Print "legacy statement metrics fixture compiled"
' end of test_statement_metrics_legacy.bas
