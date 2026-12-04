''
'' Project: fb-linter Core Foundation ownership rules
'' File: fb_linter_cf_retain.bi
'' Purpose: Check compiler-selected Darwin Core Foundation retain contracts.
'' Responsibilities: Exact API identity, local alias flow, reference counts,
'' null retain/release arguments and physical source reporting.
'' This file intentionally does NOT model Objective-C messages, ARC, global
'' aliases, callback ownership or calls whose C identity is not compiler-proven.
''

#Ifndef FB_LINTER_CF_RETAIN_BI
#Define FB_LINTER_CF_RETAIN_BI

#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"
#Include Once "fb_linter_pointer_flow_rules.bi"

Const CF_RETAIN_LIFETIME_RULE As String = "FBL-LIFE-004"
Const CF_RETAIN_NULL_RULE As String = "FBL-API-034"
Const CF_RETAIN_LIFETIME_CATEGORY As String = "life"
Const CF_RETAIN_NULL_CATEGORY As String = "api"

Const CF_RETAIN_CALL_CREATE As UByte = 1
Const CF_RETAIN_CALL_GET As UByte = 2
Const CF_RETAIN_CALL_RETAIN As UByte = 3
Const CF_RETAIN_CALL_RELEASE As UByte = 4
Const CF_RETAIN_CALL_COLLECTABLE As UByte = 5
Const CF_RETAIN_CALL_AUTORELEASE As UByte = 6
Const CF_RETAIN_CALL_EXTERNAL As UByte = 7

Const CF_RETAIN_ORIGIN_OWNED As UByte = 1
Const CF_RETAIN_ORIGIN_BORROWED As UByte = 2
Const CF_RETAIN_ORIGIN_NULL As UByte = 3

Const CF_RETAIN_ALIAS_LIMIT As LongInt = 63
Const CF_RETAIN_COUNT_LIMIT As LongInt = 30
Const CF_RETAIN_PATH_LIMIT As LongInt = 96
Const CF_RETAIN_CELL_LIMIT As LongInt = 262144
Const CF_RETAIN_FINDING_LIMIT As LongInt = 4096
Const CF_RETAIN_WORK_LIMIT As LongInt = _
    48 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

Type CFRetainState
    Aliases As ULongInt
    OwnedCounts As ULongInt
    NullPossible As UByte
    BorrowedLive As UByte
    Released As UByte
End Type

Type CFRetainCell
    Value As CFRetainState
    BlockSlot As LongInt
    NextInBlock As LongInt
End Type

Type CFRetainFinding
    CallId As LongInt
    Kind As UByte
End Type

Type CFRetainContext
    Calls As SemanticCallIndex
    Flow As SemanticFlowIndex
    CallKinds(Any) As UByte
    CallSlots(Any) As LongInt
    ArgumentNodes(Any) As LongInt
    ResultSymbols(Any) As LongInt
    AliasSymbols(0 To CF_RETAIN_ALIAS_LIMIT - 1) As LongInt
    Heads(Any) As LongInt
    Cells(Any) As CFRetainCell
    Queue(Any) As LongInt
    LifetimeFindings(Any) As CFRetainFinding
    NullFindings(Any) As UByte
    AliasCount As LongInt
    CellCount As LongInt
    QueueRead As LongInt
    QueueWrite As LongInt
    LifetimeFindingCount As LongInt
End Type

'' -------------------------------------------------------------------------
'' Exact Darwin C contracts and Create Rule classification
'' -------------------------------------------------------------------------

Private Function CFRetainPointerResult(ByVal ProcedureId As LongInt) As Integer
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        LTrim(Str(ProcedureId)), "value")
    Return (Schema27Value(ProcedureRow, 2) = "function" AndAlso _
        Schema27Number(TypeRow, 6) = 1 AndAlso _
        Schema27Number(TypeRow, 5) = 0)
End Function

Private Function CFRetainDarwinModel() As Integer
    If Schema27Count("M") < 1 Then Return 0
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
        Dim As String TargetText = LCase(Schema27Value(TargetRow, 2))
        If TargetRow = 0 OrElse Left(TargetText, 6) <> "darwin" Then Return 0
    Next ModuleOrdinal
    Return -1
End Function

