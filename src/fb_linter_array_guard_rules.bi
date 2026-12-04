' Project: fb-linter
' File: fb_linter_array_guard_rules.bi
' Purpose: Review eager array guards in accepted IF and ELSEIF predicates.
' Responsibilities: Original storage, dimensions, index values and read paths.
' This file intentionally does NOT parse guard text or promise array allocation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_GUARD_RULES_BI
#Define FB_LINTER_ARRAY_GUARD_RULES_BI

Type ArrayGuardTest
    StorageKey As String
    IndexKey As String
    Dimension As LongInt
    BoundKind As String
    OutsideTruth As Integer
End Type

' -------------------------------------------------------------------------
' Exact original storage and index inputs
' -------------------------------------------------------------------------

Private Function ArrayGuardReceiverKey(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId = 0 Then Return "zero"
    If NodeId < 0 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Return ""
    Dim As String KeyText, LeftKey, RightKey
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST: KeyText = .ConstantKey
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            If .SymbolId > 0 Then KeyText = "v:" + LTrim(Str(.SymbolId)) + ":" + LTrim(Str(.ByteOffset))
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            LeftKey = ArrayGuardReceiverKey(.LeftId, WorkLeft, Depth + 1)
            If Len(LeftKey) = 0 Then Return ""
            If (.DataTypeId And &H1E0) <> 0 AndAlso .LeftId > 0 AndAlso _
               (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then Return LeftKey
            KeyText = "cast:" + LTrim(Str(.DataTypeId)) + ":" + LeftKey
        Case 6, 19, FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_UOP
            LeftKey = ArrayGuardReceiverKey(.LeftId, WorkLeft, Depth + 1)
            If Len(LeftKey) = 0 Then Return ""
            KeyText = LTrim(Str(.ClassId)) + ":" + LTrim(Str(.SymbolId)) + ":" + LTrim(Str(.ByteOffset)) + ":" + .OperatorText + ":(" + LeftKey + ")"
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP, 18
            LeftKey = ArrayGuardReceiverKey(.LeftId, WorkLeft, Depth + 1)
            RightKey = ArrayGuardReceiverKey(.RightId, WorkLeft, Depth + 1)
            If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 Then Return ""
            KeyText = LTrim(Str(.ClassId)) + ":" + LTrim(Str(.DataTypeId)) + ":" + LTrim(Str(.ByteOffset)) + ":" + .OperatorText + ":(" + LeftKey + "):(" + RightKey + ")"
            If .ClassId = 18 Then
                Dim As LongInt ScaleRow = Schema27Find("K", "node", LTrim(Str(NodeId)), "index-scale")
                If ScaleRow = 0 Then Return ""
                KeyText += ":scale:" + Schema27Value(ScaleRow, 4)
            End If
        Case Else
            ' Repeating an opaque call does not prove the same object address.
            Return ""
        End Select
    End With
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function ArrayGuardStorageKey(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As String
    WorkLeft -= 1: If WorkLeft < 0 Then Return ""
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt SymbolRow = Schema27Find("K", "expression", IdentityText, "array-storage-symbol")
    Dim As LongInt ReceiverRow = Schema27Find("K", "expression", IdentityText, "array-storage-receiver")
    If SymbolRow = 0 OrElse ReceiverRow = 0 Then WorkLeft = -1: Return ""
    Dim As String KeyText = "array:" + Schema27Value(SymbolRow, 4)
    Dim As LongInt ReceiverId = Schema27Number(ReceiverRow, 4)
    If ReceiverId > 0 Then
        Dim As String ReceiverKey = ArrayGuardReceiverKey(ReceiverId, WorkLeft)
        If Len(ReceiverKey) = 0 Then Return ""
        KeyText += ":(" + ReceiverKey + ")"
    End If
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function ArrayGuardIndexKey(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As String
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return ""
    Dim As ConversionNumericType ValueType
    If NumericSemanticExpressionType(ExpressionRow, ValueType) = 0 OrElse ValueType.IsFloating Then Return ""
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then
        Return "integer:" + IIf(NegativeValue AndAlso Magnitude > 0, "-", "+") + LTrim(Str(Magnitude))
    End If
    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), OperandRow = Graph.Entries(Identity).OperandRow
    Dim As String KindText = Schema27Value(OperandRow, 2), KeyText
    If KindText = "group" Then Return ArrayGuardIndexKey(Schema27Find("E", Schema27Value(OperandRow, 4)), Graph, WorkLeft, Depth + 1)
    If KindText = "cast" AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded" Then
        KeyText = ArrayGuardIndexKey(Schema27Find("E", Schema27Value(OperandRow, 4)), Graph, WorkLeft, Depth + 1)
        If Len(KeyText) Then KeyText = "cast:" + Schema27Value(ExpressionRow, 12) + ":" + Schema27Value(ExpressionRow, 14) + ":" + KeyText
    ElseIf (KindText = "unary" OrElse KindText = "binary") AndAlso PointerGuardBuiltin(ExpressionRow) Then
        Dim As String LeftKey = ArrayGuardIndexKey(Schema27Find("E", Schema27Value(OperandRow, 4)), Graph, WorkLeft, Depth + 1)
        If Len(LeftKey) = 0 Then Return ""
        Dim As String RightKey = "zero"
        If KindText = "binary" Then RightKey = ArrayGuardIndexKey(Schema27Find("E", Schema27Value(OperandRow, 5)), Graph, WorkLeft, Depth + 1)
        If Len(RightKey) = 0 Then Return ""
        KeyText = KindText + ":" + Schema27Value(OperandRow, 3) + ":" + Schema27Value(ExpressionRow, 12) + ":(" + LeftKey + "):(" + RightKey + ")"
    Else
        KeyText = PointerGuardKey(ExpressionRow, Graph, WorkLeft)
    End If
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

' Grouping and widening integer casts preserve a bound query's value. Narrow
' casts and Boolean normalization cannot support the original bound proof.
Private Function ArrayGuardBoundInput(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As LongInt
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OperandRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).OperandRow
    Dim As String KindText = Schema27Value(OperandRow, 2)
    Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    If KindText = "group" Then Return ArrayGuardBoundInput(InputRow, Graph, WorkLeft, Depth + 1)
    If KindText = "cast" AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded" Then
        Dim As ConversionNumericType InputType, ResultType
        If NumericSemanticExpressionType(InputRow, InputType) AndAlso NumericSemanticExpressionType(ExpressionRow, ResultType) Then
            If InputType.IsFloating = 0 AndAlso ResultType.IsFloating = 0 AndAlso _
               InputType.IsBoolean = 0 AndAlso ResultType.IsBoolean = 0 Then
                If (InputType.IsSigned = ResultType.IsSigned AndAlso ResultType.BitWidth >= InputType.BitWidth) OrElse _
                   (InputType.IsSigned = 0 AndAlso ResultType.IsSigned AndAlso ResultType.BitWidth > InputType.BitWidth) Then
                    Return ArrayGuardBoundInput(InputRow, Graph, WorkLeft, Depth + 1)
                End If
            End If
        End If
    End If
    Return ExpressionRow
End Function

Private Function ArrayGuardComparisonPreserves(ByVal ExpressionRow As LongInt, ByVal OperandRow As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    For Side As Integer = 4 To 5
        WorkLeft -= 8: If WorkLeft < 0 Then Return 0
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OperandRow, Side))
        Dim As String PropertyText = IIf(Side = 4, "numeric-selected-left-expression", "numeric-selected-right-expression")
        Dim As LongInt SelectedRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", _
            Schema27Value(ExpressionRow, 1), PropertyText), 4))
        Dim As ConversionNumericType InputType, ResultType
        If NumericSemanticExpressionType(InputRow, InputType) = 0 OrElse _
           NumericSemanticExpressionType(SelectedRow, ResultType) = 0 OrElse InputType.IsFloating OrElse ResultType.IsFloating Then Return 0
        If (InputType.IsSigned = ResultType.IsSigned AndAlso ResultType.BitWidth >= InputType.BitWidth) OrElse _
           (InputType.IsSigned = 0 AndAlso ResultType.IsSigned AndAlso ResultType.BitWidth > InputType.BitWidth) Then Continue For
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If NumericSemanticInteger(InputRow, Magnitude, NegativeValue) = 0 OrElse _
           ConversionIntegerFits(Magnitude, NegativeValue, ResultType) = 0 Then Return 0
    Next Side
    Return -1
