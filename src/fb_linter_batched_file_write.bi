' Project: fb-linter native file transfers
' File: fb_linter_batched_file_write.bi
' Purpose: Find scalar PUT loops suitable for a counted contiguous transfer.
' Responsibilities: Native loop, storage and binary-unit proof; atomic advice.
' This file intentionally does NOT rewrite loops or promise identical error timing.
#Ifndef FB_LINTER_BATCHED_FILE_WRITE_BI
#Define FB_LINTER_BATCHED_FILE_WRITE_BI

Type BatchedFileWriteLoop
    LoopFact As BulkCopyLoop
    PutId As LongInt
    StatementRow As LongInt
    EntrySlot As LongInt
    BodyCount As LongInt
    UnsafeBody As Integer
End Type

' -------------------------------------------------------------------------
' Exact storage and exposure inputs
' -------------------------------------------------------------------------

Private Function BatchedFileWriteStorage(ByVal NodeId As LongInt, Aliases() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case 17, 23: Return ContractResolveSymbol(.SymbolId, Aliases(), WorkLeft)
            Case 18
                If .SymbolId > 0 AndAlso ContractSymbols(.SymbolId).ArrayRank <> 0 Then Return ContractResolveSymbol(.SymbolId, Aliases(), WorkLeft)
                NodeId = .RightId
            Case 5, 6, 19, 20, 25: NodeId = .LeftId
            Case Else: Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function BatchedFileWriteDataFormal(ByVal FormalId As LongInt) As Integer
    If FormalId < 1 OrElse FormalId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ProcedureId = ContractSymbols(FormalId).OwnerId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        If .OriginText <> "runtime" OrElse (.AliasText <> "fb_FilePut" AndAlso .AliasText <> "fb_FilePutLarge") Then Return 0
    End With
    Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, 2)
    If ParameterIndex < 0 Then Return 0
    Return ContractParameters(ParameterIndex).SymbolId = FormalId
End Function

