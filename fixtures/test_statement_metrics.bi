' Project: fb-linter statement metrics regression tests
' File: test_statement_metrics.bi
' Purpose: Preserve included routine ownership and reporting coordinates.
' Responsibilities: Written statement and explicit procedure-exit boundaries.
' This file intentionally does NOT contain compiler-private declarations.
#Ifndef FBLINT_TEST_STATEMENT_METRICS_BI
#Define FBLINT_TEST_STATEMENT_METRICS_BI

Function IncludedMetrics(ByVal Value As Integer) As Integer ' EXPECT-METRICS: 3 6
    Dim Result As Integer = Value
    If Value < 0 Then Return -1
    If Value = 0 Then Exit Function
    Return Result
End Function

#EndIf
' end of test_statement_metrics.bi
