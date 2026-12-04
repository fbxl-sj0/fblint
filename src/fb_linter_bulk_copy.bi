' Project: fb-linter native array bulk copying
' File: fb_linter_bulk_copy.bi
' Purpose: Review scalar FOR loops which perform contiguous element copies.
' Responsibilities: Complete loop bodies, storage ownership and atomic advice.
' This file intentionally does NOT rewrite loops or change counter lifetimes.
#Ifndef FB_LINTER_BULK_COPY_BI
#Define FB_LINTER_BULK_COPY_BI
#Include Once "fb_linter_bulk_copy_inputs.bi"

Private Function BulkCopyContainingLoop(ByVal StatementRow As LongInt, Slots() As Long, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        If Slots(BlockRow) > 0 Then Return Slots(BlockRow)
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' An auxiliary index must have one unconditional unit update and a known
' dominating initializer in the loop's enclosing block. Other writes in the
' body remain ordinary statements and prevent publication. Both the indexed
' values and the final update must fit the native scalar type.
Private Function BulkCopyAuxiliaryInput(ByVal StoreSlot As LongInt, ByVal LoopSlot As LongInt, _
    Stores() As AssignmentStorage, ByVal StoreCount As LongInt, Loops() As BulkCopyLoop, _
    DeclarationRows() As Long, Escapes() As UByte, ByRef Result As BulkCopyAuxiliary, ByRef WorkLeft As LongInt) As Integer
    Dim As String Payload = Schema27Value(Stores(StoreSlot).Input.PropertyRow, 4)
    Dim As String Code = FblintTsvField(Payload, 3)
    If FblintTsvField(Payload, 2) <> "compound" OrElse FblintTsvField(Payload, 4) <> "builtin" OrElse (Code <> "add" AndAlso Code <> "subtract") Then Return 0
    Dim As SemanticExpressionFact LeftFact
    If SemanticExpressionRead(Schema27Number(Stores(StoreSlot).Input.LeftRow, 1), LeftFact) = 0 OrElse LeftFact.ClassId <> 17 Then Return 0
    Dim As LongInt SymbolId = LeftFact.SymbolId, HeaderRow = Loops(LoopSlot).HeaderRow
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse SymbolId = Loops(LoopSlot).CounterId OrElse Escapes(SymbolId) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ArrayRank <> 0 OrElse .StorageText <> "local" OrElse .OriginText <> "source" OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0 Then Return 0
    End With
    Dim As ConversionNumericType CounterType
    If ForSemanticCounterType(SymbolId, Schema27Rows(HeaderRow).ModuleOrdinal, CounterType) = 0 OrElse CounterType.IsFloating OrElse CounterType.IsBoolean Then Return 0
    Dim As NumericRangeValue IncrementValue
    If NumericSemanticInteger(Stores(StoreSlot).Input.RightRow, IncrementValue.Magnitude, IncrementValue.NegativeValue) = 0 OrElse IncrementValue.Magnitude <> 1 Then Return 0
    Result.StepNegative = IncrementValue.NegativeValue Xor (Code = "subtract")
    Dim As LongInt LatestStatement, InitializerSlot
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt StatementRow = Stores(Slot).Input.StatementRow
        If StatementRow >= HeaderRow OrElse StatementRow < LatestStatement OrElse Schema27Value(StatementRow, 3) <> Schema27Value(HeaderRow, 3) Then Continue For
        Dim As SemanticExpressionFact Target
        If SemanticExpressionRead(Schema27Number(Stores(Slot).Input.LeftRow, 1), Target) = 0 OrElse Target.ClassId <> 17 OrElse Target.SymbolId <> SymbolId Then Continue For
        Payload = Schema27Value(Stores(Slot).Input.PropertyRow, 4)
        If FblintTsvField(Payload, 4) <> "builtin" OrElse _
           (FblintTsvField(Payload, 2) <> "initializer" AndAlso FblintTsvField(Payload, 2) <> "copy") Then Return 0
        LatestStatement = StatementRow: InitializerSlot = Slot
    Next Slot
    If InitializerSlot = 0 OrElse DeclarationRows(SymbolId) = 0 OrElse DeclarationRows(SymbolId) >= HeaderRow Then Return 0
    If NumericSemanticInteger(Stores(InitializerSlot).Input.RightRow, Result.InitialValue.Magnitude, Result.InitialValue.NegativeValue) = 0 Then Return 0
    Dim As LongInt RowIndex = Schema27Rows(LatestStatement).NextTag
    Do While RowIndex > 0 AndAlso RowIndex < HeaderRow
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = Schema27Value(HeaderRow, 3) Then
            If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) <> "declaration" Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As NumericRangeValue DeltaValue, FinalValue
    DeltaValue.Magnitude = Loops(LoopSlot).ElementCount: DeltaValue.NegativeValue = Result.StepNegative
    If ArrayRangeAdd(Result.InitialValue, DeltaValue, FinalValue) = 0 OrElse _
       ConversionIntegerFits(Result.InitialValue.Magnitude, Result.InitialValue.NegativeValue, CounterType) = 0 OrElse _
       ConversionIntegerFits(FinalValue.Magnitude, FinalValue.NegativeValue, CounterType) = 0 Then Return 0
    Result.LoopSlot = LoopSlot: Result.SymbolId = SymbolId
    Result.IncrementStatement = Stores(StoreSlot).Input.StatementRow: Result.Valid = -1
    Return -1
