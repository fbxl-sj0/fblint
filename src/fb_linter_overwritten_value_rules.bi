''
'' Project: fb-linter path-sensitive dead-store analysis
'' File: fb_linter_overwritten_value_rules.bi
'' Purpose: Prove when a source local scalar store has no later value read.
'' Responsibilities: Exact store identity, backward liveness and atomic reports.
'' This file intentionally does NOT infer references from names, analyze
'' aggregate storage or remove assignments whose right side may have effects.
''
#Ifndef FB_LINTER_OVERWRITTEN_VALUE_RULES_BI
#Define FB_LINTER_OVERWRITTEN_VALUE_RULES_BI

Const DEAD_STORE_RULE_ID As String = "FBL-DATA-006"
Const DEAD_STORE_RULE_CATEGORY As String = "data-flow"

Const DEAD_STORE_ACCESS_READ As UByte = 1
Const DEAD_STORE_ACCESS_WRITE As UByte = 2
Const DEAD_STORE_ACCESS_READ_WRITE As UByte = 3
Const DEAD_STORE_ACCESS_ESCAPE As UByte = 4
Const DEAD_STORE_ACCESS_INVALID As UByte = 255
Const DEAD_STORE_FINDING_LIMIT As LongInt = 4096
' FBC AST_OPOPT_ALLOCRES: a cleared bit on an evaluated BOP/UOP means
' the result overwrites its left operand instead of allocating a result.
Const DEAD_STORE_ALLOCATE_RESULT As LongInt = 1

Type DeadStoreRecord
    Site As FormalSpanFinding
    TargetId As LongInt
    StatementRow As LongInt
    BindingCount As LongInt
    Reportable As UByte
    SelfCopy As UByte
    Initializer As UByte
End Type

Type DeadStoreContext
    Blocks(Any) As CompilerControlBlock
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    Heads(Any) As LongInt
    Tails(Any) As LongInt
    NextEdges(Any) As LongInt
    PreviousEdges(Any) As LongInt
    EvaluationParentHeads(Any) As LongInt
    NextEvaluationParents(Any) As LongInt
    NodeBindings(Any) As LongInt
    NodeRoles(Any) As UByte
    VisitedNodes(Any) As UByte
    BindingRows(Any) As LongInt
    BindingSymbols(Any) As LongInt
    BindingRoles(Any) As UByte
    BindingLinked(Any) As UByte
    BindingMapped(Any) As UByte
    BindingOccurrences(Any) As UByte
    BindingStores(Any) As LongInt
    CandidateSymbols(Any) As UByte
    UnsafeSymbols(Any) As UByte
    SymbolPhases(Any) As LongInt
    SymbolHasStore(Any) As UByte
    UnsafePhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    LiveIn(Any) As UByte
    LiveOut(Any) As UByte
    Findings(Any) As UByte
    BlockCount As LongInt
End Type

Private Sub DeadStoreFailure(ByRef MessageText As String)
    RecordAnalysisFailure MessageText
End Sub

'' -------------------------------------------------------------------------
'' Candidate storage and exact source assignments
'' -------------------------------------------------------------------------

Private Function DeadStoreCanonicalSymbol(ByVal SymbolId As LongInt) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return ContractSymbols(SymbolId).CanonicalId
End Function

Private Function DeadStoreCandidate(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .ArrayRank <> 0 Then Return 0
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM)) <> 0 Then Return 0
        If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           ContractSymbols(.OwnerId).OriginText <> "source" OrElse _
           ContractSymbols(.OwnerId).BodyHasOpaqueCode Then Return 0
        If (.DataTypeId And &H1E0ll) <> 0 Then Return -1
        Dim As ConversionNumericType NumericType
        Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
        If SymbolRow = 0 Then Return 0
        Return NumericSemanticType(.DataTypeId, .SubTypeId, NumericType, _
            Schema27Rows(SymbolRow).ModuleOrdinal)
    End With
End Function

Private Function DeadStoreTarget(ByRef Storage As AssignmentStorage, _
    NodeRows() As Long) As LongInt
    Dim As String Payload = Schema27Value( _
        NodeRows(Storage.NodeBase + Storage.LeftRoot), 4)
    If FblintTsvField(Payload, 0) <> "17" OrElse _
       FblintTsvField(Payload, 6) <> "0" OrElse _
       FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Return DeadStoreCanonicalSymbol(ValLng(FblintTsvField(Payload, 3)))
End Function

Private Function DeadStoreBindingInside(ByVal BindingId As LongInt, _
    ByVal DestinationRow As LongInt) As Integer
    Dim As LongInt BindingRow = Schema27Find( _
        "LOC", "binding", LTrim(Str(BindingId)), "range")
    If Schema27Value(BindingRow, 11) <> "mapped" OrElse _
       Schema27Value(DestinationRow, 11) <> "mapped" OrElse _
       Schema27Value(BindingRow, 4) <> Schema27Value(DestinationRow, 4) Then _
        Return 0
    Dim As LongInt FirstLine = Schema27Number(BindingRow, 5)
    Dim As LongInt FirstColumn = Schema27Number(BindingRow, 6)
    Dim As LongInt LastLine = Schema27Number(BindingRow, 7)
    Dim As LongInt LastColumn = Schema27Number(BindingRow, 8)
    Dim As LongInt DestinationFirst = Schema27Number(DestinationRow, 5)
    Dim As LongInt DestinationLast = Schema27Number(DestinationRow, 7)
    If FirstLine < DestinationFirst OrElse LastLine > DestinationLast Then Return 0
    If FirstLine = DestinationFirst AndAlso _
       FirstColumn < Schema27Number(DestinationRow, 6) Then Return 0
    If LastLine = DestinationLast AndAlso _
       LastColumn > Schema27Number(DestinationRow, 8) Then Return 0
    Return -1