Private Function CFRetainFixedArity(ByVal ProcedureId As LongInt, _
    ByVal ExpectedCount As LongInt) As Integer

    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If ProcedureRow = 0 OrElse _
       Schema27Number(ProcedureRow, 4) <> ExpectedCount Then Return 0
    For Ordinal As LongInt = 0 To ExpectedCount - 1
        Dim As LongInt FormalRow = Schema27Find("G", _
            LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
        If FormalRow = 0 OrElse Schema27Value(FormalRow, 4) <> "byval" Then _
            Return 0
    Next Ordinal
    Return -1
End Function

Private Function CFRetainCreateRuleName(ByRef AliasText As String) As Integer
    Dim As String LowerName = LCase(AliasText)
    If Len(LowerName) < 3 Then Return 0
    Dim As String PrefixText = Left(LowerName, 2)
    If PrefixText <> "cf" AndAlso PrefixText <> "cg" AndAlso _
       PrefixText <> "cv" Then Return 0
    Return (InStr(3, LowerName, "create") > 0 OrElse _
        InStr(3, LowerName, "copy") > 0)
End Function

Private Function CFRetainClassifyCall(ByRef Context As CFRetainContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As UByte

    Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
        CallSlot, WorkLeft, FailureText, -1)
    If WorkLeft < 0 OrElse Len(FailureText) > 0 OrElse _
       Len(AliasText) = 0 Then Return 0
    Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Select Case AliasText
    Case "CFRetain"
        If CFRetainFixedArity(ProcedureId, 1) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "ptr") AndAlso _
           CFRetainPointerResult(ProcedureId) Then Return CF_RETAIN_CALL_RETAIN
        Return 0
    Case "CFRelease"
        If CFRetainFixedArity(ProcedureId, 1) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "ptr") AndAlso _
           Schema27Value(Schema27Find("F", LTrim(Str(ProcedureId))), 2) = "sub" Then _
            Return CF_RETAIN_CALL_RELEASE
        Return 0
    Case "CFMakeCollectable"
        If CFRetainFixedArity(ProcedureId, 1) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "ptr") AndAlso _
           CFRetainPointerResult(ProcedureId) Then Return CF_RETAIN_CALL_COLLECTABLE
        Return 0
    Case "CFAutorelease"
        If CFRetainFixedArity(ProcedureId, 1) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "ptr") AndAlso _
           CFRetainPointerResult(ProcedureId) Then Return CF_RETAIN_CALL_AUTORELEASE
        Return 0
    End Select

    If CFRetainPointerResult(ProcedureId) Then
        Dim As String PrefixText = LCase(Left(AliasText, 2))
        If PrefixText = "cf" OrElse PrefixText = "cg" OrElse _
           PrefixText = "cv" Then
            If CFRetainCreateRuleName(AliasText) Then Return CF_RETAIN_CALL_CREATE
            Return CF_RETAIN_CALL_GET
        End If
    End If
    Return CF_RETAIN_CALL_EXTERNAL
End Function

'' -------------------------------------------------------------------------
'' Call arguments, assignment results and local aliases
'' -------------------------------------------------------------------------

Private Function CFRetainLocalPointerSymbol(ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt) As LongInt

    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .OwnerId <> ProcedureId OrElse .ArrayRank <> 0 OrElse _
           (.DataTypeId And &H1E0) = 0 OrElse _
           (.Attributes And CONTRACT_SYMBOL_ATTRIB_REF) <> 0 Then Return 0
    End With
    Return SymbolId
End Function

