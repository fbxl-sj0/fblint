''
'' Project: fb-linter critical-section policies
'' File: fb_linter_critical_section.bi
'' Purpose: Detect selected blocking calls reached while a mutex is held.
'' Responsibilities: Exact C identities, mutex keys, path state and reporting.
'' This file intentionally does NOT infer APIs from source spelling, model
'' arbitrary pointer aliases, or rewrite synchronization and I/O operations.
''

#Ifndef FB_LINTER_CRITICAL_SECTION_BI
#Define FB_LINTER_CRITICAL_SECTION_BI

#Include Once "fb_linter_semantic_flow_graph.bi"

Const CRITICAL_SECTION_RULE As String = "FBL-THREAD-005"
Const CRITICAL_SECTION_CATEGORY As String = "threads"

Const CRITICAL_SECTION_DEPTH_LIMIT As Integer = 32
Const CRITICAL_SECTION_STATE_LIMIT As LongInt = 262144

Type CriticalSectionFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

'' -------------------------------------------------------------------------
'' Selected external identities
'' -------------------------------------------------------------------------

Private Function CriticalSectionParametersMatch(ByVal ProcedureId As LongInt, _
    ByVal ExpectedCount As LongInt, ByVal PointerMask As ULongInt, _
    ByRef WorkLeft As LongInt) As Integer

    If ExpectedCount < 0 OrElse ExpectedCount > 63 Then Return 0
    If ContractSymbols(ProcedureId).ExplicitCount <> ExpectedCount Then Return 0
    Dim As LongInt ParameterSlot = ContractSymbols(ProcedureId).FirstParameter
    Dim As ULongInt SeenMask
    Dim As LongInt Visits
    Do While ParameterSlot > 0
        WorkLeft -= 1
        Visits += 1
        If WorkLeft < 0 OrElse Visits > ContractParameterCount OrElse _
           ParameterSlot > ContractParameterCount Then
            WorkLeft = -1
            Return 0
        End If
        With ContractParameters(ParameterSlot - 1)
            If .Ordinal < 0 OrElse .Ordinal >= ExpectedCount OrElse _
               .ModeText <> "byval" OrElse .SymbolId < 1 OrElse _
               .SymbolId > UBound(ContractSymbols) Then Return 0
            Dim As ULongInt OrdinalBit = CULngInt(1) Shl .Ordinal
            If SeenMask And OrdinalBit Then Return 0
            SeenMask Or= OrdinalBit
            Dim As Integer IsPointer = _
                (ContractSymbols(.SymbolId).DataTypeId And &H1E0) <> 0
            If IsPointer <> CInt((PointerMask And OrdinalBit) <> 0) Then Return 0
            ParameterSlot = .NextParameter
        End With
    Loop
    Dim As ULongInt ExpectedMask
    If ExpectedCount > 0 Then ExpectedMask = (CULngInt(1) Shl ExpectedCount) - 1
    Return SeenMask = ExpectedMask
End Function

