' Project: fb-linter thread access policies
' File: fb_linter_thread_access_rules.bi
' Purpose: Review Shared accesses in compiler-selected thread entry bodies.
' Responsibilities: Direct callback reachability, unlocked paths and header notes.
' This file intentionally does NOT infer callback values or variable lock ownership.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_THREAD_ACCESS_RULES_BI
#Define FB_LINTER_THREAD_ACCESS_RULES_BI

Private Function ThreadAccessRoot(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt Visits
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractNodes) Then WorkLeft = -1: Return 0
        If ContractNodes(NodeId).ParentId = 0 Then Return NodeId
        NodeId = ContractNodes(NodeId).ParentId
    Loop
    Return 0
End Function

Private Function ThreadAccessCallback(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt NodeId = MemorySizeArgument(CallId, 0, WorkLeft)
    For Visit As Integer = 1 To 16
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
                If ContractSymbols(.SymbolId).ClassId = 3 AndAlso ContractSymbols(.SymbolId).OriginText = "source" Then Return .SymbolId
                Return 0
            End If
            ' Native address-of and type adaptation retain the selected PROC.
            ' A stored function pointer is not a statically selected callback.
            If .ClassId <> 23 AndAlso .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then Return 0
            NodeId = .LeftId
        End With
    Next Visit
    Return 0
End Function

Private Function ThreadAccessShared(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt OwnerId
    If SharedStateMutable(ContractNodes(NodeId).SymbolId, OwnerId) = 0 Then Return 0
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId, Visits
    Do While ParentId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractNodes) Then WorkLeft = -1: Return 0
        With ContractNodes(ParentId)
            ' Taking an address is not itself a load or store. Mutex API
            ' handle arguments also do not identify the storage being guarded.
            If .ClassId = 23 Then Return 0
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As String RuntimeText = FileCallRuntime(ParentId)
                If Left(RuntimeText, 8) = "fb_Mutex" Then Return 0
            End If
            ParentId = .ParentId
        End With
    Loop
    Return -1
End Function

' One known mutex identity is tracked on a path. A second identity, pointer
' mutation or an unknown callee ends the proof rather than pretending that
' any unlock releases any lock. Nested acquisition uses the same finite
' depth budget as the balance rules. This is structural review, not proof
' that a particular mutex protects a particular Shared variable.
Private Sub ThreadAccessPaths(ByRef Graph As SemanticFlowGraph, Actions() As Integer, Keys() As LongInt, _
    Unknowns() As Integer, Writes() As LongInt, Accesses() As UByte, Callees() As LongInt, _
    Unlocked() As UByte, Entries() As UByte, ByRef Changed As Integer, ByRef WorkLeft As LongInt)
    Dim As LongInt UniqueKeys(), KeyCount
    ReDim UniqueKeys(0 To Graph.NodeCount)
    For Slot As LongInt = 1 To Graph.NodeCount
        If Actions(Slot) <= 0 OrElse Keys(Slot) = 0 Then Continue For
        Dim As Integer Found
        For KeySlot As LongInt = 1 To KeyCount
            If UniqueKeys(KeySlot) = Keys(Slot) Then Found = -1: Exit For
        Next KeySlot
        If Found = 0 Then KeyCount += 1: UniqueKeys(KeyCount) = Keys(Slot)
    Next Slot
    Dim As LongInt DepthLimit = LOCK_BALANCE_DEPTH_LIMIT, StatesPerNode = 1
    If KeyCount Then
        DepthLimit = (LOCK_BALANCE_STATE_LIMIT \ Graph.NodeCount - 1) \ KeyCount
        If DepthLimit > LOCK_BALANCE_DEPTH_LIMIT Then DepthLimit = LOCK_BALANCE_DEPTH_LIMIT
        If DepthLimit < 1 Then WorkLeft = -1: Exit Sub
        StatesPerNode += KeyCount * DepthLimit
    End If
    If Graph.NodeCount > LOCK_BALANCE_STATE_LIMIT \ StatesPerNode Then WorkLeft = -1: Exit Sub
    Dim As LongInt Capacity = Graph.NodeCount * StatesPerNode, Queue(), Count = 1, Position
    Dim As UByte Seen()
    ReDim Queue(0 To Capacity - 1), Seen(0 To Capacity - 1)
    Seen(0) = 1
    Do While Position < Count
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        Dim As LongInt StateId = Queue(Position), Slot = StateId \ StatesPerNode + 1
        Dim As LongInt Resource = StateId Mod StatesPerNode, KeySlot, Depth
        Position += 1
        If Resource Then KeySlot = (Resource - 1) \ DepthLimit + 1: Depth = (Resource - 1) Mod DepthLimit + 1
        If Graph.Nodes(Slot).Reachable = 0 OrElse Graph.Nodes(Slot).HasUnknown Then Continue Do
        If Depth AndAlso (Writes(Slot) = -1 OrElse Writes(Slot) = UniqueKeys(KeySlot)) Then Continue Do
        ' A direct statement call is entered before its body effects. Only
        ' unheld entries are propagated; held callers do not produce a guessed
        ' unheld callee context. Unknown argument evaluation is excluded below.
        If Depth = 0 AndAlso Callees(Slot) > 0 Then
            If Entries(Callees(Slot)) = 0 Then Entries(Callees(Slot)) = 1: Changed = -1
        End If
        If Unknowns(Slot) Then Continue Do
        If Depth = 0 AndAlso Accesses(Slot) Then Unlocked(Slot) = 1
        If Actions(Slot) Then
            If Keys(Slot) = 0 Then Continue Do
            If Depth Then
                If Keys(Slot) <> UniqueKeys(KeySlot) Then Continue Do
            Else
                For Candidate As LongInt = 1 To KeyCount
                    If UniqueKeys(Candidate) = Keys(Slot) Then KeySlot = Candidate: Exit For
                Next Candidate
            End If
            If Actions(Slot) > 0 Then
                If Depth >= DepthLimit Then Continue Do
                Depth += 1
            Else
                If Depth = 0 Then Continue Do
                Depth -= 1
            End If
        End If
        Resource = 0
        If Depth Then Resource = (KeySlot - 1) * DepthLimit + Depth
        Dim As LongInt EdgeSlot = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
            With Graph.Edges(EdgeSlot)
                If .TargetSlot > 0 Then
                    Dim As LongInt NextState = (.TargetSlot - 1) * StatesPerNode + Resource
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

Sub RunSemanticThreadAccessChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticThreadAccessRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    Dim As LongInt WorkLeft = SEMANTIC_FLOW_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex Flow
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ' Thread-access analysis cannot report anything without a thread entry.
    ' Avoid building every procedure graph for compiler modules that do not
    ' call the runtime thread-creation entry point.
    Dim As Integer HasThreadCreate = 0
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then
            RecordAnalysisFailure "fb-linter: thread-access call prefilter budget exceeded for " + RootPath: Exit Sub
        End If
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If FileCallRuntime(NodeId) = "fb_ThreadCreate" Then HasThreadCreate = -1: Exit For
    Next Slot
    If HasThreadCreate = 0 Then Exit Sub
    If SemanticFlowIndexBuild(Flow, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte ReachableRoots(), Threaded(), Entries(), Reported(), Completed()
    Dim As LongInt Roots(), ProcedurePhases()
    ReDim ReachableRoots(0 To UBound(ContractNodes)), Roots(0 To UBound(ContractNodes))
    ReDim Threaded(0 To UBound(ContractSymbols)), Entries(0 To UBound(ContractSymbols)), ProcedurePhases(0 To UBound(ContractSymbols))
    ReDim Completed(0 To UBound(ContractSymbols)), Reported(0 To UBound(ContractNodes))
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Number(PhaseRow, 4) = 1 Then
            Dim As SemanticFlowGraph Graph
            If SemanticFlowGraphBuild(Flow, Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Exit Do
            If Graph.HasUnknown = 0 AndAlso Graph.ProcedureIdentity > 0 Then
                ProcedurePhases(Graph.ProcedureIdentity) = PhaseRow
                For Slot As LongInt = 1 To Graph.NodeCount
                    If Graph.Nodes(Slot).Reachable Then ReachableRoots(Graph.Nodes(Slot).RootIdentity) = 1
                Next Slot
            End If
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Schema27Number(MemorySemanticPhase(NodeId), 4) = 1 Then Roots(NodeId) = ThreadAccessRoot(NodeId, WorkLeft)
    Next NodeId
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If Roots(NodeId) = 0 OrElse ReachableRoots(Roots(NodeId)) = 0 Then Continue For
        If FileCallRuntime(NodeId) <> "fb_ThreadCreate" Then Continue For
        Dim As LongInt CallbackId = ThreadAccessCallback(NodeId, WorkLeft)
        If CallbackId Then Threaded(CallbackId) = 1: Entries(CallbackId) = 1
    Next Slot
    Dim As Integer Changed = -1
    Do While Changed AndAlso WorkLeft >= 0
        Changed = 0
        For Slot As LongInt = 1 To Calls.NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
            If Roots(NodeId) = 0 OrElse ReachableRoots(Roots(NodeId)) = 0 Then Continue For
            With ContractNodes(NodeId)
                If .OwnerId < 1 OrElse Threaded(.OwnerId) = 0 OrElse .CallKind <> "direct" OrElse .LeftId <> 0 OrElse _
                   .SymbolId < 1 OrElse .SymbolId > UBound(Threaded) OrElse ContractSymbols(.SymbolId).OriginText <> "source" Then Continue For
                If Threaded(.SymbolId) = 0 Then Threaded(.SymbolId) = 1: Changed = -1
            End With
        Next Slot
    Loop
    Dim As Integer Effects()
    LockBalanceBodyEffects Calls, Flow, Effects(), WorkLeft, FailureText, RootPath
    Dim As String Headers(0 To FORMAL_SPAN_FILE_LIMIT)
    For Slot As Integer = 1 To FileCount
        Dim As String FilePath = Schema27Value(VerifiedFiles(Slot), 2)
        If FileDocumentationHeader(FilePath, WorkLeft, Headers(Slot), FailureText) = 0 Then Exit For
    Next Slot
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    Changed = -1
    Do While Changed AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        Changed = 0
        For ProcedureId As LongInt = 1 To UBound(Threaded)
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            If Threaded(ProcedureId) = 0 OrElse ProcedurePhases(ProcedureId) = 0 Then Continue For
            If Completed(ProcedureId) = 2 OrElse (Completed(ProcedureId) = 1 AndAlso Entries(ProcedureId) = 0) Then Continue For
            PhaseRow = ProcedurePhases(ProcedureId)
            Dim As SemanticFlowGraph Graph
            If SemanticFlowGraphBuild(Flow, Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Exit For
            If Graph.NodeCount = 0 Then Continue For
            Dim As LongInt Slots(), Keys(), Writes(), Callees()
            Dim As Integer Actions(), Unknowns()
            Dim As UByte Accesses(), Unlocked()
            ReDim Slots(0 To UBound(ContractNodes)), Keys(0 To Graph.NodeCount), Writes(0 To Graph.NodeCount), Callees(0 To Graph.NodeCount)
            ReDim Actions(0 To Graph.NodeCount), Unknowns(0 To Graph.NodeCount), Accesses(0 To Graph.NodeCount), Unlocked(0 To Graph.NodeCount)
            For Slot As LongInt = 1 To Graph.NodeCount
                Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
                If Slots(RootId) Then Slots(RootId) = -1 Else Slots(RootId) = Slot
                With ContractNodes(RootId)
                    If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso .LeftId > 0 AndAlso (ContractNodes(.LeftId).DataTypeId And &H1E0) Then
                        Writes(Slot) = MemorySemanticVariable(.LeftId, WorkLeft)
                        If Writes(Slot) = 0 Then Writes(Slot) = -1
                    End If
                    If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso .CallKind = "direct" AndAlso .LeftId = 0 AndAlso _
                       .SymbolId > 0 AndAlso .SymbolId <= UBound(Threaded) AndAlso Threaded(.SymbolId) Then Callees(Slot) = .SymbolId
                End With
            Next Slot
            For NodeId As LongInt = 1 To UBound(ContractNodes)
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                If Roots(NodeId) = 0 OrElse MemorySemanticPhase(NodeId) <> PhaseRow Then Continue For
                Dim As LongInt Slot = Slots(Roots(NodeId))
                If Slot < 1 Then Continue For
                If ThreadAccessShared(NodeId, WorkLeft) Then Accesses(Slot) = 1
                With ContractNodes(NodeId)
                    If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
                    Dim As String RuntimeText = FileCallRuntime(NodeId)
                    Dim As Integer CallEffects = LockBalanceRuntimeEffects(RuntimeText)
                    If Len(RuntimeText) = 0 AndAlso .CallKind = "direct" AndAlso .LeftId = 0 AndAlso .SymbolId > 0 AndAlso .SymbolId <= UBound(Effects) Then CallEffects = Effects(.SymbolId)
                    Select Case RuntimeText
                    Case "fb_MutexLock", "fb_MutexUnlock"
                        If Actions(Slot) Then Unknowns(Slot) = -1
                        Actions(Slot) = IIf(RuntimeText = "fb_MutexLock", 1, -1)
                        Keys(Slot) = LockBalanceKey(NodeId, WorkLeft)
                    Case Else
                        If CallEffects And (LOCK_BALANCE_UNKNOWN Or LOCK_BALANCE_MUTEX Or LOCK_BALANCE_POINTER_WRITE) Then Unknowns(Slot) = -1
                    End Select
                    ' A nested call can change lock state before the direct
                    ' outer call is entered. Do not propagate that context.
                    If NodeId <> Roots(NodeId) AndAlso CallEffects And (LOCK_BALANCE_UNKNOWN Or LOCK_BALANCE_MUTEX Or LOCK_BALANCE_POINTER_WRITE) Then Callees(Slot) = 0
                End With
            Next NodeId
            If Entries(ProcedureId) Then ThreadAccessPaths Graph, Actions(), Keys(), Unknowns(), Writes(), Accesses(), Callees(), Unlocked(), Entries(), Changed, WorkLeft
            For Slot As LongInt = 1 To Graph.NodeCount
                If Accesses(Slot) = 0 OrElse Graph.Nodes(Slot).Reachable = 0 Then Continue For
                Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
                Dim As AssignmentStorage Origin
                Dim As String StatementText = LTrim(Str(Graph.Nodes(Slot).StatementIdentity))
                Origin.LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
                Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementText, "start")
                Dim As FormalSpanFinding Site
                If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit For
                If CompilerPolicySdkSource(Site.Path) Then Continue For
                If Reported(RootId) = 0 AndAlso RuleIsEnabled("FBL711", "threads") Then
                    Dim As String HeaderText
                    For FileSlot As Integer = 1 To FileCount
                        If ProjectIndexPathKey(Site.Path) = ProjectIndexPathKey(Schema27Value(VerifiedFiles(FileSlot), 2)) Then HeaderText = Headers(FileSlot): Exit For
                    Next FileSlot
                    If (InStr(HeaderText, "THREAD") = 0 AndAlso InStr(HeaderText, "SYNCHRON") = 0) OrElse _
                       (InStr(HeaderText, "MUTEX") = 0 AndAlso InStr(HeaderText, "LOCK") = 0) Then
                        PrivateUseAppend Pending(), PendingCount, Site, "FBL711", _
                            "A compiler-selected thread entry reaches mutable Shared storage; document its synchronization or ownership in the file header.", WorkLeft
                    End If
                    Reported(RootId) Or= 1
                End If
                If (Reported(RootId) And 2) = 0 AndAlso Unlocked(Slot) AndAlso RuleIsEnabled("FBL-PAIR-003", "pair") Then
                    PrivateUseAppend Pending(), PendingCount, Site, "FBL-PAIR-003", _
                        "A thread-entry control-flow path accesses mutable Shared storage without a tracked mutex held; review synchronization or explicit ownership.", WorkLeft
                    Reported(RootId) Or= 2
                End If
            Next Slot
            Completed(ProcedureId) = IIf(Entries(ProcedureId), 2, 1)
        Next ProcedureId
    Loop
    If WorkLeft < 0 Then FailureText = "thread-access traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: thread-access publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = IIf(.RuleId = "FBL711", "threads", "pair")
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_thread_access_rules.bi
