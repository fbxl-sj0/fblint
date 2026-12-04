' Project: fb-linter
' File: fb_linter_branch_rules.bi
' Purpose: Report excessive written branch arms in compiler-owned routines.
' Responsibilities: Opt-in policy, configured threshold and routine sites.
' This file intentionally does NOT implement branch counting or autofixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BRANCH_RULES_BI
#Define FB_LINTER_BRANCH_RULES_BI
#Include Once "fb_linter_branch_metrics.bi"

Sub RunBranchMetricChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-DESIGN-009", "design") = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    Dim As RoutineBranchMetric Metrics()
    Dim As LongInt RoutineCount
    Dim As String FailureText
    If CollectRoutineBranchMetrics(Metrics(), RoutineCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 1 To RoutineCount
        If Metrics(Slot).BranchCount > Options.MaxBranches Then _
            ReportStatementMetric RootPath, Metrics(Slot).RootRow, "FBL-DESIGN-009", _
                Metrics(Slot).BranchCount, Options.MaxBranches, "written control-flow arms"
    Next Slot
End Sub

#EndIf
' end of fb_linter_branch_rules.bi