End Function

Private Function ArrayGuardBound(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    ByRef Test As ArrayGuardTest, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OperandRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).OperandRow
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If PointerGuardBuiltin(ExpressionRow) = 0 OrElse Schema27Value(OperandRow, 2) <> "binary" OrElse _
       BooleanModelRelation(OperationText) = 0 OrElse OperationText = "identity-test" Then Return 0
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt BoundRow = ArrayGuardBoundInput(RightRow, Graph, WorkLeft), IndexRow = LeftRow
    Dim As LongInt KindRow = Schema27Find("K", "expression", Schema27Value(BoundRow, 1), "array-bound-kind")
    If KindRow = 0 Then
        BoundRow = ArrayGuardBoundInput(LeftRow, Graph, WorkLeft): IndexRow = RightRow
        KindRow = Schema27Find("K", "expression", Schema27Value(BoundRow, 1), "array-bound-kind")
        OperationText = NumericReverseComparison(OperationText)
    End If
    If KindRow = 0 Then Return 0
    Dim As LongInt DimensionRow = Schema27Find("K", "expression", Schema27Value(BoundRow, 1), "array-bound-selected-dimension")
    Dim As ULongInt DimensionValue
    Dim As Integer NegativeValue
    If NumericSemanticInteger(Schema27Find("E", Schema27Value(DimensionRow, 4)), DimensionValue, NegativeValue) = 0 OrElse _
       NegativeValue OrElse DimensionValue < 1 OrElse DimensionValue > 8 Then Return 0
    Test.StorageKey = ArrayGuardStorageKey(BoundRow, WorkLeft)
    Test.IndexKey = ArrayGuardIndexKey(IndexRow, Graph, WorkLeft)
    Test.Dimension = CLngInt(DimensionValue) - 1
    Test.BoundKind = Schema27Value(KindRow, 4)
    Select Case OperationText
    Case "equal": Test.OutsideTruth = -1
    Case "not-equal": Test.OutsideTruth = 1
    Case "greater-than", "greater-or-equal": Test.OutsideTruth = IIf(Test.BoundKind = "upper", 1, -1)
    Case "less-than", "less-or-equal": Test.OutsideTruth = IIf(Test.BoundKind = "lower", 1, -1)
    Case Else: Return 0
    End Select
    ' Signed bounds promoted to unsigned can wrap. Such a comparison still
    ' names the same array, but cannot prove that a short-circuit path is safe.
    If ArrayGuardComparisonPreserves(ExpressionRow, OperandRow, WorkLeft) = 0 Then Test.OutsideTruth = 0
    Return (Len(Test.StorageKey) > 0 AndAlso Len(Test.IndexKey) > 0)
