' Project: fb-linter native length result policy
' File: fb_linter_length_results.bi
' Purpose: Review the produced result domain of an implemented LEN overload.
' Responsibilities: Native result types, final writes and verified source sites.
' This file intentionally does NOT evaluate source text or infer unknown signs.
#Ifndef FB_LINTER_LENGTH_RESULTS_BI
#Define FB_LINTER_LENGTH_RESULTS_BI
#Include Once "fb_linter_semantic_flow_graph.bi"

Const LENGTH_RESULT_WORK_LIMIT As LongInt = 64000000
Const LENGTH_RESULT_SITE_LIMIT As LongInt = 4096

' -------------------------------------------------------------------------
' Native result storage and final-write reachability
' -------------------------------------------------------------------------

Private Function LengthResultIntegerDomain(ByVal ProcedureId As LongInt) As Integer
    Dim As LongInt Dtype = ContractSymbols(ProcedureId).DataTypeId
    If Dtype < 0 OrElse (Dtype And &H1E0) <> 0 Then Return 0
    ' Stable-v1 keeps ENUM in slot 10 and appends the two 128-bit integers.
    ' A ByRef result retains its declared value type here; F's ABI pointer is
    ' not a pointer-valued length. Boolean is a distinct native truth domain.
    Select Case Dtype And 31
    Case 2, 3, 5, 6, 8 To 14, 27, 28: Return -1
    End Select
    Return 0
End Function

Private Function LengthResultKnownNegative(ByVal NodeId As LongInt) As Integer
    Dim As ULongInt Magnitude
    Dim As Integer Negative
    If MemorySizeInteger(NodeId, Magnitude, Negative) Then Return Negative <> 0 AndAlso Magnitude <> 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV OrElse (.DataTypeId And &H1FF) <> 27 Then Return 0
        Dim As LongInt ChildId = .LeftId
        If ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then Return 0
        Dim As LongInt ChildType = ContractNodes(ChildId).DataTypeId
        If ChildType < 0 OrElse (ChildType And &H1E0) Then Return 0
        ' All native integer domains through 64 bits fit signed INTEGER<128>.
        ' The compiler leaves this widening as a conversion instead of folding
        ' it into the 64-bit constant wire format. Its typed child preserves
        ' the exact sign. Float conversions and wide-to-wide reinterpretation
        ' do not have that guarantee and remain unknown here.
        Select Case ChildType And 31
        Case 1 To 3, 5, 6, 8 To 14
            If MemorySizeInteger(ChildId, Magnitude, Negative) Then Return Negative <> 0 AndAlso Magnitude <> 0
        End Select
    End With
    Return 0
End Function

