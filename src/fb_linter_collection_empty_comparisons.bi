' Project: fb-linter collection comparison contracts
' File: fb_linter_collection_empty_comparisons.bi
' Purpose: Review comparisons to configured empty construction values.
' Responsibilities: Actual comparison/getter bindings, constructor and literal
' identities, complete observations and original operand ownership.
' This file intentionally does NOT infer default state or equality from names.
#Ifndef FB_LINTER_COLLECTION_EMPTY_COMPARISONS_BI
#Define FB_LINTER_COLLECTION_EMPTY_COMPARISONS_BI

' CALLCTOR retains the selected constructor CALL and its constructed value.
' These are the compiler's AST_NODECLASS_CALLCTOR and CALL identities.
Const COLLECTION_EMPTY_CALLCTOR As LongInt = 10
Const COLLECTION_EMPTY_CALL As LongInt = 9

Type CollectionEmptyComparisonIndex
    Properties(Any) As LongInt
    Receivers(Any) As LongInt
    Constructors(Any) As LongInt
End Type

' -------------------------------------------------------------------------
' Complete compiler observations
' -------------------------------------------------------------------------

Private Function CollectionEmptyComparisonRead(ByVal RowIndex As LongInt, ByRef Query As CollectionEmptyQuery, _
    ByRef Side As Integer, ByRef Index As CollectionEmptyComparisonIndex, ByRef FailureText As String) As Integer
    Dim As String Prefix = "collection-empty-comparison:", PropertyName = Schema27Value(RowIndex, 3)
    Dim As Integer FirstSeparator = InStr(Len(Prefix) + 1, PropertyName, ":")
    Dim As Integer SecondSeparator = InStr(FirstSeparator + 1, PropertyName, ":")
    If Schema27Value(RowIndex, 1) <> "expression" OrElse Left(PropertyName, Len(Prefix)) <> Prefix OrElse _
       FirstSeparator = 0 OrElse SecondSeparator = 0 Then FailureText = "empty comparison query key is invalid": Return 0
    Dim As LongInt SideValue
    If FblintParseSemanticInteger(Mid(PropertyName, Len(Prefix) + 1, FirstSeparator - Len(Prefix) - 1), Query.BindingId) = 0 OrElse _
       Query.BindingId < 1 OrElse Query.BindingId > Schema27Count("B") OrElse _
       FblintParseSemanticInteger(Mid(PropertyName, FirstSeparator + 1, SecondSeparator - FirstSeparator - 1), SideValue) = 0 OrElse _
       SideValue < 0 OrElse SideValue > 1 Then FailureText = "empty comparison binding/side is invalid": Return 0
    Side = CInt(SideValue): Query.GetterOrdinal = -1
    For Ordinal As Integer = 0 To 2
        If Mid(PropertyName, SecondSeparator + 1) = CollectionEmptyName(Ordinal) Then Query.GetterOrdinal = Ordinal
    Next Ordinal
    If Query.GetterOrdinal < 0 Then FailureText = "empty comparison getter name is invalid": Return 0
    If CollectionEmptyPayloadRead(RowIndex, Query, FailureText) = 0 Then Return 0
    Dim As SemanticExpressionFact Receiver
    Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(Query.BindingId)))
    If SemanticExpressionRead(Query.Values(1), Receiver) = 0 OrElse Receiver.Identity <> Schema27Number(RowIndex, 2) OrElse _
       Receiver.Dtype <> Query.Values(3) OrElse Receiver.SubtypeId <> Query.Values(2) OrElse _
       Receiver.PointerDepth <> 0 OrElse Receiver.Primitive <> "type" OrElse _
       Receiver.ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
       Schema27Rows(BindingRow).ModuleOrdinal <> Receiver.ModuleOrdinal OrElse Schema27Number(BindingRow, 1) <> Query.Values(4) OrElse _
       Index.Receivers(Query.BindingId * 2 + Side) <> Receiver.Identity Then
        FailureText = "empty comparison receiver ownership is invalid": Return 0
    End If
    Dim As String CalleeText = LTrim(Str(Query.Values(4))), GetterText = LTrim(Str(Query.Values(5)))
    Dim As LongInt CalleeRow = Schema27Find("F", CalleeText)
    If Schema27Value(CalleeRow, 2) <> "operator" OrElse Schema27Number(CalleeRow, 4) <> 2 OrElse _
       Schema20Choice(Schema27Value(CalleeRow, 10), "|equal|not-equal|") = 0 Then
        FailureText = "empty comparison selected operator is invalid": Return 0
    End If
    If Query.Values(5) = 0 Then
        If Query.StatusText = "selected" OrElse Query.StatusText = "inaccessible" OrElse Query.Values(8) OrElse _
           Query.Values(9) OrElse Query.Values(10) OrElse Query.Values(11) Then
            FailureText = "empty comparison failure carries a getter": Return 0
        End If
    Else
        Dim As LongInt GetterRow = Schema27Find("F", GetterText)
        Dim As LongInt GetterSymbol = Schema27Find("T", GetterText)
        If (Query.StatusText <> "selected" AndAlso Query.StatusText <> "inaccessible") OrElse GetterRow = 0 OrElse _
           UCase(Schema27Value(GetterSymbol, 2)) <> CollectionEmptyName(Query.GetterOrdinal) OrElse _
           Schema27Number(GetterSymbol, 6) <> Query.Values(9) OrElse Schema27Number(GetterSymbol, 7) <> Query.Values(10) OrElse _
           Query.Values(11) <> IIf((Schema27Number(GetterSymbol, 11) And COLLECTION_EMPTY_PROC_BYREF) <> 0, 1, 0) Then
            FailureText = "empty comparison getter identity is invalid": Return 0
        End If
    End If
    Return -1
