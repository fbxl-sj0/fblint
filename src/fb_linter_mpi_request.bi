' Project: fb-linter MPI request lifecycle checks
' File: fb_linter_mpi_request.bi
' Purpose: Detect invalid nonblocking MPI request lifecycles.
' Responsibilities: Identify exact MPI C calls and follow request storage over CFG paths.
' This file intentionally does NOT guess indirect call targets, dynamic array
' indices, heap extents or effects hidden behind unmodelled procedure bodies.
'
' MPI nonblocking routines write an MPI_Request which must not be reused until
' a matching completion routine has run. The checker uses compiler-selected
' arguments and storage identities. Spelling alone is never treated as an MPI
' call, and an opaque mutation invalidates the affected request state.
#Ifndef FB_LINTER_MPI_REQUEST_BI
#Define FB_LINTER_MPI_REQUEST_BI

Const MPI_REQUEST_RULE_ID As String = "FBL-PAIR-008"

Const MPI_REQUEST_STATE_NONE As Integer = 1
Const MPI_REQUEST_STATE_ACTIVE As Integer = 2
Const MPI_REQUEST_STATE_WAITED As Integer = 4
Const MPI_REQUEST_STATE_UNKNOWN As Integer = 8

Const MPI_REQUEST_ORIGIN_OFF As Integer = 1
Const MPI_REQUEST_ORIGIN_ACTIVE As Integer = 2
Const MPI_REQUEST_ORIGIN_UNKNOWN As Integer = 4

Const MPI_REQUEST_EVENT_NONBLOCK As Integer = 1
Const MPI_REQUEST_EVENT_WAIT As Integer = 2
Const MPI_REQUEST_EVENT_UNKNOWN As Integer = 3

Const MPI_REQUEST_ARGUMENT_NODE As LongInt = 22
Const MPI_REQUEST_INDEX_NODE As LongInt = 18
Const MPI_REQUEST_FIELD_NODE As LongInt = 19

Type MpiRequestContext
    Calls As SemanticCallIndex
    Blocks(Any) As CompilerControlBlock
    BlockCount As LongInt
    EvaluationHeads(Any) As LongInt
    NextEvaluationEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
    UnknownPhases(Any) As UByte
    UnsafePhases(Any) As UByte
    ActivePhases(Any) As UByte
    RecognizedCalls(Any) As UByte
    EventHeads(Any) As LongInt
    EventNext(Any) As LongInt
    EventKinds(Any) As UByte
    EventKeys(Any) As LongInt
    EventNodes(Any) As LongInt
    EventCount As LongInt
    EventCapacity As LongInt
    KeyNames(Any) As String
    KeyPhases(Any) As LongInt
    KeyBaseSymbols(Any) As LongInt
    KeyCount As LongInt
    KeyCapacity As LongInt
    DoubleFindings(Any) As UByte
    UnmatchedFindings(Any) As UByte
    MissingFindings(Any) As UByte
End Type

' -------------------------------------------------------------------------
' Exact C signatures and request storage
' -------------------------------------------------------------------------

Private Function MpiRequestExpectedCount(ByRef AliasText As Const String) As Integer
    Select Case AliasText
    Case "MPI_Isend", "MPI_Issend", "MPI_Ibsend", "MPI_Irsend", "MPI_Irecv"
        Return 7
    Case "MPI_Iscatter", "MPI_Igather"
        Return 9
    Case "MPI_Iallgather", "MPI_Ialltoall"
        Return 8
    Case "MPI_Ibcast"
        Return 5
    Case "MPI_Iscan", "MPI_Iexscan", "MPI_Ireduce_scatter", _
         "MPI_Ireduce_scatter_block"
        Return 7
    Case "MPI_Ireduce"
        Return 8
    Case "MPI_Iallreduce"
        Return 7
    Case "MPI_Iscatterv", "MPI_Igatherv", _
         "MPI_Ialltoallv", "MPI_Ialltoallw"
        Return 10
    Case "MPI_Iallgatherv"
        Return 9
    Case "MPI_Ibarrier"
        Return 2
    End Select
    Return 0
End Function

Private Function MpiRequestCIntSymbol(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        LTrim(Str(SymbolId)), "value")
    If TypeRow = 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema27Number(TypeRow, 6) <> 0 OrElse _
       Schema27Number(TypeRow, 9) <> 4 Then Return 0
    Dim As String PrimitiveText = Schema27Value(TypeRow, 4)
    Return (PrimitiveText = "long" OrElse PrimitiveText = "integer")
End Function

Private Function MpiRequestFormal(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As Integer) As Integer
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), _
        LTrim(Str(Ordinal)))
    If FormalRow = 0 Then Return 0
    Dim As LongInt ParameterId = Schema27Number(FormalRow, 2)
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        LTrim(Str(ParameterId)), "value")
    If TypeRow = 0 Then Return 0
    Dim As Integer Depth = Schema27Number(TypeRow, 6)
    Dim As String PassingMode = Schema27Value(FormalRow, 4)
    If PassingMode = "byref" Then
        Depth += 1
    ElseIf PassingMode <> "byval" Then
        Return 0
    End If
    Dim As String PrimitiveText = Schema27Value(TypeRow, 4)
    ' MPI_Request is an opaque handle. MPICH commonly uses a C int, while
    ' Open MPI uses a pointer. Both the ByVal address and ByRef handle spellings
    ' describe the same C request-storage argument; its pointee is never read.
    If Depth = 2 Then Return -1
    If Schema27Number(TypeRow, 5) <> 0 Then Return 0
    If Depth <> 1 Then Return 0
    If PrimitiveText = "long" Then Return -1
    If PrimitiveText <> "integer" Then Return 0
    Dim As LongInt IntegerTypeRow = Schema27Find("Y", _
        LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)), "8")
    Return (Schema27Number(IntegerTypeRow, 4) = 4)