Private Function CriticalSectionCName(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As String

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
           .CallKind <> "direct" OrElse .LeftId <> 0 OrElse _
           .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return ""
        Dim As LongInt ProcedureId = .SymbolId
        With ContractSymbols(ProcedureId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               .ProcedureKind <> "function" OrElse .CallingConvention <> "cdecl" OrElse _
               .OriginText <> "source" OrElse Len(.BodySourcePath) Then Return ""
            Dim As String LinkageText = Schema27Value(Schema27Find("K", _
                "symbol", LTrim(Str(ProcedureId)), "procedure-linkage"), 4)
            If LinkageText <> "c" AndAlso LinkageText <> "basic" Then Return ""
            Dim As LongInt ExpectedCount
            Dim As ULongInt PointerMask
            Select Case .AliasText
            Case "pthread_mutex_lock", "pthread_mutex_unlock", _
                 "pthread_mutex_trylock", "mtx_lock", "mtx_unlock", _
                 "mtx_trylock"
                ExpectedCount = 1: PointerMask = 1
            Case "mtx_timedlock"
                ExpectedCount = 2: PointerMask = 3
            Case "sleep"
                ExpectedCount = 1: PointerMask = 0
            Case "getc"
                ExpectedCount = 1: PointerMask = 1
            Case "fgets"
                ExpectedCount = 3: PointerMask = 5
            Case "read"
                ExpectedCount = 3: PointerMask = 2
            Case "recv"
                ExpectedCount = 4: PointerMask = 2
            Case "open"
                If .ExplicitCount = 2 Then
                    ExpectedCount = 2: PointerMask = 1
                Else
                    ExpectedCount = 3: PointerMask = 1
                End If
            Case Else
                Return ""
            End Select
            If CriticalSectionParametersMatch(ProcedureId, ExpectedCount, _
                PointerMask, WorkLeft) = 0 Then Return ""
            Return .AliasText
        End With
    End With
End Function

Private Function CriticalSectionLockAction(ByRef CName As String) As Integer
    Select Case CName
    Case "pthread_mutex_lock", "pthread_mutex_trylock", "mtx_lock", _
         "mtx_trylock", "mtx_timedlock"
        Return 1
    Case "pthread_mutex_unlock", "mtx_unlock"
        Return -1
    End Select
    Return 0
End Function

Private Function CriticalSectionBlocking(ByRef CName As String) As Integer
    Select Case CName
    Case "sleep", "getc", "fgets", "read", "recv": Return -1
    End Select
    Return 0
End Function

'' A direct address is a stable compiler-owned mutex region. Pointer aliases
'' require points-to facts that schema 27 does not promise, so they stay quiet.
Private Function CriticalSectionCMutexKey(ByVal CallId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt ValueId = MemorySemanticUnwrap( _
        MemorySizeArgument(CallId, 0, WorkLeft), WorkLeft)
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) Then Return 0
    If ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
        ValueId = MemorySemanticUnwrap(ContractNodes(ValueId).LeftId, WorkLeft)
    ElseIf ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET AndAlso _
           ContractNodes(ValueId).ByteOffset = 0 Then
        '' FBC lowers @scalar to a zero-byte pointer offset whose child is the
        '' addressed variable. Nonzero offsets and pointer-valued children are
        '' not stable whole-mutex identities.
        ValueId = MemorySemanticUnwrap(ContractNodes(ValueId).LeftId, WorkLeft)
    Else
        Return 0
    End If
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) Then Return 0
    With ContractNodes(ValueId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 OrElse _
           .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(.SymbolId)
            If .OriginText <> "source" OrElse _
               (.StorageText <> "local" AndAlso .StorageText <> "shared" AndAlso _
                .StorageText <> "static") Then Return 0
        End With
        Return .SymbolId
    End With
End Function

Private Function CriticalSectionInvalidDescriptor(ByVal CallId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt ValueId = MemorySemanticUnwrap( _
        MemorySizeArgument(CallId, 0, WorkLeft), WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(ValueId, Magnitude, NegativeValue) = 0 Then Return 0
    Return NegativeValue <> 0 AndAlso Magnitude = 1
End Function

Private Function CriticalSectionIdentifier(ByRef TextValue As String) As Integer
    If Len(TextValue) = 0 OrElse ParserIsIdentStart(Left(TextValue, 1)) = 0 Then Return 0
    For Position As LongInt = 2 To Len(TextValue)
        If ParserIsIdentChar(Mid(TextValue, Position, 1)) = 0 Then Return 0
    Next Position
    Return -1
End Function

Private Function CriticalSectionDefineValue(ByVal ModuleOrdinal As LongInt, _
    ByRef DefineName As String, ByRef ValueOut As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer

    If Depth > 8 Then Return -1
    Dim As LongInt MatchSymbol, RowIndex = Schema27First("T")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal AndAlso _
           Schema27Find("T", LTrim(Str(SymbolId))) = RowIndex AndAlso _
           Schema27Value(RowIndex, 3) = "define" AndAlso _
           UCase(Schema27Value(RowIndex, 2)) = UCase(DefineName) Then
            If MatchSymbol <> 0 AndAlso MatchSymbol <> SymbolId Then Return -1
            MatchSymbol = SymbolId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If MatchSymbol = 0 Then Return -1
    Dim As String SymbolText = LTrim(Str(MatchSymbol))
    If Schema27Value(Schema27Find("K", "symbol", SymbolText, _
       "macro-kind"), 4) <> "text" OrElse _
       Schema27Value(Schema27Find("K", "symbol", SymbolText, _
       "macro-argument-count"), 4) <> "0" Then Return -1
    Dim As LongInt ReplacementRow, CandidateRow = Schema27First("Z")
    Do While CandidateRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Rows(CandidateRow).ModuleOrdinal = ModuleOrdinal AndAlso _
           Schema27Value(CandidateRow, 1) = SymbolText AndAlso _
           Schema27Value(CandidateRow, 2) = "0" Then
            If Schema27Value(CandidateRow, 3) <> "text" Then Return -1
            If ReplacementRow > 0 AndAlso _
               Schema27Value(ReplacementRow, 4) <> _
               Schema27Value(CandidateRow, 4) Then
                FailureText = "critical-section macro replacements conflict"
                Return 0
            End If
            ReplacementRow = CandidateRow
        End If
        CandidateRow = Schema27Rows(CandidateRow).NextTag
    Loop
    If ReplacementRow = 0 Then Return -1
    Dim As String Replacement = Trim(Schema27Value(ReplacementRow, 4), _
        Any Chr(9, 10, 12, 13, 32))
    Dim As CompNumIntegerValue Parsed
    If CompNumParseIntegerValueLiteral(Replacement, 1, Len(Replacement) + 1, _
       Parsed) Then
        If Parsed.IsNegative OrElse Parsed.Magnitude = 0 Then Return -1
        ValueOut = Parsed.Magnitude
        Return 1
    End If
    If CriticalSectionIdentifier(Replacement) = 0 OrElse _
       UCase(Replacement) = UCase(DefineName) Then Return -1
    Return CriticalSectionDefineValue(ModuleOrdinal, Replacement, ValueOut, _
        WorkLeft, FailureText, Depth + 1)
End Function

Private Function CriticalSectionNonBlockingDescriptor(ByVal CallId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt DescriptorId = MemorySemanticUnwrap( _
        MemorySizeArgument(CallId, 0, WorkLeft), WorkLeft)
    If DescriptorId < 1 OrElse DescriptorId > UBound(ContractNodes) OrElse _
       CriticalSectionCName(DescriptorId, WorkLeft) <> "open" Then Return -1
    Dim As LongInt FlagId = MemorySemanticUnwrap( _
        MemorySizeArgument(DescriptorId, 1, WorkLeft), WorkLeft)
    Dim As ULongInt FlagValue
    Dim As Integer NegativeValue
    If MemorySizeInteger(FlagId, FlagValue, NegativeValue) = 0 OrElse _
       NegativeValue Then Return -1
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(DescriptorId)))
    If NodeRow = 0 Then FailureText = "critical-section open call module is missing": Return 0
    Dim As ULongInt NonBlockingValue
    Dim As String DefineName = "O_NONBLOCK"
    Dim As Integer DefineState = CriticalSectionDefineValue( _
        Schema27Rows(NodeRow).ModuleOrdinal, DefineName, NonBlockingValue, _
        WorkLeft, FailureText)
    If DefineState = 0 Then Return 0
    If DefineState < 0 Then Return -1
    Return IIf((FlagValue And NonBlockingValue) <> 0, 1, -1)
End Function

Private Function CriticalSectionWrittenKey(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then Return -1
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 OrElse _
           .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(.SymbolId).OriginText <> "source" Then Return 0
        Return .SymbolId
    End With
End Function

'' -------------------------------------------------------------------------
'' Path-state traversal
'' -------------------------------------------------------------------------

Private Sub CriticalSectionAppend(ByRef Site As FormalSpanFinding, _
    ByRef BlockingName As String, Pending() As CriticalSectionFinding, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt)

    If PendingCount >= 4096 Then WorkLeft = -1: Exit Sub
    If PendingCount > UBound(Pending) Then
        Dim As LongInt NewUpper = UBound(Pending) * 2 + 1
        If NewUpper > 4095 Then NewUpper = 4095
        ReDim Preserve Pending(0 To NewUpper)
    End If
    Pending(PendingCount).Site = Site
    Pending(PendingCount).MessageText = "Call to selected blocking function '" + _
        BlockingName + "' is reachable while a compiler-tracked mutex remains held."
    PendingCount += 1
End Sub

Private Sub CriticalSectionPaths(ByRef Graph As SemanticFlowGraph, _
    ByVal Key As LongInt, Actions() As Integer, Keys() As LongInt, _
    Unknowns() As UByte, Blocking() As UByte, Writes() As LongInt, _
    Sites() As FormalSpanFinding, BlockingNames() As String, _
    Reported() As UByte, Pending() As CriticalSectionFinding, _
    ByRef PendingCount As LongInt, ByRef HeldVisits As LongInt, _
    ByRef HeldBlockingVisits As LongInt, ByRef WorkLeft As LongInt)

    Dim As Integer DepthLimit = CRITICAL_SECTION_DEPTH_LIMIT
    If Graph.NodeCount > CRITICAL_SECTION_STATE_LIMIT \ (DepthLimit + 1) Then _
        DepthLimit = CRITICAL_SECTION_STATE_LIMIT \ Graph.NodeCount - 1
    If DepthLimit < 1 Then WorkLeft = -1: Exit Sub
    Dim As LongInt Capacity = Graph.NodeCount * (DepthLimit + 1)
    Dim As LongInt Queue(), Position, Count = 1
    Dim As UByte Seen()
    ReDim Queue(0 To Capacity - 1), Seen(0 To Capacity - 1)
    Queue(0) = 0: Seen(0) = 1
    Do While Position < Count
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        Dim As LongInt StateId = Queue(Position)
        Dim As LongInt Slot = StateId \ (DepthLimit + 1) + 1
        Dim As Integer Depth = StateId Mod (DepthLimit + 1)
        Position += 1
        If Graph.Nodes(Slot).Reachable = 0 OrElse Graph.Nodes(Slot).HasUnknown Then Continue Do
        If Depth > 0 Then
            HeldVisits += 1
            If Blocking(Slot) Then HeldBlockingVisits += 1
        End If
        If Depth > 0 AndAlso (Unknowns(Slot) OrElse Writes(Slot) = Key OrElse _
            Writes(Slot) = -1) Then Continue Do
        If Depth > 0 AndAlso Blocking(Slot) AndAlso Reported(Slot) = 0 Then
            CriticalSectionAppend Sites(Slot), BlockingNames(Slot), Pending(), _
                PendingCount, WorkLeft
            Reported(Slot) = 1
            If WorkLeft < 0 Then Exit Sub
        End If
        If Keys(Slot) = Key Then
            If Actions(Slot) > 0 Then
                If Depth = DepthLimit Then Continue Do
                Depth += 1
            ElseIf Actions(Slot) < 0 AndAlso Depth > 0 Then
                Depth -= 1
            End If
        End If
        Dim As LongInt EdgeSlot = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
            With Graph.Edges(EdgeSlot)
                If .TargetSlot > 0 Then
                    Dim As LongInt NextState = (.TargetSlot - 1) * _
                        (DepthLimit + 1) + Depth
                    If NextState < 0 OrElse NextState >= Capacity Then _
                        WorkLeft = -1: Exit Sub
                    If Seen(NextState) = 0 Then
                        If Count >= Capacity Then WorkLeft = -1: Exit Sub
                        Seen(NextState) = 1: Queue(Count) = NextState: Count += 1
                    End If
                End If
                EdgeSlot = .NextSuccessor
            End With
        Loop
    Loop
End Sub

'' -------------------------------------------------------------------------
'' Rule orchestration and atomic publication
'' -------------------------------------------------------------------------

Sub RunCriticalSectionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(CRITICAL_SECTION_RULE, CRITICAL_SECTION_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: critical-section analysis requires complete compiler control flow for " + RootPath
        Exit Sub
    End If

    Dim As String ProgressPhase = "semantic-critical-section"
    Dim As String ProgressStatus = "start"
    EmitProgress ProgressPhase, ProgressStatus, 0, 0, RootPath, "critical-section"
    Dim As LongInt WorkLeft = SEMANTIC_FLOW_WORK_LIMIT
    Dim As LongInt ByteCount
    Dim As String FailureText
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex Flow
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Flow, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, _
           WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As Integer Effects()
    LockBalanceBodyEffects Calls, Flow, Effects(), WorkLeft, FailureText, RootPath
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "critical-section body-effect traversal budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As LongInt PhaseCount = Schema27Count("PH")
    Dim As Long PhaseOrdinals()
    Dim As LongInt CallHeads(), CallTails(), CallNext()
    ReDim PhaseOrdinals(0 To Schema27RowCount)
    ReDim CallHeads(0 To PhaseCount), CallTails(0 To PhaseCount)
    ReDim CallNext(0 To Calls.NodeCount)
    Dim As LongInt PhaseOrdinal, PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        PhaseOrdinal += 1
        If PhaseRow > UBound(PhaseOrdinals) OrElse PhaseOrdinal > PhaseCount Then _
            FailureText = "critical-section phase index is out of range": Exit Do
        PhaseOrdinals(PhaseRow) = PhaseOrdinal
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    If PhaseOrdinal <> PhaseCount AndAlso Len(FailureText) = 0 Then _
        FailureText = "critical-section phase index is incomplete"
    For CallSlot As LongInt = 1 To Calls.NodeCount
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        WorkLeft -= 1
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(CallSlot).RowIndex, 1)
        Dim As LongInt PhaseIndexRow = MemorySemanticPhase(NodeId)
        If PhaseIndexRow = 0 Then Continue For
        If PhaseIndexRow > UBound(PhaseOrdinals) OrElse _
           PhaseOrdinals(PhaseIndexRow) < 1 Then _
            FailureText = "critical-section call phase is unavailable": Exit For
        Dim As LongInt PhaseIndex = PhaseOrdinals(PhaseIndexRow)
        If CallHeads(PhaseIndex) = 0 Then
            CallHeads(PhaseIndex) = CallSlot
        Else
            CallNext(CallTails(PhaseIndex)) = CallSlot
        End If
        CallTails(PhaseIndex) = CallSlot
    Next CallSlot

    Dim As LongInt RecognizedCalls, LockCalls, BlockingCalls, KeyedLockCalls
    Dim As LongInt UnknownSlots, UnknownActionSlots, UnknownBlockingSlots
    Dim As LongInt HeldVisits, HeldBlockingVisits
    Dim As CriticalSectionFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    PhaseOrdinal = 0: PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        PhaseOrdinal += 1
        If Schema27Number(PhaseRow, 4) = 1 Then
            Dim As SemanticFlowGraph Graph
            If SemanticFlowGraphBuildReachability(Flow, _
                Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Exit Do
            If Graph.NodeCount > 0 AndAlso Graph.HasUnknown = 0 Then
                Dim As LongInt RootSlots(), Keys(), Writes()
                Dim As Integer Actions()
                Dim As UByte Unknowns(), Blocking(), Reported(), SeenKeys()
                Dim As FormalSpanFinding Sites()
                Dim As String BlockingNames()
                ReDim RootSlots(0 To UBound(ContractNodes))
                ReDim Keys(0 To Graph.NodeCount), Writes(0 To Graph.NodeCount)
                ReDim Actions(0 To Graph.NodeCount)
                ReDim Unknowns(0 To Graph.NodeCount), Blocking(0 To Graph.NodeCount)
                ReDim Reported(0 To Graph.NodeCount), SeenKeys(0 To UBound(ContractSymbols))
                ReDim Sites(0 To Graph.NodeCount), BlockingNames(0 To Graph.NodeCount)

                For Slot As LongInt = 1 To Graph.NodeCount
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                    Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
                    If RootId < 1 OrElse RootId > UBound(RootSlots) Then _
                        FailureText = "critical-section graph root is unavailable": Exit For
                    If RootSlots(RootId) Then RootSlots(RootId) = -1 Else RootSlots(RootId) = Slot
                    With ContractNodes(RootId)
                        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso .LeftId > 0 Then
                            Writes(Slot) = CriticalSectionWrittenKey(.LeftId, WorkLeft)
                        End If
                    End With
                Next Slot

                Dim As LongInt CallSlot = CallHeads(PhaseOrdinal)
                Do While CallSlot > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
                    WorkLeft -= 1
                    Dim As LongInt NodeId = Schema27Number(Calls.Nodes(CallSlot).RowIndex, 1)
                    Dim As LongInt RootId = LockBalanceNativeRoot(NodeId)
                    If RootId = 0 OrElse RootId > UBound(RootSlots) Then _
                        FailureText = "critical-section call root is unavailable": Exit Do
                    Dim As LongInt Slot = RootSlots(RootId)
                    If Slot > 0 Then
                        Dim As String CName = CriticalSectionCName(NodeId, WorkLeft)
                        Dim As String RuntimeText = FileCallRuntime(NodeId)
                        If Len(CName) Then RecognizedCalls += 1
                        Dim As Integer Action = CriticalSectionLockAction(CName)
                        Dim As Integer IsBlocking = CriticalSectionBlocking(CName)
                        Dim As LongInt Key
                        If Action Then Key = CriticalSectionCMutexKey(NodeId, WorkLeft)
                        Select Case RuntimeText
                        Case "fb_MutexLock": Action = 1: Key = LockBalanceKey(NodeId, WorkLeft)
                        Case "fb_MutexUnlock": Action = -1: Key = LockBalanceKey(NodeId, WorkLeft)
                        Case "fb_Sleep", "fb_SleepQB", "fb_SleepEx"
                            IsBlocking = -1: CName = "Sleep"
                        End Select
                        If Action Then LockCalls += 1
                        If IsBlocking Then BlockingCalls += 1
                        If Action AndAlso Key > 0 Then KeyedLockCalls += 1
                        If (CName = "read" OrElse CName = "recv") AndAlso _
                           CriticalSectionInvalidDescriptor(NodeId, WorkLeft) Then IsBlocking = 0
                        If (CName = "read" OrElse CName = "recv") AndAlso IsBlocking Then
                            Dim As Integer NonBlockingState = _
                                CriticalSectionNonBlockingDescriptor(NodeId, _
                                    WorkLeft, FailureText)
                            If Len(FailureText) Then Exit Do
                            If NonBlockingState = 1 Then IsBlocking = 0
                        End If
                        If Action OrElse IsBlocking Then
                            Dim As LongInt LocationRow
                            If RuntimePlatformLocation(Calls, CallSlot, LocationRow, _
                                WorkLeft, FailureText) = 0 Then Exit Do
                            Dim As FormalSpanFinding Site
                            Dim As String AnchorText
                            If UnusedRoundingLocation(LocationRow, Site, AnchorText, _
                                SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, _
                                FailureText) = 0 Then Exit Do
                            If Action Then
                                If Key = 0 OrElse Actions(Slot) <> 0 Then
                                    Unknowns(Slot) = 1
                                Else
                                    Actions(Slot) = Action: Keys(Slot) = Key: Sites(Slot) = Site
                                End If
                            End If
                            If IsBlocking Then
                                If Blocking(Slot) Then Unknowns(Slot) = 1
                                Blocking(Slot) = 1: Sites(Slot) = Site
                                BlockingNames(Slot) = CName
                            End If
                        ElseIf Len(CName) = 0 Then
                            '' Lowered helper calls without an original CALL
                            '' expression are not another source-level effect.
                            '' A nested source call remains a real boundary and
                            '' ends the held-lock proof when its effect is unknown.
                            Dim As String ExternalName = SemanticCallExternalAlias( _
                                Calls, CallSlot, WorkLeft, FailureText, -1)
                            If Len(FailureText) Then Exit Do
                            Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
                            Dim As Integer HasSourceBody
                            If ProcedureId > 0 AndAlso ProcedureId <= UBound(ContractSymbols) Then _
                                HasSourceBody = Len(ContractSymbols(ProcedureId).BodySourcePath) <> 0
                            Dim As Integer HasEffectBoundary = Len(RuntimeText) <> 0 OrElse _
                                Len(ExternalName) <> 0 OrElse HasSourceBody OrElse _
                                Calls.Nodes(CallSlot).ExpressionId > 0 OrElse _
                                Calls.Nodes(CallSlot).SourceAmbiguous OrElse _
                                ContractNodes(NodeId).CallKind = "indirect"
                            If HasEffectBoundary = 0 Then
                                CallSlot = CallNext(CallSlot)
                                Continue Do
                            End If
                            Dim As Integer CallEffects = LockBalanceRuntimeEffects(RuntimeText)
                            If Len(RuntimeText) = 0 AndAlso _
                               ContractNodes(NodeId).CallKind = "direct" AndAlso _
                               ContractNodes(NodeId).LeftId = 0 AndAlso _
                               ContractNodes(NodeId).SymbolId > 0 AndAlso _
                               ContractNodes(NodeId).SymbolId <= UBound(Effects) Then _
                                CallEffects = Effects(ContractNodes(NodeId).SymbolId)
                            If (CallEffects And (LOCK_BALANCE_UNKNOWN Or _
                                LOCK_BALANCE_POINTER_WRITE Or LOCK_BALANCE_MUTEX)) Then _
                                Unknowns(Slot) = 1
                            If ContractNodes(NodeId).CallKind = "indirect" Then Unknowns(Slot) = 1
                        End If
                    End If
                    CallSlot = CallNext(CallSlot)
                Loop

                For Slot As LongInt = 1 To Graph.NodeCount
                    If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
                    WorkLeft -= 1
                    If Unknowns(Slot) Then
                        UnknownSlots += 1
                        If Actions(Slot) Then UnknownActionSlots += 1
                        If Blocking(Slot) Then UnknownBlockingSlots += 1
                    End If
                    If Actions(Slot) <= 0 OrElse Keys(Slot) < 1 OrElse _
                       Keys(Slot) > UBound(SeenKeys) OrElse SeenKeys(Keys(Slot)) Then Continue For
                    SeenKeys(Keys(Slot)) = 1
                    CriticalSectionPaths Graph, Keys(Slot), Actions(), Keys(), _
                        Unknowns(), Blocking(), Writes(), Sites(), BlockingNames(), _
                        Reported(), Pending(), PendingCount, HeldVisits, _
                        HeldBlockingVisits, WorkLeft
                Next Slot
            End If
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop

    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "critical-section traversal budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ProgressStatus = "complete-recognized-" + LTrim(Str(RecognizedCalls)) + _
        "-locks-" + LTrim(Str(LockCalls)) + "-blocking-" + _
        LTrim(Str(BlockingCalls)) + "-keyed-" + LTrim(Str(KeyedLockCalls)) + _
        "-unknown-" + LTrim(Str(UnknownSlots)) + "-unknown-action-" + _
        LTrim(Str(UnknownActionSlots)) + "-unknown-blocking-" + _
        LTrim(Str(UnknownBlockingSlots)) + _
        "-held-" + LTrim(Str(HeldVisits)) + "-held-blocking-" + _
        LTrim(Str(HeldBlockingVisits)) + "-findings-" + LTrim(Str(PendingCount))
    EmitProgress ProgressPhase, ProgressStatus, 0, 0, RootPath, "critical-section"
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, _
                .Site.ColumnNumber, CRITICAL_SECTION_RULE, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: critical-section publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                CRITICAL_SECTION_RULE, .MessageText, CRITICAL_SECTION_CATEGORY
        End With
    Next Slot
End Sub

#EndIf

'' end of fb_linter_critical_section.bi
