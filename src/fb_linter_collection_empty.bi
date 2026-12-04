' Project: fb-linter collection emptiness rules
' File: fb_linter_collection_empty.bi
' Purpose: Review size predicates under explicit collection API contracts.
' Responsibilities: Accessor bindings, size/object predicates, source ownership
' and atomic publication of FBL-ARR-021 advice.
' This file intentionally does NOT infer equivalence from names or rewrite code.
#Ifndef FB_LINTER_COLLECTION_EMPTY_BI
#Define FB_LINTER_COLLECTION_EMPTY_BI
#Include Once "fb_linter_collection_empty_inputs.bi"
#Include Once "fb_linter_collection_empty_bits.bi"

' This is FB_SYMBATTRIB_CONST in the compiler's exported symbol attributes.
Const COLLECTION_EMPTY_CONST_METHOD As LongInt = &H800
' CONST on a parameter's base datatype is bit 9 in the exported full type.
Const COLLECTION_EMPTY_CONST_TYPE As LongInt = &H200
Const COLLECTION_EMPTY_WORK As LongInt = 32000000
Const COLLECTION_EMPTY_SITE_LIMIT As Integer = 4096

' -------------------------------------------------------------------------
' Selected API contracts
' -------------------------------------------------------------------------

Private Function CollectionEmptyConstMethod(ByVal ProcedureId As LongInt) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt SymbolRow = Schema27Find("T", ProcedureText), FunctionRow = Schema27Find("F", ProcedureText)
    Return (FunctionRow > 0 AndAlso Schema27Number(FunctionRow, 4) = 0 AndAlso _
        Schema27Find("G", ProcedureText, "-1") > 0 AndAlso Schema27Value(SymbolRow, 16) = "public" AndAlso _
        (Schema27Number(SymbolRow, 10) And COLLECTION_EMPTY_CONST_METHOD) <> 0)
End Function

Private Function CollectionEmptyConstSize(ByVal ProcedureId As LongInt) As Integer
    If CollectionEmptyConstMethod(ProcedureId) Then Return -1
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt FunctionRow = Schema27Find("F", ProcedureText), SymbolRow = Schema27Find("T", ProcedureText)
    If Schema27Value(FunctionRow, 2) <> "operator" OrElse Schema27Value(FunctionRow, 10) <> "length" OrElse _
       Schema27Number(FunctionRow, 4) <> 1 OrElse Schema27Value(SymbolRow, 16) <> "public" Then Return 0
    Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, "0")
    Dim As LongInt ParameterRow = Schema27Find("T", Schema27Value(FormalRow, 2))
    Return (Schema27Value(FormalRow, 4) = "byref" AndAlso _
        (Schema27Number(ParameterRow, 6) And &H1E0) = 0 AndAlso _
        Schema27PrimitiveName(Schema27Number(ParameterRow, 6), Schema27Rows(ParameterRow).ModuleOrdinal) = "type" AndAlso _
        (Schema27Number(ParameterRow, 6) And COLLECTION_EMPTY_CONST_TYPE) <> 0)
End Function

Private Function CollectionEmptyFormalMatch(ByVal FirstFormal As LongInt, ByVal SecondFormal As LongInt) As Integer
    If FirstFormal = 0 OrElse SecondFormal = 0 Then Return 0
    Dim As LongInt FirstType = Schema27Find("T", Schema27Value(FirstFormal, 2)), SecondType = Schema27Find("T", Schema27Value(SecondFormal, 2))
    Return ((Schema27Number(FirstType, 6) And &H1FF) = (Schema27Number(SecondType, 6) And &H1FF) AndAlso _
        Schema27Number(FirstType, 7) = Schema27Number(SecondType, 7) AndAlso Schema27Value(FirstFormal, 4) = Schema27Value(SecondFormal, 4))
End Function

