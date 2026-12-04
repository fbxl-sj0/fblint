' Project: fb-linter lock lifetime policies
' File: fb_linter_lock_balance_rules.bi
' Purpose: Review actual lock operations along compiler control-flow paths.
' Responsibilities: Native lock identities, unmatched exits and blocking boundaries.
' This file intentionally does NOT infer pointer aliases or external call effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LOCK_BALANCE_RULES_BI
#Define FB_LINTER_LOCK_BALANCE_RULES_BI
#Include Once "fb_linter_semantic_flow_graph.bi"

' -------------------------------------------------------------------------
' Native resource observations
' -------------------------------------------------------------------------

' Resource kinds are bit flags, so a selected body can affect both families.
Const LOCK_BALANCE_SCREEN As Integer = 1
Const LOCK_BALANCE_MUTEX As Integer = 2
Const LOCK_BALANCE_UNKNOWN As Integer = 4
Const LOCK_BALANCE_BLOCKING As Integer = 8
Const LOCK_BALANCE_POINTER_WRITE As Integer = 16
Const LOCK_BALANCE_STATE_LIMIT As LongInt = 262144
Const LOCK_BALANCE_DEPTH_LIMIT As Integer = 32

Private Function LockBalanceRuntimeEffects(ByRef RuntimeText As String) As Integer
    Select Case RuntimeText
    Case "fb_GfxLock", "fb_GfxUnlock", "fb_GfxScreen", "fb_GfxScreenQB", "fb_GfxScreenRes": Return LOCK_BALANCE_SCREEN
    Case "fb_MutexLock", "fb_MutexUnlock", "fb_MutexDestroy": Return LOCK_BALANCE_MUTEX
    Case "fb_Sleep", "fb_SleepQB", "fb_SleepEx", "fb_ThreadWait", "fb_Shell", _
         "fb_FileOpen", "fb_FileOpenEncod", "fb_FileOpenShort", "fb_FileOpenQB", "fb_FileOpenTcp", "fb_FileOpenTcpServer", _
         "fb_ConsoleInput", "fb_LineInput", "fb_LineInputWstr": Return LOCK_BALANCE_BLOCKING
    Case "fb_ThreadCreate", "fb_DylibLoad": Return LOCK_BALANCE_UNKNOWN
    Case "memset", "memcpy", "memmove", "fb_MemCopy", "fb_MemMove", "fb_MemClear": Return LOCK_BALANCE_POINTER_WRITE
    End Select
    ' Other selected FB runtimes have no lock/unlock effect contract in these
    ' families. An external or indirect call does not become trusted by name.
    If Len(RuntimeText) Then Return 0
    Return LOCK_BALANCE_UNKNOWN
End Function