End Function

Private Function MpiRequestProcedureMatches(ByVal ProcedureId As LongInt, _
    ByVal ExplicitCount As Integer, ByVal RequestOrdinal As Integer) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Number(ProcedureRow, 4) <> ExplicitCount OrElse _
       MpiRequestCIntSymbol(ProcedureId) = 0 Then Return 0
    Return MpiRequestFormal(ProcedureId, RequestOrdinal)
End Function

Private Function MpiRequestSourceArgument(ByRef Context As MpiRequestContext, _
    ByVal CallSlot As LongInt, ByVal Ordinal As Integer, _
    ByRef ArgumentNode As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentSlot
    If SemanticCallArgument(Context.Calls, CallSlot, Ordinal, ArgumentSlot, _
       Fact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
        FailureText = "MPI request argument has no mapped source origin"
        Return 0
    End If
    Dim As LongInt InputSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
    If InputSlot < 1 OrElse InputSlot > Context.Calls.NodeCount Then
        FailureText = "MPI request argument has no selected native input"
        Return 0
    End If
    ArgumentNode = Schema27Number(Context.Calls.Nodes(InputSlot).RowIndex, 1)
    Return (ArgumentNode > 0)
End Function

Private Function MpiRequestCallLocation(ByVal NodeId As LongInt, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    LocationRow = 0
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
    Dim As String StatementText = Schema27Value(OwnerRow, 3)
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    Dim As LongInt StatementLocation = Schema27Find("LOC", "statement", _
        StatementText, "range")
    If OwnerRow = 0 OrElse StatementRow = 0 OrElse _
       Schema27Value(StatementLocation, 11) <> "mapped" Then Return 0
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Number(RowIndex, 2) = NodeId AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As String BindingText = Schema27Value(RowIndex, 4)
            Dim As LongInt BindingOwner = Schema27Find("OWN", "binding", _
                BindingText)
            Dim As LongInt CandidateLocation = Schema27Find("LOC", _
                "binding", BindingText, "range")
            If Schema27Value(BindingOwner, 3) = StatementText AndAlso _
               Schema27Value(CandidateLocation, 11) = "mapped" Then
                If LocationRow > 0 Then Return 0
                LocationRow = CandidateLocation
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (LocationRow > 0)
End Function

' FBC stores fixed arrays in row-major order: each following dimension varies
' faster. Keep the bound receipt and element count together so request keys and
' MPI_Waitall ranges use the same checked linear storage coordinates.
Const MPI_REQUEST_ARRAY_RANK_LIMIT As Integer = 8 ' FBC's maximum array rank.
' Event counts and array coordinates use the analyzer's signed 32-bit limit.
Const MPI_REQUEST_ELEMENT_LIMIT As LongInt = &H7fffffff

Private Function MpiRequestArrayReference(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = MPI_REQUEST_INDEX_NODE Then Return -1
        If .ClassId <> MPI_REQUEST_FIELD_NODE OrElse .SymbolId < 1 OrElse _
           .SymbolId > UBound(ContractSymbols) Then Return 0
        Return ContractSymbols(.SymbolId).ArrayRank > 0
    End With
End Function

Private Function MpiRequestArrayShape(ByVal SymbolId As LongInt, _
    LowerBounds() As LongInt, UpperBounds() As LongInt, _
    ByRef RankValue As Integer, ByRef Elements As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    RankValue = 0: Elements = 0
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As UByte Seen(0 To MPI_REQUEST_ARRAY_RANK_LIMIT - 1)
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Number(RowIndex, 1) = SymbolId Then
            Dim As LongInt RankInput = Schema27Number(RowIndex, 2)
            Dim As LongInt DimensionIndex = Schema27Number(RowIndex, 3)
            If RankInput < 1 OrElse RankInput > MPI_REQUEST_ARRAY_RANK_LIMIT OrElse _
               DimensionIndex < 0 OrElse DimensionIndex >= RankInput OrElse _
               Schema27Value(RowIndex, 4) <> "fixed" Then Return 0
            If RankValue <> 0 AndAlso RankValue <> RankInput Then Return 0
            RankValue = CInt(RankInput)
            Dim As LongInt LowerValue = Schema27Number(RowIndex, 5)
            Dim As LongInt UpperValue = Schema27Number(RowIndex, 6)
            If UpperValue < LowerValue Then Return 0
            If Seen(DimensionIndex) Then
                If LowerBounds(DimensionIndex) <> LowerValue OrElse _
                   UpperBounds(DimensionIndex) <> UpperValue Then Return 0
            End If
            Seen(DimensionIndex) = 1
            LowerBounds(DimensionIndex) = LowerValue
            UpperBounds(DimensionIndex) = UpperValue
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RankValue = 0 Then Return 0
    Elements = 1
    For DimensionIndex As Integer = 0 To RankValue - 1
        If Seen(DimensionIndex) = 0 Then Return 0
        ' Unsigned subtraction avoids signed overflow for large valid bounds.
        Dim As ULongInt BoundDifference = CULngInt(UpperBounds(DimensionIndex)) - _
            CULngInt(LowerBounds(DimensionIndex))
        If BoundDifference >= CULngInt(MPI_REQUEST_ELEMENT_LIMIT) Then Return 0
        Dim As LongInt Span = CLngInt(BoundDifference) + 1
        If Elements > MPI_REQUEST_ELEMENT_LIMIT \ Span Then Return 0
        Elements *= Span
    Next DimensionIndex
    Dim As LongInt ElementRow = Schema27Find("K", "symbol", _
        LTrim(Str(SymbolId)), "array-elements")
    Return (Schema27Number(ElementRow, 4) = Elements)
End Function

Private Function MpiRequestArraySelection(ByVal NodeId As LongInt, _
    ByRef ArraySymbol As LongInt, ByRef ElementIndex As LongInt, _
    ByRef ReceiverNode As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    ArraySymbol = 0: ElementIndex = 0: ReceiverNode = 0
    If MpiRequestArrayReference(NodeId) = 0 Then Return 0
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Number(RowIndex, 2) = NodeId AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As String ExpressionText = Schema27Value(RowIndex, 4)
            Dim As LongInt SymbolRow = Schema27Find("K", "expression", _
                ExpressionText, "array-subscript-symbol")
            If SymbolRow > 0 Then
                Dim As LongInt CandidateSymbol = Schema27Number(SymbolRow, 4)
                Dim As LongInt CandidateReceiver
                If ContractNodes(NodeId).ClassId = MPI_REQUEST_FIELD_NODE Then
                    If CandidateSymbol <> ContractNodes(NodeId).SymbolId OrElse _
                       Schema27Value(Schema27Find("K", "expression", ExpressionText, _
                            "array-storage-kind"), 4) <> "field" Then Return 0
                    CandidateReceiver = Schema27Number(Schema27Find("K", "expression", _
                        ExpressionText, "array-storage-receiver"), 4)
                    If CandidateReceiver < 1 OrElse CandidateReceiver > UBound(ContractNodes) Then Return 0
                End If
                Dim As LongInt LowerBounds(0 To MPI_REQUEST_ARRAY_RANK_LIMIT - 1)
                Dim As LongInt UpperBounds(0 To MPI_REQUEST_ARRAY_RANK_LIMIT - 1)
                Dim As Integer RankValue
                Dim As LongInt Elements, CandidateIndex
                If MpiRequestArrayShape(CandidateSymbol, LowerBounds(), UpperBounds(), _
                   RankValue, Elements, WorkLeft) = 0 OrElse _
                   Schema27Number(Schema27Find("K", "expression", ExpressionText, _
                        "array-subscript-rank"), 4) <> RankValue Then Return 0
                For DimensionIndex As Integer = 0 To RankValue - 1
                    Dim As LongInt SelectedRow = Schema27Find("K", "expression", _
                        ExpressionText, "array-subscript-selected-index:" + LTrim(Str(DimensionIndex)))
                    Dim As SemanticExpressionFact IndexFact
                    Dim As LongInt SelectedIndex
                    If SemanticExpressionRead(Schema27Number(SelectedRow, 4), IndexFact) = 0 OrElse _
                       IndexFact.ValueRow = 0 OrElse _
                       FblintParseSemanticSignedInteger(IndexFact.ValueText, SelectedIndex) = 0 Then Return 0
                    If SelectedIndex < LowerBounds(DimensionIndex) OrElse _
                       SelectedIndex > UpperBounds(DimensionIndex) Then Return 0
                    If RankValue = 1 Then
                        CandidateIndex = SelectedIndex
                    Else
                        Dim As LongInt Span = CLngInt(CULngInt(UpperBounds(DimensionIndex)) - _
                            CULngInt(LowerBounds(DimensionIndex))) + 1
                        Dim As LongInt Offset = CLngInt(CULngInt(SelectedIndex) - CULngInt(LowerBounds(DimensionIndex)))
                        If CandidateIndex > (MPI_REQUEST_ELEMENT_LIMIT - Offset) \ Span Then Return 0
                        CandidateIndex = CandidateIndex * Span + Offset
                    End If
                Next DimensionIndex
                If ArraySymbol <> 0 AndAlso _
                   (ArraySymbol <> CandidateSymbol OrElse _
                    ElementIndex <> CandidateIndex OrElse _
                    ReceiverNode <> CandidateReceiver) Then Return 0
                ArraySymbol = CandidateSymbol: ElementIndex = CandidateIndex
                ReceiverNode = CandidateReceiver
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (ArraySymbol > 0)
End Function

Private Function MpiRequestBaseSymbol(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            Return .SymbolId
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
             FBLINT_SEMANTIC_NODE_CLASS_CONV, _
             FBLINT_SEMANTIC_NODE_CLASS_DEREF, MPI_REQUEST_FIELD_NODE
            Return MpiRequestBaseSymbol(.LeftId, WorkLeft, Depth + 1)
        Case MPI_REQUEST_INDEX_NODE
            Dim As LongInt ArraySymbol, ElementIndex, ReceiverNode
            If MpiRequestArraySelection(NodeId, ArraySymbol, ElementIndex, _
               ReceiverNode, WorkLeft) Then
                If ReceiverNode > 0 Then Return MpiRequestBaseSymbol(ReceiverNode, WorkLeft, Depth + 1)
                Return ArraySymbol
            End If
        End Select
    End With
    Return 0
End Function

Private Function MpiRequestArrayPrefix(ByVal ArraySymbol As LongInt, _
    ByVal ReceiverNode As LongInt, ByRef BaseSymbol As LongInt, _
    ByRef WorkLeft As LongInt) As String
    BaseSymbol = ArraySymbol
    Dim As String Prefix = "a:" + LTrim(Str(ArraySymbol)) + ":"
    If ReceiverNode = 0 Then Return Prefix
    ' The compiler preserves the receiver before adding subscript byte offsets.
    ' Its storage identity separates two objects owning the same array field.
    Dim As String ReceiverKey = MemorySizeStorageKey(ReceiverNode, WorkLeft)
    BaseSymbol = MpiRequestBaseSymbol(ReceiverNode, WorkLeft)
    If Len(ReceiverKey) = 0 OrElse BaseSymbol < 1 Then Return ""
    Return Prefix + "r:" + ReceiverKey + ":"
End Function

Private Function MpiRequestStorage(ByVal NodeId As LongInt, _
    ByRef BaseSymbol As LongInt, ByRef WorkLeft As LongInt) As String
    BaseSymbol = 0
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
             (ContractNodes(NodeId).ClassId = _
                  FBLINT_SEMANTIC_NODE_CLASS_ADDROF OrElse _
              ContractNodes(NodeId).ClassId = _
                  FBLINT_SEMANTIC_NODE_CLASS_CONV)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return ""
        NodeId = ContractNodes(NodeId).LeftId
    Loop
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    If MpiRequestArrayReference(NodeId) Then
        Dim As LongInt ArraySymbol, ElementIndex, ReceiverNode
        If MpiRequestArraySelection(NodeId, ArraySymbol, ElementIndex, _
           ReceiverNode, WorkLeft) = 0 Then Return ""
        Dim As String Prefix = MpiRequestArrayPrefix(ArraySymbol, ReceiverNode, BaseSymbol, WorkLeft)
        If Len(Prefix) = 0 Then Return ""
        Return Prefix + LTrim(Str(ElementIndex))
    End If
    BaseSymbol = MpiRequestBaseSymbol(NodeId, WorkLeft)
    If BaseSymbol < 1 Then Return ""
    Return MemorySizeStorageKey(NodeId, WorkLeft)
End Function

' -------------------------------------------------------------------------
' Bounded event index
' -------------------------------------------------------------------------

Private Function MpiRequestEnsureKeys(ByRef Context As MpiRequestContext, _
    ByVal Wanted As LongInt) As Integer
    If Wanted <= Context.KeyCapacity Then Return -1
    Dim As LongInt Capacity = Context.KeyCapacity
    If Capacity < 16 Then Capacity = 16
    Do While Capacity < Wanted
        If Capacity > UBound(ContractNodes) \ 2 Then _
            Capacity = UBound(ContractNodes): Exit Do
        Capacity *= 2
    Loop
    If Wanted > Capacity OrElse Capacity < 1 Then Return 0
    ReDim Preserve Context.KeyNames(0 To Capacity)
    ReDim Preserve Context.KeyPhases(0 To Capacity)
    ReDim Preserve Context.KeyBaseSymbols(0 To Capacity)
    Context.KeyCapacity = Capacity
    Return -1
End Function

Private Function MpiRequestEnsureEvents(ByRef Context As MpiRequestContext, _
    ByVal Wanted As LongInt) As Integer
    If Wanted <= Context.EventCapacity Then Return -1
    Dim As LongInt Capacity = Context.EventCapacity
    If Capacity < 32 Then Capacity = 32
    Do While Capacity < Wanted
        If Capacity > (UBound(ContractNodes) * 2) \ 2 Then _
            Capacity = UBound(ContractNodes) * 2: Exit Do
        Capacity *= 2
    Loop
    If Wanted > Capacity OrElse Capacity < 1 Then Return 0
    ReDim Preserve Context.EventNext(0 To Capacity)
    ReDim Preserve Context.EventKinds(0 To Capacity)
    ReDim Preserve Context.EventKeys(0 To Capacity)
    ReDim Preserve Context.EventNodes(0 To Capacity)
    Context.EventCapacity = Capacity
    Return -1
End Function

Private Function MpiRequestFindKey(ByRef Context As MpiRequestContext, _
    ByVal PhaseRow As LongInt, ByRef StorageKey As Const String) As LongInt
    For Slot As LongInt = 1 To Context.KeyCount
        If Context.KeyPhases(Slot) = PhaseRow AndAlso _
           Context.KeyNames(Slot) = StorageKey Then Return Slot
    Next Slot
    Return 0
End Function

Private Function MpiRequestAddKey(ByRef Context As MpiRequestContext, _
    ByVal PhaseRow As LongInt, ByRef StorageKey As Const String, _
    ByVal BaseSymbol As LongInt) As LongInt
    Dim As LongInt Slot = MpiRequestFindKey(Context, PhaseRow, StorageKey)
    If Slot > 0 Then
        If Context.KeyBaseSymbols(Slot) <> BaseSymbol Then Return 0
        Return Slot
    End If
    If MpiRequestEnsureKeys(Context, Context.KeyCount + 1) = 0 Then Return 0
    Context.KeyCount += 1: Slot = Context.KeyCount
    Context.KeyNames(Slot) = StorageKey
    Context.KeyPhases(Slot) = PhaseRow
    Context.KeyBaseSymbols(Slot) = BaseSymbol
    Return Slot
End Function

Private Function MpiRequestAddEvent(ByRef Context As MpiRequestContext, _
    ByVal NodeId As LongInt, ByVal KeySlot As LongInt, _
    ByVal EventKind As Integer) As Integer
    If NodeId < 1 OrElse NodeId > UBound(Context.EventHeads) OrElse _
       KeySlot < 1 OrElse KeySlot > Context.KeyCount OrElse _
       MpiRequestEnsureEvents(Context, Context.EventCount + 1) = 0 Then Return 0
    Context.EventCount += 1
    Dim As LongInt EventSlot = Context.EventCount
    Context.EventKinds(EventSlot) = EventKind
    Context.EventKeys(EventSlot) = KeySlot
    Context.EventNodes(EventSlot) = NodeId
    Context.EventNext(EventSlot) = Context.EventHeads(NodeId)
    Context.EventHeads(NodeId) = EventSlot
    Context.ActivePhases(Context.KeyPhases(KeySlot)) = 1
    Return -1
End Function

Private Function MpiRequestAddStorageEvent(ByRef Context As MpiRequestContext, _
    ByVal NodeId As LongInt, ByVal PhaseRow As LongInt, _
    ByRef StorageKey As Const String, ByVal BaseSymbol As LongInt, _
    ByVal EventKind As Integer, ByVal ExistingOnly As Integer = 0) As Integer
    Dim As LongInt KeySlot = MpiRequestFindKey(Context, PhaseRow, StorageKey)
    If KeySlot = 0 AndAlso ExistingOnly = 0 Then _
        KeySlot = MpiRequestAddKey(Context, PhaseRow, StorageKey, BaseSymbol)
    If KeySlot = 0 Then Return ExistingOnly
    Return MpiRequestAddEvent(Context, NodeId, KeySlot, EventKind)
End Function

Private Function MpiRequestArrayBounds(ByVal SymbolId As LongInt, _
    ByRef LowerBound As LongInt, ByRef UpperBound As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt LowerBounds(0 To MPI_REQUEST_ARRAY_RANK_LIMIT - 1)
    Dim As LongInt UpperBounds(0 To MPI_REQUEST_ARRAY_RANK_LIMIT - 1)
    Dim As Integer RankValue
    Dim As LongInt Elements
    LowerBound = 0: UpperBound = 0
    If MpiRequestArrayShape(SymbolId, LowerBounds(), UpperBounds(), _
       RankValue, Elements, WorkLeft) = 0 Then Return 0
    If RankValue = 1 Then
        LowerBound = LowerBounds(0): UpperBound = UpperBounds(0)
    Else
        UpperBound = Elements - 1
    End If
    Return -1
End Function

Private Function MpiRequestIndexKnownCalls(ByRef Context As MpiRequestContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "MPI request call budget exceeded": Return 0
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
            CallSlot, WorkLeft, FailureText)
        If WorkLeft < 0 Then Return 0
        Dim As String WrittenAlias = Schema27Value(Schema27Find("T", _
            Schema27Value(CallRow, 9)), 15)
        If TraceEnabled() AndAlso Left(WrittenAlias, 4) = "MPI_" Then _
            TraceLog "MPI request candidate alias=" + WrittenAlias + _
                " accepted-alias=" + AliasText
        Dim As Integer ExpectedCount = MpiRequestExpectedCount(AliasText)
        Dim As Integer EventKind, RequestOrdinal
        If ExpectedCount > 0 Then
            EventKind = MPI_REQUEST_EVENT_NONBLOCK
            RequestOrdinal = ExpectedCount - 1
        ElseIf AliasText = "MPI_Wait" Then
            ExpectedCount = 2: EventKind = MPI_REQUEST_EVENT_WAIT
            RequestOrdinal = 0
        ElseIf AliasText = "MPI_Waitall" Then
            ExpectedCount = 3: EventKind = MPI_REQUEST_EVENT_WAIT
            RequestOrdinal = 1
        Else
            Continue For
        End If
        Dim As LongInt NodeId = Schema27Number(CallRow, 1)
        Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
        If MpiRequestProcedureMatches(ProcedureId, ExpectedCount, _
           RequestOrdinal) = 0 Then
            If TraceEnabled() Then TraceLog _
                "MPI request signature rejected alias=" + AliasText
            Continue For
        End If
        If AliasText = "MPI_Waitall" AndAlso _
           SemanticCallFormal(ProcedureId, 0, "int") = 0 Then Continue For
        Dim As LongInt TargetLocation
        If MpiRequestCallLocation(NodeId, TargetLocation, WorkLeft) = 0 Then
            If TraceEnabled() Then TraceLog _
                "MPI request source target unavailable alias=" + AliasText
            Continue For
        End If
        Dim As LongInt ArgumentNode, BaseSymbol
        Dim As SemanticExpressionFact ArgumentFact
        If MpiRequestSourceArgument(Context, CallSlot, RequestOrdinal, _
           ArgumentNode, ArgumentFact, WorkLeft, FailureText) = 0 Then Return 0
        Dim As String StorageKey = MpiRequestStorage(ArgumentNode, _
            BaseSymbol, WorkLeft)
        If WorkLeft < 0 Then FailureText = "MPI request storage budget exceeded": Return 0
        If Len(StorageKey) = 0 Then
            If TraceEnabled() Then TraceLog _
                "MPI request storage unavailable alias=" + AliasText
            Continue For
        End If
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow < 1 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Context.RecognizedCalls(NodeId) = 1
        If AliasText <> "MPI_Waitall" Then
            If MpiRequestAddStorageEvent(Context, NodeId, PhaseRow, _
               StorageKey, BaseSymbol, EventKind) = 0 Then
                FailureText = "MPI request event capacity exceeded": Return 0
            End If
            Continue For
        End If

        Dim As LongInt CountNode
        Dim As SemanticExpressionFact CountFact
        If MpiRequestSourceArgument(Context, CallSlot, 0, CountNode, _
           CountFact, WorkLeft, FailureText) = 0 Then Return 0
        Dim As ULongInt CountMagnitude
        Dim As Integer CountNegative
        If MemorySizeInteger(CountNode, CountMagnitude, CountNegative) = 0 OrElse _
           CountNegative OrElse CountMagnitude > &H7fffffff Then
            If TraceEnabled() Then TraceLog _
                "MPI Waitall count is not an exact nonnegative constant"
            Continue For
        End If
        Dim As LongInt CountValue = CLngInt(CountMagnitude)
        If CountValue = 0 Then Continue For
        Dim As LongInt RawNode = ArgumentNode, UnwrapDepth
        Do While RawNode > 0 AndAlso RawNode <= UBound(ContractNodes) AndAlso _
                 (ContractNodes(RawNode).ClassId = _
                      FBLINT_SEMANTIC_NODE_CLASS_ADDROF OrElse _
                  ContractNodes(RawNode).ClassId = _
                      FBLINT_SEMANTIC_NODE_CLASS_CONV)
            WorkLeft -= 1: UnwrapDepth += 1
            If WorkLeft < 0 OrElse UnwrapDepth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
                FailureText = "MPI Waitall input is too deep": Return 0
            RawNode = ContractNodes(RawNode).LeftId
        Loop
        If MpiRequestArrayReference(RawNode) Then
            Dim As LongInt ArraySymbol, FirstIndex, LowerBound, UpperBound, ReceiverNode
            Dim As Integer HasSelection = MpiRequestArraySelection(RawNode, _
                ArraySymbol, FirstIndex, ReceiverNode, WorkLeft)
            Dim As Integer HasBounds
            If HasSelection Then HasBounds = MpiRequestArrayBounds( _
                ArraySymbol, LowerBound, UpperBound, WorkLeft)
            If TraceEnabled() Then TraceLog "MPI Waitall array symbol=" + _
                LTrim(Str(ArraySymbol)) + " first=" + LTrim(Str(FirstIndex)) + _
                " count=" + LTrim(Str(CountValue)) + " lower=" + _
                LTrim(Str(LowerBound)) + " upper=" + LTrim(Str(UpperBound)) + _
                " selection=" + LTrim(Str(HasSelection)) + _
                " bounds=" + LTrim(Str(HasBounds))
            If HasSelection = 0 OrElse HasBounds = 0 OrElse _
               FirstIndex < LowerBound OrElse _
               CountValue - 1 > UpperBound - FirstIndex Then _
                Continue For
            Dim As String Prefix = MpiRequestArrayPrefix(ArraySymbol, ReceiverNode, BaseSymbol, WorkLeft)
            If Len(Prefix) = 0 Then Continue For
            For Offset As LongInt = 0 To CountValue - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "MPI Waitall extent budget exceeded": Return 0
                Dim As String ElementKey = Prefix + LTrim(Str(FirstIndex + Offset))
                If MpiRequestAddStorageEvent(Context, NodeId, PhaseRow, _
                   ElementKey, BaseSymbol, EventKind) = 0 Then
                    FailureText = "MPI Waitall event capacity exceeded": Return 0
                End If
            Next Offset
        ElseIf CountValue = 1 Then
            If MpiRequestAddStorageEvent(Context, NodeId, PhaseRow, _
               StorageKey, BaseSymbol, EventKind) = 0 Then
                FailureText = "MPI Waitall scalar event capacity exceeded": Return 0
            End If
        End If
    Next CallSlot
    Return -1
End Function

Private Function MpiRequestIndexUnknownWrites(ByRef Context As MpiRequestContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        Dim As LongInt NodeId = Schema27Number(CallRow, 1)
        If Context.RecognizedCalls(NodeId) Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        Dim As LongInt ArgumentSlot = Context.Calls.Nodes(CallSlot).RightSlot
        Do While ArgumentSlot > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "MPI opaque call budget exceeded": Return 0
            Dim As LongInt ArgumentRow = Context.Calls.Nodes(ArgumentSlot).RowIndex
            If Schema27Number(ArgumentRow, 4) <> MPI_REQUEST_ARGUMENT_NODE Then
                FailureText = "MPI opaque call argument chain is inconsistent": Return 0
            End If
            Dim As LongInt InputSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
            If InputSlot > 0 Then
                Dim As LongInt InputNode = Schema27Number( _
                    Context.Calls.Nodes(InputSlot).RowIndex, 1)
                If InputNode > 0 AndAlso _
                   ContractNodes(InputNode).ClassId = _
                       FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                    Dim As LongInt BaseSymbol
                    Dim As String StorageKey = MpiRequestStorage(InputNode, _
                        BaseSymbol, WorkLeft)
                    If Len(StorageKey) > 0 Then
                        If MpiRequestAddStorageEvent(Context, NodeId, PhaseRow, _
                           StorageKey, BaseSymbol, MPI_REQUEST_EVENT_UNKNOWN, _
                           -1) = 0 Then
                            FailureText = "MPI opaque call event capacity exceeded": Return 0
                        End If
                    End If
                End If
            End If
            ArgumentSlot = Context.Calls.Nodes(ArgumentSlot).RightSlot
        Loop
    Next CallSlot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "MPI assignment budget exceeded": Return 0
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
        Dim As LongInt BaseSymbol
        Dim As String StorageKey = MpiRequestStorage( _
            ContractNodes(NodeId).LeftId, BaseSymbol, WorkLeft)
        If Len(StorageKey) = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If MpiRequestAddStorageEvent(Context, NodeId, PhaseRow, StorageKey, _
           BaseSymbol, MPI_REQUEST_EVENT_UNKNOWN, -1) = 0 Then
            FailureText = "MPI assignment event capacity exceeded": Return 0
        End If
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Path-sensitive request state
' -------------------------------------------------------------------------

Private Function MpiRequestEvaluate(ByVal NodeId As LongInt, _
    ByVal KeySlot As LongInt, ByVal Incoming As Integer, _
    ByRef Context As MpiRequestContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return Incoming
    Dim As Integer State = Incoming
    Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        Do While EdgeRow > 0
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
            Case "true": TrueId = Schema27Number(EdgeRow, 2)
            Case "false": FalseId = Schema27Number(EdgeRow, 2)
            End Select
            EdgeRow = Context.NextEvaluationEdges(EdgeRow)
        Loop
        State = MpiRequestEvaluate(ConditionId, KeySlot, State, Context, _
            WorkLeft, Publish, Depth + 1)
        Return MpiRequestEvaluate(TrueId, KeySlot, State, Context, _
            WorkLeft, Publish, Depth + 1) Or _
            MpiRequestEvaluate(FalseId, KeySlot, State, Context, _
            WorkLeft, Publish, Depth + 1)
    End If
    Do While EdgeRow > 0
        State = MpiRequestEvaluate(Schema27Number(EdgeRow, 2), KeySlot, _
            State, Context, WorkLeft, Publish, Depth + 1)
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop
    Dim As LongInt EventSlot = Context.EventHeads(NodeId)
    Do While EventSlot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return State
        If Context.EventKeys(EventSlot) = KeySlot Then
            Select Case Context.EventKinds(EventSlot)
            Case MPI_REQUEST_EVENT_NONBLOCK
                If Publish AndAlso (State And MPI_REQUEST_STATE_ACTIVE) Then _
                    Context.DoubleFindings(NodeId) = 1
                State = MPI_REQUEST_STATE_ACTIVE
            Case MPI_REQUEST_EVENT_WAIT
                If Publish AndAlso (State And MPI_REQUEST_STATE_NONE) Then _
                    Context.UnmatchedFindings(NodeId) = 1
                State = MPI_REQUEST_STATE_WAITED Or _
                    (State And MPI_REQUEST_STATE_UNKNOWN)
            Case MPI_REQUEST_EVENT_UNKNOWN
                State = MPI_REQUEST_STATE_UNKNOWN
            End Select
        End If
        EventSlot = Context.EventNext(EventSlot)
    Loop
    Return State
End Function

Private Sub MpiRequestAnalyzeKey(ByVal KeySlot As LongInt, _
    ByRef Context As MpiRequestContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer)
    Dim As LongInt PhaseRow = Context.KeyPhases(KeySlot)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount Then Exit Sub
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Context.Incoming(EntrySlot) = MPI_REQUEST_STATE_NONE
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As Integer State = MpiRequestEvaluate(NodeId, KeySlot, _
            Context.Incoming(Slot), Context, WorkLeft, 0)
        If Context.Blocks(Slot).Terminates Then Continue Do
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 Then
                Dim As Integer Joined = Context.Incoming(TargetSlot) Or State
                If Joined <> Context.Incoming(TargetSlot) Then
                    Context.Incoming(TargetSlot) = Joined
                    If Context.Queued(TargetSlot) = 0 Then
                        If QueueCount > Context.BlockCount Then WorkLeft = -1: Exit Do
                        Context.Queue(WriteIndex) = TargetSlot
                        WriteIndex = (WriteIndex + 1) Mod (Context.BlockCount + 1)
                        QueueCount += 1: Context.Queued(TargetSlot) = 1
                    End If
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If Publish = 0 OrElse WorkLeft < 0 Then Exit Sub
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        If Context.Incoming(Slot) <> 0 Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As Integer Ignored = MpiRequestEvaluate(NodeId, KeySlot, _
                Context.Incoming(Slot), Context, WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

Private Function MpiRequestOriginEvaluate(ByVal NodeId As LongInt, _
    ByVal KeySlot As LongInt, ByVal OriginEvent As LongInt, _
    ByVal Incoming As Integer, ByRef Context As MpiRequestContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return Incoming
    Dim As Integer State = Incoming
    Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        Do While EdgeRow > 0
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
            Case "true": TrueId = Schema27Number(EdgeRow, 2)
            Case "false": FalseId = Schema27Number(EdgeRow, 2)
            End Select
            EdgeRow = Context.NextEvaluationEdges(EdgeRow)
        Loop
        State = MpiRequestOriginEvaluate(ConditionId, KeySlot, OriginEvent, _
            State, Context, WorkLeft, Depth + 1)
        Return MpiRequestOriginEvaluate(TrueId, KeySlot, OriginEvent, State, _
            Context, WorkLeft, Depth + 1) Or _
            MpiRequestOriginEvaluate(FalseId, KeySlot, OriginEvent, State, _
            Context, WorkLeft, Depth + 1)
    End If
    Do While EdgeRow > 0
        State = MpiRequestOriginEvaluate(Schema27Number(EdgeRow, 2), _
            KeySlot, OriginEvent, State, Context, WorkLeft, Depth + 1)
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop
    Dim As LongInt EventSlot = Context.EventHeads(NodeId)
    Do While EventSlot > 0
        If Context.EventKeys(EventSlot) = KeySlot Then
            Select Case Context.EventKinds(EventSlot)
            Case MPI_REQUEST_EVENT_NONBLOCK
                If EventSlot = OriginEvent Then
                    State = MPI_REQUEST_ORIGIN_ACTIVE
                ElseIf State And MPI_REQUEST_ORIGIN_ACTIVE Then
                    State = MPI_REQUEST_ORIGIN_OFF
                End If
            Case MPI_REQUEST_EVENT_WAIT
                If State And MPI_REQUEST_ORIGIN_ACTIVE Then _
                    State = MPI_REQUEST_ORIGIN_OFF
            Case MPI_REQUEST_EVENT_UNKNOWN
                If State And MPI_REQUEST_ORIGIN_ACTIVE Then _
                    State = MPI_REQUEST_ORIGIN_UNKNOWN
            End Select
        End If
        EventSlot = Context.EventNext(EventSlot)
    Loop
    Return State
End Function

Private Function MpiRequestLocalKey(ByRef Context As MpiRequestContext, _
    ByVal KeySlot As LongInt) As Integer
    Dim As LongInt SymbolId = Context.KeyBaseSymbols(KeySlot)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM
    Return ((ContractSymbols(SymbolId).Attributes And _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
        (ContractSymbols(SymbolId).Attributes And Rejected) = 0)
End Function

Private Sub MpiRequestAnalyzeOrigin(ByVal OriginEvent As LongInt, _
    ByRef Context As MpiRequestContext, ByRef WorkLeft As LongInt)
    Dim As LongInt KeySlot = Context.EventKeys(OriginEvent)
    If MpiRequestLocalKey(Context, KeySlot) = 0 Then Exit Sub
    Dim As LongInt PhaseRow = Context.KeyPhases(KeySlot)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount Then Exit Sub
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Context.Incoming(EntrySlot) = MPI_REQUEST_ORIGIN_OFF
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As Integer State = MpiRequestOriginEvaluate(NodeId, KeySlot, _
            OriginEvent, Context.Incoming(Slot), Context, WorkLeft)
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If Schema27Value(EdgeRow, 4) = "procedure-exit" AndAlso _
               (State And MPI_REQUEST_ORIGIN_ACTIVE) Then _
                Context.MissingFindings(Context.EventNodes(OriginEvent)) = 1
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso Context.Blocks(Slot).Terminates = 0 Then
                Dim As Integer Joined = Context.Incoming(TargetSlot) Or State
                If Joined <> Context.Incoming(TargetSlot) Then
                    Context.Incoming(TargetSlot) = Joined
                    If Context.Queued(TargetSlot) = 0 Then
                        If QueueCount > Context.BlockCount Then WorkLeft = -1: Exit Do
                        Context.Queue(WriteIndex) = TargetSlot
                        WriteIndex = (WriteIndex + 1) Mod (Context.BlockCount + 1)
                        QueueCount += 1: Context.Queued(TargetSlot) = 1
                    End If
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
End Sub

' -------------------------------------------------------------------------
' Model qualification and atomic publication
' -------------------------------------------------------------------------

Private Function MpiRequestIndex(ByRef Context As MpiRequestContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then Return 0
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - _
        (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        FailureText = "MPI request reachability is incomplete": Return 0
    End If
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then Return 0
    ReDim Context.EvaluationHeads(0 To UBound(ContractNodes))
    ReDim Context.NextEvaluationEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)
    ReDim Context.Incoming(0 To Context.BlockCount)
    ReDim Context.Queued(0 To Context.BlockCount)
    ReDim Context.Queue(0 To Context.BlockCount)
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.ActivePhases(0 To Schema27RowCount)
    ReDim Context.RecognizedCalls(0 To UBound(ContractNodes))
    ReDim Context.EventHeads(0 To UBound(ContractNodes))
    ReDim Context.DoubleFindings(0 To UBound(ContractNodes))
    ReDim Context.UnmatchedFindings(0 To UBound(ContractNodes))
    ReDim Context.MissingFindings(0 To UBound(ContractNodes))
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), Context.BlockCount, _
        Context.EvaluationHeads(), Tails(), Context.NextEvaluationEdges(), _
        Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    If WorkLeft < 0 Then FailureText = "MPI execution index budget exceeded": Return 0
    If MpiRequestIndexKnownCalls(Context, WorkLeft, FailureText) = 0 OrElse _
       MpiRequestIndexUnknownWrites(Context, WorkLeft, FailureText) = 0 Then Return 0
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "MPI control-flow budget exceeded": Return 0
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If Context.Blocks(Slot).HasOpaqueFlow OrElse _
           Context.Blocks(Slot).HasEmbeddedAssembly Then _
            Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|" + _
               "subroutine-return|") <> 0 Then Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    For PhaseRow As LongInt = 1 To UBound(Context.ActivePhases)
        If Context.ActivePhases(PhaseRow) AndAlso _
           (Context.UnknownPhases(PhaseRow) OrElse _
            Context.UnsafePhases(PhaseRow)) Then
            FailureText = "MPI request path is opaque": Return 0
        End If
    Next PhaseRow
    Return -1
End Function

Private Sub MpiRequestPublish(ByRef RootPath As String, _
    ByRef Context As MpiRequestContext)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If Context.DoubleFindings(NodeId) Then _
            MemorySemanticReport RootPath, NodeId, MPI_REQUEST_RULE_ID, _
                "this MPI request may already own an unfinished nonblocking operation.", _
                "pair"
        If Context.UnmatchedFindings(NodeId) Then _
            MemorySemanticReport RootPath, NodeId, MPI_REQUEST_RULE_ID, _
                "this MPI completion may have no matching nonblocking operation on this path.", _
                "pair"
        If Context.MissingFindings(NodeId) Then _
            MemorySemanticReport RootPath, NodeId, MPI_REQUEST_RULE_ID, _
                "this nonblocking MPI operation may leave scope without completing its request.", _
                "pair"
    Next NodeId
End Sub

Sub RunMpiRequestChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse _
       RuleIsEnabled(MPI_REQUEST_RULE_ID, IIf(MPI_REQUEST_RULE_ID = _
           "FBL-PAIR-008", "pair", "ptr")) = 0 Then Exit Sub
    TraceLog "MPI request rule started for " + RootPath
    Dim As String Capabilities(0 To 5) = {"lowered-ast", _
        "parsed-expression-origins", "selected-call-argument-inputs", _
        "parsed-pointer-indexes", "statement-control-operations", "array-storage-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure _
                    "fb-linter: MPI request inputs are unavailable for " + RootPath
                Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As MpiRequestContext Context
    Dim As LongInt WorkLeft
    Dim As String FailureText
    If MpiRequestIndex(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    TraceLog "MPI request index keys=" + LTrim(Str(Context.KeyCount)) + _
        " events=" + LTrim(Str(Context.EventCount))
    For KeySlot As LongInt = 1 To Context.KeyCount
        MpiRequestAnalyzeKey KeySlot, Context, WorkLeft, -1
    Next KeySlot
    For EventSlot As LongInt = 1 To Context.EventCount
        If Context.EventKinds(EventSlot) = MPI_REQUEST_EVENT_NONBLOCK Then _
            MpiRequestAnalyzeOrigin EventSlot, Context, WorkLeft
    Next EventSlot
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: MPI request propagation budget exceeded for " + RootPath
        Exit Sub
    End If
    If TraceEnabled() Then
        Dim As LongInt DoubleCount, UnmatchedCount, MissingCount
        For NodeId As LongInt = 1 To UBound(ContractNodes)
            DoubleCount += Context.DoubleFindings(NodeId)
            UnmatchedCount += Context.UnmatchedFindings(NodeId)
            MissingCount += Context.MissingFindings(NodeId)
        Next NodeId
        TraceLog "MPI request findings double=" + LTrim(Str(DoubleCount)) + _
            " unmatched=" + LTrim(Str(UnmatchedCount)) + _
            " missing=" + LTrim(Str(MissingCount))
    End If
    MpiRequestPublish RootPath, Context
End Sub

#EndIf
' end of fb_linter_mpi_request.bi
