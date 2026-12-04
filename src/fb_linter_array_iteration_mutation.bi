' Project: fb-linter
' File: fb_linter_array_iteration_mutation.bi
' Purpose: Detect dynamic-array mutation during a traversal of that array's bounds.
' Responsibilities: Bound identity, loop ancestry, reachable resize/erase sites and reports.
' This file intentionally does NOT infer iterator contracts for user-defined collections.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_ITERATION_MUTATION_BI
#Define FB_LINTER_ARRAY_ITERATION_MUTATION_BI

' -------------------------------------------------------------------------
' Loop-bound ownership
' -------------------------------------------------------------------------

Type ArrayIterationBound
    ArrayId As LongInt
    NextBound As LongInt
End Type

Private Sub ArrayIterationAddBound(ByVal LoopRow As LongInt, ByVal ArrayId As LongInt, _
    Heads() As LongInt, Bounds() As ArrayIterationBound, ByRef BoundCount As LongInt, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt)
    If LoopRow < 1 OrElse LoopRow > UBound(Heads) Then Exit Sub
    ArrayId = ContractResolveSymbol(ArrayId, Aliases(), WorkLeft)
    If ArrayId < 1 OrElse ArrayId > UBound(ContractSymbols) Then Exit Sub
    If ContractSymbols(ArrayId).ArrayRank = 0 Then Exit Sub
    Dim As LongInt BoundIndex = Heads(LoopRow)
    Do While BoundIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Bounds(BoundIndex).ArrayId = ArrayId Then Exit Sub
        BoundIndex = Bounds(BoundIndex).NextBound
    Loop
    If BoundCount >= UBound(Bounds) Then WorkLeft = -1: Exit Sub
    BoundCount += 1
    Bounds(BoundCount).ArrayId = ArrayId
    Bounds(BoundCount).NextBound = Heads(LoopRow)
    Heads(LoopRow) = BoundCount
End Sub

Private Sub ArrayIterationCollectBounds(ByVal ExpressionRow As LongInt, _
    ByVal LoopRow As LongInt, Heads() As LongInt, Bounds() As ArrayIterationBound, _
    ByRef BoundCount As LongInt, Aliases() As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount OrElse _
       Schema27Value(ExpressionRow, 0) <> "E" Then Exit Sub
    Dim As LongInt ParsedRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), _
        NextOrigins(), WorkLeft)
    If WorkLeft < 0 OrElse ParsedRow = 0 Then Exit Sub
    ExpressionRow = ParsedRow
    Dim As LongInt ArrayRow = Schema27Find("K", "expression", _
        Schema27Value(ExpressionRow, 1), "array-bound-symbol")
    If ArrayRow > 0 Then
        ArrayIterationAddBound LoopRow, Schema27Number(ArrayRow, 4), Heads(), _
            Bounds(), BoundCount, Aliases(), WorkLeft
    End If
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow = 0 Then Exit Sub
    Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    If ChildRow > 0 Then ArrayIterationCollectBounds ChildRow, LoopRow, Heads(), _
        Bounds(), BoundCount, Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    ChildRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If ChildRow > 0 Then ArrayIterationCollectBounds ChildRow, LoopRow, Heads(), _
        Bounds(), BoundCount, Aliases(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
End Sub

Private Sub ArrayIterationIndexLoops(Heads() As LongInt, _
    Bounds() As ArrayIterationBound, ByRef BoundCount As LongInt, Aliases() As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt LoopRows(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 5) = "for" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If StatementRow > 0 Then LoopRows(StatementRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 3), 21) = "for-start-expression:" Then
            Dim As String StatementText = Mid(Schema27Value(RowIndex, 3), 22)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As LongInt LoopRow = IIf(StatementRow > 0, LoopRows(StatementRow), 0)
            Dim As LongInt LimitRow = Schema27Find("K", "symbol", _
                Schema27Value(RowIndex, 2), "for-limit-expression:" + StatementText)
            If LoopRow > 0 AndAlso LimitRow > 0 Then
                ArrayIterationCollectBounds Schema27Find("E", Schema27Value(RowIndex, 4)), _
                    LoopRow, Heads(), Bounds(), BoundCount, Aliases(), OriginHeads(), _
                    NextOrigins(), WorkLeft
                ArrayIterationCollectBounds Schema27Find("E", Schema27Value(LimitRow, 4)), _
                    LoopRow, Heads(), Bounds(), BoundCount, Aliases(), OriginHeads(), _
                    NextOrigins(), WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' -------------------------------------------------------------------------
' Mutation identity and lexical containment
' -------------------------------------------------------------------------

Private Function ArrayIterationErase(ByVal NodeId As LongInt) As Integer
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "runtime" Then Return 0
            Select Case .AliasText
            Case "fb_ArrayErase", "fb_ArrayStrErase"
                Return (.ExplicitCount = 1)
            Case "fb_ArrayEraseObj"
                Return (.ExplicitCount = 3)
            End Select
        End With
    End With
    Return 0
End Function

Private Function ArrayIterationOwnsBound(ByVal LoopRow As LongInt, _
    ByVal ArrayId As LongInt, Heads() As LongInt, Bounds() As ArrayIterationBound, _
    ByRef WorkLeft As LongInt) As Integer
    If LoopRow < 1 OrElse LoopRow > UBound(Heads) Then Return 0
    Dim As LongInt BoundIndex = Heads(LoopRow)
    Do While BoundIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Bounds(BoundIndex).ArrayId = ArrayId Then Return -1
        BoundIndex = Bounds(BoundIndex).NextBound
    Loop
    Return 0
End Function

Private Function ArrayIterationContainingLoop(ByVal StatementRow As LongInt, _
    ByVal ArrayId As LongInt, Heads() As LongInt, Bounds() As ArrayIterationBound, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        Select Case Schema27Value(BlockRow, 5)
        Case "for"
            If ArrayIterationOwnsBound(BlockRow, ArrayId, Heads(), Bounds(), _
               WorkLeft) Then Return BlockRow
        Case "procedure"
            Return 0
        End Select
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' Expanded mutation statements report at the outer invocation. Physical
' locations are validated for every pending finding before publication.
Private Function ArrayIterationLocation(ByVal StatementRow As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", _
        StatementText, "opening-token")
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find( _
        "MR", "statement", StatementText, "start"), 3))
    Dim As Integer Depth
    Do While MacroRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        LocationRow = Schema27Find("LOC", "macro-attempt", _
            Schema27Value(MacroRow, 1), "name")
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Loop
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow < 1 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse _
       ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    Return LocationRow
