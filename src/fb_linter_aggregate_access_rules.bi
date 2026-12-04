' Project: fb-linter aggregate declaration policy
' File: fb_linter_aggregate_access_rules.bi
' Purpose: Review repeated compiler-owned visibility sections.
' Responsibilities: Complete ordered sections, independent owners and reporting.
' This file intentionally does NOT infer type-body nesting from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_AGGREGATE_ACCESS_RULES_BI
#Define FB_LINTER_AGGREGATE_ACCESS_RULES_BI

Sub RunAggregateAccessChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticAggregateAccessRulesEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If AggregateAccessAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: aggregate access sections are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As AggregateBodyInput Bodies()
    Dim As AggregateAccessInput Accesses()
    Dim As LongInt BodyCount, AccessCount
    If IndexAggregateAccess(Bodies(), BodyCount, Accesses(), AccessCount) = 0 Then
        RecordAnalysisFailure "fb-linter: aggregate access sections are incomplete for " + RootPath: Exit Sub
    End If
    Dim As DeclarationTypeFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To AccessCount)
    For BodySlot As LongInt = 1 To BodyCount
        Dim As String PreviousAccess
        With Bodies(BodySlot)
            For Ordinal As LongInt = 1 To .AccessCount
                Dim As LongInt AccessSlot = .FirstAccess + Ordinal
                With Accesses(AccessSlot)
                    ' The first written section documents the initial state.
                    ' Only another explicit section with the same access repeats it.
                    If Ordinal > 1 AndAlso .AccessText = PreviousAccess Then
                        AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, "FBL-DECL-029", _
                            "Redundant " + .AccessText + " section repeats the current compiler-owned Type visibility."
                    End If
                    PreviousAccess = .AccessText
                End With
            Next Ordinal
        End With
    Next BodySlot
    If PendingCount < 0 Then Exit Sub
    If PendingCount > 0 AndAlso PendingCount > AGGREGATE_ACCESS_WORK_LIMIT \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: aggregate access publication budget exceeded for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To PendingCount
        Dim As String SitePath = RootPath
        Dim As Integer SiteLine, SiteColumn = 1
        With Pending(Slot)
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            If SiteLine > 0 Then ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_aggregate_access_rules.bi