Private Function CFRetainArgumentNode(ByRef Context As CFRetainContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt

    Dim As LongInt ArgumentSlot
    If SemanticCallSelectedArgument(Context.Calls, CallSlot, 0, _
       ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt ValueSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Context.Calls.NodeCount Then
        FailureText = "Core Foundation argument node is unavailable"
        Return 0
    End If
    Return Schema27Number(Context.Calls.Nodes(ValueSlot).RowIndex, 1)
End Function

Private Function CFRetainResultSymbol(ByRef Context As CFRetainContext, _
    ByVal CallSlot As LongInt, ByVal ProcedureId As LongInt) As LongInt

    Dim As LongInt ExpressionId = Context.Calls.Nodes(CallSlot).ExpressionId
    Dim As SemanticExpressionFact Fact
    Dim As SemanticSourceAssignment Assignment
    If ExpressionId < 1 OrElse SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
       SemanticExpressionSourceAssignment(Fact, Assignment) = 0 Then Return 0
    Return CFRetainLocalPointerSymbol(Assignment.NamedSymbolId, ProcedureId)
End Function

Private Function CFRetainAliasBit(ByRef Context As CFRetainContext, _
    ByVal SymbolId As LongInt, ByVal AddMissing As Integer, _
    ByRef FailureText As String) As ULongInt

    If SymbolId < 1 Then Return 0
    For Slot As LongInt = 0 To Context.AliasCount - 1
        If Context.AliasSymbols(Slot) = SymbolId Then _
            Return CULngInt(1) Shl Slot
    Next Slot
    If AddMissing = 0 Then Return 0
    If Context.AliasCount >= CF_RETAIN_ALIAS_LIMIT Then
        FailureText = "Core Foundation local alias limit exceeded"
        Return 0
    End If
    Context.AliasSymbols(Context.AliasCount) = SymbolId
    Dim As ULongInt Result = CULngInt(1) Shl Context.AliasCount
    Context.AliasCount += 1
    Return Result
End Function

Private Function CFRetainNodeSymbol(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt SymbolId = PointerFlowVariable(NodeId, WorkLeft)
    Return CFRetainLocalPointerSymbol(SymbolId, ProcedureId)
End Function

Private Function CFRetainArgumentUsesAlias(ByVal CallId As LongInt, _
    ByVal ProcedureId As LongInt, ByVal Aliases As ULongInt, _
    ByRef Context As CFRetainContext, ByRef WorkLeft As LongInt) As Integer

    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
    Dim As String AliasFailure
    Do While ArgumentId > 0 AndAlso ArgumentId <= UBound(ContractNodes)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt SymbolId = CFRetainNodeSymbol( _
            ContractNodes(ArgumentId).LeftId, ProcedureId, WorkLeft)
        Dim As ULongInt BitValue = CFRetainAliasBit(Context, _
            SymbolId, 0, AliasFailure)
        If (Aliases And BitValue) <> 0 Then Return -1
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return 0
End Function

Private Function CFRetainIndexCalls(ByRef Context As CFRetainContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim Context.CallKinds(0 To UBound(ContractNodes))
    ReDim Context.CallSlots(0 To UBound(ContractNodes))
    ReDim Context.ArgumentNodes(0 To UBound(ContractNodes))
    ReDim Context.ResultSymbols(0 To UBound(ContractNodes))
    ReDim Context.NullFindings(0 To UBound(ContractNodes))
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "Core Foundation call index budget exceeded": Return 0
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        Dim As LongInt CallId = Schema27Number(CallRow, 1)
        If CallId < 1 OrElse CallId > UBound(ContractNodes) Then
            FailureText = "Core Foundation call identity is out of range"
            Return 0
        End If
        Context.CallSlots(CallId) = CallSlot
        Dim As UByte KindValue = CFRetainClassifyCall(Context, _
            CallSlot, WorkLeft, FailureText)
        If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Return 0
        Context.CallKinds(CallId) = KindValue
        If KindValue >= CF_RETAIN_CALL_RETAIN AndAlso _
           KindValue <= CF_RETAIN_CALL_AUTORELEASE Then
            Context.ArgumentNodes(CallId) = CFRetainArgumentNode(Context, _
                CallSlot, WorkLeft, FailureText)
            If Context.ArgumentNodes(CallId) = 0 OrElse _
               Len(FailureText) > 0 Then Return 0
            If PointerFlowZero(Context.ArgumentNodes(CallId), WorkLeft) Then _
                Context.NullFindings(CallId) = 1
        End If
        If KindValue = CF_RETAIN_CALL_CREATE OrElse _
           KindValue = CF_RETAIN_CALL_GET OrElse _
           KindValue = CF_RETAIN_CALL_RETAIN OrElse _
           KindValue = CF_RETAIN_CALL_COLLECTABLE OrElse _
           KindValue = CF_RETAIN_CALL_AUTORELEASE Then
            Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
            Context.ResultSymbols(CallId) = CFRetainResultSymbol(Context, _
                CallSlot, Schema27Number(PhaseRow, 2))
        End If
    Next CallSlot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Reference-count transfers and ordered statement effects
'' -------------------------------------------------------------------------

Private Function CFRetainStateLive(ByRef State As CFRetainState) As Integer
    Return (State.NullPossible OrElse State.BorrowedLive OrElse _
        State.Released OrElse State.OwnedCounts <> 0)
End Function

Private Sub CFRetainRememberFinding(ByVal CallId As LongInt, _
    ByVal KindValue As UByte, ByRef Context As CFRetainContext, _
    ByRef FailureText As String)

    For Slot As LongInt = 0 To Context.LifetimeFindingCount - 1
        With Context.LifetimeFindings(Slot)
            If .CallId = CallId AndAlso .Kind = KindValue Then Exit Sub
        End With
    Next Slot
    If Context.LifetimeFindingCount >= CF_RETAIN_FINDING_LIMIT Then
        FailureText = "Core Foundation finding limit exceeded"
        Exit Sub
    End If
    With Context.LifetimeFindings(Context.LifetimeFindingCount)
        .CallId = CallId: .Kind = KindValue
    End With
    Context.LifetimeFindingCount += 1
End Sub

Private Sub CFRetainApplyRelease(ByVal CallId As LongInt, _
    ByRef State As CFRetainState, ByRef Context As CFRetainContext, _
    ByRef FailureText As String)

    If State.BorrowedLive OrElse State.Released Then _
        CFRetainRememberFinding CallId, 2, Context, FailureText
    If State.BorrowedLive Then State.BorrowedLive = 0: State.Released = 1
    If State.OwnedCounts And 2 Then State.Released = 1
    State.OwnedCounts = (State.OwnedCounts Shr 1) And Not CULngInt(1)
End Sub

Private Sub CFRetainApplyRetain(ByVal CallId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFRetainState, _
    ByRef Context As CFRetainContext, ByRef FailureText As String)

    If State.Released Then _
        CFRetainRememberFinding CallId, 3, Context, FailureText
    If (State.OwnedCounts And (CULngInt(1) Shl CF_RETAIN_COUNT_LIMIT)) <> 0 Then
        FailureText = "Core Foundation retain count limit exceeded"
        Exit Sub
    End If
    State.OwnedCounts = State.OwnedCounts Shl 1
    If State.BorrowedLive Then
        State.BorrowedLive = 0
        State.OwnedCounts Or= 2
    End If
    State.Released = 0
    Dim As LongInt ResultSymbol = Context.ResultSymbols(CallId)
    If ResultSymbol > 0 Then
        State.Aliases Or= CFRetainAliasBit(Context, _
            ResultSymbol, -1, FailureText)
    End If
End Sub

Private Sub CFRetainApplyNode(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFRetainState, _
    ByRef Context As CFRetainContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0)

    If CFRetainStateLive(State) = 0 OrElse WorkLeft < 0 OrElse _
       Len(FailureText) > 0 Then Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        FailureText = "Core Foundation statement depth limit exceeded": Exit Sub
    If SemanticFlowChargeWork(WorkLeft) = 0 Then _
        FailureText = "Core Foundation statement budget exceeded": Exit Sub

    Dim As LongInt LeftId = ContractNodes(NodeId).LeftId
    Dim As LongInt RightId = ContractNodes(NodeId).RightId
    If LeftId > 0 Then CFRetainApplyNode LeftId, ProcedureId, State, _
        Context, WorkLeft, FailureText, Depth + 1
    If RightId > 0 Then CFRetainApplyNode RightId, ProcedureId, State, _
        Context, WorkLeft, FailureText, Depth + 1
    If WorkLeft < 0 OrElse Len(FailureText) > 0 OrElse _
       CFRetainStateLive(State) = 0 Then Exit Sub

    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt SourceSymbol = CFRetainNodeSymbol(.RightId, _
                ProcedureId, WorkLeft)
            Dim As LongInt TargetSymbol = CFRetainNodeSymbol(.LeftId, _
                ProcedureId, WorkLeft)
            Dim As String AliasFailure
            Dim As ULongInt SourceBit = CFRetainAliasBit(Context, _
                SourceSymbol, 0, AliasFailure)
            Dim As ULongInt TargetBit = CFRetainAliasBit(Context, _
                TargetSymbol, 0, AliasFailure)
            If (State.Aliases And SourceBit) <> 0 Then
                If TargetSymbol > 0 Then
                    State.Aliases Or= CFRetainAliasBit(Context, _
                        TargetSymbol, -1, FailureText)
                Else
                    '' A nonlocal store transfers responsibility beyond the
                    '' bounded local proof, so no later lifetime claim is safe.
                    State.NullPossible = 0: State.BorrowedLive = 0
                    State.Released = 0: State.OwnedCounts = 0
                End If
            ElseIf (State.Aliases And TargetBit) <> 0 Then
                State.Aliases And= Not TargetBit
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As UByte CallKind = Context.CallKinds(NodeId)
            Dim As Integer UsesAlias = CFRetainArgumentUsesAlias(NodeId, _
                ProcedureId, State.Aliases, Context, WorkLeft)
            If UsesAlias AndAlso State.Released AndAlso _
               CallKind <> CF_RETAIN_CALL_RELEASE Then _
                CFRetainRememberFinding NodeId, 3, Context, FailureText
            If CallKind >= CF_RETAIN_CALL_RETAIN AndAlso _
               CallKind <= CF_RETAIN_CALL_AUTORELEASE AndAlso UsesAlias Then
                If State.NullPossible Then Context.NullFindings(NodeId) = 1
                Select Case CallKind
                Case CF_RETAIN_CALL_RETAIN
                    CFRetainApplyRetain NodeId, ProcedureId, State, _
                        Context, FailureText
                Case CF_RETAIN_CALL_RELEASE
                    CFRetainApplyRelease NodeId, State, Context, FailureText
                Case CF_RETAIN_CALL_AUTORELEASE
                    '' Autorelease transfers the outstanding +1 to a pool.
                    '' Pool drain ordering is outside local FreeBASIC flow.
                    State.NullPossible = 0: State.BorrowedLive = 0
                    State.Released = 0: State.OwnedCounts = 0
                End Select
            ElseIf CallKind = CF_RETAIN_CALL_EXTERNAL AndAlso UsesAlias Then
                '' Unknown external ownership contracts are an escape barrier.
                State.NullPossible = 0: State.BorrowedLive = 0
                State.Released = 0: State.OwnedCounts = 0
            End If
        End If
    End With
End Sub

'' -------------------------------------------------------------------------
'' Null-guard refinement and bounded path propagation
'' -------------------------------------------------------------------------

Private Function CFRetainNullRelation(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByVal Aliases As ULongInt, _
    ByRef Context As CFRetainContext, ByRef EqualOnTrue As Integer, _
    ByRef WorkLeft As LongInt) As Integer

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As String AliasFailure
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           (.OperatorText <> "equal" AndAlso _
            .OperatorText <> "not-equal") Then Return 0
        Dim As LongInt LeftSymbol = CFRetainNodeSymbol(.LeftId, _
            ProcedureId, WorkLeft)
        Dim As LongInt RightSymbol = CFRetainNodeSymbol(.RightId, _
            ProcedureId, WorkLeft)
        If LeftSymbol > 0 AndAlso _
           (Aliases And CFRetainAliasBit(Context, LeftSymbol, 0, _
           AliasFailure)) <> 0 AndAlso PointerFlowZero(.RightId, WorkLeft) Then
            EqualOnTrue = (.OperatorText = "equal")
            Return -1
        End If
        If RightSymbol > 0 AndAlso _
           (Aliases And CFRetainAliasBit(Context, RightSymbol, 0, _
           AliasFailure)) <> 0 AndAlso PointerFlowZero(.LeftId, WorkLeft) Then
            EqualOnTrue = (.OperatorText = "equal")
            Return -1
        End If
    End With
    Return 0
End Function

Private Sub CFRetainRefineNull(ByRef State As CFRetainState, _
    ByVal NullBranch As Integer)
    If NullBranch Then
        State.BorrowedLive = 0: State.Released = 0
        State.OwnedCounts = 0
    Else
        State.NullPossible = 0
    End If
End Sub

Private Function CFRetainQueueState(ByVal BlockSlot As LongInt, _
    ByRef State As CFRetainState, ByRef Context As CFRetainContext, _
    ByRef FailureText As String) As Integer

    If CFRetainStateLive(State) = 0 Then Return -1
    If BlockSlot < 1 OrElse BlockSlot > UBound(Context.Heads) Then
        FailureText = "Core Foundation flow target is outside its procedure"
        Return 0
    End If
    Dim As LongInt CellSlot = Context.Heads(BlockSlot), PathCount
    Do While CellSlot > 0
        PathCount += 1
        With Context.Cells(CellSlot).Value
            If .Aliases = State.Aliases AndAlso _
               .OwnedCounts = State.OwnedCounts AndAlso _
               .NullPossible = State.NullPossible AndAlso _
               .BorrowedLive = State.BorrowedLive AndAlso _
               .Released = State.Released Then Return -1
        End With
        CellSlot = Context.Cells(CellSlot).NextInBlock
    Loop
    If PathCount >= CF_RETAIN_PATH_LIMIT OrElse _
       Context.CellCount >= CF_RETAIN_CELL_LIMIT Then
        FailureText = "Core Foundation path-state limit exceeded"
        Return 0
    End If
    Context.CellCount += 1
    With Context.Cells(Context.CellCount)
        .Value = State: .BlockSlot = BlockSlot
        .NextInBlock = Context.Heads(BlockSlot)
    End With
    Context.Heads(BlockSlot) = Context.CellCount
    Context.Queue(Context.QueueWrite) = Context.CellCount
    Context.QueueWrite += 1
    Return -1
End Function

Private Function CFRetainAnalyzeAcquisition(ByVal CallId As LongInt, _
    ByVal TargetSymbol As LongInt, ByVal OriginKind As UByte, _
    ByRef Context As CFRetainContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
    If PhaseRow = 0 Then _
        FailureText = "Core Foundation result has no compiler phase": Return 0
    Dim As SemanticFlowGraph Graph
    If SemanticFlowGraphBuildReachability(Context.Flow, _
       Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Return 0
    If Graph.HasUnknown Then Return -1
    Dim As LongInt OwnerStatement = Schema27Number(Schema27Find("OWN", _
        "node", LTrim(Str(CallId))), 3)
    Dim As LongInt AcquisitionSlot
    For Slot As LongInt = 1 To Graph.NodeCount
        If Graph.Nodes(Slot).StatementIdentity = OwnerStatement Then
            AcquisitionSlot = Slot: Exit For
        End If
    Next Slot
    If AcquisitionSlot = 0 Then
        FailureText = "Core Foundation result is absent from compiler flow"
        Return 0
    End If

    Context.AliasCount = 0: Context.CellCount = 0
    Context.QueueRead = 0: Context.QueueWrite = 0
    ReDim Context.Heads(0 To Graph.NodeCount)
    ReDim Context.Cells(0 To CF_RETAIN_CELL_LIMIT)
    ReDim Context.Queue(0 To CF_RETAIN_CELL_LIMIT - 1)
    Dim As CFRetainState InitialState
    InitialState.Aliases = CFRetainAliasBit(Context, _
        TargetSymbol, -1, FailureText)
    InitialState.NullPossible = 1
    If OriginKind = CF_RETAIN_ORIGIN_OWNED Then
        InitialState.OwnedCounts = 2
    ElseIf OriginKind = CF_RETAIN_ORIGIN_BORROWED Then
        InitialState.BorrowedLive = 1
    ElseIf OriginKind <> CF_RETAIN_ORIGIN_NULL Then
        FailureText = "Core Foundation origin kind is invalid"
        Return 0
    End If
    If Len(FailureText) > 0 Then Return 0

    Dim As LongInt EdgeSlot = Graph.Nodes(AcquisitionSlot).FirstSuccessor
    Do While EdgeSlot > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "Core Foundation acquisition edge budget exceeded": Return 0
        With Graph.Edges(EdgeSlot)
            If .TargetSlot = 0 Then
                If .TransferKind = SEMANTIC_FLOW_PROCEDURE_EXIT AndAlso _
                   InitialState.OwnedCounts <> 0 Then Return 1
            ElseIf CFRetainQueueState(.TargetSlot, InitialState, _
               Context, FailureText) = 0 Then
                Return 0
            End If
            EdgeSlot = .NextSuccessor
        End With
    Loop

    Dim As Integer Leaks
    Do While Context.QueueRead < Context.QueueWrite
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "Core Foundation flow budget exceeded": Return 0
        Dim As LongInt CellSlot = Context.Queue(Context.QueueRead)
        Context.QueueRead += 1
        Dim As LongInt BlockSlot = Context.Cells(CellSlot).BlockSlot
        Dim As CFRetainState State = Context.Cells(CellSlot).Value
        CFRetainApplyNode Graph.Nodes(BlockSlot).RootIdentity, _
            Graph.ProcedureIdentity, State, Context, WorkLeft, FailureText
        If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Return 0
        If CFRetainStateLive(State) = 0 Then Continue Do

        Dim As Integer EqualOnTrue
        Dim As Integer HasNullRelation = CFRetainNullRelation( _
            Graph.Nodes(BlockSlot).RootIdentity, Graph.ProcedureIdentity, _
            State.Aliases, Context, EqualOnTrue, WorkLeft)
        EdgeSlot = Graph.Nodes(BlockSlot).FirstSuccessor
        Do While EdgeSlot > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then _
                FailureText = "Core Foundation successor budget exceeded": Return 0
            Dim As CFRetainState NextState = State
            With Graph.Edges(EdgeSlot)
                If HasNullRelation AndAlso _
                   (.TransferKind = SEMANTIC_FLOW_CONDITIONAL OrElse _
                    .TransferKind = SEMANTIC_FLOW_FALLTHROUGH) Then
                    Dim As Integer TruthBranch = _
                        (.TransferKind = SEMANTIC_FLOW_CONDITIONAL)
                    CFRetainRefineNull NextState, _
                        (TruthBranch = EqualOnTrue)
                End If
                If .TargetSlot = 0 Then
                    If .TransferKind = SEMANTIC_FLOW_PROCEDURE_EXIT AndAlso _
                       NextState.OwnedCounts <> 0 Then Leaks = -1
                ElseIf CFRetainQueueState(.TargetSlot, NextState, _
                   Context, FailureText) = 0 Then
                    Return 0
                End If
                EdgeSlot = .NextSuccessor
            End With
        Loop
    Loop
    Return IIf(Leaks, 1, -1)
End Function

'' -------------------------------------------------------------------------
'' Atomic collection and physical reporting
'' -------------------------------------------------------------------------

Private Function CFRetainCallLocation(ByVal CallId As LongInt, _
    ByRef Context As CFRetainContext, ByRef PathText As String, _
    ByRef LineNumber As LongInt, ByRef ColumnNumber As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt CallSlot = Context.CallSlots(CallId), LocationRow
    If CallSlot < 1 OrElse SemanticCallMappedTargetLocation(Context.Calls, _
       CallSlot, LocationRow, WorkLeft, FailureText) = 0 Then Return 0
    If LocationRow = 0 Then
        '' A Sub call has no result expression for the shared call-site helper.
        '' Its compiler binding link still identifies the exact referenced
        '' procedure inside the owning physical statement.
        Dim As String CallText = LTrim(Str(CallId))
        Dim As LongInt BindingLink
        Dim As LongInt LinkRow = Schema27First("H")
        Do While LinkRow > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then
                FailureText = "Core Foundation binding budget exceeded"
                Return 0
            End If
            If Schema27Value(LinkRow, 1) = "node" AndAlso _
               Schema27Value(LinkRow, 2) = CallText AndAlso _
               Schema27Value(LinkRow, 3) = "binding" AndAlso _
               Schema27Value(LinkRow, 5) = "source-binding" Then
                If BindingLink > 0 AndAlso _
                   Schema27Value(BindingLink, 4) <> _
                   Schema27Value(LinkRow, 4) Then
                    FailureText = "Core Foundation call has ambiguous bindings"
                    Return 0
                End If
                BindingLink = LinkRow
            End If
            LinkRow = Schema27Rows(LinkRow).NextTag
        Loop
        Dim As String BindingText = Schema27Value(BindingLink, 4)
        Dim As LongInt CandidateRow = Schema27Find("LOC", _
            "binding", BindingText, "range")
        Dim As LongInt OwnerRow = Schema27Find("OWN", "node", CallText)
        Dim As LongInt StatementLocation = Schema27Find("LOC", "statement", _
            Schema27Value(OwnerRow, 3), "range")
        If BindingLink > 0 AndAlso CandidateRow > 0 AndAlso _
           StatementLocation > 0 AndAlso _
           Schema27Value(CandidateRow, 11) = "mapped" AndAlso _
           Schema27Value(StatementLocation, 11) = "mapped" AndAlso _
           Schema27Value(CandidateRow, 4) = _
               Schema27Value(StatementLocation, 4) AndAlso _
           Schema27Number(CandidateRow, 9) >= _
               Schema27Number(StatementLocation, 9) AndAlso _
           Schema27Number(CandidateRow, 10) <= _
               Schema27Number(StatementLocation, 10) Then _
            LocationRow = CandidateRow
    End If
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "Core Foundation call " + LTrim(Str(CallId)) + _
            " has no physical target site"
        Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", _
        Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", _
        Schema27Value(SourceRow, 3))
    If FileRow = 0 Then
        FailureText = "Core Foundation call source is unavailable"
        Return 0
    End If
    PathText = Schema27Value(FileRow, 2)
    LineNumber = Schema27Number(LocationRow, 5)
    ColumnNumber = Schema27Number(LocationRow, 6) + 1
    Return -1
End Function

Sub RunCFRetainChecks(ByRef RootPath As String)
    Dim As Integer CheckLifetime = RuleIsEnabled(CF_RETAIN_LIFETIME_RULE, _
        CF_RETAIN_LIFETIME_CATEGORY)
    Dim As Integer CheckNull = RuleIsEnabled(CF_RETAIN_NULL_RULE, _
        CF_RETAIN_NULL_CATEGORY)
    If Options.SemanticAnalysis = 0 OrElse _
       (CheckLifetime = 0 AndAlso CheckNull = 0) OrElse _
       CFRetainDarwinModel() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: Core Foundation ownership requires complete compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As String Required(0 To 4) = { _
        "selected-call-argument-inputs", "source-assignment-targets", _
        "source-call-bindings", "statement-control-operations", _
        "procedure-linkage"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilityIndex As Integer = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", _
               LTrim(Str(ModuleOrdinal)), Required(CapabilityIndex)), 3) <> _
               "available" Then
                RecordAnalysisFailure "fb-linter: Core Foundation ownership requires " + _
                    Required(CapabilityIndex) + " for " + RootPath
                Exit Sub
            End If
        Next CapabilityIndex
    Next ModuleOrdinal

    Dim As CFRetainContext Context
    ReDim Context.LifetimeFindings(0 To CF_RETAIN_FINDING_LIMIT - 1)
    Dim As LongInt WorkLeft = CF_RETAIN_WORK_LIMIT
    Dim As String FailureText
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Context.Flow, WorkLeft, FailureText) = 0 OrElse _
       CFRetainIndexCalls(Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "Core Foundation call model is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As UByte LeakFindings()
    ReDim LeakFindings(0 To UBound(ContractNodes))
    If CheckLifetime OrElse CheckNull Then
        For CallId As LongInt = 1 To UBound(Context.CallKinds)
            Dim As UByte KindValue = Context.CallKinds(CallId)
            If KindValue <> CF_RETAIN_CALL_CREATE AndAlso _
               KindValue <> CF_RETAIN_CALL_GET Then Continue For
            Dim As LongInt TargetSymbol = Context.ResultSymbols(CallId)
            If TargetSymbol = 0 Then Continue For
            Dim As Integer Leaks = CFRetainAnalyzeAcquisition(CallId, _
                TargetSymbol, IIf(KindValue = CF_RETAIN_CALL_CREATE, _
                CF_RETAIN_ORIGIN_OWNED, CF_RETAIN_ORIGIN_BORROWED), Context, _
                WorkLeft, FailureText)
            If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Exit For
            If CheckLifetime AndAlso Leaks = 1 Then LeakFindings(CallId) = 1
        Next CallId
    End If
    If CheckNull AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0 Then
        '' Literal-zero local assignments are independent null origins. Follow
        '' them through the same alias and guard graph so a later API call is
        '' caught without treating every unknown pointer value as null.
        For NodeId As LongInt = 1 To UBound(ContractNodes)
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
            If ContractNodes(NodeId).ClassId <> _
               FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
               PointerFlowZero(ContractNodes(NodeId).RightId, WorkLeft) = 0 Then _
                Continue For
            Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
            Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
            Dim As LongInt TargetSymbol = CFRetainNodeSymbol( _
                ContractNodes(NodeId).LeftId, ProcedureId, WorkLeft)
            If TargetSymbol = 0 Then Continue For
            Dim As Integer NullResult = CFRetainAnalyzeAcquisition(NodeId, _
                TargetSymbol, CF_RETAIN_ORIGIN_NULL, Context, WorkLeft, _
                FailureText)
            If NullResult = 0 OrElse WorkLeft < 0 OrElse _
               Len(FailureText) > 0 Then Exit For
        Next NodeId
    End If
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "Core Foundation ownership work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    For CallId As LongInt = 1 To UBound(Context.CallKinds)
        Dim As Integer NeedLeak = (CheckLifetime AndAlso LeakFindings(CallId))
        Dim As Integer NeedNull = (CheckNull AndAlso Context.NullFindings(CallId))
        Dim As Integer NeedLifetime
        For FindingSlot As LongInt = 0 To Context.LifetimeFindingCount - 1
            If Context.LifetimeFindings(FindingSlot).CallId = CallId Then _
                NeedLifetime = CheckLifetime: Exit For
        Next FindingSlot
        If NeedLeak = 0 AndAlso NeedNull = 0 AndAlso _
           NeedLifetime = 0 Then Continue For
        Dim As String PathText
        Dim As LongInt LineNumber, ColumnNumber
        If CFRetainCallLocation(CallId, Context, PathText, LineNumber, _
           ColumnNumber, WorkLeft, FailureText) = 0 Then Exit For
        If NeedLeak Then _
            ConstantReportAt PathText, LineNumber, ColumnNumber, _
                CF_RETAIN_LIFETIME_RULE, _
                "Core Foundation Create Rule result can reach procedure exit with an outstanding ownership count.", _
                CF_RETAIN_LIFETIME_CATEGORY
        If NeedNull Then _
            ConstantReportAt PathText, LineNumber, ColumnNumber, _
                CF_RETAIN_NULL_RULE, _
                "compiler flow can pass a null Core Foundation object to this retain/release API.", _
                CF_RETAIN_NULL_CATEGORY
        If NeedLifetime Then
            For FindingSlot As LongInt = 0 To Context.LifetimeFindingCount - 1
                With Context.LifetimeFindings(FindingSlot)
                    If .CallId <> CallId Then Continue For
                    Dim As String MessageText
                    If .Kind = 2 Then
                        MessageText = "Core Foundation object is released without a matching owned reference on this path."
                    ElseIf .Kind = 3 Then
                        MessageText = "Core Foundation object is used after its final release on this path."
                    Else
                        Continue For
                    End If
                    ConstantReportAt PathText, LineNumber, ColumnNumber, _
                        CF_RETAIN_LIFETIME_RULE, MessageText, _
                        CF_RETAIN_LIFETIME_CATEGORY
                End With
            Next FindingSlot
        End If
    Next CallId
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "Core Foundation reporting budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
    End If
End Sub

#EndIf
'' end of fb_linter_cf_retain.bi
