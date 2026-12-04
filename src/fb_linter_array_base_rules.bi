' Project: fb-linter
' File: fb_linter_array_base_rules.bi
' Purpose: Compare actual FOR traversal origins with resolved array lower bounds.
' Responsibilities: Stable counters, upper-bound query identity and typed indices.
' This file intentionally does NOT guess bases for unknown dynamic storage.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_BASE_RULES_BI
#Define FB_LINTER_ARRAY_BASE_RULES_BI

Private Function ArrayBaseUngroup(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        Dim As String KindText = Schema27Value(OperandRow, 2)
        If KindText <> "group" AndAlso KindText <> "cast" Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function ArrayBaseHeader(ByVal StatementRow As LongInt, ByVal CounterId As LongInt, _
    Counters() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        Dim As String KindText = Schema27Value(BlockRow, 5)
        If KindText <> "scope" AndAlso KindText <> "for" Then Return 0
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
        If KindText = "for" AndAlso Counters(HeaderRow) = CounterId Then Return HeaderRow
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Sub RunArrayBaseChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-ARR-005", "arr") = 0 AndAlso RuleIsEnabled("FBL-ARR-006", "arr") = 0) Then Exit Sub
    Dim As String Capabilities(0 To 4) = {"array-subscript-inputs", "array-bound-query-inputs", "scalar-for-bound-inputs", "scalar-for-selected-steps", "for-counter-identities"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilityIndex As Integer = 0 To 4
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(CapabilityIndex)), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: array traversal observations are unavailable for " + RootPath
                Exit Sub
            End If
        Next CapabilityIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins(), FirstBounds(), NextBounds(), Counters(), Aliases()
    Dim As UByte Unevaluated(), UnsafeLoops(), Escapes(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ArrayRangeBoundsIndex FirstBounds(), NextBounds(), WorkLeft
    ArrayLoopIndex Counters(), UnsafeLoops(), Escapes(), Aliases(), WorkLeft
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "array-subscript-symbol" Then
            Dim As String AccessText = Schema27Value(RowIndex, 2)
            Dim As LongInt AccessRow = Schema27Find("E", AccessText)
            If Unevaluated(Schema27Number(RowIndex, 2)) Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As LongInt ArrayId = ContractResolveSymbol(Schema27Number(RowIndex, 4), Aliases(), WorkLeft)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", AccessText), 3))
            Dim As Integer Rank = CInt(Schema27Number(Schema27Find("K", "expression", AccessText, "array-subscript-rank"), 4))
            For DimensionIndex As Integer = 0 To Rank - 1
                Dim As NumericOperandRange BoundRange, CounterRange
                If ArrayRangeDimension(ArrayId, DimensionIndex, FirstBounds(), NextBounds(), BoundRange, WorkLeft) = 0 Then Continue For
                Dim As LongInt OriginalRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", AccessText, _
                    "array-subscript-index:" + LTrim(Str(DimensionIndex))), 4))
                Dim As LongInt IndexRow = ArrayBaseUngroup(OriginalRow, OriginHeads(), NextOrigins(), WorkLeft)
                If Schema27Number(IndexRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
                   ArrayLoopExpressionRange(OriginalRow, StatementRow, Counters(), UnsafeLoops(), Escapes(), Aliases(), _
                       OriginHeads(), NextOrigins(), CounterRange, WorkLeft) = 0 Then Continue For
                Dim As LongInt SelectedRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", AccessText, _
                    "array-subscript-selected-index:" + LTrim(Str(DimensionIndex))), 4))
                If ArrayRangeFits(SelectedRow, CounterRange) = 0 Then Continue For
                Dim As LongInt CounterId = ContractResolveSymbol(Schema27Number(IndexRow, 13), Aliases(), WorkLeft)
                Dim As LongInt HeaderRow = ArrayBaseHeader(StatementRow, CounterId, Counters(), WorkLeft)
                Dim As String HeaderText = Schema27Value(HeaderRow, 1)
                Dim As String CounterText = LTrim(Str(CounterId))
                Dim As LongInt StartRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", CounterText, "for-start-expression:" + HeaderText), 4))
                Dim As NumericRangeValue StartValue
                If NumericSemanticInteger(StartRow, StartValue.Magnitude, StartValue.NegativeValue) = 0 OrElse StartValue.NegativeValue OrElse _
                   StartValue.Magnitude > 1 OrElse NumericRangeCompare(StartValue, BoundRange.Minimum) = 0 Then Continue For
                Dim As LongInt LimitRow = ArrayBaseUngroup(Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", CounterText, _
                    "for-limit-expression:" + HeaderText), 4)), OriginHeads(), NextOrigins(), WorkLeft)
                Dim As String LimitText = Schema27Value(LimitRow, 1)
                If Schema27Value(Schema27Find("K", "expression", LimitText, "array-bound-kind"), 4) <> "upper" OrElse _
                   ContractResolveSymbol(Schema27Number(Schema27Find("K", "expression", LimitText, "array-bound-symbol"), 4), Aliases(), WorkLeft) <> ArrayId Then Continue For
                Dim As NumericRangeValue QueryDimension
                Dim As LongInt DimensionRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", LimitText, "array-bound-selected-dimension"), 4))
                If NumericSemanticInteger(DimensionRow, QueryDimension.Magnitude, QueryDimension.NegativeValue) = 0 OrElse _
                   QueryDimension.NegativeValue OrElse QueryDimension.Magnitude <> DimensionIndex + 1 Then Continue For
                Pending(AccessRow) Or= IIf(StartValue.Magnitude = 0, 1, 2)
            Next DimensionIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: array traversal work budget exceeded for " + RootPath: Exit Sub
    For AccessRow As LongInt = 1 To UBound(Pending)
        If Pending(AccessRow) And 1 Then NumericSemanticReport RootPath, AccessRow, 0, "FBL-ARR-005", _
            "compiler-selected traversal starts at zero but the accessed array dimension has another lower bound.", "arr"
        If Pending(AccessRow) And 2 Then NumericSemanticReport RootPath, AccessRow, 0, "FBL-ARR-006", _
            "compiler-selected traversal starts at one but the accessed array dimension has another lower bound.", "arr"
    Next AccessRow
End Sub

#EndIf
' end of fb_linter_array_base_rules.bi