Private Function LengthResultWrite(ByVal NodeId As LongInt, ByVal ProcedureId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Return 0
        Dim As LongInt LeftId = .LeftId
        If LeftId < 1 OrElse LeftId > UBound(ContractNodes) Then Return 0
        If ContractNodes(LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
        Dim As LongInt SymbolId = ContractNodes(LeftId).SymbolId
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        Return (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT) <> 0 AndAlso _
            ContractSymbols(SymbolId).OwnerId = ProcedureId
    End With
End Function

Private Function LengthResultFinalWrites(ByRef Graph As SemanticFlowGraph, ByVal ProcedureId As LongInt, _
    Eligible() As UByte, ByRef HasExit As Integer, ByRef WorkLeft As LongInt) As Integer
    ReDim Eligible(0 To Graph.NodeCount)
    Dim As UByte Seen(0 To Graph.NodeCount), Writes(0 To Graph.NodeCount)
    Dim As LongInt Queue(0 To Graph.NodeCount), Count, ReadIndex
    HasExit = 0
    For Slot As LongInt = 1 To Graph.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Writes(Slot) = (LengthResultWrite(Graph.Nodes(Slot).RootIdentity, ProcedureId) <> 0)
        If Graph.Nodes(Slot).Reachable = 0 Then Continue For
        Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeRow > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
            If Graph.Edges(EdgeRow).TransferKind = SEMANTIC_FLOW_PROCEDURE_EXIT Then
                HasExit = -1
                If Seen(Slot) = 0 Then Seen(Slot) = 1: Queue(Count) = Slot: Count += 1
            End If
            EdgeRow = Graph.Edges(EdgeRow).NextSuccessor
        Loop
    Next Slot
    ' Walk backward once from normal exits. A later result write kills an
    ' earlier value on that path. Stopping at writes avoids one graph search
    ' for every assignment and excludes values overwritten before return.
    Do While ReadIndex < Count
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt Slot = Queue(ReadIndex): ReadIndex += 1
        If Writes(Slot) Then Eligible(Slot) = 1: Continue Do
        Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstPredecessor
        Do While EdgeRow > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
            Dim As LongInt Previous = Graph.Edges(EdgeRow).SourceSlot
            If Graph.Nodes(Previous).Reachable AndAlso Seen(Previous) = 0 Then
                If Count > Graph.NodeCount Then Return 0
                Seen(Previous) = 1: Queue(Count) = Previous: Count += 1
            End If
            EdgeRow = Graph.Edges(EdgeRow).NextPredecessor
        Loop
    Loop
    Return -1
End Function

Private Function LengthResultStage(ByVal StatementRow As LongInt, ByRef MessageText As String, _
    Pending() As FormalSpanFinding, ByRef Count As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If Count >= LENGTH_RESULT_SITE_LIMIT Then FailureText = "LEN result finding limit exceeded": Return 0
    If Count > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    Dim As AssignmentStorage Origin
    Origin.LocationRow = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
    Origin.MacroOriginRow = Schema27Find("MR", "statement", Schema27Value(StatementRow, 1), "start")
    If SelfAssignmentSite(Origin, Pending(Count), WorkLeft, FailureText) = 0 Then Return 0
    Pending(Count).NameText = MessageText
    Count += 1
    Return -1
End Function

' -------------------------------------------------------------------------
' Explicit local policy on accepted native procedure graphs
' -------------------------------------------------------------------------

Sub RunLengthResultChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-RET-014"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "ret") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: LEN result policy requires complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 4) = {"function-result-inputs", "procedure-typing-inputs", _
        "statement-control-operations", "lowered-ast", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: LEN result policy requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount, WorkLeft = LENGTH_RESULT_WORK_LIMIT, Count, ByteCount
    Dim As String FailureText
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: LEN result header closure is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt Targets(0 To HeaderCount), TargetCount
    For Slot As LongInt = 1 To HeaderCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
        If Headers(Slot).RoleText <> "definition" OrElse Headers(Slot).KindText <> "operator" Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(Headers(Slot).PropertyRow, 2)
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then FailureText = "LEN result identity is unavailable": Exit For
        If ContractSymbols(ProcedureId).OperatorText <> "length" Then Continue For
        TargetCount += 1: Targets(TargetCount) = Slot
    Next Slot
    If TargetCount = 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0 Then Exit Sub
    Dim As SemanticFlowIndex Index
    If Len(FailureText) = 0 AndAlso SemanticFlowIndexBuild(Index, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As Long PhaseRows(0 To UBound(ContractSymbols))
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit Do
        If Schema27Value(PhaseRow, 3) = "pre-load" Then
            Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
            If ProcedureId < 1 OrElse ProcedureId > UBound(PhaseRows) Then FailureText = "LEN result phase identity is unavailable": Exit Do
            If PhaseRows(ProcedureId) Then FailureText = "LEN result pre-load phase is ambiguous": Exit Do
            PhaseRows(ProcedureId) = CLng(PhaseRow)
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    For Target As LongInt = 1 To TargetCount
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt HeaderSlot = Targets(Target)
        Dim As LongInt ProcedureId = Schema27Number(Headers(HeaderSlot).PropertyRow, 2)
        ' Assembly can write the result register or storage outside the BASIC
        ' graph. NAKED procedures also have no compiler-owned return sequence.
        If ContractSymbols(ProcedureId).BodyHasOpaqueCode OrElse _
            (ContractSymbols(ProcedureId).ProcedureAttributes And &H80) Then Continue For
        ' P and PH use separate identities. Index pre-load ownership once;
        ' a missing phase must not look like a quiet body.
        Dim As LongInt PhaseRow = PhaseRows(ProcedureId)
        If PhaseRow = 0 Then FailureText = "LEN result native phase is unavailable": Exit For
        Dim As SemanticFlowGraph Graph
        If SemanticFlowGraphBuildReachability(Index, Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Exit For
        If Graph.HasUnknown Then Continue For
        Dim As UByte Eligible()
        Dim As Integer HasExit
        If LengthResultFinalWrites(Graph, ProcedureId, Eligible(), HasExit, WorkLeft) = 0 Then FailureText = "LEN result exit traversal exceeded its budget": Exit For
        If HasExit = 0 Then Continue For
        If LengthResultIntegerDomain(ProcedureId) = 0 Then
            Dim As String MessageText = "LEN overload can return a non-integer length domain; use a non-negative integer result contract. Boolean, floating, pointer and string results are distinct. No automatic signature edit."
            If LengthResultStage(Headers(HeaderSlot).StatementRow, MessageText, Pending(), Count, WorkLeft, FailureText) = 0 Then Exit For
            Continue For
        End If
        For Slot As LongInt = 1 To Graph.NodeCount
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
            If Eligible(Slot) = 0 Then Continue For
            Dim As LongInt NodeId = Graph.Nodes(Slot).RootIdentity
            Dim As LongInt ValueId = ContractNodes(NodeId).RightId
            ' Use the produced native value after conversion. Do not strip
            ' arbitrary casts or reuse a pre-conversion float/unary sign.
            If LengthResultKnownNegative(ValueId) = 0 Then Continue For
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Graph.Nodes(Slot).StatementIdentity)))
            Dim As LongInt PropertyRow = Schema27Find("K", "symbol", LTrim(Str(ProcedureId)), _
                RESULT_INPUT_PREFIX + LTrim(Str(Graph.Nodes(Slot).StatementIdentity)))
            If PropertyRow = 0 Then Continue For ' Compiler initialization is not a source result write.
            Dim As FunctionResultInput ResultInput
            If ReadFunctionResultInput(PropertyRow, ResultInput, WorkLeft) = 0 OrElse ResultInput.StatementRow <> StatementRow Then
                FailureText = "LEN result source write ownership is unavailable": Exit For
            End If
            Dim As String MessageText = "LEN overload can produce a negative integer result on a normal return path; review the length contract. No automatic rewrite."
            If LengthResultStage(StatementRow, MessageText, Pending(), Count, WorkLeft, FailureText) = 0 Then Exit For
        Next Slot
    Next Target
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "LEN result work budget exceeded"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, .NameText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: LEN result publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .NameText, "ret", SEVERITY_WARNING
        End With
    Next Slot
End Sub
#EndIf
' end of fb_linter_length_results.bi
