' Project: fb-linter regex compilation policies
' File: fb_linter_regex_in_loops.bi
' Purpose: Find repeated constant regex compilation in compiler-owned loops.
' Responsibilities: Constant requests, lexical ownership and native cycle proofs.
' This file intentionally does NOT match regexes, infer wrappers or move lifetimes.
#Ifndef FB_LINTER_REGEX_IN_LOOPS_BI
#Define FB_LINTER_REGEX_IN_LOOPS_BI

Const REGEX_LOOP_FINDING_LIMIT As LongInt = 4096

Private Function RegexLoopContains(ByVal StatementRow As LongInt, LoopHeaders() As UByte, _
    ByRef WorkLeft As LongInt) As Integer
    If StatementRow < 1 Then Return 0
    If LoopHeaders(StatementRow) Then Return -1
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH - 1
        WorkLeft -= 1: If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        If Schema20Choice(Schema27Value(BlockRow, 5), "|for|while|do|") Then Return -1
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function RegexLoopConstantRequest(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByVal Api As Integer, ByVal PatternOrdinal As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As ULongInt Value
    Dim As Integer FlagOrdinal = IIf(Api <= 4 OrElse Api >= 11, 2, 1)
    If InvalidRegexNumber(Calls, CallSlot, FlagOrdinal, Value, WorkLeft, FailureText) = 0 OrElse _
       Value > &HFFFFFFFFULL Then Return 0
    If Api >= 5 Then
        Dim As Integer ContextOrdinal = IIf(Api >= 11, 5, IIf(Api >= 8, 5, 4))
        If InvalidRegexNumber(Calls, CallSlot, ContextOrdinal, Value, WorkLeft, FailureText) = 0 OrElse Value <> 0 Then Return 0
    End If
    Dim As Integer UnitBytes = 1
    Dim As LongInt ModuleOrdinal = Schema27Rows(Calls.Nodes(CallSlot).RowIndex).ModuleOrdinal
    If Api = 3 Then UnitBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "7"), 4))
    If Api = 6 OrElse Api = 9 OrElse Api = 12 Then UnitBytes = 2
    If Api = 7 OrElse Api = 10 OrElse Api = 13 Then UnitBytes = 4
    Dim As String PatternMemory
    Dim As ULongInt Units
    If InvalidRegexPattern(Calls, CallSlot, PatternOrdinal, UnitBytes, PatternMemory, Units, WorkLeft, FailureText) = 0 Then Return 0
    Dim As Integer NeedsTerminator = (Api < 11)
    If Api >= 11 Then
        If InvalidRegexNumber(Calls, CallSlot, 1, Value, WorkLeft, FailureText) = 0 Then Return 0
        Dim As LongInt PointerBytes = Schema27Number(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 6)
        Dim As ULongInt Sentinel = IIf(PointerBytes = 4, &HFFFFFFFFULL, &HFFFFFFFFFFFFFFFFULL)
        If Value = Sentinel Then
            NeedsTerminator = -1
        Else
            Return (Value <= Units)
        End If
    End If
    If NeedsTerminator Then
        For Position As LongInt = 0 To CLngInt(Units) - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As Integer IsZero = -1
            For ByteIndex As Integer = 0 To UnitBytes - 1
                If PatternMemory[Position * UnitBytes + ByteIndex] <> 0 Then IsZero = 0
            Next ByteIndex
            If IsZero Then Return -1
        Next Position
    End If
    Return 0
End Function

