' Project: fb-linter array readability
' File: fb_linter_simplify_array_subscript.bi
' Purpose: Review element-address buffers that admit direct array indexing.
' Responsibilities: Original array origins, exact pointer types and safe publication.
' This file intentionally does NOT flatten dimensions or rewrite index arithmetic.
#Ifndef FB_LINTER_SIMPLIFY_ARRAY_SUBSCRIPT_BI
#Define FB_LINTER_SIMPLIFY_ARRAY_SUBSCRIPT_BI

Const SIMPLIFY_ARRAY_SUBSCRIPT_WORK As LongInt = 16000000
Const SIMPLIFY_ARRAY_SUBSCRIPT_SITES As LongInt = 4096

' A copied parser result can precede the property-bearing observation. Only
' same-type provenance and grouping are transparent. Pointer conversions must
' also retain the exact compiler-selected type, including nominal/Const flags.
Private Function SimplifyArraySubscriptOriginal(ByRef Fact As SemanticExpressionFact, ByVal PropertyText As String, _
    ByRef Result As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Result = Fact
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Schema27Find("K", "expression", LTrim(Str(Result.Identity)), PropertyText) Then Return -1
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Result, Operation) Then
            If Operation.Family <> "group" AndAlso Operation.Family <> "cast" Then Return 0
            If SemanticExpressionSameType(Result, Operation.OriginalLeft) = 0 Then Return 0
            If Operation.Family = "cast" AndAlso (Result.PointerDepth = 0 OrElse Schema27Value(Result.RowIndex, 11) <> "builtin") Then Return 0
            Result = Operation.OriginalLeft
        Else
            Dim As SemanticExpressionFact Previous
            If SemanticExpressionPredecessor(Result, Previous) = 0 Then Return 0
            If Previous.Identity >= Result.Identity OrElse SemanticExpressionSameType(Result, Previous) = 0 Then Return 0
            Result = Previous
        End If
    Next Depth
    FailureText = "array subscript original-input budget exceeded": Return 0
End Function

Private Function SimplifyArraySubscriptFirst(ByRef Element As SemanticExpressionFact, ByRef Values As RepeatedValueContext, _
    FirstBounds() As LongInt, NextBounds() As LongInt, ByRef ZeroOrigin As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = LTrim(Str(Element.Identity))
    Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "array-subscript-symbol"), 4)
    Dim As SemanticExpressionFact OriginalIndex, SelectedIndex
    Dim As LongInt OriginalId = Schema27Number(Schema27Find("K", "expression", IdentityText, "array-subscript-index:0"), 4)
    Dim As LongInt SelectedId = Schema27Number(Schema27Find("K", "expression", IdentityText, "array-subscript-selected-index:0"), 4)
    If SemanticExpressionRead(OriginalId, OriginalIndex) = 0 OrElse SemanticExpressionRead(SelectedId, SelectedIndex) = 0 Then
        FailureText = "array subscript first-element inputs are unavailable": Return 0
    End If
    Dim As SemanticExpressionFact Bound
    Dim As Integer OriginalPure
    If SimplifyArraySubscriptOriginal(OriginalIndex, "array-bound-kind", Bound, WorkLeft, FailureText) Then
        Dim As String BoundText = LTrim(Str(Bound.Identity))
        Dim As String ElementKey = ArrayGuardStorageKey(Element.RowIndex, WorkLeft)
        Dim As String BoundKey = ArrayGuardStorageKey(Bound.RowIndex, WorkLeft)
        If Len(ElementKey) = 0 OrElse Len(BoundKey) = 0 Then Return 0
        Dim As LongInt SelectedDimension = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", BoundText, "array-bound-selected-dimension"), 4))
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If NumericSemanticInteger(SelectedDimension, Magnitude, NegativeValue) = 0 OrElse NegativeValue OrElse Magnitude <> 1 Then Return 0
        Dim As LongInt DimensionId = Schema27Number(Schema27Find("K", "expression", BoundText, "array-bound-dimension"), 4)
        If DimensionId > 0 Then
            Dim As LongInt DimensionRow = Schema27Find("E", LTrim(Str(DimensionId)))
            If Len(RepeatedSourceKey(DimensionRow, Values, WorkLeft)) = 0 Then Return 0
        End If
        OriginalPure = -1
        If ElementKey = BoundKey AndAlso Schema27Value(Schema27Find("K", "expression", BoundText, "array-bound-kind"), 4) = "lower" Then
            If NumericSemanticInteger(SelectedIndex.RowIndex, Magnitude, NegativeValue) Then ZeroOrigin = (Magnitude = 0)
            Return -1
        End If
    End If
    If Len(FailureText) Then Return 0
    Dim As NumericOperandRange Bounds
    Dim As NumericRangeValue IndexValue
    If (OriginalPure = 0 AndAlso Len(RepeatedSourceKey(OriginalIndex.RowIndex, Values, WorkLeft)) = 0) OrElse _
       NumericSemanticInteger(SelectedIndex.RowIndex, IndexValue.Magnitude, IndexValue.NegativeValue) = 0 OrElse _
       ArrayRangeDimension(SymbolId, 0, FirstBounds(), NextBounds(), Bounds, WorkLeft) = 0 Then Return 0
    ZeroOrigin = (IndexValue.Magnitude = 0)
    Return NumericRangeCompare(IndexValue, Bounds.Minimum) = 0