Private Function LockBalanceKey(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt ValueId = MemorySemanticUnwrap(MemorySizeArgument(CallId, 0, WorkLeft), WorkLeft)
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) Then Return 0
    If ContractNodes(ValueId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt SymbolId = ContractNodes(ValueId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso (.DataTypeId And &H1E0) <> 0 Then Return SymbolId
    End With
    Return 0
End Function

Private Function LockBalanceOutputRuntime(ByRef RuntimeText As String) As Integer
    Return Left(RuntimeText, 8) = "fb_Print" OrElse Left(RuntimeText, 8) = "fb_Write" OrElse Left(RuntimeText, 9) = "fb_LPrint"
End Function

Private Function LockBalanceNativeRoot(ByVal NodeId As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt RootId = ContractNodes(NodeId).RootId
    If RootId < 1 OrElse RootId > UBound(ContractNodes) Then Return 0
    If ContractNodes(RootId).ParentId <> 0 OrElse ContractNodes(RootId).RootId <> RootId Then Return 0
    Return RootId
End Function

Private Sub LockBalanceProgress(ByRef StatusText As String, ByRef RootPath As String, _
    ByRef StageText As String)
    Dim As String PhaseText = "semantic-lock"
    EmitProgress PhaseText, StatusText, 0, 0, RootPath, StageText
End Sub

' -------------------------------------------------------------------------
' Transitive procedure effects
' -------------------------------------------------------------------------

' Summaries describe accepted bodies, including their actual selected callees.
' They are monotone effect sets, not names or guessed purity. A missing body,
' pointer write, embedded assembly or indirect target keeps effects unknown.
Private Sub LockBalanceBodyEffects(ByRef Calls As SemanticCallIndex, ByRef Flow As SemanticFlowIndex, Effects() As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByRef RootPath As String)
    Dim As String ProgressStatus, ProgressStage = "body-effects"
    ReDim Effects(0 To UBound(ContractSymbols))
    Dim As UByte Bodies()
    ReDim Bodies(0 To UBound(ContractSymbols))
    ProgressStatus = "start": LockBalanceProgress ProgressStatus, RootPath, "body-procedure-index"
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId > 0 AndAlso SymbolId <= UBound(Bodies) Then Bodies(SymbolId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, "body-procedure-index"
    For SymbolId As LongInt = 1 To UBound(Effects)
        If Bodies(SymbolId) = 0 OrElse ContractSymbols(SymbolId).BodyHasOpaqueCode Then Effects(SymbolId) = LOCK_BALANCE_UNKNOWN
    Next SymbolId
    ' A dead native CALL is still retained for source provenance. Only blocks
    ' reached by the accepted graph contribute to a procedure's effect set.
    Dim As UByte RootReachable(), NodeReachable(), Queued()
    Dim As LongInt CallerHeads(), CallerNext(), CallerOwners(), Queue()
    Dim As LongInt QueueCapacity, QueueHead, QueueTail, QueueCount, GraphPhases
    Dim As LongInt WorklistVisits
    ReDim RootReachable(0 To UBound(ContractNodes)), NodeReachable(0 To UBound(ContractNodes))
    ProgressStatus = "start": LockBalanceProgress ProgressStatus, RootPath, "body-phase-reachability"
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Schema27Number(PhaseRow, 4) = 1 Then
            Dim As SemanticFlowGraph Graph
            GraphPhases += 1
            If GraphPhases = 1 OrElse GraphPhases Mod 100 = 0 Then
                ProgressStatus = "graphs-" + LTrim(Str(GraphPhases)) + "-start"
                LockBalanceProgress ProgressStatus, RootPath, ProgressStage
            End If
            If SemanticFlowGraphBuildReachability(Flow, Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Exit Sub
            If GraphPhases = 1 OrElse GraphPhases Mod 100 = 0 Then
                ProgressStatus = "graphs-" + LTrim(Str(GraphPhases)) + "-complete-nodes-" + LTrim(Str(Graph.NodeCount))
                LockBalanceProgress ProgressStatus, RootPath, ProgressStage
            End If
            If Graph.ProcedureIdentity > 0 AndAlso Graph.ProcedureIdentity <= UBound(Effects) Then
                If Graph.HasUnknown Then
                    Effects(Graph.ProcedureIdentity) Or= LOCK_BALANCE_UNKNOWN
                Else
                    For Slot As LongInt = 1 To Graph.NodeCount
                        If Graph.Nodes(Slot).Reachable Then RootReachable(Graph.Nodes(Slot).RootIdentity) = 1
                    Next Slot
                End If
            End If
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, "body-phase-reachability"
    ProgressStatus = "start": LockBalanceProgress ProgressStatus, RootPath, "body-node-reachability"
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If NodeId Mod 1000000 = 0 Then
            ProgressStatus = "reachability-nodes-" + LTrim(Str(NodeId))
            LockBalanceProgress ProgressStatus, RootPath, ProgressStage
        End If
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
           ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        NodeReachable(NodeId) = RootReachable(LockBalanceNativeRoot(NodeId))
    Next NodeId
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, "body-node-reachability"
    ProgressStatus = "start": LockBalanceProgress ProgressStatus, RootPath, "body-pointer-effects"
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If NodeId Mod 1000000 = 0 Then
            ProgressStatus = "pointer-effect-nodes-" + LTrim(Str(NodeId))
            LockBalanceProgress ProgressStatus, RootPath, ProgressStage
        End If
        With ContractNodes(NodeId)
            If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 OrElse .OwnerId < 1 OrElse .OwnerId > UBound(Effects) Then Continue For
            If NodeReachable(NodeId) = 0 Then Continue For
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso .LeftId > 0 Then
                If (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 OrElse ContractNodes(.LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then _
                    Effects(.OwnerId) Or= LOCK_BALANCE_POINTER_WRITE
            End If
        End With
    Next NodeId
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, "body-pointer-effects"
    ReDim CallerHeads(0 To UBound(Effects)), Queued(0 To UBound(Effects))
    ReDim CallerNext(0 To Calls.NodeCount), CallerOwners(0 To Calls.NodeCount)
    QueueCapacity = Calls.NodeCount + 1
    ReDim Queue(0 To QueueCapacity - 1)
    ' Seed local runtime and unknown effects once, while recording reverse
    ' caller links for direct calls. A worklist then propagates only changed
    ' procedure summaries instead of rescanning every call until convergence.
    ProgressStatus = "start": LockBalanceProgress ProgressStatus, RootPath, "body-call-effects"
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Slot Mod 1000000 = 0 Then
            ProgressStatus = "body-calls-" + LTrim(Str(Slot))
            LockBalanceProgress ProgressStatus, RootPath, ProgressStage
        End If
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 OrElse _
               .OwnerId < 1 OrElse .OwnerId > UBound(Effects) Then Continue For
            If NodeReachable(NodeId) = 0 Then Continue For
            Dim As String RuntimeText = FileCallRuntime(NodeId)
            Dim As Integer CallEffects = LockBalanceRuntimeEffects(RuntimeText)
            If Len(RuntimeText) = 0 AndAlso .CallKind = "direct" AndAlso .LeftId = 0 AndAlso .SymbolId > 0 AndAlso .SymbolId <= UBound(Effects) Then
                If ContractSymbols(.SymbolId).StatusFlags And &H80000 Then
                    CallEffects = 0 ' Native CANBECLONED contract.
                Else
                    CallEffects = 0
                    CallerOwners(Slot) = .OwnerId
                    CallerNext(Slot) = CallerHeads(.SymbolId)
                    CallerHeads(.SymbolId) = Slot
                End If
            End If
            Effects(.OwnerId) Or= CallEffects
        End With
    Next Slot
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, "body-call-effects"
    QueueCapacity = Calls.NodeCount + 1
    ProgressStatus = "start": LockBalanceProgress ProgressStatus, RootPath, "body-effect-worklist"
    For SymbolId As LongInt = 1 To UBound(Effects)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If CallerHeads(SymbolId) = 0 OrElse Effects(SymbolId) = 0 Then Continue For
        Queue(QueueTail) = SymbolId
        QueueTail += 1: If QueueTail >= QueueCapacity Then QueueTail = 0
        QueueCount += 1: Queued(SymbolId) = 1
    Next SymbolId
    Do While QueueCount > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        Dim As LongInt CalleeId = Queue(QueueHead), CallSlot = CallerHeads(CalleeId)
        QueueHead += 1: If QueueHead >= QueueCapacity Then QueueHead = 0
        QueueCount -= 1: Queued(CalleeId) = 0
        WorklistVisits += 1
        If WorklistVisits Mod 1000000 = 0 Then
            ProgressStatus = "body-worklist-" + LTrim(Str(WorklistVisits))
            LockBalanceProgress ProgressStatus, RootPath, ProgressStage
        End If
        Do While CallSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
            Dim As LongInt CallerId = CallerOwners(CallSlot)
            Dim As Integer Combined = Effects(CallerId) Or Effects(CalleeId)
            If Combined <> Effects(CallerId) Then
                Effects(CallerId) = Combined
                If CallerHeads(CallerId) > 0 AndAlso Queued(CallerId) = 0 Then
                    If QueueCount >= QueueCapacity Then
                        WorkLeft = -1: FailureText = "lock body effect worklist exceeded its queue bound": Exit Sub
                    End If
                    Queue(QueueTail) = CallerId
                    QueueTail += 1: If QueueTail >= QueueCapacity Then QueueTail = 0
                    QueueCount += 1: Queued(CallerId) = 1
                End If
            End If
            CallSlot = CallerNext(CallSlot)
        Loop
    Loop
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, "body-effect-worklist"
End Sub

' -------------------------------------------------------------------------
' Control-flow states and staged findings
' -------------------------------------------------------------------------

Private Sub LockBalanceStage(ByRef Site As FormalSpanFinding, ByVal Kind As Integer, ByVal Blocking As Integer, _
    ByVal ModeChange As Integer, Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt)
    If Blocking Then
        If RuleIsEnabled("FBL-PAIR-002", "pair") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL-PAIR-002", _
            "Selected blocking operation or indirect callback is reached while a compiler-tracked mutex remains held.", WorkLeft
        Exit Sub
    End If
    If Kind = LOCK_BALANCE_MUTEX Then
        If RuleIsEnabled("FBL-PAIR-001", "pair") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL-PAIR-001", _
            "A compiler control-flow path leaves an unmatched mutex operation; balance the path or document an explicit ownership handoff.", WorkLeft
        If RuleIsEnabled("FBL712", "threads") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL712", _
            "Compiler-selected mutex operations are unbalanced on a reachable control-flow path.", WorkLeft
    Else
        If RuleIsEnabled("FBL-PAIR-004", "pair") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL-PAIR-004", _
            "A compiler control-flow path leaves a screen lock unmatched or changes the graphics mode while locked.", WorkLeft
        If ModeChange Then Exit Sub
        If RuleIsEnabled("FBL319", "resources") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL319", _
            "Compiler-selected ScreenLock and ScreenUnlock are unbalanced on a reachable control-flow path in this routine.", WorkLeft
        If RuleIsEnabled("FBL732", "graphics") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL732", _
            "Compiler-selected screen locking is unbalanced on a reachable control-flow path.", WorkLeft
    End If
End Sub

' Slot/depth states retain nesting and joins instead of using one lexical
' counter for a whole file. Unknown effects end that path. Another pointer
' binding may alias this mutex, so its unlock is not proof of either release
' or non-release. Depth above the finite budget also becomes unknown.
Private Sub LockBalancePaths(ByRef Graph As SemanticFlowGraph, ByVal Kind As Integer, ByVal Key As LongInt, _
    ByVal AcquisitionSlot As LongInt, Actions() As Integer, Keys() As LongInt, CallsByBlock() As Integer, _
    Unknowns() As Integer, Blocks() As Integer, Changes() As Integer, Writes() As LongInt, Sites() As FormalSpanFinding, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef RootPath As String, ByRef ProgressTag As String)
    Dim As Integer DepthLimit = LOCK_BALANCE_DEPTH_LIMIT
    If Graph.NodeCount > LOCK_BALANCE_STATE_LIMIT \ (DepthLimit + 1) Then DepthLimit = LOCK_BALANCE_STATE_LIMIT \ Graph.NodeCount - 1
    If DepthLimit < 1 Then WorkLeft = -1: Exit Sub
    Dim As LongInt Capacity = Graph.NodeCount * (DepthLimit + 1), Queue(), Count = 1, Position
    Dim As LongInt WorkAtStart = WorkLeft, NextProgressWork = 1000000
    Dim As String ProgressStatus
    Dim As UByte Seen()
    ReDim Queue(0 To Capacity - 1), Seen(0 To Capacity - 1)
    ' Start at entry so unmatched unlocks and branches skipping acquisition
    ' are checked too. AcquisitionSlot selects the reporting anchor for exits.
    Queue(0) = 0: Seen(0) = 1
    Do While Position < Count
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        Dim As LongInt StateId = Queue(Position), Slot = StateId \ (DepthLimit + 1) + 1
        Dim As Integer Depth = StateId Mod (DepthLimit + 1)
        Position += 1
        If WorkAtStart - WorkLeft >= NextProgressWork Then
            ProgressStatus = "states-" + LTrim(Str(Position))
            LockBalanceProgress ProgressStatus, RootPath, ProgressTag
            NextProgressWork += 1000000
        End If
        If Graph.Nodes(Slot).Reachable = 0 OrElse Graph.Nodes(Slot).HasUnknown Then Continue Do
        Dim As Integer Action = Actions(Slot)
        If Kind = LOCK_BALANCE_MUTEX AndAlso Depth > 0 AndAlso (Writes(Slot) = Key OrElse Writes(Slot) = -1) Then Continue Do
        If Kind = LOCK_BALANCE_MUTEX AndAlso Depth > 0 AndAlso Blocks(Slot) Then _
            LockBalanceStage Sites(Slot), Kind, -1, 0, Pending(), PendingCount, WorkLeft
        If Kind = LOCK_BALANCE_SCREEN AndAlso Depth > 0 AndAlso Changes(Slot) Then
            LockBalanceStage Sites(Slot), Kind, 0, -1, Pending(), PendingCount, WorkLeft
            Continue Do
        End If
        If Unknowns(Slot) And Kind Then Continue Do
        If CallsByBlock(Slot) = Kind Then
            If Kind = LOCK_BALANCE_MUTEX AndAlso Keys(Slot) <> Key Then Continue Do
            If Action > 0 Then
                If Depth = DepthLimit Then Continue Do
                Depth += 1
            ElseIf Action < 0 Then
                If Depth = 0 Then
                    LockBalanceStage Sites(Slot), Kind, 0, 0, Pending(), PendingCount, WorkLeft
                Else
                    Depth -= 1
                End If
            End If
        End If
        Dim As LongInt EdgeSlot = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
            If WorkAtStart - WorkLeft >= NextProgressWork Then
                ProgressStatus = "states-" + LTrim(Str(Position))
                LockBalanceProgress ProgressStatus, RootPath, ProgressTag
                NextProgressWork += 1000000
            End If
            With Graph.Edges(EdgeSlot)
                If .TargetSlot = 0 Then
                    If Depth > 0 Then LockBalanceStage Sites(AcquisitionSlot), Kind, 0, 0, Pending(), PendingCount, WorkLeft
                Else
                    Dim As LongInt NextState = (.TargetSlot - 1) * (DepthLimit + 1) + Depth
                    If Seen(NextState) = 0 Then
                        If Count >= Capacity Then WorkLeft = -1: Exit Sub
                        Seen(NextState) = 1: Queue(Count) = NextState: Count += 1
                    End If
                End If
                EdgeSlot = .NextSuccessor
            End With
        Loop
    Loop
    ProgressStatus = "complete-states-" + LTrim(Str(Position))
    LockBalanceProgress ProgressStatus, RootPath, ProgressTag
End Sub

' -------------------------------------------------------------------------
' Rule orchestration and publication
' -------------------------------------------------------------------------

Sub RunSemanticLockBalanceChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticLockBalanceRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then RecordAnalysisFailure "fb-linter: lock policies require complete compiler control flow for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = SEMANTIC_FLOW_WORK_LIMIT, ByteCount, WorkAfterBodyEffects
    Dim As String FailureText, FailureStage = "body effects", SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, ReportPhaseProgress
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex Flow
    Dim As String ProgressStatus = "start", ProgressStage = "lock-balance"
    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    ProgressStatus = "start": ProgressStage = "semantic-indexes"
    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse SemanticFlowIndexBuild(Flow, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    Dim As Integer Effects()
    FailureStage = "body effects"
    ProgressStatus = "start": ProgressStage = "body-effects"
    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    LockBalanceBodyEffects Calls, Flow, Effects(), WorkLeft, FailureText, RootPath
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    WorkAfterBodyEffects = WorkLeft
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "lock body effects traversal budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ' Phase graphs are only useful when a reachable body can affect a tracked lock.
    Dim As Integer HasLockEffects
    For SymbolId As LongInt = 1 To UBound(Effects)
        If Effects(SymbolId) And (LOCK_BALANCE_SCREEN Or LOCK_BALANCE_MUTEX) Then
            HasLockEffects = -1
            Exit For
        End If
    Next SymbolId
    If HasLockEffects = 0 Then
        ProgressStatus = "complete": ProgressStage = "lock-balance"
        LockBalanceProgress ProgressStatus, RootPath, ProgressStage
        Exit Sub
    End If
    Dim As LongInt PhaseCount = Schema27Count("PH")
    Dim As Long PhaseOrdinals()
    Dim As LongInt CallHeads(), CallTails(), CallNext()
    ' Group calls by the compiler phase once. Scanning the global call index
    ' inside every phase made this pass proportional to phases times calls.
    ReDim PhaseOrdinals(0 To Schema27RowCount)
    ReDim CallHeads(0 To PhaseCount), CallTails(0 To PhaseCount), CallNext(0 To Calls.NodeCount)
    ProgressStatus = "start": ProgressStage = "call-phase-index"
    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    Dim As LongInt PhaseOrdinal, PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        PhaseOrdinal += 1
        If PhaseRow < 1 OrElse PhaseRow > UBound(PhaseOrdinals) OrElse _
           PhaseOrdinal > PhaseCount Then
            FailureText = "lock phase index is out of range"
            Exit Do
        End If
        PhaseOrdinals(PhaseRow) = PhaseOrdinal
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    If PhaseOrdinal <> PhaseCount AndAlso WorkLeft >= 0 Then _
        FailureText = "lock phase index is incomplete"
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "lock phase index traversal budget exceeded"
    FailureStage = "call phase index"
    For Slot As LongInt = 1 To Calls.NodeCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Slot Mod 1000000 = 0 Then
            ProgressStatus = "calls-" + LTrim(Str(Slot))
            LockBalanceProgress ProgressStatus, RootPath, ProgressStage
        End If
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        Dim As LongInt CallPhaseRow = MemorySemanticPhase(NodeId)
        If CallPhaseRow = 0 Then Continue For
        If CallPhaseRow < 1 OrElse CallPhaseRow > UBound(PhaseOrdinals) OrElse _
           PhaseOrdinals(CallPhaseRow) < 1 Then
            FailureText = "lock call phase relationship is out of range"
            Exit For
        End If
        Dim As LongInt PhaseIndex = PhaseOrdinals(CallPhaseRow)
        If CallHeads(PhaseIndex) = 0 Then
            CallHeads(PhaseIndex) = Slot
        Else
            CallNext(CallTails(PhaseIndex)) = Slot
        End If
        CallTails(PhaseIndex) = Slot
    Next Slot
    ProgressStatus = "complete": LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    PhaseOrdinal = 0: PhaseRow = Schema27First("PH")
    ReDim Pending(0 To 31)
    FailureStage = "phase graph analysis"
    Do While PhaseRow > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        PhaseOrdinal += 1
        ReportPhaseProgress = (PhaseOrdinal = 1 OrElse PhaseOrdinal Mod 100 = 0)
        If Schema27Number(PhaseRow, 4) = 1 Then
            If PhaseOrdinal > PhaseCount Then
                FailureText = "lock phase index is out of range"
                Exit Do
            End If
            FailureStage = "phase " + LTrim(Str(PhaseOrdinal)) + " graph build"
            ProgressStage = "phase-" + LTrim(Str(PhaseOrdinal)) + "-graph"
            If ReportPhaseProgress Then
                ProgressStatus = "start"
                LockBalanceProgress ProgressStatus, RootPath, ProgressStage
            End If
            Dim As LongInt PhaseWorkStart = WorkLeft
            Dim As SemanticFlowGraph Graph
            ' Lock balance paths consume accepted reachability and ordered
            ' successors. Dominators and cycle components are not part of this
            ' proof, so avoid rebuilding those unrelated graph summaries here.
            If SemanticFlowGraphBuildReachability(Flow, Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Exit Do
            If ReportPhaseProgress Then
                ProgressStatus = "complete-nodes-" + LTrim(Str(Graph.NodeCount))
                LockBalanceProgress ProgressStatus, RootPath, ProgressStage
            End If
            If Graph.NodeCount > 0 AndAlso Graph.HasUnknown = 0 Then
                Dim As Integer Actions(), Kinds(), Unknowns(), Blocking(), Changes(), RootCallbacks(), UnknownCalls()
                Dim As LongInt Keys(), Writes()
                Dim As FormalSpanFinding Sites()
                ReDim Actions(0 To Graph.NodeCount), Kinds(0 To Graph.NodeCount), Unknowns(0 To Graph.NodeCount)
                ReDim Blocking(0 To Graph.NodeCount), Changes(0 To Graph.NodeCount), Keys(0 To Graph.NodeCount), Writes(0 To Graph.NodeCount), Sites(0 To Graph.NodeCount)
                ReDim RootCallbacks(0 To Graph.NodeCount), UnknownCalls(0 To Graph.NodeCount)
                Dim As LongInt RootSlots()
                ReDim RootSlots(0 To UBound(ContractNodes))
                Dim As UByte SeenMutex()
                Dim As LongInt FirstMutexAcquisition()
                Dim As LongInt FirstScreenAcquisition
                Dim As Integer SeenScreen
                ReDim SeenMutex(0 To UBound(ContractSymbols))
                ReDim FirstMutexAcquisition(0 To UBound(ContractSymbols))
                FailureStage = "phase " + LTrim(Str(PhaseOrdinal)) + " root indexing"
                ProgressStage = "phase-" + LTrim(Str(PhaseOrdinal)) + "-roots"
                If ReportPhaseProgress Then
                    ProgressStatus = "start"
                    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                End If
                For Slot As LongInt = 1 To Graph.NodeCount
                    If Slot Mod 1000000 = 0 Then
                        ProgressStatus = "nodes-" + LTrim(Str(Slot))
                        LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                    End If
                    Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
                    If RootId < 1 OrElse RootId > UBound(RootSlots) Then FailureText = "lock graph root is unavailable": Exit For
                    If RootSlots(RootId) Then RootSlots(RootId) = -1 Else RootSlots(RootId) = Slot
                    With ContractNodes(RootId)
                        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso .LeftId > 0 AndAlso (ContractNodes(.LeftId).DataTypeId And &H1E0) Then
                            Writes(Slot) = MemorySemanticVariable(.LeftId, WorkLeft)
                            If Writes(Slot) = 0 Then Writes(Slot) = -1
                        End If
                    End With
                Next Slot
                If WorkLeft < 0 OrElse Len(FailureText) Then
                    If Len(FailureText) = 0 Then FailureText = "lock phase " + LTrim(Str(PhaseOrdinal)) + _
                        " root indexing traversal budget exceeded (after-body=" + _
                        LTrim(Str(WorkAfterBodyEffects)) + ", phase-start=" + LTrim(Str(PhaseWorkStart)) + _
                        ", graph-nodes=" + LTrim(Str(Graph.NodeCount)) + ")"
                    Exit Do
                End If
                If ReportPhaseProgress Then
                    ProgressStatus = "complete-nodes-" + LTrim(Str(Graph.NodeCount))
                    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                End If
                Dim As LongInt CallSlot = CallHeads(PhaseOrdinal)
                FailureStage = "phase " + LTrim(Str(PhaseOrdinal)) + " call indexing"
                ProgressStage = "phase-" + LTrim(Str(PhaseOrdinal)) + "-calls"
                If ReportPhaseProgress Then
                    ProgressStatus = "start"
                    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                End If
                Dim As LongInt CallsIndexed
                Do While CallSlot > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    CallsIndexed += 1
                    If CallsIndexed Mod 1000000 = 0 Then
                        ProgressStatus = "calls-" + LTrim(Str(CallsIndexed))
                        LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                    End If
                    Dim As LongInt NodeId = Schema27Number(Calls.Nodes(CallSlot).RowIndex, 1)
                    Do
                        With ContractNodes(NodeId)
                            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Exit Do
                            Dim As LongInt RootId = LockBalanceNativeRoot(NodeId), Slot
                            If RootId = 0 Then FailureText = "lock call root is unavailable": Exit Do
                            If RootId > UBound(RootSlots) Then FailureText = "lock call root is out of range": Exit Do
                            Slot = RootSlots(RootId)
                            If Slot < 1 Then Exit Do
                            Dim As String RuntimeText = FileCallRuntime(NodeId)
                            Dim As Integer CallEffects = LockBalanceRuntimeEffects(RuntimeText)
                            If Len(RuntimeText) = 0 AndAlso .CallKind = "direct" AndAlso .LeftId = 0 AndAlso .SymbolId > 0 AndAlso .SymbolId <= UBound(Effects) Then CallEffects = Effects(.SymbolId)
                            If (CallEffects And LOCK_BALANCE_UNKNOWN) Then
                                Unknowns(Slot) Or= LOCK_BALANCE_SCREEN Or LOCK_BALANCE_MUTEX
                                UnknownCalls(Slot) += 1
                            End If
                            If .CallKind = "indirect" AndAlso NodeId = Graph.Nodes(Slot).RootIdentity Then RootCallbacks(Slot) = -1
                            If (CallEffects And LOCK_BALANCE_POINTER_WRITE) Then Unknowns(Slot) Or= LOCK_BALANCE_MUTEX
                            Dim As Integer IsBlocking = (CallEffects And LOCK_BALANCE_BLOCKING) <> 0 OrElse .CallKind = "indirect"
                            Dim As Integer Kind, Action, Change
                            Select Case RuntimeText
                            Case "fb_GfxLock": Kind = LOCK_BALANCE_SCREEN: Action = 1
                            Case "fb_GfxUnlock": Kind = LOCK_BALANCE_SCREEN: Action = -1
                            Case "fb_MutexLock": Kind = LOCK_BALANCE_MUTEX: Action = 1
                            Case "fb_MutexUnlock": Kind = LOCK_BALANCE_MUTEX: Action = -1
                            Case "fb_GfxScreen", "fb_GfxScreenQB", "fb_GfxScreenRes": Change = -1
                            Case "fb_MutexDestroy": Unknowns(Slot) Or= LOCK_BALANCE_MUTEX
                            Case Else
                                Unknowns(Slot) Or= CallEffects And (LOCK_BALANCE_SCREEN Or LOCK_BALANCE_MUTEX)
                            End Select
                            If Kind Or IsBlocking Or Change Then
                                Dim As LongInt LocationRow
                                If RuntimePlatformLocation(Calls, CallSlot, LocationRow, WorkLeft, FailureText) = 0 Then Exit Do
                                Dim As FormalSpanFinding Site
                                Dim As String AnchorText
                                If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                                If Kind Then
                                    ' Several resource effects in one unsplit native
                                    ' expression have no ordered block contract here.
                                    If Kinds(Slot) Then Unknowns(Slot) Or= Kind Else Sites(Slot) = Site
                                    Kinds(Slot) = Kind: Actions(Slot) = Action
                                    If Kind = LOCK_BALANCE_MUTEX Then Keys(Slot) = LockBalanceKey(NodeId, WorkLeft)
                                    If Kind = LOCK_BALANCE_MUTEX AndAlso Keys(Slot) = 0 Then Unknowns(Slot) Or= LOCK_BALANCE_MUTEX
                                Else
                                    Sites(Slot) = Site
                                End If
                                If IsBlocking Then Blocking(Slot) = -1
                                If Change Then Changes(Slot) = -1
                            End If
                        End With
                    ' Each call-index entry is one call node. Keep the inner
                    ' scope single-pass so a valid node cannot repeat forever.
                    Exit Do
                    Loop
                    If WorkLeft < 0 OrElse Len(FailureText) Then Exit Do
                    CallSlot = CallNext(CallSlot)
                Loop
                If WorkLeft < 0 OrElse Len(FailureText) Then
                    If Len(FailureText) = 0 Then FailureText = "lock phase " + LTrim(Str(PhaseOrdinal)) + _
                        " call indexing traversal budget exceeded (after-body=" + _
                        LTrim(Str(WorkAfterBodyEffects)) + ", phase-start=" + LTrim(Str(PhaseWorkStart)) + _
                        ", graph-nodes=" + LTrim(Str(Graph.NodeCount)) + ")"
                    Exit Do
                End If
                If ReportPhaseProgress Then
                    ProgressStatus = "complete-calls-" + LTrim(Str(CallsIndexed))
                    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                End If
                ProgressStage = "phase-" + LTrim(Str(PhaseOrdinal)) + "-callback-index"
                If ReportPhaseProgress Then
                    ProgressStatus = "start"
                    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                End If
                For Slot As LongInt = 1 To Graph.NodeCount
                    If Slot Mod 1000000 = 0 Then
                        ProgressStatus = "nodes-" + LTrim(Str(Slot))
                        LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                    End If
                    ' Argument evaluation with unknown effects can release a
                    ' mutex before the outer blocking call is invoked.
                    ' The callback boundary itself is reached before its
                    ' unknown body runs. Unknown argument calls can still
                    ' release the lock before that boundary, so retain only
                    ' an isolated root callback with no such argument effect.
                    If Unknowns(Slot) And LOCK_BALANCE_MUTEX Then
                        If RootCallbacks(Slot) = 0 OrElse UnknownCalls(Slot) <> 1 Then Blocking(Slot) = 0
                    End If
                    If Kinds(Slot) = LOCK_BALANCE_SCREEN AndAlso Actions(Slot) > 0 AndAlso _
                       FirstScreenAcquisition = 0 Then FirstScreenAcquisition = Slot
                    If Kinds(Slot) = LOCK_BALANCE_MUTEX AndAlso Actions(Slot) > 0 AndAlso _
                       Keys(Slot) > 0 AndAlso Keys(Slot) <= UBound(FirstMutexAcquisition) AndAlso _
                       FirstMutexAcquisition(Keys(Slot)) = 0 Then FirstMutexAcquisition(Keys(Slot)) = Slot
                Next Slot
                If ReportPhaseProgress Then
                    ProgressStatus = "complete-nodes-" + LTrim(Str(Graph.NodeCount))
                    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                End If
                FailureStage = "phase " + LTrim(Str(PhaseOrdinal)) + " lock-site scanning"
                ProgressStage = "phase-" + LTrim(Str(PhaseOrdinal)) + "-sites"
                If ReportPhaseProgress Then
                    ProgressStatus = "start"
                    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                End If
                Dim As LongInt WorkAtLockScan = WorkLeft
                Dim As LongInt SlotsScanned
                For Slot As LongInt = 1 To Graph.NodeCount
                    SlotsScanned += 1
                    If SlotsScanned Mod 1000000 = 0 Then
                        ProgressStatus = "nodes-" + LTrim(Str(SlotsScanned))
                        LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                    End If
                    If Kinds(Slot) = 0 OrElse (Kinds(Slot) = LOCK_BALANCE_MUTEX AndAlso Keys(Slot) = 0) Then Continue For
                    If CompilerPolicySdkSource(Sites(Slot).Path) Then Continue For
                    WorkLeft -= 1
                    If WorkLeft < 0 Then
                        FailureText = "lock phase " + LTrim(Str(PhaseOrdinal)) + _
                            " lock-site scanning traversal budget exceeded (after-body=" + _
                            LTrim(Str(WorkAfterBodyEffects)) + ", phase-start=" + LTrim(Str(PhaseWorkStart)) + _
                            ", before-scan=" + LTrim(Str(WorkAtLockScan)) + _
                            ", graph-nodes=" + LTrim(Str(Graph.NodeCount)) + ", slot=" + LTrim(Str(Slot)) + ")"
                        Exit For
                    End If
                    If Len(FailureText) Then Exit For
                    Dim As Integer AlreadyChecked
                    If Kinds(Slot) = LOCK_BALANCE_SCREEN Then
                        AlreadyChecked = SeenScreen
                        SeenScreen = -1
                    ElseIf Keys(Slot) <= UBound(SeenMutex) Then
                        AlreadyChecked = SeenMutex(Keys(Slot))
                        SeenMutex(Keys(Slot)) = 1
                    End If
                    If AlreadyChecked = 0 Then
                        Dim As LongInt AcquisitionSlot = Slot
                        If Kinds(Slot) = LOCK_BALANCE_SCREEN AndAlso FirstScreenAcquisition > 0 Then _
                            AcquisitionSlot = FirstScreenAcquisition
                        If Kinds(Slot) = LOCK_BALANCE_MUTEX AndAlso Keys(Slot) <= UBound(FirstMutexAcquisition) AndAlso _
                           FirstMutexAcquisition(Keys(Slot)) > 0 Then AcquisitionSlot = FirstMutexAcquisition(Keys(Slot))
                        FailureStage = "phase " + LTrim(Str(PhaseOrdinal)) + _
                            " lock-path state traversal"
                        ProgressStage = "phase-" + LTrim(Str(PhaseOrdinal)) + "-paths-slot-" + LTrim(Str(Slot))
                        LockBalancePaths Graph, Kinds(Slot), Keys(Slot), AcquisitionSlot, Actions(), Keys(), Kinds(), Unknowns(), Blocking(), Changes(), Writes(), Sites(), Pending(), PendingCount, WorkLeft, RootPath, ProgressStage
                    End If
                Next Slot
                If ReportPhaseProgress Then
                    ProgressStatus = "complete-nodes-" + LTrim(Str(SlotsScanned))
                    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
                End If
            End If
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "lock " + FailureStage + " traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ProgressStatus = "complete": ProgressStage = "lock-balance"
    LockBalanceProgress ProgressStatus, RootPath, ProgressStage
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: lock publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = "pair"
            If .RuleId = "FBL319" Then CategoryText = "resources"
            If .RuleId = "FBL712" Then CategoryText = "threads"
            If .RuleId = "FBL732" Then CategoryText = "graphics"
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_lock_balance_rules.bi