End Function

Sub RunBulkCopyChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-ARR-017"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "arr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: bulk copies require complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 10) = {"for-counter-identities", "scalar-for-bound-inputs", "scalar-for-selected-steps", _
        "scalar-for-entry-results", "for-counter-writes", "array-subscript-inputs", "array-storage-inputs", _
        "assignment-storage-trees", "parsed-expression-origins", "macro-reference-origins", "parsed-pointer-addresses"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Feature As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Feature)) = 0 Then
                RecordAnalysisFailure "fb-linter: bulk copies require " + Features(Feature) + " for " + RootPath: Exit Sub
            End If
        Next Feature
    Next ModuleOrdinal
    If Schema27ValidateForBoundCoverage() = 0 OrElse Schema27ValidateForEntryCoverage() = 0 Then
        RecordAnalysisFailure "fb-linter: bulk copy FOR coverage is incomplete for " + RootPath: Exit Sub
    End If
    ' Dense row indices keep joins linear. Bound their combined scratch before
    ' allocating; a large accepted model is not permission to exhaust memory.
    Dim As LongInt ScratchBytes = CLngInt(Schema27RowCount) * 72 + _
        CLngInt(UBound(ContractSymbols) + 1) * (40 + Sizeof(BulkCopyDynamicShape) + Sizeof(UByte) + 2 * Sizeof(LongInt)) + _
        CLngInt(FBLINT_MAX_SEMANTIC_SYMBOL_TYPES + 1) * Sizeof(LongInt)
    If ScratchBytes > 256ll * 1024 * 1024 Then
        RecordAnalysisFailure "fb-linter: bulk copy scratch exceeds its memory budget for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = BULK_COPY_WORK_LIMIT
    Dim As String FailureText
    Dim As LongInt Counters(), Aliases(), FirstBounds(), NextBounds(), FirstTransfers()
    Dim As LongInt DescriptorOwners()
    Dim As BulkCopyDynamicShape DynamicShapes()
    Dim As UByte UnsafeLoops(), Escapes()
    ArrayLoopIndex Counters(), UnsafeLoops(), Escapes(), Aliases(), WorkLeft
    For SymbolId As LongInt = 1 To UBound(Escapes)
        If ContractSymbols(SymbolId).ArrayRank <> 0 Then Escapes(SymbolId) = 0
    Next SymbolId
    BulkCopyNativeEscapes Escapes(), Aliases(), DescriptorOwners(), WorkLeft
    BulkCopyDynamicShapeIndex DynamicShapes(), FirstTransfers(), DescriptorOwners(), Aliases(), WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ArrayRangeBoundsIndex FirstBounds(), NextBounds(), WorkLeft
    Dim As Long DeclarationRows(), StatementStores(), LoopSlots()
    Dim As UByte Closing(), ScopeOpenings(), ConstantDeclarations()
    ReDim DeclarationRows(0 To UBound(ContractSymbols))
    ReDim StatementStores(0 To Schema27RowCount), LoopSlots(0 To Schema27RowCount), Closing(0 To Schema27RowCount)
    ReDim ScopeOpenings(0 To Schema27RowCount)
    ReDim ConstantDeclarations(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: BindingOrdinal += 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "bulk copy source binding is unavailable": Exit Do
        If Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As LongInt Owner = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
            If Owner > 0 Then
                Dim As LongInt DeclarationRow = Schema27Find("ST", Schema27Value(Owner, 3))
                DeclarationRows(SymbolId) = CLng(DeclarationRow)
                If DeclarationRow > 0 Then
                    If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST Then
                        If ConstantDeclarations(DeclarationRow) = 0 Then ConstantDeclarations(DeclarationRow) = 1
                    Else
                        ConstantDeclarations(DeclarationRow) = 2
                    End If
                End If
            End If
        ElseIf Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt AccessRow = Schema27Find("ACC", LTrim(Str(BindingOrdinal)))
            Dim As String RoleText = Schema27Value(AccessRow, 2)
            If RoleText <> "read" AndAlso RoleText <> "write" AndAlso RoleText <> "read-write" Then
                ' NEXT's optional counter name is syntax, not an exposed
                ' scalar address. Arrays have no analogous syntax-only use.
                If ContractSymbols(SymbolId).ArrayRank <> 0 OrElse RoleText = "address" OrElse RoleText = "byref" Then Escapes(SymbolId) = 1
            End If
        Else
            Escapes(SymbolId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) Then Escapes(SymbolId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 Then BulkCopyReferenceClosure Escapes(), WorkLeft, FailureText
    Dim As AssignmentStorage Stores()
    Dim As Long NodeRows()
    Dim As LongInt StoreCount, NodeCount
    If Len(FailureText) = 0 AndAlso IndexAssignmentStorage(Stores(), StoreCount, NodeRows(), NodeCount) = 0 Then _
        FailureText = "bulk copy assignment coverage is incomplete"
    For Slot As LongInt = 1 To StoreCount
        With Stores(Slot).Input
            If StatementStores(.StatementRow) = 0 Then
                StatementStores(.StatementRow) = CLng(Slot)
            Else
                StatementStores(.StatementRow) = -1
            End If
        End With
    Next Slot
    Dim As BulkCopyLoop Loops()
    ReDim Loops(0 To Schema27Count("BLK"))
    Dim As LongInt LoopCount
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "scope" Then
            Dim As LongInt ScopeStatement = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If ScopeStatement > 0 Then ScopeOpenings(ScopeStatement) = 1
        ElseIf Schema27Value(RowIndex, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            Dim As LongInt CounterId = Counters(HeaderRow)
            If HeaderRow = 0 OrElse CounterId < 1 OrElse CounterId > UBound(ContractSymbols) Then FailureText = "bulk copy FOR identity is unavailable": Exit Do
            Dim As LongInt StepRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", LTrim(Str(CounterId)), _
                "for-step-selected-expression:" + Schema27Value(HeaderRow, 1)), 4))
            Dim As ULongInt StepMagnitude
            Dim As Integer StepNegative
            Dim As NumericOperandRange CounterRange
            If Escapes(CounterId) = 0 AndAlso UnsafeLoops(HeaderRow) = 0 AndAlso NumericSemanticInteger(StepRow, StepMagnitude, StepNegative) AndAlso _
               StepMagnitude = 1 AndAlso ArrayLoopCounterRange(HeaderRow, CounterId, CounterRange) Then
                Dim As NumericRangeValue NegativeMinimum, Distance
                NegativeMinimum = CounterRange.Minimum: NegativeMinimum.NegativeValue = Not NegativeMinimum.NegativeValue
                If ArrayRangeAdd(CounterRange.Maximum, NegativeMinimum, Distance) AndAlso Distance.NegativeValue = 0 AndAlso Distance.Magnitude < &HFFFFFFFFFFFFFFFFull Then
                    LoopCount += 1: LoopSlots(RowIndex) = CLng(LoopCount)
                    With Loops(LoopCount)
                        .HeaderRow = HeaderRow: .BlockRow = RowIndex: .CounterId = CounterId
                        .CounterRange = CounterRange: .ElementCount = Distance.Magnitude + 1
                        .StepNegative = StepNegative
                    End With
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As BulkCopyAuxiliary Auxiliary()
    Dim As Long AuxiliaryStores()
    ReDim Auxiliary(0 To StoreCount), AuxiliaryStores(0 To StoreCount)
    Dim As LongInt AuxiliaryCount
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt LoopSlot = BulkCopyContainingLoop(Stores(Slot).Input.StatementRow, LoopSlots(), WorkLeft)
        If LoopSlot = 0 Then Continue For
        Dim As BulkCopyAuxiliary Candidate
        If BulkCopyAuxiliaryInput(Slot, LoopSlot, Stores(), StoreCount, Loops(), DeclarationRows(), Escapes(), Candidate, WorkLeft) Then
            AuxiliaryCount += 1: Auxiliary(AuxiliaryCount) = Candidate: AuxiliaryStores(Slot) = CLng(AuxiliaryCount)
            For Previous As LongInt = 1 To AuxiliaryCount - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                If Auxiliary(Previous).LoopSlot = LoopSlot AndAlso Auxiliary(Previous).SymbolId = Candidate.SymbolId Then
                    Auxiliary(Previous).Valid = 0: Auxiliary(AuxiliaryCount).Valid = 0
                End If
            Next Previous
        End If
    Next Slot
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
        If StatementRow > 0 Then Closing(StatementRow) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As BulkCopyOperation Operations()
    ReDim Operations(0 To StoreCount)
    Dim As LongInt OperationCount
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt LoopSlot = BulkCopyContainingLoop(RowIndex, LoopSlots(), WorkLeft)
        If LoopSlot > 0 AndAlso Closing(RowIndex) = 0 AndAlso ScopeOpenings(RowIndex) = 0 AndAlso _
           ConstantDeclarations(RowIndex) <> 1 AndAlso RowIndex <> Loops(LoopSlot).HeaderRow Then
            Loops(LoopSlot).BodyCount += 1
            Dim As Long Slot = StatementStores(RowIndex)
            If Slot < 1 Then
                Loops(LoopSlot).UnsafeBody = -1
            ElseIf AuxiliaryStores(Slot) > 0 Then
                If Auxiliary(AuxiliaryStores(Slot)).Valid Then
                    Loops(LoopSlot).AuxiliaryCount += 1
                Else
                    Loops(LoopSlot).UnsafeBody = -1
                End If
            Else
                Dim As String Payload = Schema27Value(Stores(Slot).Input.PropertyRow, 4)
                If FblintTsvField(Payload, 2) <> "copy" OrElse FblintTsvField(Payload, 4) <> "builtin" Then
                    Loops(LoopSlot).UnsafeBody = -1
                Else
                    Dim As LongInt LeftRow = BulkCopyOriginal(Stores(Slot).Input.LeftRow, WorkLeft)
                    Dim As LongInt RightRow = BulkCopyOriginal(Stores(Slot).Input.RightRow, WorkLeft)
                    Dim As BulkCopyOperation OperationValue
                    Dim As SemanticExpressionFact LeftFact, RightFact
                    Dim As Integer Accepted
                    If LeftRow > 0 AndAlso RightRow > 0 Then
                        If SemanticExpressionRead(Schema27Number(LeftRow, 1), LeftFact) AndAlso _
                           SemanticExpressionRead(Schema27Number(RightRow, 1), RightFact) AndAlso BulkCopySameRepresentation(LeftFact, RightFact) Then
                            Accepted = BulkCopyRegion(LeftRow, Loops(LoopSlot), LoopSlot, RowIndex, Auxiliary(), AuxiliaryCount, OperationValue.DestinationNegative, _
                                OperationValue.DestinationId, OperationValue.DestinationRange, _
                                FirstBounds(), NextBounds(), DeclarationRows(), Escapes(), DynamicShapes(), FirstTransfers(), WorkLeft) AndAlso _
                                BulkCopyRegion(RightRow, Loops(LoopSlot), LoopSlot, RowIndex, Auxiliary(), AuxiliaryCount, OperationValue.SourceNegative, _
                                OperationValue.SourceId, OperationValue.SourceRange, _
                                FirstBounds(), NextBounds(), DeclarationRows(), Escapes(), DynamicShapes(), FirstTransfers(), WorkLeft)
                        End If
                    End If
                    If TraceEnabled() Then TraceLog "bulk-copy statement=" + Schema27Value(RowIndex, 1) + _
                        " left=" + LTrim(Str(LeftRow)) + " right=" + LTrim(Str(RightRow)) + " accepted=" + LTrim(Str(Accepted))
                    If Accepted AndAlso OperationValue.DestinationId <> OperationValue.SourceId AndAlso _
                       OperationValue.DestinationNegative = OperationValue.SourceNegative Then
                        Dim As ULongInt ElementBytes = CULngInt(ContractSymbols(OperationValue.DestinationId).ElementBytes)
                        If ElementBytes = 0 OrElse Loops(LoopSlot).ElementCount > &HFFFFFFFFFFFFFFFFull \ ElementBytes Then
                            Loops(LoopSlot).UnsafeBody = -1
                        Else
                            OperationValue.Bytes = Loops(LoopSlot).ElementCount * ElementBytes
                            Dim As ConversionNumericType SizeType
                            If NumericSemanticType(9, 0, SizeType, Schema27Rows(RowIndex).ModuleOrdinal) = 0 OrElse _
                               ConversionIntegerFits(OperationValue.Bytes, 0, SizeType) = 0 Then
                                Loops(LoopSlot).UnsafeBody = -1
                            Else
                                OperationCount += 1: OperationValue.LoopSlot = LoopSlot: OperationValue.StatementRow = RowIndex
                                Operations(OperationCount) = OperationValue: Loops(LoopSlot).CopyCount += 1
                            End If
                        End If
                    Else
                        Loops(LoopSlot).UnsafeBody = -1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If TraceEnabled() Then TraceLog "bulk-copy loops=" + LTrim(Str(LoopCount)) + " operations=" + LTrim(Str(OperationCount))
    ' Independent copies can be grouped. Reordering operations which read a
    ' previous destination can change values in later iterations. Keep those
    ' loops, and overlapping destination groups, outside this recommendation.
    For FirstSlot As LongInt = 1 To OperationCount
        If WorkLeft < 0 Then Exit For
        For SecondSlot As LongInt = FirstSlot + 1 To OperationCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            If Operations(FirstSlot).LoopSlot <> Operations(SecondSlot).LoopSlot Then Continue For
            If Operations(FirstSlot).DestinationId = Operations(SecondSlot).DestinationId OrElse _
               Operations(FirstSlot).DestinationId = Operations(SecondSlot).SourceId OrElse _
               Operations(FirstSlot).SourceId = Operations(SecondSlot).DestinationId Then Loops(Operations(FirstSlot).LoopSlot).UnsafeBody = -1
        Next SecondSlot
    Next FirstSlot
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To LoopCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To LoopCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Loops(Slot)
            If .UnsafeBody OrElse .CopyCount = 0 OrElse .CopyCount + .AuxiliaryCount <> .BodyCount Then Continue For
            If PendingCount >= BULK_COPY_SITE_LIMIT Then FailureText = "bulk copy finding limit exceeded": Exit For
            Dim As AssignmentStorage Site
            Site.LocationRow = Schema27Find("LOC", "statement", Schema27Value(.HeaderRow, 1), "opening-token")
            Site.MacroOriginRow = Schema27Find("MR", "statement", Schema27Value(.HeaderRow, 1), "opening-token")
            If SelfAssignmentSite(Site, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            PendingCount += 1
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "bulk copy traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This loop copies contiguous elements between distinct local array regions. Consider a bulk byte copy; preserve bounds evaluation, initialization and final counter state. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: bulk copy publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "arr", SEVERITY_INFO
    Next Slot
End Sub

#EndIf
' end of fb_linter_bulk_copy.bi
