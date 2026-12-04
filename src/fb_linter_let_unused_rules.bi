' Project: fb-linter data-flow checks
' File: fb_linter_let_unused_rules.bi
' Purpose: Review automatic scalar locals used only as LET destinations.
' Responsibilities: Original write receipts, resolved uses and first-write sites.
' This file intentionally does NOT reconstruct write roles from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LET_UNUSED_RULES_BI
#Define FB_LINTER_LET_UNUSED_RULES_BI

Sub RunSemanticLetUnusedChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-DATA-008", "data-flow") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "unused LET checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleText, "assignment-storage-trees"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "let-destination-inputs"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" Then
                FailureText = "unused LET observations are unavailable": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ReferenceCounts(), WriteCounts(), FirstStore()
    ReDim ReferenceCounts(0 To UBound(ContractSymbols)), WriteCounts(0 To UBound(ContractSymbols)), FirstStore(0 To UBound(ContractSymbols))
    ' Physical bindings and logical macro symbol receipts count actual source
    ' occurrences. Initial clears and declaration bindings do not imply reads.
    For Phase As Integer = 0 To 1
        Dim As LongInt RowIndex = Schema27First(IIf(Phase = 0, "B", "MR"))
        Do While RowIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As LongInt SymbolId
            If Phase = 0 Then
                If Schema27Value(RowIndex, 2) = "reference" Then SymbolId = Schema27Number(RowIndex, 1)
            ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
                SymbolId = Schema27Number(RowIndex, 2)
            End If
            If SymbolId > 0 Then
                If SymbolId > UBound(ContractSymbols) Then FailureText = "unused LET binding is missing": Exit Do
                If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then
                    Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
                    If CanonicalId < 1 OrElse CanonicalId > UBound(ReferenceCounts) Then FailureText = "unused LET canonical binding is missing": Exit Do
                    ReferenceCounts(CanonicalId) += 1
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If Len(FailureText) Then Exit For
    Next Phase
    Dim As AssignmentStorage Stores()
    Dim As Long Nodes()
    Dim As LongInt StoreCount, NodeCount
    If Len(FailureText) = 0 AndAlso IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 Then FailureText = "unused LET assignment coverage is incomplete"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As String InputText = Schema27Value(Stores(Slot).Input.PropertyRow, 4)
        If FblintTsvField(InputText, 2) <> "let" OrElse FblintTsvField(InputText, 4) <> "builtin" Then Continue For
        Dim As String Place = Schema27Value(Nodes(Stores(Slot).NodeBase + Stores(Slot).LeftRoot), 4)
        WorkLeft -= Len(InputText) + Len(Place): If WorkLeft < 0 Then Exit For
        If FblintTsvField(Place, 0) <> "17" OrElse FblintTsvField(Place, 15) <> "complete" OrElse FblintTsvField(Place, 6) <> "0" Then Continue For
        Dim As LongInt SymbolId = ValLng(FblintTsvField(Place, 3))
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse LetUnusedScalar(SymbolId) = 0 Then Continue For
        Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
        If CanonicalId < 1 OrElse CanonicalId > UBound(WriteCounts) Then FailureText = "unused LET canonical destination is missing": Exit For
        WriteCounts(CanonicalId) += 1
        If FirstStore(CanonicalId) = 0 Then FirstStore(CanonicalId) = Slot
    Next Slot
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For SymbolId As LongInt = 1 To UBound(WriteCounts)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If FirstStore(SymbolId) = 0 OrElse ReferenceCounts(SymbolId) <> WriteCounts(SymbolId) Then Continue For
        Dim As FormalSpanFinding Site
        If SelfAssignmentSite(Stores(FirstStore(SymbolId)), Site, WorkLeft, FailureText) = 0 Then Exit For
        WorkLeft -= Len(Site.Path) + SizeOf(FormalSpanFinding): If WorkLeft < 0 Then Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Pending(PendingCount) = Site: PendingCount += 1
    Next SymbolId
    If WorkLeft < 0 Then FailureText = "unused LET traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-DATA-008"
    Dim As String MessageText = "Automatic scalar LET destination has no compiler-resolved use outside proved LET writes; review omitting its field slot."
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: unused LET publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "data-flow", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_let_unused_rules.bi
