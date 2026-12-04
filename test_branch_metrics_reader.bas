' Project: fb-linter regression tests
' File: test_branch_metrics_reader.bas
' Purpose: Verify repeatable, bounded production branch analysis natively.
' Responsibilities: Real-model validation, repeat counts and alias preservation.
' This file intentionally does NOT duplicate the production counting algorithm.
#Lang "fb"
#Include Once "test_fixture_symbol_classes.bi"
#Include Once "test_fixture_semantic_timing.bi"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const DECIMAL_RADIX As Integer = 10
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"
#Include "src/fb_linter_branch_metrics.bi"

Dim As String ModelPath = Command(1)
Dim As String ModeText = Command(2)
Dim As String FailureText, LatestTypes()
Dim As LongInt CanonicalIds(), RoutineCount, RepeatedCount
Dim As RoutineBranchMetric Metrics(), Repeated()
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then End 2
Select Case ModeText
Case "statement-budget"
    Schema27TagCounts(Schema27Tag("ST")) = BRANCH_METRIC_STATEMENT_LIMIT + 1
Case "node-budget"
    Schema27TagCounts(Schema27Tag("N")) = BRANCH_METRIC_NODE_LIMIT + 1
End Select
If Len(ModeText) > 0 Then
    ' These controls adjust only the validated index's advertised work size.
    ' The collector must reject before accessing a single nonexistent row.
    If CollectRoutineBranchMetrics(Metrics(), RoutineCount, FailureText) <> 0 OrElse _
       FailureText <> "compiler branch metric budget exceeded" Then End 1
    Print "Branch metric budget rejected before traversal."
    End 0
End If
Dim As LongInt SentinelRow = Schema27First("BLK")
If SentinelRow = 0 OrElse Schema27AddAlias(SentinelRow, "branch-reader-sentinel") = 0 Then End 1
If CollectRoutineBranchMetrics(Metrics(), RoutineCount, FailureText) = 0 Then End 1
If CollectRoutineBranchMetrics(Repeated(), RepeatedCount, FailureText) = 0 Then End 1
If RoutineCount < 1 OrElse RepeatedCount <> RoutineCount Then End 1
For Slot As LongInt = 1 To RoutineCount
    If Metrics(Slot).RootRow <> Repeated(Slot).RootRow OrElse _
       Metrics(Slot).BranchCount <> Repeated(Slot).BranchCount OrElse _
       Metrics(Slot).HasBodyPhase <> Repeated(Slot).HasBodyPhase Then End 1
Next Slot
If Schema27Alias("branch-reader-sentinel") <> SentinelRow Then End 1
Print "Repeated branch metrics preserved counts and root aliases."
End 0
' end of test_branch_metrics_reader.bas
