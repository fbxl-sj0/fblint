' Project: fb-linter
' File: fb_linter_file_eof_rules.bi
' Purpose: Review selected reads admitted by a reversed disk EOF predicate.
' Responsibilities: Original loop conditions, typed units and native read paths.
' This file intentionally does NOT infer EOF state or file ownership from names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_EOF_RULES_BI
#Define FB_LINTER_FILE_EOF_RULES_BI

' All scratch storage belongs to one accepted root. Original conditions are
' retained before branch folding. The API supplies EOF's 0/-1 result domain;
' device opens and unknown calls leave the local disk policy unproved.
Type FileEofContext
    Mode As FileModeContext
    EofExpressions(Any) As LongInt
    Origins(Any) As LongInt
    NextOrigins(Any) As LongInt
    Loops(Any) As LongInt
    UnsafeOwners(Any) As UByte
    OpaquePhases(Any) As UByte
    Queue(Any) As LongInt
    Marks(Any) As LongInt
    Stamp As LongInt
End Type

#Include Once "fb_linter_file_eof_predicates.bi"

' -------------------------------------------------------------------------
' Retained runtime calls and original loop predicates
' -------------------------------------------------------------------------

Private Sub FileEofIndex(ByRef Context As FileEofContext, ByVal MaxExpressionId As LongInt, ByRef WorkLeft As LongInt)
    ReDim Context.EofExpressions(0 To MaxExpressionId): ReDim Context.Loops(0 To Schema27RowCount)
    ReDim Context.UnsafeOwners(0 To UBound(ContractSymbols)): ReDim Context.OpaquePhases(0 To Schema27RowCount)
    ReDim Context.Queue(0 To UBound(Context.Mode.Flow.Blocks)): ReDim Context.Marks(0 To UBound(Context.Mode.Flow.Blocks))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If ExpressionId <= MaxExpressionId AndAlso FileCallRuntime(NodeId) = "fb_FileEof" AndAlso _
               Schema27Number(MemorySemanticPhase(NodeId), 4) = 1 Then Context.EofExpressions(ExpressionId) = NodeId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso ContractNodes(NodeId).InitializationFlag = 0 Then
            Dim As LongInt OwnerId = FileModeLocal(ContractNodes(NodeId).LeftId, WorkLeft)
            If OwnerId > 0 Then Context.UnsafeOwners(OwnerId) = 1
        End If
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        If FileModePreserves(NodeId) = 0 AndAlso FileModeUnitOrdinal(RuntimeText) < 0 Then
            Select Case RuntimeText
            Case "fb_FileClose", "fb_FileCloseAll", "fb_FileReset", "fb_FileResetEx"
            Case Else: Context.OpaquePhases(PhaseRow) = 1
            End Select
        End If
        If Left(RuntimeText, 10) = "fb_FileGet" Then
            Dim As LongInt OwnerId = FileModeLocal(MemorySizeArgument(NodeId, 2, WorkLeft), WorkLeft)
            If OwnerId > 0 Then Context.UnsafeOwners(OwnerId) = 1
            If Right(RuntimeText, 3) = "IOB" Then
                OwnerId = FileModeLocal(MemorySizeArgument(NodeId, ContractSymbols(ContractNodes(NodeId).SymbolId).ExplicitCount - 1, WorkLeft), WorkLeft)
                If OwnerId > 0 Then Context.UnsafeOwners(OwnerId) = 1
            End If
        End If
    Next NodeId
    Dim As LongInt BlocksForStatements()
    ReDim BlocksForStatements(0 To Schema27RowCount)
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "while" OrElse Schema27Value(RowIndex, 5) = "do" Then _
            BlocksForStatements(Schema27Find("ST", Schema27Value(RowIndex, 3))) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 26) = "loop-condition-expression:" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Mid(Schema27Value(RowIndex, 3), 27))
            Dim As LongInt BlockRow = BlocksForStatements(StatementRow)
            Dim As String KindText = Schema27Value(Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), _
                "loop-condition-kind:" + Schema27Value(StatementRow, 1)), 4)
            If BlockRow > 0 AndAlso (KindText = "while" OrElse KindText = "do-while" OrElse KindText = "do-until") Then
                Dim As NumericRangeValue FalseValue, TrueValue
                Dim As LongInt FalseCall, TrueCall
                Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                If FileEofPredicate(ExpressionRow, 0, FalseCall, FalseValue, Context, WorkLeft) AndAlso _
                   FileEofPredicate(ExpressionRow, -1, TrueCall, TrueValue, Context, WorkLeft) AndAlso _
                   FalseCall > 0 AndAlso FalseCall = TrueCall Then
                    Dim As Integer FalseEntry = (FalseValue.Magnitude <> 0)
                    Dim As Integer TrueEntry = (TrueValue.Magnitude <> 0)
                    If KindText = "do-until" Then FalseEntry = Not FalseEntry: TrueEntry = Not TrueEntry
                    If TrueEntry AndAlso FalseEntry = 0 Then Context.Loops(BlockRow) = TrueCall
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Private Function FileEofLoop(ByVal CallId As LongInt, ByRef Context As FileEofContext, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(CallId))), 3))
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow < 1 Then Return 0
        If Context.Loops(BlockRow) > 0 Then Return Context.Loops(BlockRow)
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    Return 0
End Function

