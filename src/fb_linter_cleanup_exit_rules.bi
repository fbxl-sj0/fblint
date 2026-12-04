' Project: fb-linter function result policy
' File: fb_linter_cleanup_exit_rules.bi
' Purpose: Review explicit routine exits before a declared cleanup label.
' Responsibilities: Accepted exits, selected labels and original naming policy.
' This file intentionally does NOT guess labels or transfers from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CLEANUP_EXIT_RULES_BI
#Define FB_LINTER_CLEANUP_EXIT_RULES_BI

' Schema 27's stable AST vocabulary uses class 21 for AST_NODECLASS_LABEL.
Const CLEANUP_EXIT_LABEL_NODE As Integer = 21

Sub RunSemanticCleanupExitChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-RET-007", "ret") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: cleanup exit policy requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-exit-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: cleanup exit policy requires procedure-exit-inputs for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As Long Inputs(), FirstExits()
    ReDim FirstExits(0 To UBound(ContractSymbols))
    If IndexExplicitProcedureExits(Inputs()) = 0 Then RecordAnalysisFailure "fb-linter: incomplete explicit exit inputs for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For StatementRow As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Inputs(StatementRow) > 0 Then
            Dim As LongInt OwnerId = Schema27Number(StatementRow, 4)
            Dim As String KindText = ContractSymbols(OwnerId).ProcedureKind
            If (KindText = "function" OrElse KindText = "sub") AndAlso FirstExits(OwnerId) = 0 Then FirstExits(OwnerId) = CLng(StatementRow)
        End If
    Next StatementRow
    Dim As DeclarationTypeFinding Pending()
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt PendingCount, RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1), SymbolId = ContractNodes(NodeId).SymbolId
        If ContractNodes(NodeId).ClassId = CLEANUP_EXIT_LABEL_NODE AndAlso SymbolId > 0 AndAlso _
           ContractSymbols(SymbolId).ClassId = 7 AndAlso ContractSymbols(SymbolId).OriginText = "source" AndAlso _
           Schema27Number(MemorySemanticPhase(NodeId), 4) = 1 Then
            Dim As String NameText = ContractSymbols(SymbolId).NameText
            ' CLEANUP/EXIT names are the existing explicit label policy. The
            ' accepted label node proves a definition, including macro origins.
            If InStr(NameText, "CLEANUP") OrElse InStr(NameText, "EXIT") Then
                Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
                Dim As LongInt OwnerId = Schema27Number(StatementRow, 4)
                If StatementRow > 0 AndAlso OwnerId > 0 AndAlso FirstExits(OwnerId) > 0 AndAlso _
                   FirstExits(OwnerId) < StatementRow Then AddDeclarationTypeFinding Pending(), PendingCount, StatementRow, 0, 0, _
                        "FBL-RET-007", "Accepted Exit Sub/Function precedes a declared cleanup label; review whether the exit bypasses manual cleanup."
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "cleanup exit traversal budget exceeded"
    If Len(FailureText) OrElse PendingCount < 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            If SiteLine < 1 OrElse PlanFindingPublication(SitePath, SiteLine, SiteColumn, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: cleanup exit publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, "ret"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_cleanup_exit_rules.bi