Private Function CollectionEmptyApi(ByRef Fact As SemanticExpressionFact, ByRef Index As CollectionEmptyIndex, _
    ByRef BindingId As LongInt, ByRef GetterId As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    BindingId = Index.SourceBindings(Fact.RowIndex): GetterId = 0
    If BindingId <= 0 Then Return 0
    If Index.Receivers(BindingId) = 0 Then
        Dim As String CalleeText = Schema27Value(Schema27Find("B", LTrim(Str(BindingId))), 1)
        Dim As LongInt FunctionRow = Schema27Find("F", CalleeText)
        Dim As String CalleeName = UCase(Schema27Value(Schema27Find("T", CalleeText), 2))
        Dim As Integer SizeMethod = (Schema27Find("G", CalleeText, "-1") > 0 AndAlso Schema27Number(FunctionRow, 4) = 0 AndAlso _
            Schema20Choice(CalleeName, "|SIZE|LENGTH|LEN|COUNT|"))
        Dim As Integer LenOperator = (Schema27Value(FunctionRow, 2) = "operator" AndAlso Schema27Value(FunctionRow, 10) = "length")
        If SizeMethod OrElse LenOperator Then FailureText = "selected size call lacks its emptiness observations"
        Return 0
    End If
    Dim As String QualifiedName
    For Ordinal As Integer = 0 To 2
        Dim As CollectionEmptyQuery Query
        If CollectionEmptyQueryRead(Index.Properties(BindingId * 3 + Ordinal), Query, Index, FailureText) = 0 Then Return 0
        If Ordinal = 0 Then
            If DeniedTypeQualifiedName(Query.Values(2), QualifiedName, WorkLeft) = 0 Then Return 0
            If InStr(";" + Options.SizeEmptyEquivalentTypes + ";", ";" + QualifiedName + ";") = 0 Then Return 0
            If CollectionEmptyConstSize(Query.Values(4)) = 0 Then Return 0
            If Fact.SymbolId <> Query.Values(4) AndAlso (Fact.SymbolId <> 0 OrElse Fact.ClassId <> 20) Then Return 0
            Dim As LongInt ResultType = Schema27Find("NT", "symbol", LTrim(Str(Query.Values(4))), "value")
            If ResultType = 0 OrElse Schema27Value(ResultType, 4) <> Fact.Primitive OrElse _
               Schema27Number(ResultType, 5) OrElse Schema27Number(ResultType, 6) Then Return 0
            Dim As LongInt NativeProcedure = Index.NativeProcedures(BindingId), ArgumentNode = Index.NativeReceivers(BindingId)
            If NativeProcedure = 0 OrElse ArgumentNode = 0 Then Return 0
            Dim As String CalleeText = LTrim(Str(Query.Values(4))), NativeText = LTrim(Str(NativeProcedure))
            Dim As LongInt FormalRow = Schema27Find("G", CalleeText, "-1")
            If FormalRow = 0 Then FormalRow = Schema27Find("G", CalleeText, "0")
            If NativeProcedure <> Query.Values(4) Then
                Dim As LongInt NativeFormal = Schema27Find("G", NativeText, "0")
                If Schema27Value(Schema27Find("F", NativeText), 2) <> "procedure-pointer" OrElse _
                   CollectionEmptyFormalMatch(FormalRow, NativeFormal) = 0 Then Return 0
                FormalRow = NativeFormal
            End If
            If Schema27Value(FormalRow, 4) <> "byref" OrElse ContractNodes(ArgumentNode).SymbolId <> Schema27Number(FormalRow, 2) Then Return 0
        End If
        ' Do not recommend an accessor from inside its own implementation,
        ' including another recognized accessor on the same receiver type.
        If Query.Values(5) > 0 AndAlso Fact.StatementRow > 0 Then
            If Schema27Number(Fact.StatementRow, 4) = Query.Values(5) Then GetterId = 0: Return 0
        End If
        If GetterId = 0 AndAlso Query.StatusText = "selected" AndAlso Query.Values(8) AndAlso Query.Values(11) = 0 AndAlso _
           CollectionEmptyConstMethod(Query.Values(5)) Then
            Dim As LongInt GetterType = Schema27Find("NT", "symbol", LTrim(Str(Query.Values(5))), "value")
            If GetterType > 0 AndAlso Schema27Value(GetterType, 4) = "boolean" AndAlso _
               Schema27Number(GetterType, 5) = 0 AndAlso Schema27Number(GetterType, 6) = 0 Then GetterId = Query.Values(5)
        End If
    Next Ordinal
    Return (GetterId > 0)
End Function

' -------------------------------------------------------------------------
' Typed cardinality predicates
' -------------------------------------------------------------------------

Private Function CollectionEmptyOperand(ByRef InputFact As SemanticExpressionFact, ByRef Selected As SemanticExpressionFact, _
    ByRef Index As CollectionEmptyIndex, ByRef Domain As CollectionEmptyBits, ByRef CallFact As SemanticExpressionFact, _
    ByRef BindingId As LongInt, ByRef GetterId As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current = InputFact, Wrappers(0 To SEMANTIC_EXPRESSION_MACRO_DEPTH)
    Dim As Integer WrapperCount
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As SemanticExpressionFact Child
        ' Some compiler layouts retain a second observation of the same
        ' written cast. Follow its predecessor only when every published
        ' expression field and module identity are identical. Fields 2
        ' through 15 contain the expression payload; field 1 is its ID.
        If Current.OperatorRow = 0 AndAlso SemanticExpressionPredecessor(Current, Child) Then
            Dim As Integer SameObservation = (Current.ModuleOrdinal = Child.ModuleOrdinal)
            For FieldIndex As Integer = 2 To 15
                If Schema27Value(Current.RowIndex, FieldIndex) <> Schema27Value(Child.RowIndex, FieldIndex) Then
                    SameObservation = 0
                    Exit For
                End If
            Next FieldIndex
            Dim As String PreviousFamily = Schema27Value(Child.OperatorRow, 2)
            If SameObservation AndAlso (PreviousFamily = "cast" OrElse PreviousFamily = "group") Then
                Current = Child
                Continue For
            End If
        End If
        Dim As String Family = Schema27Value(Current.OperatorRow, 2)
        If Family = "group" OrElse (Family = "cast" AndAlso Schema27Value(Current.OperatorRow, 3) = "cast") Then
            If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Child) = 0 OrElse _
               Child.Identity >= Current.Identity OrElse Child.ModuleOrdinal <> Current.ModuleOrdinal Then
                FailureText = "collection emptiness wrapper is incomplete": Return 0
            End If
            If Family = "group" AndAlso SemanticExpressionSameType(Current, Child) = 0 Then
                FailureText = "collection emptiness group changes type": Return 0
            End If
        ElseIf Current.OperatorRow = 0 AndAlso Current.ClassId = 5 Then
            If SemanticExpressionPredecessor(Current, Child) = 0 OrElse Child.Identity >= Current.Identity Then Return 0
        Else
            Exit For
        End If
        If WrapperCount > SEMANTIC_EXPRESSION_MACRO_DEPTH Then WorkLeft = -1: Return 0
        Wrappers(WrapperCount) = Current: WrapperCount += 1: Current = Child
        If Depth = SEMANTIC_EXPRESSION_MACRO_DEPTH Then WorkLeft = -1: Return 0
    Next Depth
    If StringCompareOriginal(Current, CallFact, WorkLeft) = 0 Then Return 0
    Dim As ConversionNumericType Kind
    If ConversionExpressionType(CallFact.RowIndex, Kind) = 0 OrElse CollectionEmptyBitsInit(Domain, Kind) = 0 Then Return 0
    If CollectionEmptyApi(CallFact, Index, BindingId, GetterId, WorkLeft, FailureText) = 0 Then Return 0
    For Slot As Integer = WrapperCount - 1 To 0 Step -1
        WorkLeft -= Domain.Width + 1
        If WorkLeft < 0 Then Return 0
        If ConversionExpressionType(Wrappers(Slot).RowIndex, Kind) = 0 OrElse CollectionEmptyBitsConvert(Domain, Kind) = 0 Then Return 0
    Next Slot
    If ConversionExpressionType(Selected.RowIndex, Kind) = 0 OrElse CollectionEmptyBitsConvert(Domain, Kind) = 0 Then Return 0
    Return -1
End Function

Private Function CollectionEmptyPredicate(ByVal RowIndex As LongInt, ByRef Index As CollectionEmptyIndex, _
    ByRef CallFact As SemanticExpressionFact, ByRef BindingId As LongInt, ByRef GetterId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Fact
    Dim As SemanticExpressionOperation Operation
    If Schema27Value(RowIndex, 2) <> "binary" OrElse _
       Schema20Choice(Schema27Value(RowIndex, 3), "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|") = 0 Then Return 0
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse SemanticExpressionGetOperation(Fact, Operation) = 0 Then
        FailureText = "collection emptiness comparison is incomplete": Return 0
    End If
    If Operation.Family <> "binary" OrElse _
       Schema20Choice(Operation.OperatorText, "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|") = 0 Then Return 0
    If SemanticNumericBuiltinResult(Operation) = 0 OrElse SemanticNumericOperandsCovered(Operation) = 0 Then Return 0
    If Operation.HasSelectedOperands = 0 Then FailureText = "collection emptiness needs selected numeric operands": Return 0
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "collection emptiness selected constants disagree": Return 0
    End If
    For Side As Integer = 0 To 1
        Dim As SemanticExpressionFact Original, Selected, Other, OriginalOther
        If Side = 0 Then
            Original = Operation.OriginalLeft: Selected = Operation.SelectedLeft
            Other = Operation.SelectedRight: OriginalOther = Operation.OriginalRight
        Else
            Original = Operation.OriginalRight: Selected = Operation.SelectedRight
            Other = Operation.SelectedLeft: OriginalOther = Operation.OriginalLeft
        End If
        Dim As ConversionNumericType OtherType
        If ConversionExpressionType(Other.RowIndex, OtherType) = 0 OrElse OtherType.IsFloating Then Continue For
        If (Selected.Dtype And &H1FF) <> (Other.Dtype And &H1FF) OrElse Selected.SubtypeId <> Other.SubtypeId Then Continue For
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If NumericSemanticInteger(Other.RowIndex, Magnitude, NegativeValue) = 0 Then
            ' Wide selected constants can retain their original scalar value.
            ' Integer conversion applies modulo the selected width; Boolean
            ' conversion instead normalizes any nonzero original constant.
            If NumericSemanticInteger(OriginalOther.RowIndex, Magnitude, NegativeValue) = 0 Then Continue For
            If OtherType.IsBoolean AndAlso Magnitude > 0 Then Magnitude = 1: NegativeValue = -1
        End If
        Dim As CollectionEmptyBits Domain, EmptyDomain
        If CollectionEmptyOperand(Original, Selected, Index, Domain, CallFact, BindingId, GetterId, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) OrElse WorkLeft < 0 Then Return 0
            Continue For
        End If
        EmptyDomain = Domain
        For Position As Integer = 0 To Domain.Width - 1
            EmptyDomain.Bits(Position) = COLLECTION_EMPTY_ZERO_BIT
        Next Position
        Dim As Integer NonemptyRelations = CollectionEmptyBitsRelations(Domain, Magnitude, NegativeValue, WorkLeft)
        Dim As Integer EmptyRelations = CollectionEmptyBitsRelations(EmptyDomain, Magnitude, NegativeValue, WorkLeft)
        Dim As Integer EmptyTruth, NonemptyTruth
        If CollectionEmptyRelationsTruth(EmptyRelations, Operation.OperatorText, Side, EmptyTruth) AndAlso _
           CollectionEmptyRelationsTruth(NonemptyRelations, Operation.OperatorText, Side, NonemptyTruth) Then
            If EmptyTruth <> NonemptyTruth Then Return -1
        End If
    Next Side
    Return 0
End Function

Private Sub CollectionEmptyTruthMark(ByVal ExpressionRow As LongInt, Candidates() As UByte, ByRef WorkLeft As LongInt)
    ' The existing truth walker crosses Boolean normalization and logical Not,
    ' but keeps numeric Not as a bitwise operation.
    StringCompareTruth ExpressionRow, Candidates(), WorkLeft
End Sub

#Include Once "fb_linter_collection_empty_comparisons.bi"

' -------------------------------------------------------------------------
' Source-verified publication
' -------------------------------------------------------------------------

Sub RunCollectionEmptyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-ARR-021", "array") = 0 Then Exit Sub
    If Len(Options.SizeEmptyEquivalentTypes) + Len(Options.DefaultEmptyEquivalentTypes) + Len(Options.EmptyStringEquivalentTypes) = 0 Then Exit Sub
    Dim As Integer CompareEnabled = (Len(Options.DefaultEmptyEquivalentTypes) + Len(Options.EmptyStringEquivalentTypes) > 0)
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: collection emptiness needs complete compiler inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 10) = {"typed-source-expressions", "parsed-expression-origins", "selected-call-argument-inputs", _
        "procedure-linkage", "if-condition-inputs", "loop-condition-inputs", "original-iif-inputs", "explicit-cast-inputs", _
        "numeric-assignment-targets", "lowered-ast", "selected-numeric-operands"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: collection emptiness needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = COLLECTION_EMPTY_WORK, ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    Dim As SemanticExpressionPolicyIndex Context
    Dim As CollectionEmptyIndex Index
    Dim As CollectionEmptyComparisonIndex Comparisons
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse SemanticExpressionPolicyBuild(Context, WorkLeft, FailureText) = 0 OrElse _
       CollectionEmptyIndexBuild(Index, Calls, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "collection emptiness traversal budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If CompareEnabled Then
        If CollectionEmptyComparisonBuild(Comparisons, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "empty comparison traversal budget exceeded"
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    Dim As UByte Candidates(), Pending()
    ReDim Candidates(0 To Schema27RowCount): ReDim Pending(0 To Schema27Count("B"))
    Dim As IfConditionInput Conditions()
    Dim As IifExpressionInput Iifs()
    Dim As LongInt ConditionCount, IifCount
    If IndexIfConditionInputs(Conditions(), ConditionCount) = 0 OrElse IndexIifExpressionInputs(Iifs(), IifCount) = 0 OrElse _
       Schema27ValidateLoopConditionCoverage() = 0 Then FailureText = "collection emptiness conditional inputs are incomplete"
    For Position As LongInt = 1 To ConditionCount
        CollectionEmptyTruthMark Conditions(Position).ExpressionRow, Candidates(), WorkLeft
    Next Position
    For Position As LongInt = 1 To IifCount
        CollectionEmptyTruthMark Iifs(Position).ConditionRow, Candidates(), WorkLeft
    Next Position
    ' Native ARG identities name the actual selected formal, including
    ' procedure-pointer prototypes. Its Boolean value contract is independent
    ' of the callee's spelling and of overloads that were not selected.
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        Dim As LongInt CallNode = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If ContractNodes(CallNode).ClassId <> COLLECTION_EMPTY_CALL Then Continue For
        Dim As LongInt ArgumentNode = ContractNodes(CallNode).RightId
        Do While ArgumentNode > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If ContractNodes(ArgumentNode).ClassId <> 22 Then Exit Do
            Dim As String FormalText = LTrim(Str(ContractNodes(ArgumentNode).SymbolId))
            Dim As LongInt FormalRow = Schema27Find("T", FormalText)
            Dim As LongInt FormalType = Schema27Find("NT", "symbol", FormalText, "value")
            If Schema27Value(FormalRow, 3) = "parameter" AndAlso Schema27Value(FormalType, 4) = "boolean" AndAlso _
               Schema27Number(FormalType, 5) = 0 AndAlso Schema27Number(FormalType, 6) = 0 Then
                Dim As SemanticExpressionFact ArgumentFact
                If CollectionEmptyArgumentFact(ArgumentNode, ArgumentFact, FailureText) Then _
                    CollectionEmptyTruthMark ArgumentFact.RowIndex, Candidates(), WorkLeft
            End If
            ArgumentNode = ContractNodes(ArgumentNode).RightId
        Loop
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyName = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(PropertyName, 26) = "loop-condition-expression:" Then
            CollectionEmptyTruthMark Schema27Find("E", Schema27Value(RowIndex, 4)), Candidates(), WorkLeft
        ElseIf Schema27Value(RowIndex, 1) = "expression" AndAlso PropertyName = "assignment-target-dtype" AndAlso _
               (Schema27Number(RowIndex, 4) And &H1FF) = 1 Then
            CollectionEmptyTruthMark Schema27Find("E", Schema27Value(RowIndex, 2)), Candidates(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "collection emptiness expression is unavailable": Exit Do
        Dim As String Family = Schema27Value(RowIndex, 2), Operation = Schema27Value(RowIndex, 3)
        If Family = "cast" AndAlso Fact.Primitive = "boolean" AndAlso Fact.PointerDepth = 0 Then
            CollectionEmptyTruthMark Fact.RowIndex, Candidates(), WorkLeft
        ElseIf Family = "binary" AndAlso Schema20Choice(Operation, "|logical-and|logical-or|") Then
            CollectionEmptyTruthMark Schema27Find("E", Schema27Value(RowIndex, 4)), Candidates(), WorkLeft
            CollectionEmptyTruthMark Schema27Find("E", Schema27Value(RowIndex, 5)), Candidates(), WorkLeft
        ElseIf Family = "unary" AndAlso Operation = "not" AndAlso Fact.Primitive = "boolean" Then
            CollectionEmptyTruthMark Fact.RowIndex, Candidates(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Sites(0 To COLLECTION_EMPTY_SITE_LIMIT - 1)
    Dim As String Messages(0 To COLLECTION_EMPTY_SITE_LIMIT - 1), Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), SiteCount
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then FailureText = "collection emptiness sources are incomplete: " + FailureText
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As SemanticExpressionFact Fact, CallFact
        Dim As LongInt BindingId, GetterId
        Dim As Integer Eligible
        Dim As Integer ObjectComparison
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "collection emptiness candidate is unavailable": Exit Do
        If CompareEnabled Then
            Eligible = CollectionEmptyObjectPredicate(Fact, Index, Comparisons, BindingId, GetterId, WorkLeft, FailureText)
            If Eligible Then CallFact = Fact: ObjectComparison = -1
        End If
        If Eligible = 0 AndAlso Fact.OperatorRow > 0 AndAlso Len(FailureText) = 0 Then
            Eligible = CollectionEmptyPredicate(Fact.OperatorRow, Index, CallFact, BindingId, GetterId, WorkLeft, FailureText)
        End If
        If Eligible = 0 AndAlso Candidates(RowIndex) AndAlso Len(FailureText) = 0 Then
            Dim As CollectionEmptyBits Domain
            Eligible = CollectionEmptyOperand(Fact, Fact, Index, Domain, CallFact, BindingId, GetterId, WorkLeft, FailureText)
        End If
        If Eligible AndAlso Pending(BindingId) = 0 Then
            Dim As Integer ConstantDeclaration, HasUse
            If SemanticExpressionPolicyContext(Context, CallFact, ConstantDeclaration, HasUse, WorkLeft, FailureText) Then
                ' A proven source comparison consumes a BYREF result even
                ' when optimization has removed its native dereference.
                If ObjectComparison = 0 AndAlso Index.ByrefResults(CallFact.RowIndex) Then HasUse = -1
                If ConstantDeclaration = 0 AndAlso HasUse Then
                    Dim As SemanticExpressionOrigin Origin
                    Dim As String AnchorText, GetterName
                    If SemanticExpressionGetOrigin(CallFact, Origin, WorkLeft) = 0 Then FailureText = "collection emptiness origin is unavailable": Exit Do
                    If SiteCount >= COLLECTION_EMPTY_SITE_LIMIT Then FailureText = "collection emptiness site budget exceeded": Exit Do
                    If UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    If DeniedApiQualifiedName(GetterId, GetterName, WorkLeft) = 0 Then FailureText = "collection emptiness getter name is unavailable": Exit Do
                    If ObjectComparison Then
                        Messages(SiteCount) = "This configured empty-value comparison tests only emptiness. Review " + GetterName + _
                            " or its Boolean inverse; preserve receiver evaluation, construction/destruction, conversions, dispatch and API effects. No automatic rewrite."
                    Else
                        Messages(SiteCount) = "This configured size predicate tests only emptiness. Review " + GetterName + _
                            " or its Boolean inverse; preserve the original result type, Boolean normalization, receiver evaluation, dispatch and API effects. No automatic rewrite."
                    End If
                    SiteCount += 1: Pending(BindingId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "collection emptiness traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-ARR-021", Messages(Position), "array", SEVERITY_INFO
    Next Position
End Sub

#EndIf
' end of fb_linter_collection_empty.bi
