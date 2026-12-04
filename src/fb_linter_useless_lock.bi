' Project: fb-linter thread analyzers
' File: fb_linter_useless_lock.bi
' Purpose: Detect locking of a freshly created mutex that cannot be shared.
' Responsibilities: Exact runtime identity, local alias flow, escape refusal,
' control-flow joins and atomic source-backed finding publication.
' This file intentionally does NOT infer mutex protection, interprocedural
' ownership, aggregate aliases or a safe synchronization rewrite.
'
' Pylint W2101 and Ruff PLW2101 reject a lock created only for one WITH
' statement because no other execution context can acquire the same object.
' FreeBASIC exposes the same mistake through MutexCreate followed by MutexLock.
' A diagnostic is sound only while the compiler proves that every live alias is
' automatic scalar storage and that none has been published before the lock.
#Ifndef FB_LINTER_USELESS_LOCK_BI
#Define FB_LINTER_USELESS_LOCK_BI

Const USELESS_LOCK_RULE As String = "FBL-THREAD-009"
Const USELESS_LOCK_ABSENT As UByte = 0
Const USELESS_LOCK_ORIGIN As UByte = 1
Const USELESS_LOCK_UNKNOWN As UByte = 2
Const USELESS_LOCK_ARGUMENT_CLASS As LongInt = 22
Const USELESS_LOCK_SYMBOL_LIMIT As LongInt = 4096
Const USELESS_LOCK_ORIGIN_LIMIT As LongInt = 65536
Const USELESS_LOCK_STATE_BYTE_LIMIT As LongInt = 32 * 1024 * 1024
Const USELESS_LOCK_WORK_LIMIT As LongInt = 24 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

Type UselessLockFinding
    CallId As LongInt
    LocationRow As LongInt
    Generated As Integer
    Site As FormalSpanFinding
End Type

' -------------------------------------------------------------------------
' Exact mutex identities and eligible local storage
' -------------------------------------------------------------------------

Private Function UselessLockRuntime(ByVal NodeId As LongInt) As String
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       ContractNodes(NodeId).CallKind <> "runtime" Then Return ""
    Dim As String RuntimeText = FileCallRuntime(NodeId)
    Select Case RuntimeText
    Case "fb_MutexCreate", "fb_MutexLock", "fb_MutexUnlock", "fb_MutexDestroy"
        Return RuntimeText
    End Select
    Return ""
End Function

Private Function UselessLockEligibleSymbol(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse (.DataTypeId And &H1E0) = 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And Rejected) <> 0 OrElse .ArrayRank <> 0 Then Return 0
    End With
    Return -1
End Function

