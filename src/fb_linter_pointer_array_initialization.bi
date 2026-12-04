' Project: fb-linter
' File: fb_linter_pointer_array_initialization.bi
' Purpose: Review reads of pointer elements before observed writes.
' Responsibilities: Stable allocations, element identities and compiler execution order.
' This file intentionally does NOT prove pointer validity or arbitrary heap aliases.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_ARRAY_INITIALIZATION_BI
#Define FB_LINTER_POINTER_ARRAY_INITIALIZATION_BI

Const POINTER_ARRAY_UNWRITTEN As Integer = 1
Const POINTER_ARRAY_WRITTEN As Integer = 2
Const POINTER_ARRAY_UNKNOWN As Integer = 4
' This caps owned event storage at a few megabytes independently of model size.
Const POINTER_ARRAY_USE_LIMIT As LongInt = 131072

Type PointerArrayElementUse
    ExpressionRow As LongInt
    SymbolId As LongInt
    NodeId As LongInt
    IndexValue As ULongInt
    IndexKnown As Integer
    NextUse As LongInt
End Type

Sub PointerArrayInitAddUse(ByVal NodeId As LongInt, ByVal ExpressionRow As LongInt, ByVal SymbolId As LongInt, _
    ByVal IndexValue As ULongInt, ByVal IndexKnown As Integer, Heads() As LongInt, Uses() As PointerArrayElementUse, _
    ByRef UseCount As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt Existing = Heads(NodeId)
    Do While Existing > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        With Uses(Existing)
            If .ExpressionRow = ExpressionRow AndAlso .SymbolId = SymbolId Then Exit Sub
            Existing = .NextUse
        End With
    Loop
    If UseCount >= POINTER_ARRAY_USE_LIMIT Then WorkLeft = -1: Exit Sub
    If UseCount + 1 > UBound(Uses) Then ReDim Preserve Uses(0 To IIf(UBound(Uses) * 2 > POINTER_ARRAY_USE_LIMIT, POINTER_ARRAY_USE_LIMIT, UBound(Uses) * 2))
    UseCount += 1
    With Uses(UseCount)
        .ExpressionRow = ExpressionRow: .SymbolId = SymbolId: .NodeId = NodeId
        .IndexValue = IndexValue: .IndexKnown = IndexKnown: .NextUse = Heads(NodeId)
    End With
    Heads(NodeId) = UseCount
End Sub

Sub PointerArrayInitIndex(Owners() As MemoryFamilyOwner, Capacities() As PointerArrayCapacity, Aliases() As LongInt, _
    UseHeads() As LongInt, Uses() As PointerArrayElementUse, ByRef UseCount As LongInt, ByRef WorkLeft As LongInt)
    ReDim UseHeads(0 To UBound(ContractNodes))
    ReDim Uses(0 To 128)
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins(), ExpressionOwners(), ExpressionIndexes()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim ExpressionOwners(0 To MaxExpressionId): ReDim ExpressionIndexes(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "pointer-index-operand" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            Dim As LongInt InputRow = NumericUngroup(Schema27Find("E", Schema27Value(RowIndex, 4)), WorkLeft)
            InputRow = ExpressionParsedResult(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
            If Unevaluated(ExpressionId) = 0 AndAlso Schema27Number(InputRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(InputRow, 13), Aliases(), WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Owners) AndAlso _
                   (ContractSymbols(SymbolId).DataTypeId And &H1E0) > &H20 AndAlso Capacities(SymbolId).Known Then
                    ExpressionOwners(ExpressionId) = SymbolId
                    ExpressionIndexes(ExpressionId) = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "pointer-index-index"), 4))
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            Dim As LongInt SymbolId = ExpressionOwners(ExpressionId)
            If SymbolId > 0 AndAlso NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
               ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso _
               (ContractNodes(NodeId).DataTypeId And &H1FF) = (ContractSymbols(SymbolId).DataTypeId And &H1FF) - &H20 AndAlso _
               Schema27Number(MemorySemanticPhase(NodeId), 4) = 1 Then
                Dim As ULongInt IndexValue
                Dim As Integer NegativeValue
                Dim As Integer Known = NumericSemanticInteger(ExpressionIndexes(ExpressionId), IndexValue, NegativeValue)
                If Known = 0 OrElse (NegativeValue = 0 AndAlso IndexValue < Capacities(SymbolId).Elements) Then _
                    PointerArrayInitAddUse NodeId, Schema27Find("E", LTrim(Str(ExpressionId))), SymbolId, IndexValue, Known, UseHeads(), Uses(), UseCount, WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Function PointerArrayInitStore(ByVal TargetId As LongInt, ByVal SymbolId As LongInt, ByVal IndexValue As ULongInt, _
    ByVal Incoming As Integer, UseHeads() As LongInt, Uses() As PointerArrayElementUse, ByRef WorkLeft As LongInt) As Integer
    If TargetId < 1 OrElse TargetId > UBound(UseHeads) Then Return Incoming
    Dim As LongInt UseId = UseHeads(TargetId)
    Do While UseId > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        With Uses(UseId)
            If .SymbolId = SymbolId Then
                ' A variable-index store can initialize the tracked element,
                ' but its relation to that element is outside this proof.
                If .IndexKnown = 0 Then Return POINTER_ARRAY_UNKNOWN
                If .IndexValue = IndexValue Then Return POINTER_ARRAY_WRITTEN
            End If
            UseId = .NextUse
        End With
    Loop
    Return Incoming