End Function

' -------------------------------------------------------------------------
' Complete-root analysis and atomic publication
' -------------------------------------------------------------------------

Sub RunArrayIterationMutationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse _
       RuleIsEnabled("FBL-ARR-015", "arr") = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleKey = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleKey, _
           "array-bound-query-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleKey, _
           "scalar-for-bound-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleKey, _
           "selected-call-argument-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: array iteration mutation facts are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, WorkLeft
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: array iteration mutation " + _
            FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), _
       UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: array iteration mutation reachability is incomplete for " + RootPath
        Exit Sub
    End If
    WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - WorkLeft)

    Dim As LongInt Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt DescriptorOwners(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "array-descriptor" Then
            Dim As LongInt ArrayId = ContractResolveSymbol( _
                Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
            Dim As LongInt DescriptorId = ContractResolveSymbol( _
                Schema27Number(RowIndex, 4), Aliases(), WorkLeft)
            If DescriptorId > 0 Then DescriptorOwners(DescriptorId) = ArrayId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As LongInt MaxExpressionId
    Dim As UByte Unevaluated()
    Dim As LongInt OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), _
        NextOrigins(), WorkLeft
    Dim As LongInt LoopHeads(0 To Schema27RowCount)
    Dim As ArrayIterationBound Bounds(0 To Schema27RowCount)
    Dim As LongInt BoundCount
    ArrayIterationIndexLoops LoopHeads(), Bounds(), BoundCount, Aliases(), _
        OriginHeads(), NextOrigins(), WorkLeft

    Dim As UByte Pending(0 To Schema27RowCount)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As Integer MutationKind = ArrayResizeRuntime(NodeId)
        If MutationKind = 0 AndAlso ArrayIterationErase(NodeId) Then MutationKind = 3
        If MutationKind = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
        Dim As LongInt Slot = Schema27Rows(NodeRow).WorkOrdinal
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 OrElse _
           Slot < 1 OrElse Slot > UBound(Reachable) OrElse _
           UnknownPhases(PhaseRow) OrElse Reachable(Slot) = 0 Then Continue For
        Dim As LongInt ArrayId = ArrayStorageArgument( _
            MemorySizeArgument(NodeId, 0, WorkLeft), DescriptorOwners(), _
            Aliases(), WorkLeft)
        If ArrayId < 1 OrElse ContractSymbols(ArrayId).ArrayRank = 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value( _
            Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If StatementRow > 0 AndAlso ArrayIterationContainingLoop(StatementRow, _
           ArrayId, LoopHeads(), Bounds(), WorkLeft) > 0 Then Pending(StatementRow) = 1
    Next NodeId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: array iteration mutation work budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As LongInt Locations(0 To Schema27RowCount)
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Pending(RowIndex) Then
            Locations(RowIndex) = ArrayIterationLocation(RowIndex, WorkLeft)
            If Locations(RowIndex) = 0 Then
                RecordAnalysisFailure "fb-linter: array iteration mutation report site is unavailable for " + RootPath
                Exit Sub
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: array iteration mutation location budget exceeded for " + RootPath
        Exit Sub
    End If

    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Pending(RowIndex) Then
            Dim As LongInt LocationRow = Locations(RowIndex)
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
            Dim As String SitePath = Schema27Value(Schema27Find("FILE", _
                Schema27Value(SourceRow, 3)), 2)
            ConstantReportAt SitePath, CInt(Schema27Number(LocationRow, 5)), _
                CInt(Schema27Number(LocationRow, 6) + 1), "FBL-ARR-015", _
                "This dynamic array is resized or erased while an active FOR traversal depends on its bounds; captured limits can skip elements or permit an invalid index. Review iteration and mutation order; no automatic rewrite.", _
                "arr"
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

#EndIf
' end of fb_linter_array_iteration_mutation.bi