End Function

Private Function CollectionEmptyComparisonBuild(ByRef Index As CollectionEmptyComparisonIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BindingCount = Schema27Count("B"), ModuleCount = Schema27Count("M")
    If BindingCount > 250000 OrElse ModuleCount > 4096 Then FailureText = "empty comparison identity budget exceeded": Return 0
    ReDim Index.Properties(0 To BindingCount * 6 + 5): ReDim Index.Receivers(0 To BindingCount * 2 + 1)
    ReDim Index.Constructors(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If Schema27Value(RowIndex, 3) = "binding" AndAlso _
           (RoleText = "collection-comparison-left" OrElse RoleText = "collection-comparison-right") Then
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If BindingId < 1 OrElse BindingId > BindingCount OrElse Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Number(RowIndex, 6) Then
                FailureText = "empty comparison receiver edge is invalid": Return 0
            End If
            Dim As LongInt Slot = BindingId * 2 + IIf(RoleText = "collection-comparison-right", 1, 0)
            If Index.Receivers(Slot) Then FailureText = "empty comparison receiver edge is duplicated": Return 0
            Index.Receivers(Slot) = Schema27Number(RowIndex, 2)
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso RoleText = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2), ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
                If ContractNodes(NodeId).ClassId = COLLECTION_EMPTY_CALLCTOR Then
                    If Index.Constructors(ExpressionRow) = 0 OrElse Index.Constructors(ExpressionRow) = NodeId Then
                        Index.Constructors(ExpressionRow) = NodeId
                    Else
                        Index.Constructors(ExpressionRow) = -1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt DeclaredCounts(), ActualCounts()
    Dim As UByte CountSeen()
    ReDim DeclaredCounts(0 To ModuleCount): ReDim ActualCounts(0 To ModuleCount): ReDim CountSeen(0 To ModuleCount)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyName = Schema27Value(RowIndex, 3), Prefix = "collection-empty-comparison:"
        Dim As String CountPrefix = "collection-empty-comparison-query-count:"
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(PropertyName, Len(Prefix)) = Prefix Then
            Dim As CollectionEmptyQuery Query
            Dim As Integer Side
            If CollectionEmptyComparisonRead(RowIndex, Query, Side, Index, FailureText) = 0 Then Return 0
            Dim As LongInt Slot = Query.BindingId * 6 + Side * 3 + Query.GetterOrdinal
            If Index.Properties(Slot) Then FailureText = "empty comparison query is duplicated": Return 0
            Index.Properties(Slot) = RowIndex: ActualCounts(ModuleOrdinal) += 1
        ElseIf Left(PropertyName, Len(CountPrefix)) = CountPrefix Then
            Dim As LongInt RecordedModule
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse CountSeen(ModuleOrdinal) OrElse _
               FblintParseSemanticInteger(Mid(PropertyName, Len(CountPrefix) + 1), RecordedModule) = 0 OrElse RecordedModule <> ModuleOrdinal OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), DeclaredCounts(ModuleOrdinal)) = 0 OrElse _
               DeclaredCounts(ModuleOrdinal) < 0 OrElse DeclaredCounts(ModuleOrdinal) > 1000000 Then
                FailureText = "empty comparison module count is invalid": Return 0
            End If
            CountSeen(ModuleOrdinal) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If ExpressionReceiptCapability(ModuleOrdinal, "collection-empty-comparison-inputs") = 0 OrElse CountSeen(ModuleOrdinal) = 0 OrElse _
           DeclaredCounts(ModuleOrdinal) <> ActualCounts(ModuleOrdinal) Then FailureText = "empty comparison coverage is incomplete": Return 0
    Next ModuleOrdinal
    For BindingId As LongInt = 1 To BindingCount
        WorkLeft -= 1
        For Side As Integer = 0 To 1
            For Ordinal As Integer = 0 To 2
                If (Index.Properties(BindingId * 6 + Side * 3 + Ordinal) > 0) <> (Index.Receivers(BindingId * 2 + Side) > 0) Then
                    FailureText = "empty comparison query set is incomplete": Return 0
                End If
            Next Ordinal
        Next Side
    Next BindingId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Original empty construction inputs