' PUT takes the element's address. Other address uses can expose storage to
' callbacks or another thread, so exclude them rather than assume immutability.
' A selected scalar PUT is the only permitted external use of this region.
Private Sub BatchedFileWriteEscapes(Escapes() As UByte, Aliases() As LongInt, _
    ByRef WorkLeft As LongInt)
    Dim As Long DescriptorOwners()
    Dim As UByte ReferenceFormals()
    ReDim DescriptorOwners(0 To UBound(ContractSymbols)), ReferenceFormals(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 5) = "array-descriptor" Then
            Dim As LongInt ArrayId = Schema27Number(RowIndex, 2), DescriptorId = Schema27Number(RowIndex, 4)
            If ArrayId > 0 AndAlso ArrayId <= UBound(Escapes) AndAlso DescriptorId > 0 AndAlso DescriptorId <= UBound(Escapes) Then DescriptorOwners(DescriptorId) = ArrayId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 0 To ContractParameterCount - 1
        With ContractParameters(Slot)
            If .SymbolId > 0 AndAlso .SymbolId <= UBound(ReferenceFormals) AndAlso (.ModeText = "byref" OrElse .ModeText = "bydesc") Then ReferenceFormals(.SymbolId) = 1
        End With
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        ' ARG is native class 22. Array descriptors can be passed by address
        ' without an explicit ADDROF node; map those descriptors to storage.
        If ContractNodes(NodeId).ClassId = 22 Then
            Dim As LongInt FormalId = ContractNodes(NodeId).SymbolId
            If FormalId > 0 AndAlso FormalId <= UBound(ReferenceFormals) AndAlso ReferenceFormals(FormalId) AndAlso BatchedFileWriteDataFormal(FormalId) = 0 Then
                Dim As LongInt TargetId = BatchedFileWriteStorage(ContractNodes(NodeId).LeftId, Aliases(), WorkLeft)
                If TargetId > 0 AndAlso DescriptorOwners(TargetId) > 0 Then TargetId = DescriptorOwners(TargetId)
                If TargetId > 0 AndAlso ContractSymbols(TargetId).ArrayRank <> 0 Then Escapes(TargetId) = 1
            End If
        End If
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Continue For
        Dim As LongInt SymbolId = BatchedFileWriteStorage(ContractNodes(NodeId).LeftId, Aliases(), WorkLeft)
        If SymbolId > 0 AndAlso DescriptorOwners(SymbolId) > 0 Then SymbolId = DescriptorOwners(SymbolId)
        If SymbolId < 1 OrElse ContractSymbols(SymbolId).ArrayRank = 0 Then Continue For
        If ArrayLoopInitializationAddress(NodeId, SymbolId) Then Continue For
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            WorkLeft -= 1: If WorkLeft < 0 OrElse ParentId < 1 Then Exit For
            If ContractNodes(ParentId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV AndAlso _
               ContractNodes(ParentId).ClassId <> 22 Then Exit For
            ParentId = ContractNodes(ParentId).ParentId
        Next Depth
        Dim As String RuntimeText = FileCallRuntime(ParentId)
        If (RuntimeText <> "fb_FilePut" AndAlso RuntimeText <> "fb_FilePutLarge") OrElse _
           MemorySemanticUnwrap(MemorySizeArgument(ParentId, 2, WorkLeft), WorkLeft) <> NodeId Then Escapes(SymbolId) = 1
    Next NodeId
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "pointer-address-operand" Then
            Dim As SemanticExpressionFact Operand
            If SemanticExpressionRead(Schema27Number(RowIndex, 4), Operand) Then
                Dim As LongInt SymbolId = ContractResolveSymbol(Operand.SymbolId, Aliases(), WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) Then Escapes(SymbolId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' Original arithmetic can survive as a constant after folding. Require a
' constant-only original tree so discarded effects cannot justify batching.
Private Function BatchedFileWriteConstant(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 Then Return 0
    If Fact.OperatorRow = 0 Then Return Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST
    Dim As String Family = Schema27Value(Fact.OperatorRow, 2)
    If Family <> "binary" AndAlso Family <> "unary" AndAlso Family <> "cast" AndAlso Family <> "group" Then Return 0
    If Schema27Value(Fact.RowIndex, 11) <> "builtin" AndAlso Family <> "group" AndAlso Fact.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST Then Return 0
    Dim As LongInt LeftId = Schema27Number(Fact.OperatorRow, 4), RightId = Schema27Number(Fact.OperatorRow, 5)
    If LeftId < 1 OrElse LeftId >= Fact.Identity OrElse RightId >= Fact.Identity Then Return 0
    If BatchedFileWriteConstant(Schema27Find("E", LTrim(Str(LeftId))), WorkLeft, Depth + 1) = 0 Then Return 0
    If RightId > 0 Then Return BatchedFileWriteConstant(Schema27Find("E", LTrim(Str(RightId))), WorkLeft, Depth + 1)
    Return -1
End Function

' -------------------------------------------------------------------------
' Native OPEN association and error islands
' -------------------------------------------------------------------------

' Start at the counter's initial assignment, before the loop back edge. The
' existing unique-predecessor proof stops at merges, replacements, escapes or
' unknown calls. OPEN is a requested binary association, not proof of success.
Private Function BatchedFileWriteCheckedOpen(ByVal RootId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    If RootId < 1 OrElse ContractNodes(RootId).ClassId <> 15 Then Return 0
    Dim As LongInt NextNode = ContractNodes(RootId).RightId, BodyNode = ContractNodes(RootId).LeftId
    If NextNode < 1 OrElse ContractNodes(NextNode).ClassId <> 21 OrElse BodyNode < 1 OrElse ContractNodes(BodyNode).ClassId <> 15 Then Return 0
    Dim As LongInt NextLabel = EnumCanonicalSymbolId(ContractNodes(NextNode).SymbolId)
    Dim As LongInt JumpId = ContractNodes(BodyNode).RightId, ConditionId = ContractNodes(BodyNode).LeftId, RetryLabel
    If JumpId < 1 OrElse ContractNodes(JumpId).ClassId <> 7 OrElse ConditionId < 1 Then Return 0
    If ContractNodes(ConditionId).ClassId = 15 Then
        Dim As LongInt RetryNode = ContractNodes(ConditionId).LeftId
        ConditionId = ContractNodes(ConditionId).RightId
        If RetryNode < 1 OrElse ContractNodes(RetryNode).ClassId <> 21 Then Return 0
        RetryLabel = EnumCanonicalSymbolId(ContractNodes(RetryNode).SymbolId)
        If RetryLabel < 1 Then Return 0
    End If
    If ConditionId < 1 OrElse ContractNodes(ConditionId).ClassId <> 3 Then Return 0
    If Schema27Value(Schema27Find("K", "node", LTrim(Str(JumpId)), "branch-kind"), 4) <> "indirect" OrElse _
       ContractNodes(ConditionId).OperatorText <> "equal" OrElse NextLabel < 1 OrElse _
       EnumCanonicalSymbolId(ContractNodes(ConditionId).BranchTargetId) <> NextLabel OrElse _
       IoAmountZeroNode(ContractNodes(ConditionId).RightId) = 0 Then Return 0
    Dim As LongInt OpenId = MemorySemanticUnwrap(ContractNodes(ConditionId).LeftId, WorkLeft)
    Dim As String RuntimeText = FileCallRuntime(OpenId)
    If FileModeUnitOrdinal(RuntimeText) < 0 Then Return 0
    Dim As LongInt ThrowId = ContractNodes(JumpId).LeftId
    If FileCallRuntime(ThrowId) <> "fb_ErrorThrowAt" Then Return 0
    ' rtlErrorCheck supplies the exact retry and resume-next addresses. Local
    ' handlers are excluded before using this island as a unit association.
    If IoAmountLabelArgument(MemorySizeArgument(ThrowId, 2, WorkLeft), RetryLabel) = 0 Then Return 0
    Dim As LongInt NextArgument = MemorySizeArgument(ThrowId, 3, WorkLeft)
    If IoAmountLabelArgument(NextArgument, NextLabel) = 0 AndAlso IoAmountZeroNode(NextArgument) = 0 Then Return 0
    Return OpenId
End Function

Private Function BatchedFileWritePreviousOpen(ByVal Slot As LongInt, ByRef UnitKey As String, ByVal OwnerId As LongInt, _
    ByRef Context As FileModeContext, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Flow.Incoming(Slot) <> 1 Then Return 0
        Dim As LongInt PreviousSlot = Context.Flow.Predecessors(Slot)
        If PreviousSlot < 1 OrElse Context.Flow.Blocks(PreviousSlot).PhaseRow <> Context.Flow.Blocks(Slot).PhaseRow Then Return 0
        Slot = PreviousSlot
        Dim As LongInt CheckedOpen
        If Context.Flow.Blocks(Slot).HasOpaqueFlow Then
            Dim As LongInt RootId = Schema27Number(Context.Flow.Blocks(Slot).NodeRow, 1)
            CheckedOpen = BatchedFileWriteCheckedOpen(RootId, WorkLeft)
            If CheckedOpen = 0 OrElse Context.Flow.Blocks(Slot).HasEmbeddedAssembly Then Return 0
        End If
        Dim As LongInt OpenId, NodeId = Context.Flow.FirstNodes(Slot)
        Do While NodeId > 0
            WorkLeft -= 1: If WorkLeft < 0 OrElse FileModeWrites(NodeId, OwnerId, WorkLeft) Then Return 0
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As String RuntimeText = FileCallRuntime(NodeId)
                Dim As Integer Ordinal = FileModeUnitOrdinal(RuntimeText)
                If Ordinal >= 0 Then
                    Dim As LongInt OtherOwner
                    Dim As String OtherKey = FileModeUnit(Context, MemorySizeArgument(NodeId, Ordinal, WorkLeft), OtherOwner, WorkLeft)
                    If OtherKey <> UnitKey OrElse OpenId > 0 OrElse (CheckedOpen > 0 AndAlso CheckedOpen <> NodeId) Then Return 0
                    OpenId = NodeId
                ElseIf FileModePreserves(NodeId) = 0 Then
                    Return 0
                End If
            End If
            NodeId = Context.Flow.NextNodes(NodeId)
        Loop
        If OpenId > 0 Then Return OpenId
    Next Depth
    Return 0
End Function

Private Function BatchedFileWriteBinary(ByRef Candidate As BatchedFileWriteLoop, _
    ByRef Context As FileModeContext, ByRef WorkLeft As LongInt) As Integer
    If Candidate.EntrySlot < 1 Then Return 0
    Dim As LongInt OwnerId
    Dim As String UnitKey = FileModeUnit(Context, MemorySizeArgument(Candidate.PutId, 0, WorkLeft), OwnerId, WorkLeft)
    If Len(UnitKey) = 0 OrElse Context.Flow.Escapes(OwnerId) OrElse OwnerId = Candidate.LoopFact.CounterId Then Return 0
    ' Native statement identities cover local legacy handlers even when an
    ' OPTION NOKEYWORD later removes the mutable keyword-table spelling.
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Number(StatementRow, 4) = Schema27Number(Candidate.LoopFact.HeaderRow, 4) Then
            Select Case Schema27Number(StatementRow, 9)
            Case 344, 396, 500, 504 ' ASM, GOSUB, ON, RESUME in core/fbint.bi.
                Return 0
            End Select
        End If
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    ' Shared CFG opacity remains intact. Only this exact native OPEN error
    ' island receives a local effect proof. External handlers cannot change
    ' a non-escaping local unit value; OPEN success is still not assumed.
    Dim As LongInt OpenId = BatchedFileWritePreviousOpen(Candidate.EntrySlot, UnitKey, OwnerId, Context, WorkLeft)
    If OpenId < 1 Then Return 0
    Dim As ULongInt ModeValue, AccessValue
    Dim As Integer Ordinal
    Dim As String RuntimeText = FileCallRuntime(OpenId)
    ' Binary is mode zero in fb_file.h. Input-only access cannot write.
    Return FileCallModes(OpenId, RuntimeText, ModeValue, AccessValue, Ordinal, WorkLeft) AndAlso _
        ModeValue = 0 AndAlso AccessValue <> 1
End Function

' Native PUT serializes addressable storage without assigning or loading its
' elements. Floating values and plain records therefore need no copy semantics.
' Strings use a different selected runtime entry and never reach this proof.
' -------------------------------------------------------------------------
' Original contiguous regions and complete loop bodies
' -------------------------------------------------------------------------

Private Function BatchedFileWriteArray(ByVal SymbolId As LongInt, ByVal HeaderRow As LongInt, _
    DeclarationRows() As Long, Escapes() As UByte, ByRef WorkLeft As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse Escapes(SymbolId) OrElse DeclarationRows(SymbolId) = 0 Then Return 0
    With ContractSymbols(SymbolId)
        If .CanonicalId <> SymbolId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse .ArrayRank <> 1 OrElse .ArrayIsRuntime OrElse .ElementBytes < 1 Then Return 0
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Rejected) <> 0 OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
    End With
    Dim As LongInt OwnerId = Schema27Number(HeaderRow, 4), DeclarationRow = DeclarationRows(SymbolId)
    If OwnerId < 1 OrElse ContractSymbols(OwnerId).BodyHasOpaqueCode OrElse DeclarationRow >= HeaderRow OrElse _
       Schema27Number(DeclarationRow, 4) <> OwnerId Then Return 0
    Dim As String DeclarationBlock = Schema27Value(DeclarationRow, 3)
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(HeaderRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        If Schema27Value(BlockRow, 1) = DeclarationBlock Then Return -1
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function BatchedFileWriteRegion(ByRef Candidate As BatchedFileWriteLoop, _
    ByVal ExpressionRow As LongInt, FirstBounds() As LongInt, NextBounds() As LongInt, _
    DeclarationRows() As Long, Escapes() As UByte, Aliases() As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt OperandRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", _
        Schema27Value(ExpressionRow, 1), "file-transfer-operand"), 4))
    OperandRow = BulkCopyOriginal(OperandRow, WorkLeft)
    If OperandRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(OperandRow, 1)
    Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "array-subscript-symbol"), 4)
    If BatchedFileWriteArray(SymbolId, Candidate.LoopFact.HeaderRow, DeclarationRows(), Escapes(), WorkLeft) = 0 OrElse _
       Schema27Value(Schema27Find("K", "expression", IdentityText, "array-subscript-rank"), 4) <> "1" OrElse _
       Schema27Value(Schema27Find("K", "expression", IdentityText, "array-storage-kind"), 4) <> "variable" Then Return 0
    If BatchedFileWriteStorage(MemorySizeArgument(Candidate.PutId, 2, WorkLeft), Aliases(), WorkLeft) <> SymbolId Then Return 0
    Dim As LongInt IndexId = Schema27Number(Schema27Find("K", "expression", IdentityText, "array-subscript-index:0"), 4)
    Dim As Integer Coefficient
    Dim As NumericRangeValue OffsetValue
    If BulkCopyLinear(IndexId, Candidate.LoopFact.CounterId, Candidate.LoopFact.CounterRange, Coefficient, OffsetValue, WorkLeft) = 0 OrElse Coefficient <> 1 Then Return 0
    Dim As NumericOperandRange Region, Bounds
    If ArrayRangeAdd(Candidate.LoopFact.CounterRange.Minimum, OffsetValue, Region.Minimum) = 0 OrElse _
       ArrayRangeAdd(Candidate.LoopFact.CounterRange.Maximum, OffsetValue, Region.Maximum) = 0 OrElse _
       ArrayRangeDimension(SymbolId, 0, FirstBounds(), NextBounds(), Bounds, WorkLeft) = 0 Then Return 0
    If NumericRangeCompare(Region.Minimum, Bounds.Minimum) < 0 OrElse NumericRangeCompare(Region.Maximum, Bounds.Maximum) > 0 Then Return 0
    ' The emitted byte argument independently rules out counted scalar PUTs,
    ' string conversions and a changed native element-size contract.
    Dim As ULongInt ElementBytes
    If FileCallInteger(Candidate.PutId, 3, ElementBytes, WorkLeft) = 0 OrElse _
       ElementBytes <> CULngInt(ContractSymbols(SymbolId).ElementBytes) OrElse ElementBytes = 0 Then Return 0
    If Candidate.LoopFact.ElementCount > &HFFFFFFFFFFFFFFFFull \ ElementBytes Then Return 0
    Dim As ConversionNumericType SizeType
    Return NumericSemanticType(9, 0, SizeType, Schema27Rows(ExpressionRow).ModuleOrdinal) AndAlso _
        ConversionIntegerFits(Candidate.LoopFact.ElementCount * ElementBytes, 0, SizeType)
End Function

Sub RunBatchedFileWriteChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-IO-028"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "io") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: batched PUT requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 12) = {"for-counter-identities", "scalar-for-bound-inputs", "scalar-for-selected-steps", _
        "scalar-for-entry-results", "for-counter-writes", "array-subscript-inputs", "array-storage-inputs", _
        "parsed-expression-origins", "macro-reference-origins", "parsed-pointer-addresses", "file-transfer-inputs", _
        "selected-call-argument-inputs", "assignment-storage-trees"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Feature As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Feature)) = 0 Then
                RecordAnalysisFailure "fb-linter: batched PUT requires " + Features(Feature) + " for " + RootPath: Exit Sub
            End If
        Next Feature
    Next ModuleOrdinal
    If Schema27ValidateForBoundCoverage() = 0 OrElse Schema27ValidateForEntryCoverage() = 0 OrElse Schema27ValidateFileTransferCoverage() = 0 Then
        RecordAnalysisFailure "fb-linter: batched PUT input coverage is incomplete for " + RootPath: Exit Sub
    End If
    ' All scratch uses bounded dense indexes, not sparse producer identities.
    ' Include CFG, source verification and publication in the peak allowance.
    If CLngInt(Schema27RowCount + 1) * 256 + CLngInt(UBound(ContractNodes) + 1) * 80 + _
       CLngInt(UBound(ContractSymbols) + 1) * 64 + 64ll * 1024 * 1024 > 256ll * 1024 * 1024 Then
        RecordAnalysisFailure "fb-linter: batched PUT scratch exceeds its memory budget for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = BULK_COPY_WORK_LIMIT, FlowWork, BlockCount
    Dim As String FailureText
    Dim As FileModeContext Context
    If IndexCompilerControlFlow(Context.Flow.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: batched PUT " + FailureText + " for " + RootPath: Exit Sub
    End If
    FileBufferIndex Context.Flow, WorkLeft
    FileModeEscapes Context, WorkLeft
    FileModeTemporaries Context, WorkLeft
    Dim As LongInt Counters(), Aliases(), FirstBounds(), NextBounds()
    Dim As UByte UnsafeLoops(), Escapes()
    ArrayLoopIndex Counters(), UnsafeLoops(), Escapes(), Aliases(), WorkLeft
    For SymbolId As LongInt = 1 To UBound(Escapes)
        If ContractSymbols(SymbolId).ArrayRank <> 0 Then Escapes(SymbolId) = 0
    Next SymbolId
    BatchedFileWriteEscapes Escapes(), Aliases(), WorkLeft
    For SymbolId As LongInt = 1 To UBound(Escapes)
        If ContractSymbols(SymbolId).ArrayRank = 0 AndAlso Escapes(SymbolId) Then Context.Flow.Escapes(SymbolId) = 1
    Next SymbolId
    ArrayRangeBoundsIndex FirstBounds(), NextBounds(), WorkLeft
    Dim As Long DeclarationRows(), LoopSlots(), HeaderSlots(), ExpressionRows()
    Dim As UByte Closing()
    ReDim DeclarationRows(0 To UBound(ContractSymbols)), LoopSlots(0 To Schema27RowCount)
    ReDim HeaderSlots(0 To Schema27RowCount)
    ReDim ExpressionRows(0 To UBound(ContractNodes)), Closing(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: BindingOrdinal += 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId > 0 AndAlso SymbolId <= UBound(DeclarationRows) AndAlso Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
            DeclarationRows(SymbolId) = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BulkCopyReferenceClosure(Escapes(), WorkLeft, FailureText, -1) = 0 Then
        RecordAnalysisFailure "fb-linter: batched PUT " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId > 0 AndAlso NodeId <= UBound(ExpressionRows) Then ExpressionRows(NodeId) = Schema27Find("E", Schema27Value(RowIndex, 4))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Closing(Schema27Find("ST", Schema27Value(RowIndex, 2))) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As BatchedFileWriteLoop Loops()
    ReDim Loops(0 To Schema27Count("BLK"))
    Dim As LongInt LoopCount
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            Dim As LongInt CounterId = Counters(HeaderRow)
            If CounterId > 0 AndAlso CounterId <= UBound(ContractSymbols) AndAlso UnsafeLoops(HeaderRow) = 0 AndAlso Escapes(CounterId) = 0 Then
                With ContractSymbols(CounterId)
                    Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
                        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
                    If .OriginText <> "source" OrElse .StorageText <> "local" OrElse (.Attributes And Rejected) <> 0 Then _
                        RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End With
                Dim As LongInt StepRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", LTrim(Str(CounterId)), _
                    "for-step-selected-expression:" + Schema27Value(HeaderRow, 1)), 4))
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                Dim As NumericOperandRange CounterRange
                If NumericSemanticInteger(StepRow, Magnitude, NegativeValue) AndAlso Magnitude = 1 AndAlso NegativeValue = 0 AndAlso _
                   ArrayLoopCounterRange(HeaderRow, CounterId, CounterRange) Then
                    Dim As NumericRangeValue NegativeMinimum = CounterRange.Minimum, Distance
                    NegativeMinimum.NegativeValue = Not NegativeMinimum.NegativeValue
                    If ArrayRangeAdd(CounterRange.Maximum, NegativeMinimum, Distance) AndAlso Distance.NegativeValue = 0 AndAlso _
                       Distance.Magnitude > 0 AndAlso Distance.Magnitude < &HFFFFFFFFFFFFFFFFull Then
                        Dim As LongInt StartRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", LTrim(Str(CounterId)), _
                            "for-start-expression:" + Schema27Value(HeaderRow, 1)), 4))
                        Dim As LongInt LimitRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", LTrim(Str(CounterId)), _
                            "for-limit-expression:" + Schema27Value(HeaderRow, 1)), 4))
                        If BatchedFileWriteConstant(StartRow, WorkLeft) = 0 OrElse BatchedFileWriteConstant(LimitRow, WorkLeft) = 0 OrElse _
                           BatchedFileWriteConstant(StepRow, WorkLeft) = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                        LoopCount += 1: LoopSlots(RowIndex) = LoopCount: HeaderSlots(HeaderRow) = LoopCount
                        With Loops(LoopCount).LoopFact
                            .HeaderRow = HeaderRow: .BlockRow = RowIndex: .CounterId = CounterId
                            .CounterRange = CounterRange: .ElementCount = Distance.Magnitude + 1
                        End With
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt Slot = BulkCopyContainingLoop(RowIndex, LoopSlots(), WorkLeft)
        If Slot > 0 AndAlso Closing(RowIndex) = 0 Then
            Loops(Slot).BodyCount += 1: Loops(Slot).StatementRow = RowIndex
            If Schema27Number(RowIndex, 3) <> Schema27Number(Loops(Slot).LoopFact.BlockRow, 1) Then Loops(Slot).UnsafeBody = -1
            If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) <> "call-or-assignment" Then Loops(Slot).UnsafeBody = -1
            ' A dead result store can disappear from the emitted AST. Original
            ' assignment receipts still distinguish Result = Put(...) from PUT.
            If Schema27Value(Schema27Find("K", "symbol", Schema27Value(RowIndex, 4), "assignment-count:" + Schema27Value(RowIndex, 1)), 4) <> "0" Then Loops(Slot).UnsafeBody = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        Dim As LongInt Slot = LoopSlots(Schema27Find("BLK", Schema27Value(StatementRow, 3)))
        If Slot > 0 AndAlso Closing(StatementRow) = 0 AndAlso ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
            Loops(Slot).UnsafeBody = -1
        If Slot > 0 AndAlso Closing(StatementRow) = 0 AndAlso ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As String RuntimeText = FileCallRuntime(NodeId)
            If RuntimeText = "fb_FilePut" OrElse RuntimeText = "fb_FilePutLarge" Then
                If Loops(Slot).PutId > 0 Then Loops(Slot).UnsafeBody = -1
                Loops(Slot).PutId = NodeId
            ' -exx adds these native index checks. The original-region proof
            ' below establishes their success for every reached iteration.
            ElseIf RuntimeText <> "fb_ErrorThrowAt" AndAlso RuntimeText <> "fb_ArrayBoundChkEx" AndAlso _
                   RuntimeText <> "fb_ArraySngBoundChkEx" Then
                Loops(Slot).UnsafeBody = -1
            End If
        End If
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt LeftId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
            Dim As LongInt CandidateSlot = HeaderSlots(StatementRow)
            If CandidateSlot > 0 AndAlso LeftId > 0 Then
                If ContractNodes(LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                   ContractNodes(LeftId).SymbolId = Loops(CandidateSlot).LoopFact.CounterId Then _
                    Loops(CandidateSlot).EntrySlot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
            End If
        End If
    Next NodeId
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To LoopCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To LoopCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Loops(Slot)
            If TraceEnabled() Then TraceLog "batched-put loop=" + LTrim(Str(Slot)) + " body=" + LTrim(Str(.BodyCount)) + _
                " unsafe=" + LTrim(Str(.UnsafeBody)) + " put=" + LTrim(Str(.PutId)) + " entry=" + LTrim(Str(.EntrySlot))
            If .UnsafeBody OrElse .BodyCount <> 1 OrElse .PutId = 0 Then Continue For
            Dim As ULongInt PositionValue
            If FileCallInteger(.PutId, 1, PositionValue, WorkLeft) = 0 OrElse PositionValue <> 0 Then Continue For
            Dim As Integer BinaryProof = BatchedFileWriteBinary(Loops(Slot), Context, WorkLeft)
            Dim As Integer RegionProof = BatchedFileWriteRegion(Loops(Slot), ExpressionRows(.PutId), FirstBounds(), NextBounds(), DeclarationRows(), Escapes(), Aliases(), WorkLeft)
            If TraceEnabled() Then TraceLog "batched-put binary=" + LTrim(Str(BinaryProof)) + " region=" + LTrim(Str(RegionProof))
            If BinaryProof = 0 OrElse RegionProof = 0 Then Continue For
            If PendingCount >= BULK_COPY_SITE_LIMIT Then FailureText = "batched PUT site limit exceeded": Exit For
            Dim As AssignmentStorage Site
            Site.LocationRow = Schema27Find("LOC", "statement", Schema27Value(.LoopFact.HeaderRow, 1), "opening-token")
            Site.MacroOriginRow = Schema27Find("MR", "statement", Schema27Value(.LoopFact.HeaderRow, 1), "opening-token")
            If SelfAssignmentSite(Site, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            PendingCount += 1
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "batched PUT traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    FileCount = 0: ByteCount = 0
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String MessageText = "After a binary OPEN request, this loop writes a contiguous array region one element at a time. Consider one counted Put; preserve the final counter, failure handling and synchronization. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: batched PUT publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "io"
    Next Slot
End Sub

#EndIf
' end of fb_linter_batched_file_write.bi
