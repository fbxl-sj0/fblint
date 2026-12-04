' Project: fb-linter preprocessor policies
' File: fb_linter_macro_boundary_rules.bi
' Purpose: Review accepted macro definitions that replace common language names.
' Responsibilities: Native definition histories and verified physical sites.
' This file intentionally does NOT parse directives or evaluate replacements.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MACRO_BOUNDARY_RULES_BI
#Define FB_LINTER_MACRO_BOUNDARY_RULES_BI
#Include Once "fb_linter_semantic_source_policy.bi"

Sub RunSemanticMacroBoundaryChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL951", "preprocessor") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: macro boundary policy requires complete compiler identities for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "macro-expansions") = 0 Then
            RecordAnalysisFailure "fb-linter: macro definition histories are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount, RowIndex = Schema27First("ML")
    ReDim Pending(0 To 31)
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String ActionText = Schema27Value(RowIndex, 3)
        If ActionText = "define" OrElse ActionText = "identical" Then
            Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(RowIndex, 2))
            Dim As String MacroName = UCase(Schema27Value(DefinitionRow, 5))
            Dim As Integer ReservedName
            Select Case MacroName
            Case "LEN", "MID", "LEFT", "RIGHT", "OPEN", "CLOSE", "INPUT", "PRINT", "WRITE", "TIMER", "RND": ReservedName = -1
            End Select
            If ReservedName Then
                Dim As LongInt SymbolId = Schema27Number(DefinitionRow, 2)
                If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "macro boundary symbol is unavailable": Exit Do
                If ContractSymbols(SymbolId).ClassId <> SYMBOL_POLICY_DEFINE_CLASS OrElse _
                    UCase(ContractSymbols(SymbolId).NameText) <> MacroName Then FailureText = "macro boundary identity disagrees with its definition": Exit Do
                Dim As LongInt LocationRow = Schema27Find("LOC", "macro-lifetime", Schema27Value(RowIndex, 1), "range")
                Dim As FormalSpanFinding Site
                Dim As String AnchorText
                If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                    FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                If CompilerPolicySdkSource(Site.Path) = 0 Then _
                    PrivateUseAppend Pending(), PendingCount, Site, "FBL951", _
                    "Accepted macro definition replaces common language name `" + MacroName + "`; review the preprocessor boundary.", WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "macro boundary traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: macro boundary publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "preprocessor"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_macro_boundary_rules.bi