End Function

Function PointerArrayInitEvaluate(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, ByVal IndexValue As ULongInt, _
    ByVal InitializerId As LongInt, ByVal IsCleared As Integer, ByVal Incoming As Integer, _
    UseHeads() As LongInt, Uses() As PointerArrayElementUse, Heads() As LongInt, NextEdges() As LongInt, _
    Findings() As UByte, ByRef WorkLeft As LongInt, ByVal Publish As Integer, ByVal AddressOnly As Integer = 0, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse Incoming = 0 Then Return Incoming
    Dim As Integer State = Incoming
    Dim As LongInt EdgeRow = Heads(NodeId)
    If ContractNodes(NodeId).ClassId = 26 Then
        Dim As LongInt ConditionId, TrueId, FalseId
        Do While EdgeRow > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
            Case "true": TrueId = Schema27Number(EdgeRow, 2)
            Case "false": FalseId = Schema27Number(EdgeRow, 2)
            End Select
            EdgeRow = NextEdges(EdgeRow)
        Loop
        State = PointerArrayInitEvaluate(ConditionId, SymbolId, IndexValue, InitializerId, IsCleared, State, UseHeads(), Uses(), Heads(), NextEdges(), Findings(), WorkLeft, Publish, 0, Depth + 1)
        Dim As Integer LeftState = PointerArrayInitEvaluate(TrueId, SymbolId, IndexValue, InitializerId, IsCleared, State, UseHeads(), Uses(), Heads(), NextEdges(), Findings(), WorkLeft, Publish, AddressOnly, Depth + 1)
        Dim As Integer RightState = PointerArrayInitEvaluate(FalseId, SymbolId, IndexValue, InitializerId, IsCleared, State, UseHeads(), Uses(), Heads(), NextEdges(), Findings(), WorkLeft, Publish, AddressOnly, Depth + 1)
        Return LeftState Or RightState
    End If
    Do While EdgeRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ChildId = Schema27Number(EdgeRow, 2)
        Dim As Integer ChildAddress
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso ChildId = .LeftId Then ChildAddress = -1
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then ChildAddress = -1
            If AddressOnly AndAlso (.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV OrElse .ClassId = 19) Then ChildAddress = -1
        End With
        State = PointerArrayInitEvaluate(ChildId, SymbolId, IndexValue, InitializerId, IsCleared, State, UseHeads(), Uses(), Heads(), NextEdges(), Findings(), WorkLeft, Publish, ChildAddress, Depth + 1)
        EdgeRow = NextEdges(EdgeRow)
    Loop
    Dim As LongInt UseId = UseHeads(NodeId)
    Do While UseId > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        With Uses(UseId)
            If Publish AndAlso AddressOnly = 0 AndAlso .SymbolId = SymbolId AndAlso .IndexKnown AndAlso .IndexValue = IndexValue AndAlso _
               (State And POINTER_ARRAY_UNWRITTEN) Then Findings(Schema27Number(.ExpressionRow, 1)) = 1
            UseId = .NextUse
        End With
    Loop
    If NodeId = InitializerId Then
        State = IIf(IsCleared, POINTER_ARRAY_WRITTEN, POINTER_ARRAY_UNWRITTEN)
    ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
        State = PointerArrayInitStore(ContractNodes(NodeId).LeftId, SymbolId, IndexValue, State, UseHeads(), Uses(), WorkLeft)
    ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso ContractNodes(NodeId).OperatorOptionsKnown AndAlso _
           (ContractNodes(NodeId).OperatorOptions And 1) = 0 AndAlso ContractNodes(NodeId).BranchTargetId = 0 Then
        State = PointerArrayInitStore(ContractNodes(NodeId).LeftId, SymbolId, IndexValue, State, UseHeads(), Uses(), WorkLeft)
    End If
    Return State
End Function

' Each element proof uses the same bounded queue and pending findings. Joins
' preserve both written and unwritten paths; an unknown-index write clears the
' local claim. Publication waits until every selected proof fits the budget.
Sub RunPointerArrayInitializationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-PTR-020", "ptr") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-indexes"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "pointer-index-lvalues"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed pointer element inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, WorkLeft
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    PointerFlowConditionalBlocks Blocks(), BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: pointer element control-flow budget exceeded for " + RootPath: Exit Sub
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As MemoryFamilyOwner Owners()
    Dim As PointerArrayCapacity Capacities()
    Dim As LongInt Aliases(), DeleteStatements(), UseHeads(), UseCount
    Dim As PointerArrayElementUse Uses()
    ReDim Owners(0 To UBound(ContractSymbols)): ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim DeleteStatements(0 To Schema27RowCount)
    MemoryFamilyObservations Owners(), DeleteStatements(), Aliases(), WorkLeft
    PointerArrayCapacities Owners(), Capacities(), WorkLeft
    PointerArrayInitIndex Owners(), Capacities(), Aliases(), UseHeads(), Uses(), UseCount, WorkLeft
    Dim As LongInt Heads(), Tails(), NextEdges(), FirstBlocks(), NextBlocks(), Queue()
    Dim As UByte Incoming(), Queued(), Findings()
    ReDim Heads(0 To UBound(ContractNodes)): ReDim Tails(0 To UBound(ContractNodes))
    ReDim NextEdges(0 To Schema27RowCount): ReDim FirstBlocks(0 To Schema27RowCount): ReDim NextBlocks(0 To BlockCount)
    ReDim Incoming(0 To BlockCount): ReDim Queued(0 To BlockCount): ReDim Queue(0 To BlockCount)
    Dim As LongInt MaxExpressionId
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Findings(0 To MaxExpressionId)
    For Slot As LongInt = 1 To BlockCount
        Dim As LongInt PhaseRow = Blocks(Slot).PhaseRow
        NextBlocks(Slot) = FirstBlocks(PhaseRow): FirstBlocks(PhaseRow) = Slot
    Next Slot
    RowIndex = Schema27First("EV")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        If Heads(ParentId) = 0 Then Heads(ParentId) = RowIndex Else NextEdges(Tails(ParentId)) = RowIndex
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Candidate As LongInt = 1 To UseCount
        If WorkLeft < 0 Then Exit For
        If Uses(Candidate).IndexKnown = 0 Then Continue For
        Dim As LongInt SymbolId = Uses(Candidate).SymbolId
        Dim As LongInt InitializerId = Owners(SymbolId).InitializerId
        Dim As LongInt PhaseRow = MemorySemanticPhase(InitializerId)
        If PhaseRow = 0 OrElse UnknownPhases(PhaseRow) Then Continue For
        Dim As LongInt EntrySlot = Schema27Rows(Schema27Alias(Schema27Key("block-ordinal", Schema27Value(PhaseRow, 1), "0"))).WorkOrdinal
        If EntrySlot = 0 Then Continue For
        Dim As LongInt Slot = FirstBlocks(PhaseRow)
        Do While Slot > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1: Incoming(Slot) = 0: Queued(Slot) = 0: Slot = NextBlocks(Slot)
        Loop
        Incoming(EntrySlot) = POINTER_ARRAY_UNKNOWN
        Dim As LongInt ReadIndex
        Dim As LongInt WriteIndex = 1
        Dim As LongInt QueueCount = 1
        Queue(0) = EntrySlot: Queued(EntrySlot) = 1
        Do While QueueCount > 0 AndAlso WorkLeft >= 0
            Slot = Queue(ReadIndex): ReadIndex = (ReadIndex + 1) Mod (BlockCount + 1)
            QueueCount -= 1: Queued(Slot) = 0
            Dim As LongInt NodeId = Schema27Number(Blocks(Slot).NodeRow, 1)
            Dim As Integer State = PointerArrayInitEvaluate(NodeId, SymbolId, Uses(Candidate).IndexValue, InitializerId, Capacities(SymbolId).IsCleared, Incoming(Slot), UseHeads(), Uses(), Heads(), NextEdges(), Findings(), WorkLeft, 0)
            If Blocks(Slot).Terminates Then Continue Do
            Dim As LongInt EdgeRow = Blocks(Slot).FirstEdge
            Do While EdgeRow > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                If TargetSlot > 0 Then
                    Dim As Integer Joined = Incoming(TargetSlot) Or State
                    If Joined <> Incoming(TargetSlot) Then
                        Incoming(TargetSlot) = Joined
                        If Queued(TargetSlot) = 0 Then
                            If QueueCount > BlockCount Then WorkLeft = -1: Exit Do
                            Queue(WriteIndex) = TargetSlot: WriteIndex = (WriteIndex + 1) Mod (BlockCount + 1)
                            QueueCount += 1: Queued(TargetSlot) = 1
                        End If
                    End If
                End If
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
        Loop
        Slot = FirstBlocks(PhaseRow)
        Do While Slot > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If Incoming(Slot) Then
                Dim As LongInt NodeId = Schema27Number(Blocks(Slot).NodeRow, 1)
                Dim As Integer State = PointerArrayInitEvaluate(NodeId, SymbolId, Uses(Candidate).IndexValue, InitializerId, Capacities(SymbolId).IsCleared, Incoming(Slot), UseHeads(), Uses(), Heads(), NextEdges(), Findings(), WorkLeft, -1)
            End If
            Slot = NextBlocks(Slot)
        Loop
    Next Candidate
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: pointer element work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To UBound(Findings)
        If Findings(ExpressionId) Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), 0, "FBL-PTR-020", _
            "compiler control flow permits this pointer-element read before an observed write to the element.", "ptr"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_pointer_array_initialization.bi