End Function

' -------------------------------------------------------------------------
' Reads and paths when the matched dimension is outside its bound
' -------------------------------------------------------------------------

Private Function ArrayGuardTruth(ByVal ExpressionRow As LongInt, ByRef Target As ArrayGuardTest, _
    ByRef Graph As PointerGuardGraph, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As ArrayGuardTest Test
    If ArrayGuardBound(ExpressionRow, Graph, Test, WorkLeft) Then
        If Test.StorageKey = Target.StorageKey AndAlso Test.IndexKey = Target.IndexKey AndAlso _
           Test.Dimension = Target.Dimension AndAlso Test.BoundKind = Target.BoundKind Then Return Test.OutsideTruth
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then Return -1
        If Magnitude = 1 AndAlso NegativeValue Then Return 1
    End If
    Dim As LongInt OperandRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).OperandRow
    Dim As String KindText = Schema27Value(OperandRow, 2), OperationText = Schema27Value(OperandRow, 3)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    If KindText = "group" Then Return ArrayGuardTruth(LeftRow, Target, Graph, WorkLeft, Depth + 1)
    If PointerGuardBuiltin(ExpressionRow) = 0 Then Return 0
    Dim As Integer LeftTruth = ArrayGuardTruth(LeftRow, Target, Graph, WorkLeft, Depth + 1)
    If KindText = "cast" Then
        If LeftTruth = -1 Then Return -1
        Dim As ConversionNumericType ResultType
        If NumericSemanticExpressionType(ExpressionRow, ResultType) AndAlso ResultType.IsFloating = 0 AndAlso _
           ResultType.IsSigned Then Return LeftTruth
        Return 0
    End If
    If KindText = "unary" AndAlso OperationText = "not" Then Return -LeftTruth
    If KindText <> "binary" OrElse Schema20Choice(OperationText, "|and|or|logical-and|logical-or|") = 0 Then Return 0
    Dim As Integer RightTruth = ArrayGuardTruth(Schema27Find("E", Schema27Value(OperandRow, 5)), Target, Graph, WorkLeft, Depth + 1)
    If OperationText = "and" OrElse OperationText = "logical-and" Then
        If LeftTruth = -1 OrElse RightTruth = -1 Then Return -1
        If LeftTruth = 1 AndAlso RightTruth = 1 Then Return 1
    Else
        If LeftTruth = 1 OrElse RightTruth = 1 Then Return 1
        If LeftTruth = -1 AndAlso RightTruth = -1 Then Return -1
    End If
    Return 0
