' Project: fb-linter regression fixtures
' File: test_condition_metrics.bi
' Purpose: Exercise compiler-owned conditions from an included source file.
' Responsibilities: Nested clause counts and eager Boolean comparison evidence.
' This file intentionally does NOT define the executable entry point.
#Ifndef TEST_CONDITION_METRICS_BI
#Define TEST_CONDITION_METRICS_BI

Sub IncludedCondition(ByVal A As Boolean, ByVal B As Boolean, ByVal C As Boolean, _
    ByVal D As Boolean, ByVal E As Boolean, ByVal F As Boolean)
    If (A OrElse B) AndAlso (C OrElse D) AndAlso (E OrElse F) Then ' EXPECT-CLAUSES: 6
        Print "included grouped condition"
    End If
    If A And (B = C) Then ' EXPECT-CLAUSES: 2; EXPECT-EAGER: 1
        Print "included pure RHS comparison"
    End If
End Sub

#EndIf
' end of test_condition_metrics.bi