End Function

Private Function DeadStoreAccessCode(ByRef RoleText As String) As UByte
    Select Case RoleText
    Case "read": Return DEAD_STORE_ACCESS_READ
    Case "write": Return DEAD_STORE_ACCESS_WRITE
    Case "read-write": Return DEAD_STORE_ACCESS_READ_WRITE
    Case "address", "byref": Return DEAD_STORE_ACCESS_ESCAPE
    End Select
    Return DEAD_STORE_ACCESS_INVALID
End Function

Private Function DeadStoreIndexStores(ByRef Context As DeadStoreContext, _
    Stores() As AssignmentStorage, ByVal StoreCount As LongInt, _
    NodeRows() As Long, Records() As DeadStoreRecord, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Records(0 To StoreCount)
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String Payload = Schema27Value(Stores(Slot).Input.PropertyRow, 4)
        Dim As String KindText = FblintTsvField(Payload, 2)
        If Schema20Choice(KindText, "|copy|compound|initializer|") = 0 OrElse _
           FblintTsvField(Payload, 4) <> "builtin" Then Continue For
        Dim As LongInt SymbolId = DeadStoreTarget(Stores(Slot), NodeRows())
        If SymbolId < 1 OrElse SymbolId > UBound(Context.CandidateSymbols) OrElse _
           Context.CandidateSymbols(SymbolId) = 0 Then Continue For
        ' The original checker excludes assignments written by macros.
        ' Their expanded destination is not an exact written binding site.
        ' Binding/escape checks below still protect the surrounding flow.
        If Stores(Slot).MacroOriginRow Then Continue For
        With Records(Slot)
            .TargetId = SymbolId
            .StatementRow = Stores(Slot).Input.StatementRow
            .Reportable = 1
            If KindText = "initializer" Then .Initializer = 1
            If SelfAssignmentSite(Stores(Slot), .Site, WorkLeft, FailureText) = 0 Then Return 0
        End With
        If KindText = "copy" Then
            Dim As String Keys()
            If SelfAssignmentKeys(Stores(Slot), NodeRows(), Keys(), _
               WorkLeft, FailureText) = 0 Then Return 0
            If Len(Keys(Stores(Slot).LeftRoot)) > 0 AndAlso _
               Keys(Stores(Slot).LeftRoot) = Keys(Stores(Slot).RightRoot) Then _
                Records(Slot).SelfCopy = 1
        End If
        Context.SymbolHasStore(SymbolId) = 1
    Next Slot
    Return -1
End Function

Declare Function DeadStoreEvaluatedNode(ByVal NodeId As LongInt, _
    ByRef Context As DeadStoreContext, ByRef WorkLeft As LongInt) As Integer

Private Function DeadStoreMapInPlaceWrites(ByRef Context As DeadStoreContext, _
    Stores() As AssignmentStorage, ByVal StoreCount As LongInt, _
    Records() As DeadStoreRecord, ByVal BindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ' The assembler backend can replace "x = x op y" with a BOP/UOP
    ' that writes its left operand. The original assignment destination
    ' and write binding remain, but the deleted assignment has no live
    ' native node link. Preserve the separate read on the left operand
    ' and place the write on the evaluated operator, after its children.
    ' Backward liveness then visits the write before the operand reads.
    For BlockSlot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(BlockSlot).NodeRow, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_UOP Then Continue For
            If .OperatorOptionsKnown = 0 OrElse _
               (.OperatorOptions And DEAD_STORE_ALLOCATE_RESULT) <> 0 Then Continue For
            Dim As LongInt LeftId = .LeftId
            Dim As Integer ConversionDepth
            Do While LeftId > 0 AndAlso LeftId <= UBound(ContractNodes) AndAlso _
                     ContractNodes(LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                WorkLeft -= 1: ConversionDepth += 1
                If WorkLeft < 0 OrElse ConversionDepth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return 0
                ' The optimizer also accepts a cast that preserves storage.
                ' A real conversion allocates a value and cannot be its target.
                If Schema27Value(Schema27Find("K", "node", LTrim(Str(LeftId)), _
                   "conversion"), 4) <> "0" Then Exit Do
                LeftId = ContractNodes(LeftId).LeftId
            Loop
            If LeftId < 1 OrElse LeftId > UBound(ContractNodes) Then Return 0
            If ContractNodes(LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               ContractNodes(LeftId).ByteOffset <> 0 Then Continue For
            Dim As LongInt SymbolId = DeadStoreCanonicalSymbol(ContractNodes(LeftId).SymbolId)
            If SymbolId < 1 OrElse Context.CandidateSymbols(SymbolId) = 0 Then Continue For
            Dim As LongInt ReadBinding = Context.NodeBindings(LeftId)
            If ReadBinding < 1 OrElse ReadBinding > BindingCount Then Continue For
            If Context.BindingRoles(ReadBinding) <> DEAD_STORE_ACCESS_READ Then Continue For
            Dim As LongInt StatementRow = Context.Blocks(BlockSlot).OwnerRow
            Dim As LongInt MatchStore
            For StoreSlot As LongInt = 1 To StoreCount
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Records(StoreSlot).Reportable = 0 OrElse Records(StoreSlot).Initializer OrElse _
                   Records(StoreSlot).TargetId <> SymbolId OrElse _
                   Records(StoreSlot).StatementRow <> StatementRow Then Continue For
                If MatchStore Then
                    FailureText = "dead-store in-place operation matches multiple source stores": Return 0
                End If
                MatchStore = StoreSlot
            Next StoreSlot
            If MatchStore = 0 Then Continue For
            Dim As LongInt WriteBinding
            For BindingId As LongInt = 1 To BindingCount
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Context.BindingSymbols(BindingId) <> SymbolId OrElse _
                   Context.BindingMapped(BindingId) OrElse _
                   Context.BindingRoles(BindingId) <> DEAD_STORE_ACCESS_WRITE Then Continue For
                Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingId)))
                If Schema27Value(OwnerRow, 3) <> Schema27Value(StatementRow, 1) OrElse _
                   DeadStoreBindingInside(BindingId, Stores(MatchStore).LocationRow) = 0 Then Continue For
                If WriteBinding Then
                    FailureText = "dead-store in-place operation has multiple source writes": Return 0
                End If
                WriteBinding = BindingId
            Next BindingId
            If WriteBinding = 0 Then Continue For
            If Context.NodeBindings(NodeId) Then
                FailureText = "dead-store in-place operation already owns a binding": Return 0
            End If
            Context.NodeBindings(NodeId) = WriteBinding
            Context.BindingMapped(WriteBinding) = 1
            Dim As LongInt PhaseRow = Context.Blocks(BlockSlot).PhaseRow
            If Context.SymbolPhases(SymbolId) = 0 Then
                Context.SymbolPhases(SymbolId) = PhaseRow
            ElseIf Context.SymbolPhases(SymbolId) <> PhaseRow Then
                Context.UnsafeSymbols(SymbolId) = 1
            End If
        End With
    Next BlockSlot
    Return -1
End Function

Private Function DeadStoreMapInitializer(ByVal StoreSlot As LongInt, _
    ByRef Record As DeadStoreRecord, ByRef Context As DeadStoreContext, _
    ByVal BindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If Record.Initializer = 0 Then Return -1
    Dim As LongInt SymbolId = Record.TargetId
    Dim As LongInt NodeId = ContractSymbols(SymbolId).InitializerAssignmentId
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
       ContractNodes(NodeId).InitializationFlag = 0 OrElse _
       DeadStoreEvaluatedNode(NodeId, Context, WorkLeft) = 0 Then
        FailureText = "dead-store initializer has no exact evaluated assignment"
        Return 0
    End If
    Dim As LongInt TargetNode = ContractNodes(NodeId).LeftId
    Dim As LongInt NodeOwnerRow = Schema27Find( _
        "OWN", "node", LTrim(Str(NodeId)))
    If TargetNode < 1 OrElse TargetNode > UBound(ContractNodes) OrElse _
       ContractNodes(TargetNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       DeadStoreCanonicalSymbol(ContractNodes(TargetNode).SymbolId) <> SymbolId OrElse _
       Schema27Number(NodeOwnerRow, 3) <> Schema27Number(Record.StatementRow, 1) Then
        FailureText = "dead-store initializer identity is inconsistent"
        Return 0
    End If

    Dim As LongInt MatchedBinding
    For BindingId As LongInt = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.BindingSymbols(BindingId) <> SymbolId OrElse _
           Schema27Value(Context.BindingRows(BindingId), 2) <> "declaration" Then _
            Continue For
        Dim As LongInt OwnerRow = Schema27Find( _
            "OWN", "binding", LTrim(Str(BindingId)))
        If Schema27Value(OwnerRow, 3) = _
           LTrim(Str(Schema27Number(Record.StatementRow, 1))) Then
            If MatchedBinding <> 0 Then
                FailureText = "dead-store initializer has multiple declaration bindings"
                Return 0
            End If
            MatchedBinding = BindingId
        End If
    Next BindingId
    If MatchedBinding = 0 OrElse Context.NodeBindings(TargetNode) <> 0 Then
        FailureText = "dead-store initializer declaration binding is incomplete"
        Return 0
    End If

    Context.BindingRoles(MatchedBinding) = DEAD_STORE_ACCESS_WRITE
    Context.BindingLinked(MatchedBinding) = 1
    Context.BindingMapped(MatchedBinding) = 1
    Context.BindingStores(MatchedBinding) = StoreSlot
    Context.NodeBindings(TargetNode) = MatchedBinding
    Record.BindingCount = 1
    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
    If PhaseRow = 0 Then
        FailureText = "dead-store initializer has no compiler phase"
        Return 0
    End If
    If Context.SymbolPhases(SymbolId) = 0 Then
        Context.SymbolPhases(SymbolId) = PhaseRow
    ElseIf Context.SymbolPhases(SymbolId) <> PhaseRow Then
        FailureText = "dead-store initializer crosses compiler phases"
        Return 0
    End If

    Dim As LongInt LocationRow = Schema27Find( _
        "LOC", "binding", LTrim(Str(MatchedBinding)), "range")
    Dim As LongInt SourceRow = Schema27Find( _
        "SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find( _
        "FILE", Schema27Value(SourceRow, 3))
    If LocationRow = 0 OrElse FileRow = 0 OrElse _
       Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "dead-store initializer source position is incomplete"
        Return 0
    End If
    With Record.Site
        .Path = Schema27Value(FileRow, 2)
        .LineNumber = CInt(Schema27Number(LocationRow, 5))
        .ColumnNumber = CInt(Schema27Number(LocationRow, 6) + 1)
    End With
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Compiler evaluation and binding closure
'' -------------------------------------------------------------------------

Private Function DeadStoreIndexEvaluation(ByRef Context As DeadStoreContext, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then Return 0
        If Context.Heads(ParentId) = 0 Then
            Context.Heads(ParentId) = RowIndex
        Else
            Context.NextEdges(Context.Tails(ParentId)) = RowIndex
            Context.PreviousEdges(RowIndex) = Context.Tails(ParentId)
        End If
        Context.Tails(ParentId) = RowIndex
        Context.NextEvaluationParents(RowIndex) = _
            Context.EvaluationParentHeads(ChildId)
        Context.EvaluationParentHeads(ChildId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function DeadStoreReachesRoot(ByVal NodeId As LongInt, _
    ByVal RootId As LongInt, ByRef Context As DeadStoreContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If NodeId = RootId Then Return -1
    If NodeId < 1 OrElse NodeId > UBound(Context.EvaluationParentHeads) Then Return 0
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As LongInt EdgeRow = Context.EvaluationParentHeads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = Schema27Number(EdgeRow, 1)
        If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
           ContractNodes(ParentId).RootId = RootId AndAlso _
           DeadStoreReachesRoot(ParentId, RootId, Context, _
               WorkLeft, Depth + 1) Then Return -1
        EdgeRow = Context.NextEvaluationParents(EdgeRow)
    Loop
    Return 0
End Function

Private Function DeadStoreEvaluatedNode(ByVal NodeId As LongInt, _
    ByRef Context As DeadStoreContext, ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt RootId = ContractNodes(NodeId).RootId
    If RootId < 1 OrElse RootId > UBound(ContractNodes) OrElse _
       DeadStoreReachesRoot(NodeId, RootId, Context, WorkLeft) = 0 Then Return 0
    Dim As LongInt RootRow = Schema27Find("N", LTrim(Str(RootId)))
    Dim As LongInt Slot = Schema27Rows(RootRow).WorkOrdinal
    Return (Slot > 0 AndAlso Slot <= Context.BlockCount AndAlso _
        Context.Blocks(Slot).NodeRow = RootRow)
End Function

Private Function DeadStoreIndexBindings(ByRef Context As DeadStoreContext, _
    ByVal BindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If DeadStoreCandidate(SymbolId) Then Context.CandidateSymbols(SymbolId) = 1
    Next SymbolId

    Dim As LongInt RowIndex = Schema27First("B")
    Dim As LongInt BindingId
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 OrElse BindingId > BindingCount Then Return 0
        Context.BindingRows(BindingId) = RowIndex
        Dim As LongInt SymbolId = DeadStoreCanonicalSymbol( _
            Schema27Number(RowIndex, 1))
        Context.BindingSymbols(BindingId) = SymbolId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then Return 0
        Dim As UByte RoleCode = DeadStoreAccessCode(Schema27Value(RowIndex, 2))
        If Context.BindingRoles(BindingId) = 0 Then
            Context.BindingRoles(BindingId) = RoleCode
        ElseIf Context.BindingRoles(BindingId) <> RoleCode Then
            Context.BindingRoles(BindingId) = DEAD_STORE_ACCESS_INVALID
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               BindingId < 1 OrElse BindingId > BindingCount Then Return 0
            Context.BindingLinked(BindingId) = 1
            Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
            If SymbolId > 0 AndAlso Context.CandidateSymbols(SymbolId) Then
                If ContractNodes(NodeId).ClassId <> _
                   FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
                   DeadStoreCanonicalSymbol(ContractNodes(NodeId).SymbolId) <> _
                   SymbolId Then
                    FailureText = "dead-store binding identity is inconsistent"
                    Return 0
                End If
                If DeadStoreEvaluatedNode(NodeId, Context, WorkLeft) Then
                    If Context.NodeBindings(NodeId) <> 0 AndAlso _
                       Context.NodeBindings(NodeId) <> BindingId Then
                        FailureText = "dead-store node has multiple source bindings"
                        Return 0
                    End If
                    Context.NodeBindings(NodeId) = BindingId
                    Context.BindingMapped(BindingId) = 1
                    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                    If PhaseRow = 0 Then
                        Context.UnsafeSymbols(SymbolId) = 1
                    ElseIf Context.SymbolPhases(SymbolId) = 0 Then
                        Context.SymbolPhases(SymbolId) = PhaseRow
                    ElseIf Context.SymbolPhases(SymbolId) <> PhaseRow Then
                        Context.UnsafeSymbols(SymbolId) = 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For BindingId = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
        If SymbolId < 1 OrElse Context.CandidateSymbols(SymbolId) = 0 OrElse _
           Schema27Value(Context.BindingRows(BindingId), 2) <> "reference" Then _
            Continue For
        Dim As UByte RoleCode = Context.BindingRoles(BindingId)
        If RoleCode = 0 OrElse RoleCode = DEAD_STORE_ACCESS_INVALID Then
            Context.UnsafeSymbols(SymbolId) = 1
        ElseIf RoleCode = DEAD_STORE_ACCESS_ESCAPE Then
            Context.UnsafeSymbols(SymbolId) = 1
        End If
    Next BindingId
    Return -1
End Function

Private Sub DeadStoreAssignNodeRoles(ByVal NodeId As LongInt, _
    ByRef Context As DeadStoreContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0)
    If WorkLeft < 0 Then Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Context.VisitedNodes(NodeId) Then Exit Sub
    Context.VisitedNodes(NodeId) = 1

    Dim As LongInt BindingId = Context.NodeBindings(NodeId)
    If BindingId > 0 Then
        Dim As UByte RoleCode = Context.BindingRoles(BindingId)
        If RoleCode = DEAD_STORE_ACCESS_READ_WRITE Then
            If Context.BindingOccurrences(BindingId) = 255 Then _
                WorkLeft = -1: Exit Sub
            Context.BindingOccurrences(BindingId) += 1
            Context.NodeRoles(NodeId) = IIf( _
                Context.BindingOccurrences(BindingId) = 1, _
                DEAD_STORE_ACCESS_WRITE, DEAD_STORE_ACCESS_READ)
        Else
            Context.BindingOccurrences(BindingId) += 1
            Context.NodeRoles(NodeId) = RoleCode
        End If
    End If

    Dim As LongInt EdgeRow = Context.Tails(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        DeadStoreAssignNodeRoles Schema27Number(EdgeRow, 2), _
            Context, WorkLeft, Depth + 1
        EdgeRow = Context.PreviousEdges(EdgeRow)
    Loop
End Sub

Private Function DeadStoreFinalizeNodeRoles(ByRef Context As DeadStoreContext, _
    ByVal BindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        DeadStoreAssignNodeRoles Schema27Number(Context.Blocks(Slot).NodeRow, 1), _
            Context, WorkLeft
        If WorkLeft < 0 Then Return 0
    Next Slot
    For BindingId As LongInt = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
        If SymbolId < 1 OrElse Context.CandidateSymbols(SymbolId) = 0 OrElse _
           Context.BindingMapped(BindingId) = 0 Then Continue For
        Dim As UByte Count = Context.BindingOccurrences(BindingId)
        If Count = 0 Then
            FailureText = "dead-store evaluated binding was not traversed"
            Return 0
        End If
        If Context.BindingRoles(BindingId) = DEAD_STORE_ACCESS_WRITE AndAlso _
           Count <> 1 Then
            Context.UnsafeSymbols(SymbolId) = 1
        ElseIf Context.BindingRoles(BindingId) = DEAD_STORE_ACCESS_READ_WRITE Then
            If Count = 1 Then
                For NodeId As LongInt = 1 To UBound(Context.NodeBindings)
                    If Context.NodeBindings(NodeId) = BindingId Then
                        Context.NodeRoles(NodeId) = DEAD_STORE_ACCESS_READ_WRITE
                        Exit For
                    End If
                Next NodeId
            ElseIf Count <> 2 Then
                Context.UnsafeSymbols(SymbolId) = 1
            End If
        End If
    Next BindingId
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Control flow and backward liveness
'' -------------------------------------------------------------------------

Private Function DeadStoreIndexFlow(ByRef Context As DeadStoreContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then Return 0
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - _
        (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    If WorkLeft < 0 Then FailureText = "dead-store conditional-flow budget exceeded": Return 0
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), _
       NoReturnProcedures(), WorkLeft) = 0 Then
        FailureText = "dead-store reachability is incomplete"
        Return 0
    End If

    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.LiveIn(0 To Context.BlockCount)
    ReDim Context.LiveOut(0 To Context.BlockCount)
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then Return 0
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
        If Context.Blocks(Slot).HasEmbeddedAssembly OrElse _
           (Context.Blocks(Slot).HasOpaqueFlow AndAlso _
            Context.Blocks(Slot).EmbeddedBound = 0) Then _
            Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") <> 0 Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    Return -1
End Function

Private Function DeadStoreApplyNode(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal LiveAfter As UByte, _
    ByRef Context As DeadStoreContext, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt) As UByte
    If NodeId < 1 OrElse NodeId > UBound(Context.NodeRoles) Then _
        WorkLeft = -1: Return 0
    Dim As UByte RoleCode = Context.NodeRoles(NodeId)
    If RoleCode = 0 Then Return LiveAfter
    Dim As LongInt BindingId = Context.NodeBindings(NodeId)
    If BindingId < 1 OrElse BindingId > UBound(Context.BindingSymbols) Then _
        WorkLeft = -1: Return 0
    If Context.BindingSymbols(BindingId) <> SymbolId Then Return LiveAfter
    Select Case RoleCode
    Case DEAD_STORE_ACCESS_READ
        Return 1
    Case DEAD_STORE_ACCESS_WRITE
        If Publish AndAlso LiveAfter = 0 Then
            Dim As LongInt StoreSlot = Context.BindingStores(BindingId)
            If StoreSlot > 0 Then Context.Findings(StoreSlot) = 1
        End If
        Return 0
    Case DEAD_STORE_ACCESS_READ_WRITE
        If Publish AndAlso LiveAfter = 0 Then
            Dim As LongInt StoreSlot = Context.BindingStores(BindingId)
            If StoreSlot > 0 Then Context.Findings(StoreSlot) = 1
        End If
        Return 1
    End Select
    WorkLeft = -1
    Return 0
End Function

Private Function DeadStoreTransferNode(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal LiveAfter As UByte, _
    ByRef Context As DeadStoreContext, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 Then Return 0
    Dim As UByte LiveValue = DeadStoreApplyNode( _
        NodeId, SymbolId, LiveAfter, Context, Publish, WorkLeft)
    If WorkLeft < 0 Then Return 0

    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        Dim As LongInt EdgeRow = Context.Heads(NodeId)
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
            Case "true": TrueId = Schema27Number(EdgeRow, 2)
            Case "false": FalseId = Schema27Number(EdgeRow, 2)
            Case Else: WorkLeft = -1: Return 0
            End Select
            EdgeRow = Context.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then _
            WorkLeft = -1: Return 0
        Dim As UByte TrueLive = DeadStoreTransferNode( _
            TrueId, SymbolId, LiveValue, Context, Publish, WorkLeft, Depth + 1)
        Dim As UByte FalseLive = DeadStoreTransferNode( _
            FalseId, SymbolId, LiveValue, Context, Publish, WorkLeft, Depth + 1)
        Return DeadStoreTransferNode(ConditionId, SymbolId, _
            TrueLive Or FalseLive, Context, Publish, WorkLeft, Depth + 1)
    End If

    Dim As LongInt EdgeRow = Context.Tails(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        LiveValue = DeadStoreTransferNode(Schema27Number(EdgeRow, 2), _
            SymbolId, LiveValue, Context, Publish, WorkLeft, Depth + 1)
        EdgeRow = Context.PreviousEdges(EdgeRow)
    Loop
    Return LiveValue
End Function

Private Function DeadStoreSuccessorLive(ByVal Slot As LongInt, _
    ByRef Context As DeadStoreContext, ByRef WorkLeft As LongInt) As UByte
    If Context.Blocks(Slot).Terminates Then Return 0
    Dim As UByte Result
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema20Choice(Schema27Value(EdgeRow, 4), _
           "|label|conditional-label|fallthrough|case-label|default-label|") Then
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot < 1 OrElse TargetSlot > Context.BlockCount Then _
                WorkLeft = -1: Return 0
            If Context.Reachable(TargetSlot) Then Result Or= Context.LiveIn(TargetSlot)
        End If
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
    Return Result
End Function

Private Function DeadStoreMarkPhaseReachable(ByVal PhaseRow As LongInt, _
    ByRef Context As DeadStoreContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    If EntryRow < 1 OrElse EntryRow > Schema27RowCount Then Return 0
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount Then Return 0
    If Context.Blocks(EntrySlot).PhaseRow <> PhaseRow Then Return 0

    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Context.Reachable(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop

    Dim Queue(0 To Context.BlockCount - 1) As LongInt
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Queue(0) = EntrySlot
    Context.Reachable(EntrySlot) = 1
    Do While QueueCount > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod Context.BlockCount
        QueueCount -= 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|label|conditional-label|fallthrough|case-label|default-label|") Then
                Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                If TargetSlot < 1 OrElse TargetSlot > Context.BlockCount Then Return 0
                If Context.Blocks(TargetSlot).PhaseRow <> PhaseRow Then Return 0
                If Context.Reachable(TargetSlot) = 0 Then
                    If QueueCount >= Context.BlockCount Then Return 0
                    Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod Context.BlockCount
                    QueueCount += 1
                    Context.Reachable(TargetSlot) = 1
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    Return -1
End Function

Private Sub DeadStoreAnalyzeSymbol(ByVal SymbolId As LongInt, _
    ByRef Context As DeadStoreContext, ByRef WorkLeft As LongInt)
    Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Context.UnsafeSymbols(SymbolId) OrElse Context.UnsafePhases(PhaseRow) OrElse _
       Context.SymbolHasStore(SymbolId) = 0 Then Exit Sub
    If DeadStoreMarkPhaseReachable(PhaseRow, Context, WorkLeft) = 0 Then _
        WorkLeft = -1: Exit Sub

    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        Context.LiveIn(Slot) = 0: Context.LiveOut(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop

    Dim As Integer Changed
    Dim As LongInt PassCount
    Do
        Changed = 0: PassCount += 1
        If PassCount > Context.BlockCount + 1 Then WorkLeft = -1: Exit Sub
        Slot = Context.FirstBlocks(PhaseRow)
        Do While Slot > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            If Context.Reachable(Slot) Then
                Dim As UByte NewOut = DeadStoreSuccessorLive( _
                    Slot, Context, WorkLeft)
                Dim As LongInt RootId = Schema27Number( _
                    Context.Blocks(Slot).NodeRow, 1)
                Dim As UByte NewIn = DeadStoreTransferNode( _
                    RootId, SymbolId, NewOut, Context, 0, WorkLeft)
                If NewOut <> Context.LiveOut(Slot) OrElse _
                   NewIn <> Context.LiveIn(Slot) Then
                    Context.LiveOut(Slot) = NewOut
                    Context.LiveIn(Slot) = NewIn
                    Changed = -1
                End If
            End If
            Slot = Context.NextBlocks(Slot)
        Loop
    Loop While Changed AndAlso WorkLeft >= 0
    If WorkLeft < 0 Then Exit Sub

    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Reachable(Slot) Then
            Dim As LongInt RootId = Schema27Number( _
                Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte Ignored = DeadStoreTransferNode( _
                RootId, SymbolId, Context.LiveOut(Slot), _
                Context, -1, WorkLeft)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

'' -------------------------------------------------------------------------
'' Public rule entry point
'' -------------------------------------------------------------------------

Sub RunSemanticOverwrittenValueChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(DEAD_STORE_RULE_ID, DEAD_STORE_RULE_CATEGORY) = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "dead-store checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleText, _
               "assignment-storage-trees"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, _
               "assignment-initializers"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, _
               "source-access-roles"), 3) = "unavailable" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, _
               "expression-node-links"), 3) = "unavailable" Then
                FailureText = "dead-store semantic observations are unavailable"
                Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As DeadStoreContext Context
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    If DeadStoreIndexFlow(Context, WorkLeft, FailureText) = 0 Then
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As LongInt BindingCount = Schema27Count("B")
    If BindingCount < 0 OrElse _
       BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
        DeadStoreFailure "fb-linter: dead-store binding count is invalid for " + RootPath
        Exit Sub
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.Tails(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.PreviousEdges(0 To Schema27RowCount)
    ReDim Context.EvaluationParentHeads(0 To UBound(ContractNodes))
    ReDim Context.NextEvaluationParents(0 To Schema27RowCount)
    ReDim Context.NodeBindings(0 To UBound(ContractNodes))
    ReDim Context.NodeRoles(0 To UBound(ContractNodes))
    ReDim Context.VisitedNodes(0 To UBound(ContractNodes))
    ReDim Context.BindingRows(0 To BindingCount)
    ReDim Context.BindingSymbols(0 To BindingCount)
    ReDim Context.BindingRoles(0 To BindingCount)
    ReDim Context.BindingLinked(0 To BindingCount)
    ReDim Context.BindingMapped(0 To BindingCount)
    ReDim Context.BindingOccurrences(0 To BindingCount)
    ReDim Context.BindingStores(0 To BindingCount)
    ReDim Context.CandidateSymbols(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeSymbols(0 To UBound(ContractSymbols))
    ReDim Context.SymbolPhases(0 To UBound(ContractSymbols))
    ReDim Context.SymbolHasStore(0 To UBound(ContractSymbols))

    If DeadStoreIndexEvaluation(Context, WorkLeft) = 0 OrElse _
       DeadStoreIndexBindings(Context, BindingCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "dead-store graph indexing budget exceeded"
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As AssignmentStorage Stores()
    Dim As Long NodeRows()
    Dim As LongInt StoreCount, NodeCount
    If IndexAssignmentStorage(Stores(), StoreCount, _
       NodeRows(), NodeCount) = 0 Then
        DeadStoreFailure "fb-linter: dead-store assignment storage is incomplete for " + RootPath
        Exit Sub
    End If
    Dim As DeadStoreRecord Records()
    If DeadStoreIndexStores(Context, Stores(), StoreCount, NodeRows(), _
       Records(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "dead-store assignment indexing budget exceeded"
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ReDim Context.Findings(0 To StoreCount)

    If DeadStoreMapInPlaceWrites(Context, Stores(), StoreCount, Records(), _
       BindingCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "dead-store in-place mapping budget exceeded"
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    For BindingId As LongInt = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
        If SymbolId < 1 OrElse Context.CandidateSymbols(SymbolId) = 0 OrElse _
           Context.BindingMapped(BindingId) = 0 Then Continue For
        If Context.BindingRoles(BindingId) <> DEAD_STORE_ACCESS_WRITE AndAlso _
           Context.BindingRoles(BindingId) <> DEAD_STORE_ACCESS_READ_WRITE Then _
            Continue For
        Dim As LongInt OwnerRow = Schema27Find( _
            "OWN", "binding", LTrim(Str(BindingId)))
        Dim As LongInt StatementRow = Schema27Find( _
            "ST", Schema27Value(OwnerRow, 3))
        Dim As LongInt MatchCount
        For Slot As LongInt = 1 To StoreCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            If Records(Slot).Reportable AndAlso _
               Records(Slot).TargetId = SymbolId AndAlso _
               Records(Slot).StatementRow = StatementRow AndAlso _
               DeadStoreBindingInside(BindingId, Stores(Slot).LocationRow) Then
                MatchCount += 1
                Context.BindingStores(BindingId) = Slot
                Records(Slot).BindingCount += 1
            End If
        Next Slot
        If WorkLeft < 0 Then Exit For
        If MatchCount > 1 Then
            FailureText = "dead-store binding matches multiple source assignments"
            Exit For
        End If
    Next BindingId
    For Slot As LongInt = 1 To StoreCount
        If Records(Slot).Reportable AndAlso Records(Slot).Initializer Then
            If DeadStoreMapInitializer(Slot, Records(Slot), Context, _
               BindingCount, WorkLeft, FailureText) = 0 Then Exit For
        End If
    Next Slot
    If Len(FailureText) OrElse WorkLeft < 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "dead-store initializer mapping budget exceeded"
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 1 To StoreCount
        If Records(Slot).Reportable = 0 Then Continue For
        If Records(Slot).SelfCopy Then Continue For
        If Records(Slot).BindingCount <> 1 Then
            FailureText = "dead-store source assignment at " + _
                LTrim(Str(Records(Slot).Site.LineNumber)) + ":" + _
                LTrim(Str(Records(Slot).Site.ColumnNumber)) + _
                " has " + LTrim(Str(Records(Slot).BindingCount)) + _
                " exact write bindings"
            Exit For
        End If
    Next Slot
    For BindingId As LongInt = 1 To BindingCount
        Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
        If SymbolId < 1 OrElse Context.CandidateSymbols(SymbolId) = 0 OrElse _
           Schema27Value(Context.BindingRows(BindingId), 2) <> "reference" OrElse _
           Context.BindingMapped(BindingId) Then Continue For
        If Context.BindingLinked(BindingId) AndAlso _
           Context.BindingRoles(BindingId) = DEAD_STORE_ACCESS_READ Then _
            Continue For
        Dim As LongInt OwnerRow = Schema27Find( _
            "OWN", "binding", LTrim(Str(BindingId)))
        Dim As LongInt StatementRow = Schema27Find( _
            "ST", Schema27Value(OwnerRow, 3))
        Dim As Integer ElidedSelfCopy
        For Slot As LongInt = 1 To StoreCount
            If Records(Slot).SelfCopy AndAlso _
               Records(Slot).TargetId = SymbolId AndAlso _
               Records(Slot).StatementRow = StatementRow Then
                ElidedSelfCopy = -1
                Exit For
            End If
        Next Slot
        If ElidedSelfCopy = 0 Then Context.UnsafeSymbols(SymbolId) = 1
    Next BindingId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "dead-store store-binding budget exceeded"
    If Len(FailureText) Then
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    If DeadStoreFinalizeNodeRoles(Context, BindingCount, _
       WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "dead-store node-role indexing budget exceeded"
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    For SymbolId As LongInt = 1 To UBound(Context.CandidateSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.CandidateSymbols(SymbolId) Then _
            DeadStoreAnalyzeSymbol SymbolId, Context, WorkLeft
    Next SymbolId
    If WorkLeft < 0 Then
        DeadStoreFailure "fb-linter: dead-store analysis budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As FormalSpanFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To StoreCount
        If Context.Findings(Slot) = 0 OrElse Records(Slot).Reportable = 0 OrElse _
           Records(Slot).SelfCopy Then Continue For
        WorkLeft -= Len(Records(Slot).Site.Path) + SizeOf(FormalSpanFinding)
        If WorkLeft < 0 OrElse PendingCount >= DEAD_STORE_FINDING_LIMIT Then Exit For
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Pending(PendingCount) = Records(Slot).Site
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 OrElse PendingCount >= DEAD_STORE_FINDING_LIMIT Then
        DeadStoreFailure "fb-linter: dead-store finding budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, _
           ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) OrElse WorkLeft < 0 Then
        If Len(FailureText) = 0 Then FailureText = "dead-store source verification failed"
        DeadStoreFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = "Value stored to this source local is never read before it is replaced or the procedure exits. Preserve any right-side effects when revising the assignment."
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, _
           Pending(Slot).ColumnNumber, DEAD_STORE_RULE_ID, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        DeadStoreFailure "fb-linter: dead-store publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, _
            Pending(Slot).ColumnNumber, DEAD_STORE_RULE_ID, _
            "Value stored to this source local is never read before it is replaced or the procedure exits. Preserve any right-side effects when revising the assignment.", _
            DEAD_STORE_RULE_CATEGORY, SEVERITY_WARNING
    Next Slot
End Sub

#EndIf
'' end of fb_linter_overwritten_value_rules.bi