End Function

Private Function ArrayGuardElementRead(ByVal NodeId As LongInt, ByVal ExpressionRow As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Return 0
    Dim As LongInt ClassId = ContractNodes(NodeId).ClassId
    If Schema20Choice(LTrim(Str(ClassId)), "|17|18|19|20|") = 0 Then Return 0
    If (ContractNodes(NodeId).DataTypeId And Not &H200ll) <> (Schema27Number(ExpressionRow, 12) And Not &H200ll) OrElse _
       ContractNodes(NodeId).SubTypeId <> Schema27Number(ExpressionRow, 14) Then
        ' Selecting a record member retags its underlying array lvalue with
        ' the field type. The emitted FIELD parent still owns that selection.
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If (Schema27Number(ExpressionRow, 12) And &H1FF) <> 20 OrElse ParentId < 1 OrElse _
           ParentId > UBound(ContractNodes) OrElse ContractNodes(ParentId).ClassId <> 19 Then Return 0
    End If
    ' Dynamic descriptor loads are pointer-valued, unlike the selected element.
    ' Address cancellation can preserve those loads without reading the element.
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return -1
        If ContractNodes(ParentId).ClassId = 6 Then Return 0
        If ContractNodes(ParentId).ClassId <> 19 Then Return -1
        NodeId = ParentId
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function ArrayGuardRead(ByVal ExpressionRow As LongInt, ByRef Target As ArrayGuardTest, _
    ByRef Graph As PointerGuardGraph, ByRef WorkLeft As LongInt) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt RankRow = Schema27Find("K", "expression", IdentityText, "array-subscript-rank")
    If RankRow = 0 OrElse Target.Dimension >= Schema27Number(RankRow, 4) Then Return 0
    If ArrayGuardStorageKey(ExpressionRow, WorkLeft) <> Target.StorageKey Then Return 0
    Dim As LongInt IndexProperty = Schema27Find("K", "expression", IdentityText, _
        "array-subscript-index:" + LTrim(Str(Target.Dimension)))
    If ArrayGuardIndexKey(Schema27Find("E", Schema27Value(IndexProperty, 4)), Graph, WorkLeft) <> Target.IndexKey Then Return 0
    Dim As LongInt NativeRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).NativeHead
    Do While NativeRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If ArrayGuardElementRead(Schema27Number(NativeRow, 2), ExpressionRow, WorkLeft) Then Return -1
        NativeRow = Graph.NativeNext(NativeRow)
    Loop
    Return 0
End Function