' -------------------------------------------------------------------------

Private Function CollectionEmptyLiteral(ByRef InputFact As SemanticExpressionFact, ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Fact
    If StringCompareOriginal(InputFact, Fact, WorkLeft) = 0 Then Return 0
    If Fact.PointerDepth OrElse Fact.SubtypeId OrElse Fact.ValueRow = 0 Then Return 0
    If Schema20Choice(Fact.Primitive, "|string|zstring|wstring|") = 0 Then Return 0
    Return (Schema20Choice(Fact.ValueKind, "|bytes|wide-units|") AndAlso Len(Fact.ValueText) = 0)
End Function

Private Function CollectionEmptyConstruction(ByRef InputFact As SemanticExpressionFact, ByVal ReceiverType As LongInt, _
    ByRef Index As CollectionEmptyComparisonIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Fact
    If StringCompareOriginal(InputFact, Fact, WorkLeft) = 0 Then Return 0
    If Fact.PointerDepth OrElse Fact.SubtypeId <> ReceiverType OrElse Fact.ClassId <> COLLECTION_EMPTY_CALLCTOR Then Return 0
    Dim As LongInt NodeId = Index.Constructors(Fact.RowIndex)
    If NodeId <= 0 Then Return 0
    Dim As LongInt CallNode = ContractNodes(NodeId).LeftId
    If CallNode <= 0 OrElse ContractNodes(CallNode).ClassId <> COLLECTION_EMPTY_CALL Then Return 0
    Dim As LongInt ConstructorId = ContractNodes(CallNode).SymbolId
    If ConstructorId < 1 OrElse ConstructorId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(ConstructorId).OwnerId <> ReceiverType Then Return 0
    Dim As String ConstructorText = LTrim(Str(ConstructorId))
    Dim As LongInt FunctionRow = Schema27Find("F", ConstructorText)
    If Schema27Value(FunctionRow, 2) <> "constructor" Then Return 0
    If Schema27Number(FunctionRow, 4) = 0 Then Return 1
    If Schema27Number(FunctionRow, 4) <> 1 Then Return 0
    Dim As LongInt FormalRow = Schema27Find("G", ConstructorText, "0")
    Dim As LongInt ParameterType = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If Schema27Number(ParameterType, 5) OrElse Schema27Number(ParameterType, 6) OrElse _
       Schema20Choice(Schema27Value(ParameterType, 4), "|string|zstring|wstring|") = 0 Then Return 0
    Dim As LongInt ArgumentNode = ContractNodes(CallNode).RightId
    For Position As Integer = 0 To 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ArgumentNode <= 0 Then Return 0
        If ContractNodes(ArgumentNode).ClassId <> 22 Then Return 0
        If ContractNodes(ArgumentNode).SymbolId = Schema27Number(FormalRow, 2) Then
            Dim As SemanticExpressionFact ArgumentFact
            If CollectionEmptyArgumentFact(ArgumentNode, ArgumentFact, FailureText) = 0 Then Return 0
            If CollectionEmptyLiteral(ArgumentFact, WorkLeft) Then Return 2
            Return 0
        End If
        ArgumentNode = ContractNodes(ArgumentNode).RightId
    Next Position
    Return 0
End Function

' -------------------------------------------------------------------------
' Explicit comparison contracts
' -------------------------------------------------------------------------

Private Function CollectionEmptyObjectPredicate(ByRef Fact As SemanticExpressionFact, ByRef SizeIndex As CollectionEmptyIndex, _
    ByRef Index As CollectionEmptyComparisonIndex, ByRef BindingId As LongInt, _
    ByRef GetterId As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Fact.ClassId <> COLLECTION_EMPTY_CALL OrElse Fact.Primitive <> "boolean" OrElse Fact.PointerDepth Then Return 0
    If Schema27Value(Fact.RowIndex, 11) <> "overloaded" Then Return 0
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) = 0 Then FailureText = "empty comparison operands are unavailable": Return 0
    If Operation.Family <> "binary" OrElse Schema20Choice(Operation.OperatorText, "|equal|not-equal|") = 0 Then Return 0
    BindingId = SizeIndex.SourceBindings(Fact.RowIndex): GetterId = 0
    If BindingId <= 0 Then Return 0
    For Side As Integer = 0 To 1
        Dim As SemanticExpressionFact Receiver, Other
        If Side = 0 Then
            Receiver = Operation.OriginalLeft: Other = Operation.OriginalRight
        Else
            Receiver = Operation.OriginalRight: Other = Operation.OriginalLeft
        End If
        If Receiver.PointerDepth OrElse Receiver.Primitive <> "type" OrElse Receiver.SubtypeId = 0 Then Continue For
        If Index.Receivers(BindingId * 2 + Side) = 0 Then
            FailureText = "selected UDT comparison lacks its emptiness observations": Return 0
        End If
        Dim As String QualifiedName, PolicyTypes
        Dim As Integer EmptyKind = CollectionEmptyConstruction(Other, Receiver.SubtypeId, Index, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If EmptyKind = 1 Then
            PolicyTypes = Options.DefaultEmptyEquivalentTypes
        ElseIf EmptyKind = 2 OrElse CollectionEmptyLiteral(Other, WorkLeft) Then
            PolicyTypes = Options.EmptyStringEquivalentTypes
        Else
            Continue For
        End If
        If DeniedTypeQualifiedName(Receiver.SubtypeId, QualifiedName, WorkLeft) = 0 Then Continue For
        If InStr(";" + PolicyTypes + ";", ";" + QualifiedName + ";") = 0 Then Continue For
        For Ordinal As Integer = 0 To 2
            Dim As CollectionEmptyQuery Query
            Dim As Integer RecordedSide
            If CollectionEmptyComparisonRead(Index.Properties(BindingId * 6 + Side * 3 + Ordinal), Query, RecordedSide, Index, FailureText) = 0 Then Return 0
            If Query.Values(1) <> Receiver.Identity OrElse Query.Values(2) <> Receiver.SubtypeId OrElse _
               Query.Values(4) <> Fact.SymbolId OrElse SizeIndex.NativeProcedures(BindingId) <> Fact.SymbolId Then Return 0
            If Query.Values(5) > 0 AndAlso Fact.StatementRow > 0 Then
                If Schema27Number(Fact.StatementRow, 4) = Query.Values(5) Then GetterId = 0: Return 0
            End If
            If GetterId = 0 AndAlso Query.StatusText = "selected" AndAlso Query.Values(8) AndAlso Query.Values(11) = 0 AndAlso CollectionEmptyConstMethod(Query.Values(5)) Then
                Dim As LongInt GetterType = Schema27Find("NT", "symbol", LTrim(Str(Query.Values(5))), "value")
                If GetterType > 0 AndAlso Schema27Value(GetterType, 4) = "boolean" AndAlso _
                   Schema27Number(GetterType, 5) = 0 AndAlso Schema27Number(GetterType, 6) = 0 Then GetterId = Query.Values(5)
            End If
        Next Ordinal
        If GetterId > 0 Then Return -1
    Next Side
    Return 0
End Function

#EndIf
' end of fb_linter_collection_empty_comparisons.bi