Private Function UselessLockVariable(ByVal NodeId As LongInt, SymbolIndex() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(SymbolIndex) Then Return 0
    Return SymbolIndex(SymbolId)
End Function

' -------------------------------------------------------------------------
' Expression values and ordered transfer
' -------------------------------------------------------------------------

Private Function UselessLockJoinValue(ByVal LeftValue As UByte, _
    ByVal RightValue As UByte) As UByte
    If LeftValue = RightValue Then Return LeftValue
    Return USELESS_LOCK_UNKNOWN
End Function

Private Function UselessLockValue(ByVal NodeId As LongInt, ByVal OriginId As LongInt, _
    SymbolIndex() As LongInt, Values() As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As UByte
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1
        Return USELESS_LOCK_UNKNOWN
    End If
    If NodeId = OriginId Then Return USELESS_LOCK_ORIGIN
    Dim As LongInt LocalIndex = UselessLockVariable(NodeId, SymbolIndex(), WorkLeft)
    If LocalIndex > 0 Then Return Values(LocalIndex)
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, USELESS_LOCK_ARGUMENT_CLASS
            If .LeftId > 0 Then Return UselessLockValue(.LeftId, OriginId, SymbolIndex(), Values(), WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_IIF
            Dim As UByte LeftValue = UselessLockValue(.LeftId, OriginId, SymbolIndex(), Values(), WorkLeft, Depth + 1)
            Dim As UByte RightValue = UselessLockValue(.RightId, OriginId, SymbolIndex(), Values(), WorkLeft, Depth + 1)
            Return UselessLockJoinValue(LeftValue, RightValue)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            If UselessLockRuntime(NodeId) = "fb_MutexCreate" Then Return USELESS_LOCK_ABSENT
            If .RightId > 0 Then
                Dim As UByte ArgumentValue = UselessLockValue(.RightId, OriginId, SymbolIndex(), Values(), WorkLeft, Depth + 1)
                If ArgumentValue <> USELESS_LOCK_ABSENT Then Return USELESS_LOCK_UNKNOWN
            End If
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP, _
             FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_OFFSET
            Dim As UByte LeftValue = USELESS_LOCK_ABSENT
            Dim As UByte RightValue = USELESS_LOCK_ABSENT
            If .LeftId > 0 Then LeftValue = UselessLockValue(.LeftId, OriginId, SymbolIndex(), Values(), WorkLeft, Depth + 1)
            If .RightId > 0 Then RightValue = UselessLockValue(.RightId, OriginId, SymbolIndex(), Values(), WorkLeft, Depth + 1)
            If LeftValue <> USELESS_LOCK_ABSENT OrElse RightValue <> USELESS_LOCK_ABSENT Then Return USELESS_LOCK_UNKNOWN
        End Select
    End With
    Return USELESS_LOCK_ABSENT
End Function

Private Function UselessLockArgumentsValue(ByVal ArgumentId As LongInt, _
    ByVal OriginId As LongInt, SymbolIndex() As LongInt, Values() As UByte, _
    ByRef WorkLeft As LongInt) As UByte
    Dim As UByte Combined = USELESS_LOCK_ABSENT
    Dim As LongInt Visits
    Do While ArgumentId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
           ArgumentId > UBound(ContractNodes) OrElse _
           ContractNodes(ArgumentId).ClassId <> USELESS_LOCK_ARGUMENT_CLASS Then
            WorkLeft = -1
            Return USELESS_LOCK_UNKNOWN
        End If
        Dim As UByte Current = UselessLockValue(ContractNodes(ArgumentId).LeftId, _
            OriginId, SymbolIndex(), Values(), WorkLeft)
        Combined = UselessLockJoinValue(Combined, Current)
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return Combined
End Function

Private Sub UselessLockClearAliases(Values() As UByte, ByVal SymbolCount As LongInt)
    For Slot As LongInt = 1 To SymbolCount
        Values(Slot) = USELESS_LOCK_ABSENT
    Next Slot
End Sub

Private Function UselessLockEvaluate(ByVal NodeId As LongInt, ByVal OriginId As LongInt, _
    SymbolIndex() As LongInt, UnsafeSymbols() As UByte, Values() As UByte, _
    ByRef ResourceState As UByte, ByRef Escaped As UByte, Heads() As LongInt, _
    NextEvents() As LongInt, Findings() As UByte, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1
        Return USELESS_LOCK_UNKNOWN
    End If
    Dim As UByte LeftValue = USELESS_LOCK_ABSENT, RightValue = USELESS_LOCK_ABSENT
    Dim As LongInt EventRow = Heads(NodeId)
    Do While EventRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return USELESS_LOCK_UNKNOWN
        Dim As LongInt ChildId = Schema27Number(EventRow, 2)
        Dim As UByte ChildValue = UselessLockEvaluate(ChildId, OriginId, SymbolIndex(), _
            UnsafeSymbols(), Values(), ResourceState, Escaped, Heads(), NextEvents(), _
            Findings(), Publish, WorkLeft, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then LeftValue = ChildValue
        If ChildId = ContractNodes(NodeId).RightId Then RightValue = ChildValue
        EventRow = NextEvents(EventRow)
    Loop
    If NodeId = OriginId Then
        UselessLockClearAliases Values(), UBound(Values)
        ResourceState = USELESS_LOCK_ORIGIN: Escaped = 0
        Return USELESS_LOCK_ORIGIN
    End If
    Dim As LongInt LocalIndex = UselessLockVariable(NodeId, SymbolIndex(), WorkLeft)
    If LocalIndex > 0 Then Return Values(LocalIndex)
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, USELESS_LOCK_ARGUMENT_CLASS
            Return LeftValue
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
            Dim As LongInt DestinationIndex = UselessLockVariable(.LeftId, SymbolIndex(), WorkLeft)
            If DestinationIndex > 0 Then
                Values(DestinationIndex) = RightValue
                Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
                If DestinationId > 0 AndAlso UnsafeSymbols(ContractNodes(DestinationId).SymbolId) AndAlso _
                   RightValue <> USELESS_LOCK_ABSENT Then Escaped = 1
            ElseIf RightValue <> USELESS_LOCK_ABSENT Then
                Escaped = 1
            End If
            Return RightValue
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            Dim As LongInt AddressIndex = UselessLockVariable(.LeftId, SymbolIndex(), WorkLeft)
            If AddressIndex > 0 AndAlso Values(AddressIndex) <> USELESS_LOCK_ABSENT Then Escaped = 1
            Return USELESS_LOCK_ABSENT
        Case FBLINT_SEMANTIC_NODE_CLASS_IIF
            Dim As UByte Combined = UselessLockJoinValue(LeftValue, RightValue)
            If Combined <> USELESS_LOCK_ABSENT Then Escaped = 1
            Return Combined
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            Dim As String RuntimeText = UselessLockRuntime(NodeId)
            If RuntimeText = "fb_MutexCreate" Then Return USELESS_LOCK_ABSENT
            Dim As LongInt ArgumentId = MemorySizeArgument(NodeId, 0, WorkLeft)
            Dim As UByte ArgumentValue = USELESS_LOCK_ABSENT
            If ArgumentId > 0 Then ArgumentValue = UselessLockValue(ArgumentId, OriginId, SymbolIndex(), Values(), WorkLeft)
            Dim As UByte AllArguments = UselessLockArgumentsValue(.RightId, OriginId, _
                SymbolIndex(), Values(), WorkLeft)
            Select Case RuntimeText
            Case "fb_MutexLock"
                If Publish AndAlso ArgumentValue = USELESS_LOCK_ORIGIN AndAlso _
                   ResourceState = USELESS_LOCK_ORIGIN AndAlso Escaped = 0 Then Findings(NodeId) = 1
            Case "fb_MutexUnlock"
                ' Unlock changes ownership state, not whether another context
                ' can observe this mutex object.
            Case "fb_MutexDestroy"
                If ArgumentValue = USELESS_LOCK_ORIGIN AndAlso ResourceState = USELESS_LOCK_ORIGIN Then
                    UselessLockClearAliases Values(), UBound(Values)
                    ResourceState = USELESS_LOCK_ABSENT
                ElseIf ArgumentValue <> USELESS_LOCK_ABSENT Then
                    ResourceState = USELESS_LOCK_UNKNOWN: Escaped = 1
                End If
            Case Else
                If AllArguments <> USELESS_LOCK_ABSENT Then Escaped = 1
            End Select
            If AllArguments <> USELESS_LOCK_ABSENT Then Return USELESS_LOCK_UNKNOWN
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP, _
             FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_OFFSET
            If LeftValue <> USELESS_LOCK_ABSENT OrElse RightValue <> USELESS_LOCK_ABSENT Then
                Escaped = 1
                Return USELESS_LOCK_UNKNOWN
            End If
        End Select
    End With
    Return USELESS_LOCK_ABSENT
End Function

' -------------------------------------------------------------------------
' Procedure graph propagation
' -------------------------------------------------------------------------

Private Function UselessLockStateOffset(ByVal Slot As LongInt, _
    ByVal SymbolCount As LongInt) As LongInt
    Return Slot * (SymbolCount + 1)
End Function

Private Sub UselessLockLoadState(ByVal Slot As LongInt, ByVal SymbolCount As LongInt, _
    Incoming() As UByte, IncomingResource() As UByte, IncomingEscaped() As UByte, _
    Values() As UByte, ByRef ResourceState As UByte, ByRef Escaped As UByte)
    Dim As LongInt Offset = UselessLockStateOffset(Slot, SymbolCount)
    For SymbolSlot As LongInt = 1 To SymbolCount
        Values(SymbolSlot) = Incoming(Offset + SymbolSlot)
    Next SymbolSlot
    ResourceState = IncomingResource(Slot): Escaped = IncomingEscaped(Slot)
End Sub

Private Function UselessLockJoinState(ByVal Slot As LongInt, ByVal SymbolCount As LongInt, _
    Incoming() As UByte, IncomingResource() As UByte, IncomingEscaped() As UByte, _
    Reached() As UByte, Values() As UByte, ByVal ResourceState As UByte, _
    ByVal Escaped As UByte) As Integer
    Dim As LongInt Offset = UselessLockStateOffset(Slot, SymbolCount)
    If Reached(Slot) = 0 Then
        Reached(Slot) = 1
        For SymbolSlot As LongInt = 1 To SymbolCount
            Incoming(Offset + SymbolSlot) = Values(SymbolSlot)
        Next SymbolSlot
        IncomingResource(Slot) = ResourceState: IncomingEscaped(Slot) = Escaped
        Return -1
    End If
    Dim As Integer Changed
    For SymbolSlot As LongInt = 1 To SymbolCount
        Dim As UByte Combined = UselessLockJoinValue(Incoming(Offset + SymbolSlot), Values(SymbolSlot))
        If Combined <> Incoming(Offset + SymbolSlot) Then Incoming(Offset + SymbolSlot) = Combined: Changed = -1
    Next SymbolSlot
    Dim As UByte ResourceCombined = UselessLockJoinValue(IncomingResource(Slot), ResourceState)
    If ResourceCombined <> IncomingResource(Slot) Then IncomingResource(Slot) = ResourceCombined: Changed = -1
    If Escaped AndAlso IncomingEscaped(Slot) = 0 Then IncomingEscaped(Slot) = 1: Changed = -1
    Return Changed
End Function

Private Sub UselessLockAnalyzeOrigin(ByVal OriginId As LongInt, ByVal PhaseRow As LongInt, _
    ByRef Flow As SemanticFlowIndex, Heads() As LongInt, NextEvents() As LongInt, _
    Findings() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String)
    Dim As SemanticFlowGraph Graph
    If SemanticFlowGraphBuildReachability(Flow, Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Exit Sub
    If Graph.NodeCount = 0 OrElse Graph.HasUnknown Then Exit Sub
    Dim As LongInt SymbolIndex(), Symbols(), SymbolCount
    Dim As UByte UnsafeSymbols()
    ReDim SymbolIndex(0 To UBound(ContractSymbols)), Symbols(0 To USELESS_LOCK_SYMBOL_LIMIT)
    ReDim UnsafeSymbols(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If MemorySemanticPhase(NodeId) <> PhaseRow Then Continue For
        Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
           UselessLockEligibleSymbol(SymbolId) Then
            If SymbolIndex(SymbolId) = 0 Then
                SymbolCount += 1
                If SymbolCount > USELESS_LOCK_SYMBOL_LIMIT Then WorkLeft = -1: Exit Sub
                SymbolIndex(SymbolId) = SymbolCount: Symbols(SymbolCount) = SymbolId
            End If
        End If
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
           PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then
            Dim As LongInt AddressId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
            If AddressId > 0 AndAlso ContractNodes(AddressId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                SymbolId = ContractNodes(AddressId).SymbolId
                If SymbolId > 0 AndAlso SymbolId <= UBound(UnsafeSymbols) Then UnsafeSymbols(SymbolId) = 1
            End If
        End If
    Next NodeId
    Dim As LongInt StateBytes = (Graph.NodeCount + 1) * (SymbolCount + 1)
    If StateBytes < 0 OrElse StateBytes > USELESS_LOCK_STATE_BYTE_LIMIT Then WorkLeft = -1: Exit Sub
    Dim As UByte Incoming(), IncomingResource(), IncomingEscaped(), Reached(), Queued(), Values()
    Dim As LongInt Queue()
    ReDim Incoming(0 To StateBytes - 1), IncomingResource(0 To Graph.NodeCount)
    ReDim IncomingEscaped(0 To Graph.NodeCount), Reached(0 To Graph.NodeCount)
    ReDim Queued(0 To Graph.NodeCount), Queue(0 To Graph.NodeCount), Values(0 To SymbolCount)
    Reached(1) = 1: Queued(1) = 1: Queue(0) = 1
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Dim As LongInt Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (Graph.NodeCount + 1)
        QueueCount -= 1: Queued(Slot) = 0
        Dim As UByte ResourceState, Escaped
        UselessLockLoadState Slot, SymbolCount, Incoming(), IncomingResource(), IncomingEscaped(), _
            Values(), ResourceState, Escaped
        Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
        Dim As UByte Ignored = UselessLockEvaluate(RootId, OriginId, SymbolIndex(), UnsafeSymbols(), _
            Values(), ResourceState, Escaped, Heads(), NextEvents(), Findings(), 0, WorkLeft)
        Dim As LongInt EdgeSlot = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Graph.Edges(EdgeSlot).TargetSlot
            If TargetSlot > 0 AndAlso UselessLockJoinState(TargetSlot, SymbolCount, Incoming(), _
               IncomingResource(), IncomingEscaped(), Reached(), Values(), ResourceState, Escaped) Then
                If Queued(TargetSlot) = 0 Then
                    If QueueCount > Graph.NodeCount Then WorkLeft = -1: Exit Do
                    Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod (Graph.NodeCount + 1)
                    QueueCount += 1: Queued(TargetSlot) = 1
                End If
            End If
            EdgeSlot = Graph.Edges(EdgeSlot).NextSuccessor
        Loop
    Loop
    If WorkLeft < 0 Then Exit Sub
    For Slot As LongInt = 1 To Graph.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Reached(Slot) = 0 OrElse Graph.Nodes(Slot).Reachable = 0 Then Continue For
        Dim As UByte ResourceState, Escaped
        UselessLockLoadState Slot, SymbolCount, Incoming(), IncomingResource(), IncomingEscaped(), _
            Values(), ResourceState, Escaped
        Dim As UByte Ignored = UselessLockEvaluate(Graph.Nodes(Slot).RootIdentity, OriginId, _
            SymbolIndex(), UnsafeSymbols(), Values(), ResourceState, Escaped, Heads(), _
            NextEvents(), Findings(), -1, WorkLeft)
    Next Slot
End Sub

' -------------------------------------------------------------------------
' Capability gate and atomic publication
' -------------------------------------------------------------------------

Private Function UselessLockCapabilities(ByRef FailureText As String) As Integer
    Dim As String Required(0 To 8) = {"lowered-ast", "source-assignment-inputs", _
        "assignment-initializers", "bound-expression-symbols", _
        "selected-call-argument-inputs", "parsed-expression-origins", _
        "macro-reference-origins", "source-call-bindings", _
        "source-call-macro-references"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                FailureText = "useless-lock analysis requires " + Required(Slot)
                Return 0
            End If
        Next Slot
    Next ModuleOrdinal
    Return -1
End Function

Sub RunUselessLockChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(USELESS_LOCK_RULE, "threads") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       UselessLockCapabilities(FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "useless-lock analysis requires complete compiler semantics"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = USELESS_LOCK_WORK_LIMIT
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex Flow
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Flow, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt Heads(), Tails(), NextEvents()
    ReDim Heads(0 To UBound(ContractNodes)), Tails(0 To UBound(ContractNodes))
    ReDim NextEvents(0 To Schema27RowCount)
    Dim As LongInt EventRow = Schema27First("EV")
    Do While EventRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ParentId = Schema27Number(EventRow, 1)
        If ParentId < 1 OrElse ParentId > UBound(Heads) Then WorkLeft = -1: Exit Do
        If Heads(ParentId) = 0 Then Heads(ParentId) = EventRow Else NextEvents(Tails(ParentId)) = EventRow
        Tails(ParentId) = EventRow
        EventRow = Schema27Rows(EventRow).NextTag
    Loop
    Dim As UByte Findings()
    ReDim Findings(0 To UBound(ContractNodes))
    Dim As LongInt OriginCount
    For OriginId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If UselessLockRuntime(OriginId) <> "fb_MutexCreate" Then Continue For
        OriginCount += 1
        If OriginCount > USELESS_LOCK_ORIGIN_LIMIT Then WorkLeft = -1: Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(OriginId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt AncestorId = ContractNodes(OriginId).ParentId, Visits
        Dim As Integer ConditionalOrigin
        Do While AncestorId > 0
            WorkLeft -= 1: Visits += 1
            If WorkLeft < 0 OrElse Visits > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Do
            If ContractNodes(AncestorId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then ConditionalOrigin = -1: Exit Do
            AncestorId = ContractNodes(AncestorId).ParentId
        Loop
        If ConditionalOrigin = 0 Then _
            UselessLockAnalyzeOrigin OriginId, PhaseRow, Flow, Heads(), NextEvents(), Findings(), WorkLeft, FailureText
        If Len(FailureText) Then Exit For
    Next OriginId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "useless-lock analysis budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As UselessLockFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For NodeId As LongInt = 1 To UBound(Findings)
        If Findings(NodeId) = 0 Then Continue For
        Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
        Dim As LongInt CallSlot
        If NodeRow > 0 AndAlso NodeRow <= UBound(Calls.RowToNode) Then CallSlot = Calls.RowToNode(NodeRow)
        If CallSlot = 0 Then FailureText = "useless-lock call is absent from the native call index": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            .CallId = NodeId
            If DefaultCallLocation(Calls, CallSlot, .LocationRow, .Generated, WorkLeft, FailureText) = 0 Then Exit For
        End With
        If Pending(PendingCount).Generated = 0 Then PendingCount += 1
    Next NodeId
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).Site, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "useless-lock source verification budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot).Site
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, USELESS_LOCK_RULE, _
               "this freshly created mutex has not escaped before it is locked; no other execution context can contend for it.") = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: useless-lock publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot).Site
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, USELESS_LOCK_RULE, _
                "this freshly created mutex has not escaped before it is locked; no other execution context can contend for it.", "threads"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_useless_lock.bi