Private Function ArrayGuardScan(ByVal ExpressionRow As LongInt, ByRef Target As ArrayGuardTest, _
    ByRef Graph As PointerGuardGraph, Unevaluated() As UByte, ByRef WorkLeft As LongInt, _
    ByVal StopIdentity As LongInt) As Integer
    Graph.Generation += 1
    Dim As LongInt Generation = Graph.Generation, StackCount
    PointerGuardPush Graph, StackCount, ExpressionRow, WorkLeft
    Do While StackCount > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1: StackCount -= 1
        Dim As LongInt CurrentRow = Graph.Stack(StackCount)
        If CurrentRow < 0 Then
            Dim As LongInt NodeId = -CurrentRow
            If NodeId > UBound(ContractNodes) Then WorkLeft = -1: Exit Do
            If Graph.NodeSeen(NodeId) = Generation OrElse Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue Do
            Graph.NodeSeen(NodeId) = Generation
            Dim As LongInt SourceRow = Graph.NodeHeads(NodeId), BranchRow
            Do While SourceRow > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                Dim As LongInt Identity = Schema27Number(SourceRow, 4)
                Dim As LongInt OriginalRow = Graph.Entries(Identity).ExpressionRow
                Dim As String OperationText = Schema27Value(Graph.Entries(Identity).OperandRow, 3)
                If OperationText = "logical-and" OrElse OperationText = "logical-or" Then
                    If OriginalRow > BranchRow Then BranchRow = OriginalRow
                ElseIf Graph.Entries(Identity).OperandRow > 0 OrElse _
                       Schema27Find("K", "expression", LTrim(Str(Identity)), "array-subscript-symbol") > 0 Then
                    PointerGuardPush Graph, StackCount, OriginalRow, WorkLeft
                End If
                SourceRow = Graph.ExpressionNext(SourceRow)
            Loop
            If BranchRow > 0 Then
                PointerGuardPush Graph, StackCount, BranchRow, WorkLeft
            Else
                PointerGuardPush Graph, StackCount, -ContractNodes(NodeId).LeftId, WorkLeft
                PointerGuardPush Graph, StackCount, -ContractNodes(NodeId).RightId, WorkLeft
            End If
            Continue Do
        End If
        CurrentRow = PointerGuardResolve(CurrentRow, Graph, WorkLeft)
        If CurrentRow = 0 Then Continue Do
        Dim As LongInt Identity = Schema27Number(CurrentRow, 1)
        If Graph.ExpressionSeen(Identity) = Generation OrElse Unevaluated(Identity) Then Continue Do
        Graph.ExpressionSeen(Identity) = Generation
        If StopIdentity > 0 AndAlso Identity = StopIdentity Then Return -1
        If StopIdentity = 0 AndAlso ArrayGuardRead(CurrentRow, Target, Graph, WorkLeft) Then Return -1
        Dim As LongInt OperandRow = Graph.Entries(Identity).OperandRow
        If OperandRow > 0 AndAlso Schema27Value(CurrentRow, 11) <> "overloaded" Then
            Dim As String OperationText = Schema27Value(OperandRow, 3)
            Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
            Dim As Integer LeftTruth = ArrayGuardTruth(LeftRow, Target, Graph, WorkLeft)
            PointerGuardPush Graph, StackCount, LeftRow, WorkLeft
            If Not ((OperationText = "logical-and" AndAlso LeftTruth = -1) OrElse _
                    (OperationText = "logical-or" AndAlso LeftTruth = 1)) Then
                PointerGuardPush Graph, StackCount, Schema27Find("E", Schema27Value(OperandRow, 5)), WorkLeft
            End If
        Else
            Dim As LongInt NativeRow = Graph.Entries(Identity).NativeHead
            Do While NativeRow > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                PointerGuardPush Graph, StackCount, -Schema27Number(NativeRow, 2), WorkLeft
                NativeRow = Graph.NativeNext(NativeRow)
            Loop
        End If
    Loop
    Return 0
End Function

Private Function ArrayGuardTests(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    Tests() As ArrayGuardTest, ByRef TestCount As Integer, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As ArrayGuardTest Test
    If ArrayGuardBound(ExpressionRow, Graph, Test, WorkLeft) Then
        If TestCount >= POINTER_GUARD_TEST_LIMIT Then WorkLeft = -1: Return 0
        Tests(TestCount) = Test: TestCount += 1
        Return -1
    End If
    Dim As LongInt OperandRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).OperandRow
    If OperandRow = 0 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    ArrayGuardTests Schema27Find("E", Schema27Value(OperandRow, 4)), Graph, Tests(), TestCount, WorkLeft, Depth + 1
    ArrayGuardTests Schema27Find("E", Schema27Value(OperandRow, 5)), Graph, Tests(), TestCount, WorkLeft, Depth + 1
    Return (TestCount > 0)
End Function

' -------------------------------------------------------------------------
' Owned findings and atomic publication
' -------------------------------------------------------------------------

Private Function ArrayGuardCoverage() As Integer
    Dim As LongInt Ranks(), Modules(), RowIndex = Schema27First("K")
    If Schema27ArrayRankIndex(Ranks(), Modules()) = 0 Then Return 0
    Dim As String Fields(0 To 4)
    Do While RowIndex > 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, 16) = "array-subscript-" Then
            If Schema27Fields(RowIndex, Fields()) = 0 OrElse Schema27ValidateArraySubscript(RowIndex, Fields(), Ranks(), Modules()) = 0 Then Return 0
        ElseIf Left(KeyText, 12) = "array-bound-" Then
            If Schema27Fields(RowIndex, Fields()) = 0 OrElse Schema27ValidateArrayBound(RowIndex, Fields(), Modules()) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (Schema27ValidateArraySubscriptCoverage() AndAlso Schema27ValidateArrayBoundCoverage())