' -------------------------------------------------------------------------
' Native disk-request dominance and unchanged read paths
' -------------------------------------------------------------------------

Private Function FileEofAlwaysRoot(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ChildId = CallId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(ChildId).ParentId
        If ParentId = 0 Then Return -1
        Dim As LongInt ReceiptRow = Schema27Find("EV", LTrim(Str(ParentId)), LTrim(Str(ChildId)))
        If Schema20Choice(Schema27Value(ReceiptRow, 4), "|always|argument|condition|result|call-target|") = 0 Then Return 0
        ChildId = ParentId
    Next Depth
    Return 0
End Function

Private Function FileEofDominates(ByVal OpenSlot As LongInt, ByVal ConditionSlot As LongInt, _
    ByRef Context As FileEofContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt PhaseRow = Context.Mode.Flow.Blocks(ConditionSlot).PhaseRow
    If Context.Mode.Flow.Blocks(OpenSlot).PhaseRow <> PhaseRow Then Return 0
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 Then Return 0
    Context.Stamp += 1
    If CompilerControlReaches(Context.Mode.Flow.Blocks(), EntrySlot, ConditionSlot, Context.Queue(), Context.Marks(), _
        Context.Stamp, WorkLeft) <> 1 Then Return 0
    Context.Stamp += 1
    Context.Marks(OpenSlot) = Context.Stamp
    If EntrySlot = OpenSlot Then Return -1
    Dim As LongInt Count, ReadIndex
    Dim As Integer HasUnknown
    ControlFlowQueue EntrySlot, Context.Queue(), Context.Marks(), Context.Stamp, Count, WorkLeft
    Do While ReadIndex < Count AndAlso WorkLeft >= 0
        Dim As LongInt Slot = Context.Queue(ReadIndex): ReadIndex += 1
        If Slot = ConditionSlot Then Return 0
        If QueueCompilerControlSuccessors(Context.Mode.Flow.Blocks(), Slot, Context.Queue(), Context.Marks(), _
            Context.Stamp, Count, HasUnknown, WorkLeft) = 0 Then Return 0
    Loop
    Return (WorkLeft >= 0 AndAlso HasUnknown = 0)
End Function

Private Function FileEofDiskRequest(ByVal EofCall As LongInt, ByRef UnitKey As String, _
    ByRef Context As FileEofContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ConditionSlot = Schema27Rows(Schema27Find("N", LTrim(Str(EofCall)))).WorkOrdinal
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Dim As Integer Ordinal = FileModeUnitOrdinal(RuntimeText)
        If Ordinal < 0 Then Continue For
        Dim As LongInt OtherOwner
        Dim As String OtherKey = FileModeUnit(Context.Mode, MemorySizeArgument(NodeId, Ordinal, WorkLeft), OtherOwner, WorkLeft)
        If OtherKey <> UnitKey OrElse FileEofAlwaysRoot(NodeId, WorkLeft) = 0 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot > 0 AndAlso FileModeCurrentEffects(Slot, NodeId, OtherOwner, Context.Mode, WorkLeft) = 0 AndAlso _
           FileEofDominates(Slot, ConditionSlot, Context, WorkLeft) Then Return -1
    Next NodeId
    Return 0
End Function

Private Function FileEofTransparent(ByVal NodeId As LongInt) As Integer
    Dim As Integer Ordinal
    If FileModeDirection(NodeId, Ordinal) Then Return 0
    Dim As String RuntimeText = FileCallRuntime(NodeId)
    If FileBufferKnownRuntime(RuntimeText) Then Return -1
    Select Case RuntimeText
    Case "fb_UStrFromWstr", "fb_UStrFromBytes", "fb_UStrToStr", "fb_UStrToWstr", "fb_UStrDelete": Return -1
    End Select
    Return 0
End Function

Private Function FileEofReadPath(ByVal EofCall As LongInt, ByVal ReadCall As LongInt, ByVal OwnerId As LongInt, _
    ByRef Context As FileEofContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ConditionSlot = Schema27Rows(Schema27Find("N", LTrim(Str(EofCall)))).WorkOrdinal
    Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(ReadCall)))).WorkOrdinal
    If ConditionSlot < 1 OrElse Slot < 1 OrElse Slot = ConditionSlot Then Return 0
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Mode.Flow.Blocks(Slot).PhaseRow <> Context.Mode.Flow.Blocks(ConditionSlot).PhaseRow OrElse _
           Context.Mode.Flow.Blocks(Slot).HasOpaqueFlow Then Return 0
        If Slot = ConditionSlot Then Return -1
        Dim As LongInt NodeId = Context.Mode.Flow.FirstNodes(Slot)
        Do While NodeId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If NodeId <> ReadCall Then
                If FileModeWrites(NodeId, OwnerId, WorkLeft) Then Return 0
                If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso FileEofTransparent(NodeId) = 0 Then Return 0
            End If
            NodeId = Context.Mode.Flow.NextNodes(NodeId)
        Loop
        If Context.Mode.Flow.Incoming(Slot) <> 1 Then Return 0
        Slot = Context.Mode.Flow.Predecessors(Slot)
        If Slot < 1 Then Return 0
    Next Depth
    Return 0
End Function

Sub RunFileEofChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-IO-016", "io") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "loop-condition-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-numeric-operands"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: EOF predicate inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As FileEofContext Context
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Mode.Flow.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: EOF flow " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    FileBufferIndex Context.Mode.Flow, WorkLeft
    FileModeEscapes Context.Mode, WorkLeft
    FileModeTemporaries Context.Mode, WorkLeft
    Dim As LongInt MaxExpressionId
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), Context.Origins(), Context.NextOrigins(), WorkLeft
    FileEofIndex Context, MaxExpressionId, WorkLeft
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 OrElse Context.OpaquePhases(PhaseRow) Then Continue For
        Dim As Integer Ordinal
        If FileModeDirection(NodeId, Ordinal) <> 1 Then Continue For
        Dim As LongInt EofCall = FileEofLoop(NodeId, Context, WorkLeft)
        If EofCall < 1 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        If Left(RuntimeText, 10) = "fb_FileGet" Then
            Dim As ULongInt PositionValue
            If FileCallInteger(NodeId, 1, PositionValue, WorkLeft) = 0 OrElse PositionValue <> 0 Then Continue For
        End If
        Dim As LongInt ReadOwner, EofOwner
        Dim As String ReadKey = FileModeUnit(Context.Mode, MemorySizeArgument(NodeId, Ordinal, WorkLeft), ReadOwner, WorkLeft)
        Dim As String EofKey = FileModeUnit(Context.Mode, MemorySizeArgument(EofCall, 0, WorkLeft), EofOwner, WorkLeft)
        If Len(ReadKey) = 0 OrElse ReadKey <> EofKey OrElse Context.UnsafeOwners(ReadOwner) OrElse Context.Mode.Flow.Escapes(ReadOwner) Then Continue For
        If FileEofReadPath(EofCall, NodeId, ReadOwner, Context, WorkLeft) AndAlso FileEofDiskRequest(EofCall, EofKey, Context, WorkLeft) Then Context.Mode.Flow.Pending(NodeId) = 1
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: EOF traversal budget exhausted for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Context.Mode.Flow.Pending)
        If Context.Mode.Flow.Pending(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL-IO-016", _
            "selected loop predicate admits the read when EOF is true and rejects it when EOF is false; review WHILE/UNTIL polarity.", "io"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_eof_rules.bi
