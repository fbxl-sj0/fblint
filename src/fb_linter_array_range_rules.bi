' Project: fb-linter
' File: fb_linter_array_range_rules.bi
' Purpose: Compare compiler-selected array indices with fixed dimension bounds.
' Responsibilities: Resolved array identity, exact integer values and query exclusion.
' This file intentionally does NOT infer dynamic bounds or reverse byte offsets.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_RANGE_RULES_BI
#Define FB_LINTER_ARRAY_RANGE_RULES_BI
#Include Once "fb_linter_array_loop_ranges.bi"
#Include Once "fb_linter_array_random_ranges.bi"

' Each symbol points into the validated A records. Re-exported dimension zero
' starts a fresh shape, avoiding a large symbol-by-dimension allocation. Runtime
' descriptor bounds are deliberately unknown to this constant-value pass.
Private Sub ArrayRangeBoundsIndex(FirstBounds() As LongInt, NextBounds() As LongInt, ByRef WorkLeft As LongInt)
    ReDim FirstBounds(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    ReDim NextBounds(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If Schema27Value(RowIndex, 4) <> "fixed" Then
            FirstBounds(SymbolId) = 0
        Else
            If Schema27Number(RowIndex, 3) = 0 Then FirstBounds(SymbolId) = 0
            NextBounds(RowIndex) = FirstBounds(SymbolId)
            FirstBounds(SymbolId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Private Function ArrayRangeDimension(ByVal SymbolId As LongInt, ByVal DimensionIndex As Integer, _
    FirstBounds() As LongInt, NextBounds() As LongInt, ByRef BoundRange As NumericOperandRange, _
    ByRef WorkLeft As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(FirstBounds) Then Return 0
    Dim As LongInt RowIndex = FirstBounds(SymbolId)
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(RowIndex, 3) = DimensionIndex Then
            If ConversionIntegerMagnitude(Schema27Value(RowIndex, 5), BoundRange.Minimum.Magnitude, BoundRange.Minimum.NegativeValue) = 0 OrElse _
               ConversionIntegerMagnitude(Schema27Value(RowIndex, 6), BoundRange.Maximum.Magnitude, BoundRange.Maximum.NegativeValue) = 0 Then Return 0
            Return (NumericRangeCompare(BoundRange.Minimum, BoundRange.Maximum) <= 0)
        End If
        RowIndex = NextBounds(RowIndex)
    Loop
    Return 0
End Function

' A converted index may lose its constant receipt. Reuse the original compiler
' value only when both selected types are built-in integers and conversion
' proves that the value fits unchanged in the selected index type.
Private Function ArrayRangeConstantIndex(ByVal OriginalRow As LongInt, ByVal SelectedRow As LongInt, _
    ByRef IndexValue As NumericRangeValue) As Integer
    If NumericSemanticInteger(SelectedRow, IndexValue.Magnitude, IndexValue.NegativeValue) Then Return -1
    If OriginalRow = 0 OrElse _
       NumericSemanticInteger(OriginalRow, IndexValue.Magnitude, IndexValue.NegativeValue) = 0 Then Return 0
    Dim As ConversionNumericType OriginalType, SelectedType
    If NumericSemanticExpressionType(OriginalRow, OriginalType) = 0 OrElse OriginalType.IsFloating OrElse _
       NumericSemanticExpressionType(SelectedRow, SelectedType) = 0 OrElse SelectedType.IsFloating OrElse _
       ConversionIntegerFits(IndexValue.Magnitude, IndexValue.NegativeValue, SelectedType) = 0 Then Return 0
    Return -1
End Function

Sub RunArrayRangeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       (RuleIsEnabled("FBL317", "arrays") = 0 AndAlso RuleIsEnabled("FBL-ARR-011", "arr") = 0 AndAlso _
        RuleIsEnabled("FBL-ARR-013", "arrays") = 0 AndAlso RuleIsEnabled("FBL-ARR-012", "arrays") = 0) Then Exit Sub
    Dim As Integer NeedsLoopRange = (RuleIsEnabled("FBL-ARR-013", "arrays") AndAlso ContractFactsComplete)
    Dim As Integer NeedsRandomRange = (RuleIsEnabled("FBL-ARR-012", "arrays") AndAlso ContractFactsComplete)
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "array-subscript-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: compiler-selected array subscripts are unavailable for " + RootPath
            Exit Sub
        End If
        If NeedsLoopRange AndAlso (Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-bound-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-selected-steps"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "for-counter-identities"), 3) <> "available") Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: scalar FOR index ranges are unavailable for " + RootPath
            NeedsLoopRange = 0
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins(), FirstBounds(), NextBounds()
    Dim As LongInt Counters(), Aliases()
    Dim As UByte UnsafeLoops(), Escapes()
    Dim As CompilerControlBlock Blocks()
    Dim As ArrayRandomContext RandomContext
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ArrayRangeBoundsIndex FirstBounds(), NextBounds(), WorkLeft
    If NeedsLoopRange OrElse NeedsRandomRange Then ArrayLoopIndex Counters(), UnsafeLoops(), Escapes(), Aliases(), WorkLeft
    If NeedsRandomRange Then
        Dim As LongInt BlockCount, FlowWork
        Dim As String FailureText
        If IndexCompilerControlFlow(Blocks(), BlockCount, FlowWork, FailureText) Then
            WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
            ArrayRandomIndex RandomContext, Blocks(), Aliases(), MaxExpressionId, WorkLeft
        Else
            RecordAnalysisFailure "fb-linter: random index control flow is unavailable for " + RootPath + ": " + FailureText
            Exit Sub
        End If
    End If
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "array-subscript-symbol" Then
            Dim As String AccessText = Schema27Value(RowIndex, 2)
            Dim As LongInt AccessId = Schema27Number(RowIndex, 2)
            Dim As LongInt AccessRow = Schema27Find("E", AccessText)
            If Unevaluated(AccessId) = 0 Then
                Dim As LongInt SymbolId = Schema27Number(RowIndex, 4)
                Dim As Integer Rank = CInt(Schema27Number(Schema27Find("K", "expression", AccessText, "array-subscript-rank"), 4))
                For DimensionIndex As Integer = 0 To Rank - 1
                    Dim As NumericOperandRange BoundRange
                    If ArrayRangeDimension(SymbolId, DimensionIndex, FirstBounds(), NextBounds(), BoundRange, WorkLeft) = 0 Then Continue For
                    Dim As LongInt SelectedRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", AccessText, _
                        "array-subscript-selected-index:" + LTrim(Str(DimensionIndex))), 4))
                    Dim As LongInt OriginalRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", AccessText, _
                        "array-subscript-index:" + LTrim(Str(DimensionIndex))), 4))
                    Dim As NumericRangeValue IndexValue
                    If ArrayRangeConstantIndex(OriginalRow, SelectedRow, IndexValue) AndAlso _
                       (NumericRangeCompare(IndexValue, BoundRange.Minimum) < 0 OrElse NumericRangeCompare(IndexValue, BoundRange.Maximum) > 0) Then
                        Pending(AccessRow) Or= 1
                    ElseIf NeedsLoopRange OrElse NeedsRandomRange Then
                        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", AccessText), 3))
                        Dim As NumericOperandRange IndexRange
                        If NeedsLoopRange AndAlso ArrayLoopExpressionRange(OriginalRow, StatementRow, Counters(), UnsafeLoops(), Escapes(), Aliases(), _
                            OriginHeads(), NextOrigins(), IndexRange, WorkLeft) AndAlso ArrayRangeFits(SelectedRow, IndexRange) AndAlso _
                           (NumericRangeCompare(IndexRange.Minimum, BoundRange.Minimum) < 0 OrElse NumericRangeCompare(IndexRange.Maximum, BoundRange.Maximum) > 0) Then _
                            Pending(AccessRow) Or= 2
                        If NeedsRandomRange AndAlso ArrayRandomExpressionRange(OriginalRow, AccessId, RandomContext, Blocks(), Escapes(), Aliases(), _
                            OriginHeads(), NextOrigins(), IndexRange, WorkLeft) AndAlso ArrayRangeFits(SelectedRow, IndexRange) AndAlso _
                           (NumericRangeCompare(IndexRange.Minimum, BoundRange.Minimum) < 0 OrElse NumericRangeCompare(IndexRange.Maximum, BoundRange.Maximum) > 0) Then _
                            Pending(AccessRow) Or= 4
                    End If
                Next DimensionIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: array range work budget exceeded for " + RootPath: Exit Sub
    For AccessRow As LongInt = 1 To UBound(Pending)
        If Pending(AccessRow) = 0 Then Continue For
        If Pending(AccessRow) And 1 Then NumericSemanticReport RootPath, AccessRow, 0, "FBL317", _
            "Compiler-selected constant array index is outside the resolved dimension bounds.", "arrays"
        If Pending(AccessRow) And 1 Then NumericSemanticReport RootPath, AccessRow, 0, "FBL-ARR-011", _
            "compiler-selected array index is outside the resolved dimension bounds.", "arr"
        If Pending(AccessRow) And 2 Then NumericSemanticReport RootPath, AccessRow, 0, "FBL-ARR-013", _
            "stable compiler-selected FOR index range exceeds the resolved array bounds; review iteration limits.", "arrays"
        If Pending(AccessRow) And 4 Then NumericSemanticReport RootPath, AccessRow, 0, "FBL-ARR-012", _
            "compiler-selected Rnd index range exceeds the resolved array bounds; review its scale and offset.", "arrays"
    Next AccessRow
End Sub

#EndIf
' end of fb_linter_array_range_rules.bi