End Function

Sub RunArrayGuardChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse (RuleIsEnabled("FBL-BOOL-002", "bool") = 0 AndAlso _
       RuleIsEnabled("FBL603", "control-flow") = 0) Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "array guards require a complete current compiler model"
    Else
        Dim As String Capabilities(0 To 5) = {"typed-source-expressions", "parsed-expression-origins", "if-condition-inputs", _
            "array-subscript-inputs", "array-bound-query-inputs", "array-storage-inputs"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Slot As Integer = 0 To 5
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(Slot)), 3) <> "available" Then
                    FailureText = "original array guard observations are unavailable": Exit For
                End If
            Next Slot
            If Len(FailureText) Then Exit For
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As IfConditionInput Inputs()
    Dim As LongInt InputCount
    If IndexIfConditionInputs(Inputs(), InputCount) = 0 OrElse Schema27ValidateArrayStorage(0) = 0 OrElse _
       ArrayGuardCoverage() = 0 OrElse BooleanComparisonReceiptsComplete(FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: array guard input coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Erase OriginHeads: Erase NextOrigins
    Dim As PointerGuardGraph Graph
    If PointerGuardIndex(Graph, Unevaluated(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For InputIndex As LongInt = 1 To InputCount
        Dim As LongInt Candidates(), CandidateCount
        ReDim Candidates(0 To 31)
        Dim As String EmptyKey
        PointerGuardScan Inputs(InputIndex).ExpressionRow, EmptyKey, Graph, Unevaluated(), WorkLeft, 0, -1, Candidates(), CandidateCount
        For CandidateIndex As LongInt = 0 To CandidateCount - 1
            Dim As LongInt ExpressionRow = Candidates(CandidateIndex), Identity = Schema27Number(ExpressionRow, 1)
            Dim As LongInt OperandRow = Graph.Entries(Identity).OperandRow
            If Schema27Value(OperandRow, 3) <> "and" Then Continue For
            Dim As Integer Found
            For Side As Integer = 4 To 5
                Dim As ArrayGuardTest Tests(0 To POINTER_GUARD_TEST_LIMIT - 1)
                Dim As Integer TestCount
                ArrayGuardTests Schema27Find("E", Schema27Value(OperandRow, Side)), Graph, Tests(), TestCount, WorkLeft
                Dim As LongInt OtherRow = Schema27Find("E", Schema27Value(OperandRow, 9 - Side))
                For Slot As Integer = 0 To TestCount - 1
                    If ArrayGuardScan(Inputs(InputIndex).ExpressionRow, Tests(Slot), Graph, Unevaluated(), WorkLeft, Identity) AndAlso _
                       ArrayGuardScan(OtherRow, Tests(Slot), Graph, Unevaluated(), WorkLeft, 0) Then Found = -1
                    If Found Then Exit For
                Next Slot
                If Found Then Exit For
            Next Side
            If Found Then
                Dim As LongInt SiteRow = PointerGuardOperatorSite(OperandRow, WorkLeft, FailureText)
                If SiteRow = 0 Then Exit For
                Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(SiteRow, 4))
                Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
                If FileRow = 0 Then FailureText = "array guard reporting source is missing": Exit For
                Dim As String SourcePath = Schema27Value(FileRow, 2)
                WorkLeft -= Len(SourcePath) + SizeOf(FormalSpanFinding)
                If WorkLeft < 0 Then Exit For
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Pending(PendingCount).Path = SourcePath
                Pending(PendingCount).LineNumber = CInt(Schema27Number(SiteRow, 5))
                Pending(PendingCount).ColumnNumber = CInt(Schema27Number(SiteRow, 6) + 1)
                PendingCount += 1
            End If
        Next CandidateIndex
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
    Next InputIndex
    If WorkLeft < 0 Then FailureText = "array guard traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-BOOL-002", CategoryText = "bool"
    If RuleIsEnabled(RuleId, CategoryText) = 0 Then RuleId = "FBL603": CategoryText = "control-flow"
    Dim As String MessageText = "The array bound check and element read use eager And. Put the matching bound check before the read and use AndAlso; correct the check's polarity and order where necessary."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: array guard finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, CategoryText
    Next Slot
End Sub

#EndIf
' end of fb_linter_array_guard_rules.bi
