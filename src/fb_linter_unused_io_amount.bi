' Project: fb-linter I/O contracts
' File: fb_linter_unused_io_amount.bi
' Purpose: Review transfers whose actual read/write amount is discarded.
' Responsibilities: Native GET selection, count def-use and atomic diagnostics.
' This file intentionally does NOT infer I/O APIs from source names or add retries.
#Ifndef FB_LINTER_UNUSED_IO_AMOUNT_BI
#Define FB_LINTER_UNUSED_IO_AMOUNT_BI
#Include Once "fb_linter_io_amount_flow.bi"
#Include Once "fb_linter_io_amount_calls.bi"

Private Function IoAmountGetObservations(Inputs() As Long, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Inputs(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 4)
            If ExpressionReceiptProperty(IdentityText, "file-transfer-kind") = "get" Then
                Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
                Dim As SemanticExpressionFact Fact
                If SemanticExpressionRead(Schema27Number(RowIndex, 4), Fact) = 0 OrElse NodeId < 1 OrElse _
                   NodeId > UBound(Inputs) OrElse Fact.ClassId <> 9 OrElse _
                   Fact.SymbolId <> ContractNodes(NodeId).SymbolId Then
                    FailureText = "GET native operation observation is inconsistent": Return 0
                End If
                ' astAdd discards a statement call's native result as VOID.
                ' Its earlier typed E still owns the selected Long error result.
                If ContractNodes(NodeId).DataTypeId <> Fact.Dtype AndAlso ContractNodes(NodeId).DataTypeId <> 0 Then
                    FailureText = "GET discarded result type is inconsistent": Return 0
                End If
                If Inputs(NodeId) AndAlso Inputs(NodeId) <> Fact.Identity Then FailureText = "GET operation has repeated original inputs": Return 0
                Inputs(NodeId) = CLng(Fact.Identity)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function IoAmountNativeGet(ByRef AliasText As String, ByRef IsArray As Integer, ByRef HasCount As Integer) As Integer
    IsArray = 0: HasCount = 0
    Select Case AliasText
    Case "FB_FILEGET", "FB_FILEGETLARGE", "FB_FILEGETSTR", "FB_FILEGETSTRLARGE", "FB_FILEGETWSTR", "FB_FILEGETWSTRLARGE"
    Case "FB_FILEGETIOB", "FB_FILEGETLARGEIOB", "FB_FILEGETSTRIOB", "FB_FILEGETSTRLARGEIOB", "FB_FILEGETWSTRIOB", "FB_FILEGETWSTRLARGEIOB"
        HasCount = -1
    Case "FB_FILEGETARRAY", "FB_FILEGETARRAYLARGE": IsArray = -1
    Case "FB_FILEGETARRAYIOB", "FB_FILEGETARRAYLARGEIOB": IsArray = -1: HasCount = -1
    Case Else: Return 0
    End Select
    Return -1
End Function

#Include Once "fb_linter_io_amount_checked.bi"

Sub RunUnusedIoAmountChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-IO-026"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "io") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: transfer amounts require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String AccessCoverage = Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-access-roles"), 3)
        If Schema20Choice(AccessCoverage, "|available|partial|") = 0 Then
            RecordAnalysisFailure "fb-linter: transfer amount source access is unavailable for " + RootPath: Exit Sub
        End If
        Dim As String Required(0 To 7) = {"selected-call-argument-inputs", "lowered-ast", "file-transfer-inputs", "bound-expression-symbols", _
            "parsed-expression-origins", "parsed-macro-expressions", "macro-reference-origins", "source-call-bindings"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: transfer amounts require " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    If Schema27RowCount * 32 + UBound(ContractSymbols) * 16 + UBound(ContractNodes) * 32 > IO_AMOUNT_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: transfer amount scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = IO_AMOUNT_WORK_LIMIT
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex Flow
    Dim As IoAmountAccessIndex Accesses
    Dim As Long GetInputs()
    Dim As Long ObservationHeads(), ObservationLinks()
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Flow, WorkLeft, FailureText) = 0 OrElse _
       IoAmountIndexAccesses(Accesses, Flow, WorkLeft, FailureText) = 0 OrElse _
       IoAmountGetObservations(GetInputs(), WorkLeft, FailureText) = 0 OrElse _
       IoAmountIndexWrites(Accesses, Calls, GetInputs(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "transfer amount semantic indexing is unavailable"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    ReDim ObservationHeads(0 To UBound(ContractNodes)), ObservationLinks(0 To Schema27RowCount)
    Dim As LongInt ObservationRow = Schema27First("H")
    Do While ObservationRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit Do
        If Schema27Value(ObservationRow, 1) = "node" AndAlso _
           ((Schema27Value(ObservationRow, 3) = "expression" AndAlso Schema27Value(ObservationRow, 5) = "source-expression") OrElse _
            (Schema27Value(ObservationRow, 3) = "binding" AndAlso Schema27Value(ObservationRow, 5) = "source-binding")) Then
            Dim As LongInt NodeId = Schema27Number(ObservationRow, 2)
            ObservationLinks(ObservationRow) = ObservationHeads(NodeId): ObservationHeads(NodeId) = CLng(ObservationRow)
        End If
        ObservationRow = Schema27Rows(ObservationRow).NextTag
    Loop
    Dim As SemanticFlowGraph Graph
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(NodeRow, 4) <> 9 Then Continue For
        Dim As LongInt ProcedureRow = Schema27Find("T", Schema27Value(NodeRow, 9))
        Dim As String AliasText = UCase(Schema27Value(ProcedureRow, 15))
        Dim As Integer IsArray, HasCount, NativeGet
        If Schema27Value(ProcedureRow, 18) = "runtime" Then NativeGet = IoAmountNativeGet(AliasText, IsArray, HasCount)
        Dim As LongInt NativeId = Schema27Number(NodeRow, 1), RootId = ContractNodes(NativeId).RootId
        If GetInputs(NativeId) > 0 AndAlso NativeGet = 0 Then FailureText = "GET selected procedure identity is inconsistent": Exit For
        Dim As LongInt PhaseId = Accesses.RootPhases(RootId)
        If PhaseId = 0 Then Continue For
        Dim As SemanticExpressionFact CallFact, BufferFact, ReportFact
        Dim As LongInt ReportingLocation
        If NativeGet = 0 Then
            If IoAmountCSignature(Calls, Slot, AliasText, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For
                Continue For
            End If
            If NativeId = RootId AndAlso ContractNodes(NativeId).DataTypeId = 0 Then
                ' Standalone procedure calls need not have an E record at all.
                ' The selected N-to-B callee binding is their independent
                ' compiler-owned source identity and reporting origin.
                If IoAmountDiscardedCallLocation(Accesses, NativeId, ObservationHeads(), ObservationLinks(), _
                    ReportingLocation, WorkLeft, FailureText) = 0 Then Exit For
                If ReportingLocation = 0 Then Continue For
            Else
                If IoAmountExternalOrigin(NativeId, ObservationHeads(), ObservationLinks(), CallFact, WorkLeft, FailureText) = 0 Then Exit For
                ReportFact = CallFact
                Dim As LongInt SymbolId = IoAmountAssignedLocal(NativeId, WorkLeft)
                If SymbolId = 0 Then Continue For
                If Graph.Epoch = 0 OrElse Graph.PhaseIdentity <> PhaseId Then
                    If SemanticFlowGraphBuildReachability(Flow, PhaseId, Graph, WorkLeft, FailureText) = 0 Then Exit For
                End If
                If IoAmountValueUsed(Accesses, Graph, Accesses.RootSlots(RootId), SymbolId, _
                    CallFact.StatementRow, WorkLeft, FailureText) <> 0 Then Continue For
            End If
        Else
            If SemanticExpressionRead(GetInputs(NativeId), CallFact) = 0 Then
                FailureText = "GET original call is unavailable": Exit For
            End If
            If CallFact.Primitive <> "long" OrElse CallFact.StorageBytes <> 4 OrElse _
               ContractNodes(NativeId).CallKind <> "runtime" Then FailureText = "GET selected runtime contract is inconsistent": Exit For
            Dim As String IdentityText = LTrim(Str(CallFact.Identity))
            If ExpressionReceiptProperty(IdentityText, "file-transfer-kind") <> "get" OrElse _
               ExpressionReceiptProperty(IdentityText, "file-transfer-storage") <> IIf(IsArray, "array", "scalar") OrElse _
               SemanticExpressionRead(ExpressionReceiptNumber(IdentityText, "file-transfer-operand"), BufferFact) = 0 Then
                FailureText = "GET original transfer inputs are unavailable": Exit For
            End If
            Dim As Integer WantedArguments = IIf(IsArray, 3, 4) + IIf(HasCount, 1, 0)
            If Schema27Number(Schema27Find("K", "node", Schema27Value(NodeRow, 1), "argument-count"), 4) <> WantedArguments OrElse _
               BufferFact.StatementRow <> CallFact.StatementRow Then FailureText = "GET selected arguments disagree": Exit For
            ReportFact = BufferFact
            If HasCount Then
                Dim As LongInt ArgumentSlot
                If SemanticCallArgument(Calls, Slot, WantedArguments - 1, ArgumentSlot, ReportFact, WorkLeft, FailureText) = 0 Then Exit For
                If ReportFact.StatementRow <> CallFact.StatementRow Then FailureText = "GET count ownership is unavailable": Exit For
                Dim As LongInt SymbolId = IoAmountLocal(ReportFact)
                If SymbolId = 0 Then Continue For
                If Graph.Epoch = 0 OrElse Graph.PhaseIdentity <> PhaseId Then
                    If SemanticFlowGraphBuildReachability(Flow, PhaseId, Graph, WorkLeft, FailureText) = 0 Then Exit For
                End If
                Dim As Integer Used = IoAmountValueUsed(Accesses, Graph, Accesses.RootSlots(RootId), SymbolId, _
                    CallFact.StatementRow, WorkLeft, FailureText, -1)
                If Used <> 0 Then Continue For
            End If
        End If
        Dim As SemanticExpressionOrigin Origin
        If ReportingLocation = 0 Then
            If SemanticExpressionGetOrigin(ReportFact, Origin, WorkLeft) = 0 Then FailureText = "transfer count reporting origin is unavailable": Exit For
            If Origin.Generated Then Continue For
            ReportingLocation = Origin.LocationRow
        End If
        If PendingCount >= IO_AMOUNT_FINDING_LIMIT Then FailureText = "transfer amount finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As AssignmentStorage Storage
        Storage.LocationRow = ReportingLocation
        If SelfAssignmentSite(Storage, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).NameText = IIf(NativeGet, "GET", "C")
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "transfer amount work budget exceeded"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "The actual transfer amount is discarded. A successful operation may process less than the requested amount; GET may zero-fill the remainder. " + _
        "Check the transferred count when complete input/output is required, or document intentional partial transfers. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: transfer amount publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "io"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_unused_io_amount.bi
