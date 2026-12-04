' Project: fb-linter declaration policy
' File: fb_linter_declaration_policy.bi
' Purpose: Review redundant accepted declarations using compiler repetition decisions.
' Responsibilities: Complete occurrence facts, honest sites and atomic publication.
' This file intentionally does NOT parse signatures or infer declaration roles.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DECLARATION_POLICY_BI
#Define FB_LINTER_DECLARATION_POLICY_BI

' Publication deduplication compares proposed findings with earlier findings.
' Bound that work before publishing any part of this root's declaration batch.
Const DECLARATION_POLICY_WORK_LIMIT As LongInt = 2000000

' -------------------------------------------------------------------------
' Compiler-owned repetition decisions and source reporting
' -------------------------------------------------------------------------

Sub RunDeclarationPolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticDeclarationPolicyRulesEnabled() = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If DeclarationRepeatsAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: declaration repetition inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeclarationRepeatInput Inputs()
    Dim As LongInt InputCount, PendingCount
    If IndexDeclarationRepeats(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: declaration repetition inputs are incomplete for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).IsRepeated Then PendingCount += 1
    Next Slot
    If PendingCount > 0 AndAlso PendingCount > DECLARATION_POLICY_WORK_LIMIT \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: declaration repetition publication budget exceeded for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 1 To InputCount
        With Inputs(Slot)
            If .IsRepeated = 0 Then Continue For
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn = 1
            DeclarationTypeSite .PropertyRow, .SourceId, .StatementRow, RootPath, SitePath, SiteLine, SiteColumn
            If SiteLine > 0 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-DECL-030", _
                "Compiler confirms this accepted declaration of '" + Schema27Value(.SymbolRow, 2) + _
                "' repeats the existing canonical contract; review the redundant declaration.", "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_declaration_policy.bi
