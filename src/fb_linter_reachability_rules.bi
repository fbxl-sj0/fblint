' Project: fb-linter
' File: fb_linter_reachability_rules.bi
' Purpose: Report compiler-proven unreachable operations and nonrepeating loops.
' Responsibilities: Selection, atomic proof failure and physical reporting sites.
' This file intentionally does NOT change source or implement a second parser.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_REACHABILITY_RULES_BI
#Define FB_LINTER_REACHABILITY_RULES_BI
#Include Once "fb_linter_reachability.bi"

Sub RunCompilerReachabilityChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer CheckDead = (RuleIsEnabled("FBL610", "control-flow") OrElse RuleIsEnabled("FBL-CF-001", "cf"))
    Dim As Integer CheckLoop = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-007", "loop"))
    If CheckDead = 0 AndAlso CheckLoop = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: compiler reachability inputs are unavailable for " + RootPath
        Exit Sub
    End If
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, WorkLeft, Reachable(), DeadStatements(), DeadCount, LoopHeaders(), LoopCount
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 OrElse _
       (CheckDead <> 0 AndAlso CollectUnreachableStatements(Blocks(), BlockCount, Reachable(), UnknownPhases(), _
        DeadStatements(), DeadCount, WorkLeft) = 0) OrElse _
       (CheckLoop <> 0 AndAlso CollectNonrepeatingLoops(Blocks(), BlockCount, Reachable(), _
        UnknownPhases(), LoopHeaders(), LoopCount, WorkLeft) = 0) Then
        FailureText = "compiler reachability proof is incomplete"
        If WorkLeft < 0 Then FailureText = "compiler reachability budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As String SitePath, MessageText
    Dim As Integer SiteLine, SiteColumn
    For Slot As LongInt = 1 To DeadCount
        EmptyBodyReportSite RootPath, DeadStatements(Slot), SitePath, SiteLine, SiteColumn
        MessageText = "Runtime operation is unreachable from its procedure entry in the accepted compiler graph."
        If SiteLine = 0 Then MessageText += " Expanded statement has no physical reporting range."
        AddFinding SitePath, SiteLine, SiteColumn, "FBL610", SEVERITY_WARNING, "control-flow", MessageText
        AddFinding SitePath, SiteLine, SiteColumn, "FBL-CF-001", SEVERITY_WARNING, "cf", MessageText
    Next Slot
    For Slot As LongInt = 1 To LoopCount
        EmptyBodyReportSite RootPath, LoopHeaders(Slot), SitePath, SiteLine, SiteColumn
        MessageText = "Once entered, this loop body has no path to another iteration in the accepted compiler graph."
        If SiteLine = 0 Then MessageText += " Expanded loop has no physical reporting range."
        AddFinding SitePath, SiteLine, SiteColumn, "FBL-LOOP-007", SEVERITY_WARNING, "loop", MessageText
    Next Slot
End Sub

#EndIf
' end of fb_linter_reachability_rules.bi
