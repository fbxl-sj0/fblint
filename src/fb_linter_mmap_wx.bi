' Project: fb-linter mapping protection policy
' File: fb_linter_mmap_wx.bi
' Purpose: Review compiler-proved writable and executable memory requests.
' Responsibilities: C interface identity, target masks, local provenance and sites.
' This file intentionally does NOT infer heap contents or automatically rewrite JITs.
#Ifndef FB_LINTER_MMAP_WX_BI
#Define FB_LINTER_MMAP_WX_BI
#Include Once "fb_linter_native_definitions.bi"

Type MmapWxFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

Const MMAP_WX_WORK_LIMIT As LongInt = 64000000
Const MMAP_WX_SITE_LIMIT As LongInt = 100000

Function MmapWxFamily(ByVal ModuleOrdinal As LongInt) As String
    Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 2)
    If TargetText = "linux" OrElse Left(TargetText, 6) = "linux-" Then Return "linux"
    If TargetText = "android" OrElse Left(TargetText, 8) = "android-" Then Return "linux"
    If TargetText = "darwin" OrElse Left(TargetText, 7) = "darwin-" Then Return "darwin"
    If TargetText = "freebsd" OrElse Left(TargetText, 8) = "freebsd-" Then Return "freebsd"
    Return ""
End Function

Function MmapWxExternal(ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt TypeRow = Schema27Find("T", ProcedureText), ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As String AliasText = Schema27Value(TypeRow, 15)
    If AliasText <> "mmap" AndAlso AliasText <> "mmap64" AndAlso AliasText <> "mprotect" Then Return ""
    Dim As LongInt LinkageRow = Schema27Find("K", "symbol", ProcedureText, "procedure-linkage")
    If ProcedureRow = 0 OrElse LinkageRow = 0 Then FailureText = "mapping interface linkage/signature is incomplete": Return ""
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Value(ProcedureRow, 3) <> "cdecl" OrElse _
       Schema27Number(ProcedureRow, 6) <> 0 OrElse Schema27Find("G", ProcedureText, "-1") > 0 OrElse _
       Schema20Choice(Schema27Value(LinkageRow, 4), "|c|basic|") = 0 Then Return ""
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        If SemanticValueSpendWork(WorkLeft, "mapping procedure-body budget exceeded", FailureText) = 0 Then Return ""
        If Schema27Value(BodyRow, 1) = ProcedureText Then Return ""
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Return AliasText
End Function

Function MmapWxSignature(ByVal ProcedureId As LongInt, ByRef AliasText As String, _
    ByVal ModuleOrdinal As LongInt, ByRef FailureText As String) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId)), Family = MmapWxFamily(ModuleOrdinal)
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), Count = IIf(AliasText = "mprotect", 3, 6)
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    If ProcedureRow = 0 OrElse TypeRow = 0 Then FailureText = "mapping return type is unavailable": Return 0
    If Schema27Number(ProcedureRow, 4) <> Count Then Return 0
    If AliasText = "mprotect" Then
        If Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
           Schema27Number(TypeRow, 9) <> 4 OrElse Schema20Choice(Schema27Value(TypeRow, 4), "|long|integer|") = 0 Then Return 0
    ElseIf Schema27Number(TypeRow, 6) <> 1 Then
        Return 0
    End If
    For Ordinal As Integer = 0 To Count - 1
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, LTrim(Str(Ordinal)))
        If FormalRow = 0 OrElse Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value") = 0 Then
            FailureText = "mapping formal type is unavailable": Return 0
        End If
    Next Ordinal
    If SemanticCallFormal(ProcedureId, 0, "ptr") = 0 OrElse SemanticCallFormal(ProcedureId, 1, "size") = 0 OrElse _
       SemanticCallFormal(ProcedureId, 2, "mode") = 0 Then Return 0
    If Count = 3 Then Return -1
    If SemanticCallFormal(ProcedureId, 3, "mode") = 0 OrElse SemanticCallFormal(ProcedureId, 4, "int") = 0 Then Return 0
    If AliasText = "mmap64" AndAlso Family <> "linux" Then Return 0
    Dim As LongInt OffsetBytes = 8
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    If Family = "linux" AndAlso AliasText = "mmap" Then OffsetBytes = Schema27Number(TargetRow, 6)
    Dim As LongInt OffsetRow = Schema27Find("G", ProcedureText, "5")
    TypeRow = Schema27Find("NT", "symbol", Schema27Value(OffsetRow, 2), "value")
    Return Schema27Value(OffsetRow, 4) = "byval" AndAlso Schema27Number(TypeRow, 6) = 0 AndAlso _
        Schema27Number(TypeRow, 5) = 0 AndAlso Schema27Number(TypeRow, 9) = OffsetBytes AndAlso _
        Schema20Choice(Schema27Value(TypeRow, 4), "|long|longint|integer|")