End Function

Private Function SimplifyArraySubscriptClassify(ByRef Fact As SemanticExpressionFact, ByRef PointerFact As SemanticExpressionFact, _
    ByRef OffsetFact As SemanticExpressionFact, ByRef Values As RepeatedValueContext, FirstBounds() As LongInt, NextBounds() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact AddressFact, Operand, Element
    If SimplifyArraySubscriptOriginal(PointerFact, "pointer-address-kind", AddressFact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(AddressFact.Identity))
    Dim As String KindText = Schema27Value(Schema27Find("K", "expression", IdentityText, "pointer-address-kind"), 4)
    If KindText <> "varptr" AndAlso KindText <> "address-of" Then Return 0
    Dim As LongInt TemporaryRow = Schema27Find("K", "expression", IdentityText, "pointer-address-temporary")
    Dim As LongInt OperandRow = Schema27Find("K", "expression", IdentityText, "pointer-address-operand")
    Dim As LongInt DtypeRow = Schema27Find("K", "expression", IdentityText, "pointer-address-dtype")
    Dim As LongInt SubtypeRow = Schema27Find("K", "expression", IdentityText, "pointer-address-subtype")
    If TemporaryRow = 0 OrElse OperandRow = 0 OrElse DtypeRow = 0 OrElse SubtypeRow = 0 OrElse _
       SemanticExpressionRead(Schema27Number(OperandRow, 4), Operand) = 0 Then
        FailureText = "array subscript address receipt is unavailable": Return 0
    End If
    If Schema27Value(TemporaryRow, 4) = "1" Then Return 0
    If Schema27Value(TemporaryRow, 4) <> "0" OrElse Operand.Dtype <> Schema27Number(DtypeRow, 4) OrElse _
       Operand.SubtypeId <> Schema27Number(SubtypeRow, 4) OrElse Operand.StatementRow <> Fact.StatementRow Then
        FailureText = "array subscript address receipt is inconsistent": Return 0
    End If
    If SimplifyArraySubscriptOriginal(Operand, "array-subscript-symbol", Element, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String StorageKey = ArrayGuardStorageKey(Element.RowIndex, WorkLeft)
    If Len(StorageKey) = 0 OrElse Len(RepeatedSourceKey(OffsetFact.RowIndex, Values, WorkLeft)) = 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If FloatingAccuracyValue(OffsetFact, 0) Then Return 1
    Dim As LongInt Rank = Schema27Number(Schema27Find("K", "expression", LTrim(Str(Element.Identity)), "array-subscript-rank"), 4)
    ' A multidimensional flattened view needs quotient/remainder or a proven
    ' row restriction. It has no generally simpler single-subscript replacement.
    If Rank <> 1 Then Return 0
    Dim As Integer ZeroOrigin
    If SimplifyArraySubscriptFirst(Element, Values, FirstBounds(), NextBounds(), ZeroOrigin, WorkLeft, FailureText) = 0 Then Return 0
    Return IIf(ZeroOrigin, 2, 3)
End Function

Sub RunSimplifyArraySubscriptChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-ARR-018", "arrays") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: array subscript needs complete compiler-owned inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 9) = {"typed-source-expressions", "parsed-expression-origins", "parsed-pointer-addresses", _
        "parsed-pointer-indexes", "pointer-index-lvalues", "pointer-access-origins", "array-subscript-inputs", _
        "array-storage-inputs", "array-bound-query-inputs", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: array subscript needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SIMPLIFY_ARRAY_SUBSCRIPT_WORK, ByteCount
    Dim As String FailureText
    Dim As SemanticExpressionPolicyIndex Context
    Dim As RepeatedValueContext Values
    Dim As LongInt FirstBounds(), NextBounds()
    If SemanticExpressionPolicyBuild(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RepeatedValueIndex Values, WorkLeft
    ArrayRangeBoundsIndex FirstBounds(), NextBounds(), WorkLeft
    Dim As FormalSpanFinding Sites(0 To SIMPLIFY_ARRAY_SUBSCRIPT_SITES - 1)
    Dim As String Messages(0 To SIMPLIFY_ARRAY_SUBSCRIPT_SITES - 1)
    Dim As LongInt SiteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then _
        FailureText = "array subscript physical sources are incomplete: " + FailureText
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "pointer-index-input" Then
            Dim As SemanticExpressionFact Fact, PointerFact, OffsetFact
            If SemanticExpressionRead(Schema27Number(RowIndex, 2), Fact) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(RowIndex, 4), PointerFact) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(RowIndex, 6), OffsetFact) = 0 Then
                FailureText = "array subscript pointer inputs are unavailable": Exit Do
            End If
            Dim As Integer Pattern = SimplifyArraySubscriptClassify(Fact, PointerFact, OffsetFact, Values, FirstBounds(), NextBounds(), WorkLeft, FailureText)
            Dim As Integer ConstantDeclaration, HasUse
            If Pattern AndAlso SemanticExpressionPolicyContext(Context, Fact, ConstantDeclaration, HasUse, WorkLeft, FailureText) Then
                If ConstantDeclaration = 0 AndAlso HasUse Then
                    If SiteCount >= SIMPLIFY_ARRAY_SUBSCRIPT_SITES Then FailureText = "array subscript site budget exceeded": Exit Do
                    Dim As SemanticExpressionOrigin Origin
                    Dim As String AnchorText
                    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 OrElse _
                       UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
                        If Len(FailureText) = 0 Then FailureText = "array subscript physical origin is unavailable"
                        Exit Do
                    End If
                    Select Case Pattern
                    Case 1: Messages(SiteCount) = "A compiler-proved zero buffer offset selects the original array element; review using that element directly."
                    Case 2: Messages(SiteCount) = "A zero-origin array buffer is immediately indexed with the same element type; review direct array indexing with the original offset."
                    Case 3: Messages(SiteCount) = "A lower-bound array buffer is immediately indexed with the same element type; review direct array indexing after converting the offset to the selected integer index domain, then adding the original lower bound."
                    End Select
                    Messages(SiteCount) += " Preserve receiver/index evaluation, selected integer conversions, allocation, origin and bounds checks. No automatic rewrite."
                    SiteCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    SemanticExpressionPolicyReset Context
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "array subscript traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-ARR-018", Messages(Position)) = 0 Then Exit For
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: array subscript publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-ARR-018", Messages(Position), "arrays", SEVERITY_INFO
    Next Position
End Sub

#EndIf
' end of fb_linter_simplify_array_subscript.bi
