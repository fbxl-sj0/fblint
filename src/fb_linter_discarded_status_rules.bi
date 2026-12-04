' Project: fb-linter status result policies
' File: fb_linter_discarded_status_rules.bi
' Purpose: Review selected status-returning calls whose results are discarded.
' Responsibilities: Actual callees, native result edges and fresh reporting sites.
' This file intentionally does NOT infer error contracts from call-site text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DISCARDED_STATUS_RULES_BI
#Define FB_LINTER_DISCARDED_STATUS_RULES_BI

Sub RunSemanticDiscardedStatusChecks(ByRef RootPath As String)
    Dim As Integer CheckErrors = RuleIsEnabled("FBL-ERR-009", "err")
    Dim As Integer CheckReturns = RuleIsEnabled("FBL-RET-008", "ret")
    Dim As Integer CheckProcess = RuleIsEnabled("FBL-PAIR-006", "pair")
    Dim As Integer CheckImages = RuleIsEnabled("FBL-PAIR-005", "pair")
    If Options.SemanticAnalysis = 0 OrElse (CheckErrors Or CheckReturns Or CheckProcess Or CheckImages) = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: discarded status calls require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If TraceEnabled() Then TraceLog "discarded status nodes=" + LTrim(Str(Snapshot.NodeCount))
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To Snapshot.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex, NodeId = Schema27Number(RowIndex, 1)
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso TraceEnabled() Then _
                TraceLog "discarded status node=" + LTrim(Str(NodeId)) + " left=" + LTrim(Str(.LeftId)) + _
                    " phase=" + Schema27Value(MemorySemanticPhase(NodeId), 4) + " symbol=" + LTrim(Str(.SymbolId)) + _
                    " kind=" + ContractSymbols(.SymbolId).ProcedureKind + " origin=" + ContractSymbols(.SymbolId).OriginText
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .LeftId <> 0 OrElse _
               Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
            Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(.SymbolId)))
            If Schema27Value(ProcedureRow, 2) <> "function" Then Continue For
            Dim As String RuntimeText = FileCallRuntime(NodeId)
            Dim As Integer StatusCall = RuntimeText = "fb_GetMouse" OrElse RuntimeText = "fb_GetMouse64" OrElse _
                RuntimeText = "fb_GfxGetJoystick"
            Dim As Integer ProcessCall = RuntimeText = "fb_Shell"
            Dim As Integer ImageCall = RuntimeText = "fb_GfxImageCreate" OrElse RuntimeText = "fb_GfxImageCreateQB"
            ' FALLIBLE_ is the existing explicit interface naming policy.
            ' The selected declaration must actually be a function. A local
            ' variable, a SUB or an unrelated call-site token proves no result.
            If .SymbolId > 0 AndAlso .SymbolId <= UBound(ContractSymbols) Then
                With ContractSymbols(.SymbolId)
                    If .OriginText = "source" AndAlso Left(UCase(.NameText), 9) = "FALLIBLE_" AndAlso Len(.NameText) > 9 Then StatusCall = -1
                End With
            End If
            If ((StatusCall AndAlso (CheckErrors Or CheckReturns)) OrElse (ProcessCall AndAlso CheckProcess) OrElse _
                (ImageCall AndAlso CheckImages)) = 0 Then Continue For
            If FileStatusDiscarded(NodeId, WorkLeft) = 0 Then Continue For
            If Snapshot.Nodes(Slot).SourceAmbiguous Then FailureText = "discarded status call has ambiguous source observations": Exit For
            Dim As LongInt LocationRow
            Dim As Integer Generated
            If NativeSecurityCallLocation(Snapshot, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 Then Exit For
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
            If StatusCall AndAlso CheckErrors Then _
                PrivateUseAppend Pending(), PendingCount, Site, "FBL-ERR-009", "Selected status-returning function discards its result; review failure handling.", WorkLeft
            If StatusCall AndAlso CheckReturns Then _
                PrivateUseAppend Pending(), PendingCount, Site, "FBL-RET-008", "Selected status-returning function is called without consuming its result.", WorkLeft
            If ProcessCall AndAlso CheckProcess Then _
                PrivateUseAppend Pending(), PendingCount, Site, "FBL-PAIR-006", "Selected Shell execution discards its process result.", WorkLeft
            If ImageCall AndAlso CheckImages Then _
                PrivateUseAppend Pending(), PendingCount, Site, "FBL-PAIR-005", _
                    "Selected ImageCreate discards its allocated image handle; retain or transfer ownership so it can be destroyed.", WorkLeft
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "discarded status traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To PendingCount - 1
        With Pending(Index)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Index
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: discarded status publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Index As LongInt = 0 To PendingCount - 1
        With Pending(Index)
            Dim As String CategoryText = IIf(.RuleId = "FBL-ERR-009", "err", IIf(.RuleId = "FBL-RET-008", "ret", "pair"))
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Index
End Sub

#EndIf
' end of fb_linter_discarded_status_rules.bi