Private Function RegexLoopCallInCycle(Blocks() As CompilerControlBlock, ByVal StartSlot As LongInt, _
    Queue() As LongInt, Marks() As LongInt, ByVal Stamp As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Count, ReadIndex
    Dim As Integer HasUnknown
    ' Start from successors. Starting at the call itself would turn the
    ' zero-edge path into a false proof that a one-pass loop repeats.
    If QueueCompilerControlSuccessors(Blocks(), StartSlot, Queue(), Marks(), Stamp, Count, HasUnknown, WorkLeft) = 0 Then Return 0
    Do While ReadIndex < Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt Slot = Queue(ReadIndex): ReadIndex += 1
        If Slot = StartSlot Then Return -1
        If Blocks(Slot).PhaseRow <> Blocks(StartSlot).PhaseRow Then Return 0
        If QueueCompilerControlSuccessors(Blocks(), Slot, Queue(), Marks(), Stamp, Count, HasUnknown, WorkLeft) = 0 Then Return 0
    Loop
    Return 0
End Function

Sub RunRegexCreationInLoopChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-STR-035"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "string") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: repeated regex compilation needs complete ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 4) = {"selected-call-argument-inputs", "procedure-linkage", "string-literal-inputs", "lowered-ast", "statement-control-operations"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: repeated regex compilation needs " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = RAW_REGEX_WORK_LIMIT, NativeWork, BlockCount
    Dim As String FailureText
    Dim As CompilerControlBlock Blocks()
    If IndexCompilerControlFlow(Blocks(), BlockCount, NativeWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ' IIf and short circuit lowering contain an internal branch to the
    ' conditional's own false target. The shared checked adapter proves that
    ' this is local expression flow, rather than an opaque external transfer.
    PointerFlowConditionalBlocks Blocks(), BlockCount, NativeWork
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), NativeWork) = 0 Then
        RecordAnalysisFailure "fb-linter: repeated regex reachability is unavailable for " + RootPath: Exit Sub
    End If
    If SemanticFlowChargeWork(WorkLeft, CONTROL_FLOW_WORK_LIMIT - NativeWork) = 0 Then
        RecordAnalysisFailure "fb-linter: repeated regex flow budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As SemanticCallIndex Calls
    Dim As UByte KnownBodies(0 To RAW_REGEX_API_COUNT)
    If RawRegexBodies(KnownBodies(), WorkLeft, FailureText) = 0 OrElse SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: repeated regex call inventory is incomplete for " + RootPath: Exit Sub
    End If
    Dim As UByte LoopHeaders(0 To Schema27RowCount), Cycles(0 To BlockCount), SeenSites(0 To Schema27RowCount)
    Dim As UByte ConditionalStops(0 To BlockCount)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(NodeRow, 4) <> 9 Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(NodeRow, 9), NodeId = Schema27Number(NodeRow, 1)
        If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso ContractNodes(NodeId).StaticTargetId > 0 Then _
            ProcedureId = ContractNodes(NodeId).StaticTargetId
        Dim As LongInt FlowSlot = Schema27Rows(NodeRow).WorkOrdinal
        ' A root can repeat by taking another conditional arm even though
        ' the regex arm stops before or after its call. Root-level cyclicity
        ' cannot prove that arm returns through a known non-returning call.
        If FlowSlot > 0 AndAlso FlowSlot <= BlockCount AndAlso _
           NoReturnProcedures(Schema27Find("T", LTrim(Str(ProcedureId)))) Then ConditionalStops(FlowSlot) = 1
    Next Slot
    Dim As LongInt Queue(0 To BlockCount), Marks(0 To BlockCount), Stamp
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema20Choice(Schema27Value(RowIndex, 5), "|for|while|do|") Then
            LoopHeaders(Schema27Find("ST", Schema27Value(RowIndex, 3))) = 1
            LoopHeaders(Schema27Find("ST", Schema27Value(Schema27Find("BEND", Schema27Value(RowIndex, 1)), 2))) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Sites(0 To REGEX_LOOP_FINDING_LIMIT - 1)
    Dim As LongInt SiteCount
    For CallSlot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "repeated regex work budget exceeded": Exit For
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As LongInt FlowSlot = Schema27Rows(CallRow).WorkOrdinal
        If FlowSlot < 1 OrElse FlowSlot > BlockCount OrElse ConditionalStops(FlowSlot) Then Continue For
        Dim As LongInt PhaseRow = Blocks(FlowSlot).PhaseRow
        If Schema27Number(PhaseRow, 4) <> 1 OrElse UnknownPhases(PhaseRow) OrElse Reachable(FlowSlot) = 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", Schema27Value(CallRow, 1)), 3))
        If RegexLoopContains(StatementRow, LoopHeaders(), WorkLeft) = 0 Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, CallSlot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        Dim As Integer Api = RawRegexApi(AliasText), PatternOrdinal
        If Api <= 1 OrElse KnownBodies(Api) Then Continue For
        If RawRegexSignature(Schema27Number(CallRow, 9), Api, PatternOrdinal, FailureText) = 0 Then Continue For
        If RegexLoopConstantRequest(Calls, CallSlot, Api, PatternOrdinal, WorkLeft, FailureText) = 0 Then Continue For
        If Cycles(FlowSlot) = 0 Then
            Stamp += 1
            Cycles(FlowSlot) = IIf(RegexLoopCallInCycle(Blocks(), FlowSlot, Queue(), Marks(), Stamp, WorkLeft), 2, 1)
        End If
        If Cycles(FlowSlot) <> 2 Then Continue For
        Dim As LongInt LocationRow
        Dim As Integer Generated
        If NativeSecurityCallLocation(Calls, CallSlot, LocationRow, Generated, WorkLeft, FailureText) = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
            FailureText = "repeated regex physical call site is unavailable": Exit For
        End If
        If SeenSites(LocationRow) Then Continue For
        If SiteCount >= REGEX_LOOP_FINDING_LIMIT Then FailureText = "repeated regex finding limit exceeded": Exit For
        SeenSites(LocationRow) = 1
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Sites(SiteCount).Path = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
        Sites(SiteCount).LineNumber = Schema27Number(LocationRow, 5)
        Sites(SiteCount).ColumnNumber = Schema27Number(LocationRow, 6) + 1
        SiteCount += 1
    Next CallSlot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "repeated regex work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String Message = "A constant regex compilation request is repeated in a loop; consider constructing and reusing the compiled regex outside the repeating path."
    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Message) = 0 Then Exit For
    Next Index
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: repeated regex publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Index As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Message, "string", SEVERITY_WARNING
    Next Index
End Sub
#EndIf
' end of fb_linter_regex_in_loops.bi
