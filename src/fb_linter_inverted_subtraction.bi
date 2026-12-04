' Project: fb-linter numeric policies
' File: fb_linter_inverted_subtraction.bi
' Purpose: Connect an integer branch test to a reversed subtraction.
' Responsibilities: Stable values, selected conversions and unsigned results.
' This file intentionally does NOT calculate BASIC source or rewrite branches.
#Ifndef FB_LINTER_INVERTED_SUBTRACTION_BI
#Define FB_LINTER_INVERTED_SUBTRACTION_BI

Const INVERTED_SUBTRACTION_WORK_LIMIT As LongInt = 32000000
Const INVERTED_SUBTRACTION_DEPTH_LIMIT As Integer = 64
Const INVERTED_SUBTRACTION_KEY_LIMIT As LongInt = 65536

' Repeated storage queries share a read-only projection of one accepted
' model. Replacing the model changes its epoch and discards both indexes.
' This cache is used only by the synchronous per-root analysis process.
Dim Shared InvertedStorageEpoch As ULongInt
Dim Shared InvertedStorageHeads() As LongInt
Dim Shared InvertedStorageNext() As LongInt
Dim Shared InvertedSourcePrevious() As LongInt
Dim Shared InvertedNodeResults() As LongInt

Function InvertedSubtractionInputFailure() As String
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 10) = {"typed-source-expressions", "selected-numeric-operands", _
            "numeric-assignment-targets", "if-condition-inputs", "original-iif-inputs", "source-assignment-targets", _
            "assignment-storage-trees", "procedure-typing-inputs", "declaration-typing-inputs", _
            "symbol-identities", "parsed-expression-origins"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then Return Required(Slot)
        Next Slot
    Next ModuleOrdinal
    Return ""
End Function

Private Function InvertedStableSymbol(ByVal SymbolId As LongInt) As Integer
    If BooleanPredicateStableSymbol(SymbolId) Then Return -1
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    Dim As LongInt Attributes = Schema27Number(SymbolRow, 7)
    If Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       (Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN)) Then Return 0
    ' The complete two-arm construct admits no intervening calls or writes.
    ' A selected reference parameter binding is stable over these reads;
    ' arbitrary external pointer reads do not acquire that binding proof.
    Return (Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0
End Function

Private Function InvertedStorageIndex(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If InvertedStorageEpoch = Schema27Epoch AndAlso Schema27Epoch <> 0 Then Return -1
    InvertedStorageEpoch = 0
    ReDim InvertedStorageHeads(0 To Schema27Count("E"))
    ReDim InvertedSourcePrevious(0 To Schema27Count("E"))
    ReDim InvertedNodeResults(0 To UBound(ContractNodes))
    ReDim InvertedStorageNext(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "inverted subtraction storage index budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "parsed-expression-source" Then
            Dim As LongInt Identity = Schema27Number(RowIndex, 2), PreviousId = Schema27Number(RowIndex, 4)
            If Identity < 1 OrElse Identity > UBound(InvertedSourcePrevious) OrElse PreviousId < 1 OrElse PreviousId >= Identity Then
                FailureText = "inverted subtraction original expression identity is invalid": Return 0
            End If
            If PreviousId > InvertedSourcePrevious(Identity) Then InvertedSourcePrevious(Identity) = PreviousId
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt Identity = Schema27Number(RowIndex, 4)
            If Identity < 1 OrElse Identity > UBound(InvertedStorageHeads) Then FailureText = "inverted subtraction storage identity is invalid": Return 0
            InvertedStorageNext(RowIndex) = InvertedStorageHeads(Identity): InvertedStorageHeads(Identity) = RowIndex
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId < 1 OrElse NodeId > UBound(InvertedNodeResults) Then FailureText = "inverted subtraction native identity is invalid": Return 0
            If Schema27Find("K", "expression", LTrim(Str(Identity)), "source-assignment-kind") AndAlso _
               Identity > InvertedNodeResults(NodeId) Then InvertedNodeResults(NodeId) = Identity
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    InvertedStorageEpoch = Schema27Epoch
    Return -1
End Function

Function InvertedSubtractionSourceResult(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    If InvertedStorageIndex(WorkLeft, FailureText) = 0 Then Return 0
    For Depth As Integer = 0 To INVERTED_SUBTRACTION_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "inverted subtraction source-result budget exceeded": Return 0
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        If InvertedNodeResults(NodeId) > 0 Then Return Schema27Find("E", LTrim(Str(InvertedNodeResults(NodeId))))
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then Return 0
        NodeId = ContractNodes(NodeId).LeftId
    Next Depth
    FailureText = "inverted subtraction source-result depth exceeded": Return 0
End Function

Private Function InvertedReferenceAddress(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > INVERTED_SUBTRACTION_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then Return InvertedReferenceAddress(.LeftId, WorkLeft, Depth + 1)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso (.DataTypeId And &H1E0) <> 0 AndAlso _
           (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
            If .RightId < 1 OrElse .RightId > UBound(ContractNodes) OrElse _
               ContractNodes(.RightId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST Then Return 0
            Return InvertedReferenceAddress(.LeftId, WorkLeft, Depth + 1)
        End If
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse InvertedStableSymbol(.SymbolId) = 0 Then Return 0
        Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(.SymbolId)))
        Return (Schema27Number(SymbolRow, 7) And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0
    End With
End Function

Private Function InvertedStorageStable(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    If NodeId = 0 Then Return -1
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > INVERTED_SUBTRACTION_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST: Return -1
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR: Return InvertedStableSymbol(.SymbolId)
        Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
            ' BYDESC indexing reads descriptor bounds through a pointer view.
            ' Follow that selected parameter address, including its constant
            ' field offset, without admitting an arbitrary external pointee.
            Return InvertedReferenceAddress(.LeftId, WorkLeft, Depth + 1)
        Case 18, 19, FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
            Return InvertedStorageStable(.LeftId, WorkLeft, Depth + 1) AndAlso InvertedStorageStable(.RightId, WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Private Function InvertedNativeIndexValue(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As String
    If NodeId = 0 Then Return "zero"
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > INVERTED_SUBTRACTION_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST: Return .ConstantKey
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR, 19, FBLINT_SEMANTIC_NODE_CLASS_DEREF
            Return MemorySizeStorageKey(NodeId, WorkLeft)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
            Dim As String LeftKey = InvertedNativeIndexValue(.LeftId, WorkLeft, Depth + 1)
            Dim As String RightKey = InvertedNativeIndexValue(.RightId, WorkLeft, Depth + 1)
            If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 Then Return ""
            Dim As String KeyText = LTrim(Str(.ClassId)) + ":" + LTrim(Str(.DataTypeId And &H1FF)) + ":" + _
                .OperatorText + ":(" + LeftKey + "):(" + RightKey + ")"
            WorkLeft -= Len(KeyText)
            If Len(KeyText) > INVERTED_SUBTRACTION_KEY_LIMIT OrElse WorkLeft < 0 Then Return ""
            Return KeyText
        End Select
    End With
    Return ""
End Function

Private Function InvertedNativeStorageKey(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As String
    If ContractNodes(NodeId).ClassId <> 18 Then Return MemorySizeStorageKey(NodeId, WorkLeft)
    Dim As String BaseKey = MemorySizeStorageKey(ContractNodes(NodeId).RightId, WorkLeft)
    Dim As String IndexKey = InvertedNativeIndexValue(ContractNodes(NodeId).LeftId, WorkLeft)
    Dim As LongInt ScaleRow = Schema27Find("K", "node", LTrim(Str(NodeId)), "index-scale")
    If Len(BaseKey) = 0 OrElse Len(IndexKey) = 0 OrElse ScaleRow = 0 Then Return ""
    Return "index:" + LTrim(Str(ContractNodes(NodeId).ByteOffset)) + ":" + Schema27Value(ScaleRow, 4) + ":(" + BaseKey + "):(" + IndexKey + ")"
End Function

Private Function InvertedStorageValue(ByVal ExpressionId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String
    If InvertedStorageIndex(WorkLeft, FailureText) = 0 Then Return ""
    If ExpressionId < 1 OrElse ExpressionId > UBound(InvertedStorageHeads) Then Return ""
    Dim As LongInt RowIndex = InvertedStorageHeads(ExpressionId)
    Dim As String KeyText
    Do While RowIndex > 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
        If InvertedStorageStable(NodeId, WorkLeft) Then
            Dim As String Candidate = InvertedNativeStorageKey(NodeId, WorkLeft)
            If Len(KeyText) AndAlso Len(Candidate) AndAlso Candidate <> KeyText Then Return ""
            If Len(Candidate) Then KeyText = Candidate
        End If
        RowIndex = InvertedStorageNext(RowIndex)
    Loop
    If WorkLeft < 0 Then FailureText = "inverted subtraction storage value budget exceeded": Return ""
    Return KeyText
End Function

Function InvertedSubtractionTargetSafe(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer) As Integer
    If NodeId = 0 Then Return -1
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > INVERTED_SUBTRACTION_DEPTH_LIMIT Then
        FailureText = "inverted subtraction target budget exceeded": Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then FailureText = "inverted subtraction target identity is invalid": Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST, FBLINT_SEMANTIC_NODE_CLASS_VAR: Return -1
        Case 18, 19, FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
             FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
            Return InvertedSubtractionTargetSafe(.LeftId, WorkLeft, FailureText, Depth + 1) AndAlso _
                InvertedSubtractionTargetSafe(.RightId, WorkLeft, FailureText, Depth + 1)
        End Select
    End With
    Return 0
End Function

Function CompilerInvertedSubtractionEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-060", "num")
End Function

Function InvertedSubtractionResultType(ByVal RowIndex As LongInt) As LongInt
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then Return 0
    Dim As LongInt TargetDtype
    Dim As String KindText
    If SemanticExpressionAssignment(Fact, TargetDtype, KindText) Then Return TargetDtype
    Return Fact.Dtype
End Function

' -------------------------------------------------------------------------
' Integer values and conversions
' -------------------------------------------------------------------------

Private Function InvertedSubtractionInteger(ByVal RowIndex As LongInt, _
    ByRef NumericType As ConversionNumericType) As Integer
    If NumericSemanticExpressionType(RowIndex, NumericType, -1) = 0 Then Return 0
    Return NumericType.IsFloating = 0 AndAlso NumericType.IsBoolean = 0
End Function

Private Function InvertedSubtractionPreserves(ByVal InputRow As LongInt, _
    ByVal ResultRow As LongInt) As Integer
    Dim As ConversionNumericType InputType, ResultType
    If InvertedSubtractionInteger(InputRow, InputType) = 0 OrElse _
       InvertedSubtractionInteger(ResultRow, ResultType) = 0 Then Return 0
    If ConversionTypeLoss(InputType, ResultType) = 0 Then Return -1
    Dim As LongInt ValueRow = NumericSemanticValue(InputRow)
    If ValueRow = 0 Then Return 0
    Return ConversionValueFits(Schema27Value(ValueRow, 3), Schema27Value(ValueRow, 4), ResultType)
End Function

Private Function InvertedSubtractionUngroup(ByVal RowIndex As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    For Depth As Integer = 0 To INVERTED_SUBTRACTION_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt Operands = Schema27Find("EX", Schema27Value(RowIndex, 1))
        If Schema27Value(Operands, 2) <> "group" Then Return RowIndex
        RowIndex = Schema27Find("E", Schema27Value(Operands, 4))
        If RowIndex = 0 Then FailureText = "inverted subtraction group operand is missing": Return 0
    Next Depth
    FailureText = "inverted subtraction group budget exceeded": Return 0
End Function

Private Function InvertedSubtractionValueKey(ByVal RowIndex As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > INVERTED_SUBTRACTION_DEPTH_LIMIT Then
        FailureText = "inverted subtraction value budget exceeded": Return ""
    End If
    RowIndex = InvertedSubtractionUngroup(RowIndex, WorkLeft, FailureText)
    If RowIndex = 0 Then Return ""
    Dim As ConversionNumericType NumericType
    If InvertedSubtractionInteger(RowIndex, NumericType) = 0 Then Return ""
    Dim As String Identity = Schema27Value(RowIndex, 1)
    Dim As LongInt Operands = Schema27Find("EX", Identity)
    Dim As String KindText = Schema27Value(Operands, 2), KeyText
    If Operands = 0 Then
        If InvertedStorageIndex(WorkLeft, FailureText) = 0 Then Return ""
        Dim As LongInt PreviousId = InvertedSourcePrevious(Schema27Number(RowIndex, 1))
        If PreviousId > 0 Then
            Dim As LongInt PreviousRow = Schema27Find("E", LTrim(Str(PreviousId)))
            Dim As String PreviousKey = InvertedSubtractionValueKey(PreviousRow, WorkLeft, FailureText, Depth + 1)
            If Len(PreviousKey) = 0 Then Return ""
            If InvertedSubtractionPreserves(PreviousRow, RowIndex) Then Return PreviousKey
            Return "cast:" + Schema27Value(RowIndex, 12) + ":(" + PreviousKey + ")"
        End If
    End If
    If KindText = "binary" OrElse KindText = "unary" OrElse KindText = "cast" Then
        If Schema27Value(RowIndex, 11) = "overloaded" Then Return ""
        Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(Operands, 4))
        Dim As String LeftKey = InvertedSubtractionValueKey(LeftRow, WorkLeft, FailureText, Depth + 1)
        If Len(LeftKey) = 0 Then Return ""
        If KindText = "cast" AndAlso InvertedSubtractionPreserves(LeftRow, RowIndex) Then Return LeftKey
        Dim As String RightKey
        If KindText = "binary" Then
            RightKey = InvertedSubtractionValueKey(Schema27Find("E", Schema27Value(Operands, 5)), WorkLeft, FailureText, Depth + 1)
            If Len(RightKey) = 0 Then Return ""
        End If
        KeyText = KindText + ":" + Schema27Value(Operands, 3) + ":" + Schema27Value(RowIndex, 12) + ":(" + LeftKey + "):(" + RightKey + ")"
    ElseIf Operands > 0 Then
        ' Calls, properties and other unevaluated/conditional operations need
        ' a separate value proof. A source span or matching name is not one.
        Return ""
    ElseIf Schema20Choice(Schema27Value(RowIndex, 8), "|18|19|20|") OrElse _
           Schema27Find("K", "expression", Identity, "array-subscript-symbol") Then
        KeyText = InvertedStorageValue(Schema27Number(RowIndex, 1), WorkLeft, FailureText)
        If Len(KeyText) = 0 Then Return ""
        KeyText = "storage:" + Schema27Value(RowIndex, 12) + ":" + KeyText
    ElseIf Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 13)
        If InvertedStableSymbol(SymbolId) = 0 Then Return ""
        KeyText = "variable:" + LTrim(Str(SymbolId)) + ":" + Schema27Value(RowIndex, 12)
    Else
        Dim As LongInt ValueRow = NumericSemanticValue(RowIndex)
        If ValueRow = 0 OrElse Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|") = 0 Then Return ""
        KeyText = "constant:" + Schema27Value(ValueRow, 4)
    End If
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > INVERTED_SUBTRACTION_KEY_LIMIT OrElse WorkLeft < 0 Then FailureText = "inverted subtraction key budget exceeded": Return ""
    Return KeyText
End Function

Private Function InvertedSubtractionZero(ByVal RowIndex As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    RowIndex = InvertedSubtractionUngroup(RowIndex, WorkLeft, FailureText)
    If RowIndex = 0 Then Return 0
    Dim As ConversionNumericType NumericType
    If InvertedSubtractionInteger(RowIndex, NumericType) = 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    Return NumericSemanticInteger(RowIndex, Magnitude, NegativeValue) AndAlso Magnitude = 0
End Function

' -------------------------------------------------------------------------
' The actual branch relation and selected arithmetic
' -------------------------------------------------------------------------

Function InvertedSubtractionMatch(ByVal ConditionRow As LongInt, ByVal TrueRow As LongInt, _
    ByVal FalseRow As LongInt, ByVal TargetDtype As LongInt, ByVal ModuleOrdinal As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If CompilerInvertedSubtractionEnabled() = 0 Then Return 0
    ConditionRow = InvertedSubtractionUngroup(ConditionRow, WorkLeft, FailureText)
    TrueRow = InvertedSubtractionUngroup(TrueRow, WorkLeft, FailureText)
    FalseRow = InvertedSubtractionUngroup(FalseRow, WorkLeft, FailureText)
    If ConditionRow = 0 OrElse TrueRow = 0 OrElse FalseRow = 0 Then Return 0
    Dim As ConversionNumericType DestinationType
    If NumericSemanticType(TargetDtype, 0, DestinationType, ModuleOrdinal, -1) = 0 OrElse _
       DestinationType.IsFloating OrElse DestinationType.IsBoolean Then Return 0
    Dim As SemanticExpressionFact Condition
    Dim As SemanticExpressionOperation Test, Subtraction
    If SemanticExpressionRead(Schema27Number(ConditionRow, 1), Condition) = 0 OrElse _
       SemanticExpressionGetOperation(Condition, Test) = 0 Then Return 0
    If Test.Family <> "binary" OrElse Schema27Value(ConditionRow, 11) <> "builtin" OrElse _
       Schema20Choice(Test.OperatorText, "|greater-than|greater-or-equal|less-than|less-or-equal|") = 0 Then Return 0
    Dim As LongInt SubtractRow, OtherRow
    Dim As Integer TrueZero = InvertedSubtractionZero(TrueRow, WorkLeft, FailureText)
    Dim As Integer FalseZero = InvertedSubtractionZero(FalseRow, WorkLeft, FailureText)
    If TrueZero = FalseZero Then Return 0
    If TrueZero Then SubtractRow = FalseRow: OtherRow = TrueRow Else SubtractRow = TrueRow: OtherRow = FalseRow
    Dim As SemanticExpressionFact DifferenceFact
    If SemanticExpressionRead(Schema27Number(SubtractRow, 1), DifferenceFact) = 0 OrElse _
       SemanticExpressionGetOperation(DifferenceFact, Subtraction) = 0 Then Return 0
    If Subtraction.Family <> "binary" OrElse Subtraction.OperatorText <> "subtract" OrElse _
       Schema27Value(SubtractRow, 11) <> "builtin" Then Return 0
    ' A signed destination does not undo an earlier unsigned wrap. Require the
    ' selected subtraction itself to be unsigned so promoted byte arithmetic
    ' that computes a valid signed negative value remains outside this rule.
    If DestinationType.IsSigned Then
        Dim As ConversionNumericType DifferenceType
        If InvertedSubtractionInteger(SubtractRow, DifferenceType) = 0 OrElse _
           DifferenceType.IsSigned Then Return 0
    End If
    Dim As ConversionNumericType LeftType, RightType
    If InvertedSubtractionInteger(Test.OriginalLeft.RowIndex, LeftType) = 0 OrElse _
       InvertedSubtractionInteger(Test.OriginalRight.RowIndex, RightType) = 0 Then Return 0
    ' Rust's operands already have one unsigned type. FB may promote a Byte
    ' subtraction to signed INTEGER before storing it in an unsigned result.
    ' Retain that supported case, but never diagnose a signed difference just
    ' because two source variables happened to use unsigned storage.
    If LeftType.IsSigned AndAlso RightType.IsSigned Then Return 0
    If LeftType.IsSigned AndAlso NumericSemanticValue(Test.OriginalLeft.RowIndex) = 0 Then Return 0
    If RightType.IsSigned AndAlso NumericSemanticValue(Test.OriginalRight.RowIndex) = 0 Then Return 0
    If Test.HasSelectedOperands = 0 OrElse Subtraction.HasSelectedOperands = 0 Then
        FailureText = "inverted subtraction selected numeric operands are unavailable": Return 0
    End If
    If InvertedSubtractionPreserves(Test.OriginalLeft.RowIndex, Test.SelectedLeft.RowIndex) = 0 OrElse _
       InvertedSubtractionPreserves(Test.OriginalRight.RowIndex, Test.SelectedRight.RowIndex) = 0 OrElse _
       InvertedSubtractionPreserves(Subtraction.OriginalLeft.RowIndex, Subtraction.SelectedLeft.RowIndex) = 0 OrElse _
       InvertedSubtractionPreserves(Subtraction.OriginalRight.RowIndex, Subtraction.SelectedRight.RowIndex) = 0 Then Return 0
    Dim As String LeftKey = InvertedSubtractionValueKey(Test.OriginalLeft.RowIndex, WorkLeft, FailureText)
    Dim As String RightKey = InvertedSubtractionValueKey(Test.OriginalRight.RowIndex, WorkLeft, FailureText)
    If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 OrElse LeftKey = RightKey Then Return 0
    Dim As String FirstKey = InvertedSubtractionValueKey(Subtraction.OriginalLeft.RowIndex, WorkLeft, FailureText)
    Dim As String SecondKey = InvertedSubtractionValueKey(Subtraction.OriginalRight.RowIndex, WorkLeft, FailureText)
    Dim As Integer LeftIsGreater = (Test.OperatorText = "greater-than" OrElse Test.OperatorText = "greater-or-equal")
    If TrueZero Then LeftIsGreater = Not LeftIsGreater
    If LeftIsGreater Then Return FirstKey = RightKey AndAlso SecondKey = LeftKey
    Return FirstKey = LeftKey AndAlso SecondKey = RightKey
End Function

#EndIf
' end of fb_linter_inverted_subtraction.bi