End Function

Sub RunMmapWxChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-SEC-028"
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse RuleIsEnabled(RuleId, "sec") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse _
       ConstantExpressionFactsComplete = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: mapping protection review requires complete native facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: mapping interface/input facts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MMAP_WX_WORK_LIMIT, ByteCount, PendingCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex FlowIndex
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(FlowIndex, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As MmapWxFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "mapping phase budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
        If Len(MmapWxFamily(ModuleOrdinal)) = 0 Then PhaseRow = Schema27Rows(PhaseRow).NextTag: Continue Do
        Dim As NativeDefinitionContext Values
        If NativeDefinitionBuild(FlowIndex, Schema27Number(PhaseRow, 1), Values, WorkLeft, FailureText) = 0 Then Exit Do
        For Slot As LongInt = 1 To Calls.NodeCount
            If SemanticValueSpendWork(WorkLeft, "mapping call budget exceeded", FailureText) = 0 Then Exit For
            Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, NodeId = Schema27Number(CallRow, 1)
            If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               ContractNodes(NodeId).OwnerId <> Values.Graph.ProcedureIdentity Then Continue For
            Dim As LongInt RootSlot
            If Values.Ready Then RootSlot = Values.RootSlots(ContractNodes(NodeId).RootId)
            Dim As LongInt TargetId = ContractNodes(NodeId).SymbolId
            Dim As String CallKind = Schema27Property(LTrim(Str(NodeId)), "call-kind")
            If CallKind = "indirect" Then
                Dim As LongInt CalleeId = ContractNodes(NodeId).LeftId, StorageId = 0
                If Values.Ready Then StorageId = NativeDefinitionVariable(CalleeId, Values, WorkLeft)
                If NativeDefinitionProcedure(Values, CalleeId, RootSlot, StorageId, TargetId, WorkLeft, FailureText) = 0 Then Exit For
                If TargetId = 0 Then Continue For
                If IndirectCallAddressSignature(ContractNodes(NodeId).SymbolId, TargetId, WorkLeft) = 0 Then Continue For
            ElseIf CallKind <> "direct" Then
                Continue For
            End If
            Dim As String AliasText = MmapWxExternal(TargetId, WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
            If Len(AliasText) = 0 OrElse MmapWxSignature(TargetId, AliasText, ModuleOrdinal, FailureText) = 0 Then Continue For
            If Len(FailureText) Then Exit For
            Dim As SemanticExpressionFact ArgumentFact
            Dim As LongInt ArgumentSlot
            If SemanticCallArgument(Calls, Slot, 2, ArgumentSlot, ArgumentFact, WorkLeft, FailureText) = 0 Then Exit For
            Dim As SemanticKnownBits Bits
            Dim As LongInt ValueId = Schema27Number(Calls.Nodes(Calls.Nodes(ArgumentSlot).LeftSlot).RowIndex, 1)
            If NativeDefinitionBits(Values, Calls, ValueId, RootSlot, Bits, WorkLeft, FailureText) = 0 Then Exit For
            ' Linux UAPI, Darwin and FreeBSD define write=2 and execute=4.
            ' Never borrow the Windows host's protection constants or infer
            ' API semantics from user variables called PROT_WRITE/PROT_EXEC.
            Dim As ULongInt WriteMask = 2, ExecuteMask = 4
            If (Bits.OneBits And WriteMask) = 0 OrElse (Bits.OneBits And ExecuteMask) = 0 Then Continue For
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(ArgumentFact, Origin, WorkLeft) = 0 Then FailureText = "mapping protection source origin is unavailable": Exit For
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            If PendingCount >= MMAP_WX_SITE_LIMIT Then FailureText = "mapping protection site limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
            Pending(PendingCount).Site = Site
            Pending(PendingCount).MessageText = "The compiler-selected '" + AliasText + _
                "' request provably combines writable and executable protection bits. Review a write-then-execute transition " + _
                "or the platform's supported JIT policy; no automatic rewrite is safe."
            If Origin.Generated Then Pending(PendingCount).MessageText += " Anchored to the introducing macro invocation."
            PendingCount += 1
        Next Slot
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "mapping provenance exceeded its work budget"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: mapping publication budget exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText, "sec"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_mmap_wx.bi
