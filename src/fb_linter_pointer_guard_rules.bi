' Project: fb-linter
' File: fb_linter_pointer_guard_rules.bi
' Purpose: Review eager pointer guards in accepted IF and ELSEIF predicates.
' Responsibilities: Original operands, exact storage and conditional read paths.
' This file intentionally does NOT parse guard text or promise pointee validity.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_GUARD_RULES_BI
#Define FB_LINTER_POINTER_GUARD_RULES_BI

Const POINTER_GUARD_EXPRESSION_LIMIT As LongInt = 1000000
Const POINTER_GUARD_KEY_LIMIT As LongInt = 4096
Const POINTER_GUARD_TEST_LIMIT As Integer = 64

Type PointerGuardExpression
    ExpressionRow As LongInt
    OperandRow As LongInt
    PreviousId As LongInt
    NativeHead As LongInt
    InputRow As LongInt
    LiveRead As UByte
    ReadDepth As Integer
End Type

' One query owns these indices. Generation marks avoid clearing a whole model
' for every guard, without borrowing the reader's row or alias scratch.
Type PointerGuardGraph
    Entries(Any) As PointerGuardExpression
    NativeNext(Any) As LongInt
    NodeHeads(Any) As LongInt
    ExpressionNext(Any) As LongInt
    ExpressionSeen(Any) As LongInt
    NodeSeen(Any) As LongInt
    Stack(Any) As LongInt
    Generation As LongInt
    MaxIdentity As LongInt
End Type

Type PointerGuardFinding
    Site As FormalSpanFinding
    IsOr As Integer
End Type

' -------------------------------------------------------------------------
' Original expression and native storage indices
' -------------------------------------------------------------------------

Private Function PointerGuardBuiltin(ByVal ExpressionRow As LongInt) As Integer
    Return BooleanAlgebraBuiltin(ExpressionRow)
End Function

Private Function PointerGuardActualRead(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso _
       ContractNodes(NodeId).ClassId <> 19 Then Return 0
    If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Return 0
    ' A field can select part of a dereferenced record without loading the
    ' whole record. Follow that lvalue chain to distinguish @record.field.
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return -1
        If ContractNodes(ParentId).ClassId = 6 Then Return 0 ' AST_NODECLASS_ADDROF
        If ContractNodes(ParentId).ClassId <> 19 Then Return -1
        NodeId = ParentId
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function PointerGuardIndex(ByRef Graph As PointerGuardGraph, Unevaluated() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Count("E") > POINTER_GUARD_EXPRESSION_LIMIT OrElse _
       Schema27Count("EX") > POINTER_GUARD_EXPRESSION_LIMIT OrElse _
       UBound(ContractNodes) > POINTER_GUARD_EXPRESSION_LIMIT Then
        FailureText = "pointer guard identity budget exceeded": Return 0
    End If
    Dim As String ActiveStatement = "0"
    For RowIndex As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "pointer guard ownership work budget exceeded": Return 0
        Select Case Schema27Value(RowIndex, 0)
        Case "ST": ActiveStatement = Schema27Value(RowIndex, 1)
        Case "STE": ActiveStatement = Schema27Value(Schema27Find("ST", Schema27Value(RowIndex, 1)), 2)
        Case "E"
            Dim As LongInt Identity = Schema27Number(RowIndex, 1)
            If Identity < 1 OrElse Identity > POINTER_GUARD_EXPRESSION_LIMIT Then
                FailureText = "pointer guard expression identity is invalid": Return 0
            End If
            If Identity > Graph.MaxIdentity Then Graph.MaxIdentity = Identity
            If ActiveStatement <> "0" AndAlso Schema27Value(Schema27Find("OWN", "expression", _
                Schema27Value(RowIndex, 1)), 3) <> ActiveStatement Then
                FailureText = "pointer guard expression ownership is incomplete": Return 0
            End If
        End Select
    Next RowIndex
    WorkLeft -= Graph.MaxIdentity + UBound(ContractNodes) + 2 * Schema27RowCount
    If WorkLeft < 0 Then FailureText = "pointer guard index budget exceeded": Return 0
    ReDim Graph.Entries(0 To Graph.MaxIdentity)
    ReDim Graph.ExpressionSeen(0 To Graph.MaxIdentity)
    ReDim Graph.NodeSeen(0 To UBound(ContractNodes))
    ReDim Graph.NodeHeads(0 To UBound(ContractNodes))
    ReDim Graph.NativeNext(0 To Schema27RowCount)
    ReDim Graph.ExpressionNext(0 To Schema27RowCount)
    ReDim Graph.Stack(0 To 63)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt Identity = Schema27Number(RowIndex, 1)
        Graph.Entries(Identity).ExpressionRow = RowIndex
        Graph.Entries(Identity).OperandRow = Schema27Find("EX", Schema27Value(RowIndex, 1))
        Dim As LongInt PropertyRow = Schema27Find("K", "expression", Schema27Value(RowIndex, 1), "pointer-dereference-operand")
        If PropertyRow = 0 Then PropertyRow = Schema27Find("K", "expression", Schema27Value(RowIndex, 1), "pointer-index-operand")
        If PropertyRow > 0 Then Graph.Entries(Identity).InputRow = Schema27Find("E", Schema27Value(PropertyRow, 4))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt Identity = Schema27Number(RowIndex, 1)
        Dim As String OwnerText = Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1)), 3)
        ' Preprocessor conditions and formal defaults can have original EX
        ' receipts without a runtime statement. They are outside this guard
        ' flow graph, not missing operands of an executable statement.
        If Len(OwnerText) = 0 OrElse OwnerText = "0" Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        For FieldIndex As Integer = 4 To 5
            Dim As LongInt ChildId = Schema27Number(RowIndex, FieldIndex)
            If ChildId = 0 AndAlso FieldIndex = 5 AndAlso Schema27Value(RowIndex, 2) <> "binary" AndAlso _
               Schema27Value(RowIndex, 2) <> "intrinsic-binary" Then Continue For
            If ChildId < 1 OrElse ChildId >= Identity OrElse ChildId > Graph.MaxIdentity OrElse _
               Graph.Entries(ChildId).ExpressionRow = 0 OrElse Len(OwnerText) = 0 OrElse _
               Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(ChildId))), 3) <> OwnerText Then
                FailureText = "pointer guard operand ownership is incomplete": Return 0
            End If
        Next FieldIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If RoleText = "parsed-expression-source" Then
            Dim As LongInt Identity = Schema27Number(RowIndex, 2)
            Dim As LongInt PreviousId = Schema27Number(RowIndex, 4)
            If Identity < 1 OrElse Identity > Graph.MaxIdentity OrElse PreviousId < 1 OrElse PreviousId >= Identity Then
                FailureText = "pointer guard parser predecessor is invalid": Return 0
            End If
            If PreviousId > Graph.Entries(Identity).PreviousId Then Graph.Entries(Identity).PreviousId = PreviousId
        ElseIf RoleText = "source-expression" AndAlso Schema27Value(RowIndex, 1) = "node" AndAlso _
               Schema27Value(RowIndex, 3) = "expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2), Identity = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse Identity < 1 OrElse Identity > Graph.MaxIdentity Then
                FailureText = "pointer guard native correspondence is invalid": Return 0
            End If
            Graph.NativeNext(RowIndex) = Graph.Entries(Identity).NativeHead
            Graph.Entries(Identity).NativeHead = RowIndex
            Graph.ExpressionNext(RowIndex) = Graph.NodeHeads(NodeId)
            Graph.NodeHeads(NodeId) = RowIndex
            If Unevaluated(Identity) = 0 AndAlso PointerGuardActualRead(NodeId, WorkLeft) Then
                Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(Identity))), 3)
                If Len(StatementText) = 0 OrElse Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3) <> StatementText Then
                    FailureText = "pointer guard read differs from its source owner": Return 0
                End If
                Graph.Entries(Identity).LiveRead = 1
                ' A source **pointer receipt can lose its final load when
                ' used by address-of. Count the surviving native loads before
                ' treating an intermediate pointer as another read input.
                Dim As LongInt CountRow = Schema27Find("K", "expression", LTrim(Str(Identity)), "pointer-dereference-count")
                Dim As Integer ReadDepth, SourceDepth = CInt(Schema27Number(CountRow, 4))
                Dim As LongInt CurrentId = NodeId
                Do While CurrentId > 0 AndAlso CurrentId <= UBound(ContractNodes) AndAlso ReadDepth < SourceDepth
                    WorkLeft -= 1
                    If WorkLeft < 0 OrElse ContractNodes(CurrentId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF Then Exit Do
                    ReadDepth += 1: CurrentId = ContractNodes(CurrentId).LeftId
                Loop
                If ReadDepth > Graph.Entries(Identity).ReadDepth Then Graph.Entries(Identity).ReadDepth = ReadDepth
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "pointer guard index work budget exceeded": Return 0
    Return -1
End Function

Private Function PointerGuardResolve(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As LongInt Identity = Schema27Number(ExpressionRow, 1)
        If Identity < 1 OrElse Identity > Graph.MaxIdentity Then WorkLeft = -1: Return 0
        With Graph.Entries(Identity)
            ' An accepted access is a complete operation even without EX.
            ' Following its predecessor would erase the dereference or index.
            If .OperandRow > 0 OrElse .InputRow > 0 OrElse .PreviousId = 0 OrElse _
               Schema27Find("K", "expression", LTrim(Str(Identity)), "size-query-kind") > 0 OrElse _
               Schema27Find("K", "expression", LTrim(Str(Identity)), "array-bound-kind") > 0 OrElse _
               Schema27Find("K", "expression", LTrim(Str(Identity)), "array-subscript-symbol") > 0 Then Return ExpressionRow
            If .PreviousId >= Identity Then WorkLeft = -1: Return 0
            ExpressionRow = Graph.Entries(.PreviousId).ExpressionRow
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function PointerGuardCastPreservesValue(ByVal InputRow As LongInt, ByVal ResultRow As LongInt) As Integer
    Dim As Integer InputPointer = ((Schema27Number(InputRow, 12) And &H1E0) <> 0)
    Dim As Integer ResultPointer = ((Schema27Number(ResultRow, 12) And &H1E0) <> 0)
    If InputPointer AndAlso ResultPointer Then Return -1
    Dim As LongInt ModuleId = Schema27Rows(ResultRow).ModuleOrdinal
    Dim As LongInt PointerBits = Schema27Number(Schema27Find("Y", LTrim(Str(ModuleId)), "24"), 4) * 8
    Dim As ConversionNumericType InputType, ResultType
    If PointerBits < 8 OrElse PointerBits > 64 Then Return 0
    If InputPointer Then
        If NumericSemanticExpressionType(ResultRow, ResultType) = 0 OrElse ResultType.IsFloating Then Return 0
        Return (ResultType.BitWidth >= PointerBits)
    End If
    If ResultPointer Then
        If NumericSemanticExpressionType(InputRow, InputType) = 0 OrElse InputType.IsFloating Then Return 0
        Return (InputType.BitWidth = PointerBits)
    End If
    If NumericSemanticExpressionType(InputRow, InputType) = 0 OrElse NumericSemanticExpressionType(ResultRow, ResultType) = 0 Then Return 0
    Return (InputType.IsFloating = 0 AndAlso ResultType.IsFloating = 0 AndAlso ResultType.BitWidth >= InputType.BitWidth)
End Function

Private Function PointerGuardIndexValueKey(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId = 0 Then Return "zero"
    If NodeId < 0 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Return ""
    Dim As String KeyText, LeftKey, RightKey
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST: KeyText = .ConstantKey
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR, 19
            KeyText = MemorySizeStorageKey(NodeId, WorkLeft)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
            LeftKey = PointerGuardIndexValueKey(.LeftId, WorkLeft, Depth + 1)
            If Len(LeftKey) = 0 Then Return ""
            RightKey = PointerGuardIndexValueKey(.RightId, WorkLeft, Depth + 1)
            If Len(RightKey) = 0 Then Return ""
            KeyText = LTrim(Str(.ClassId)) + ":" + LTrim(Str(.DataTypeId)) + ":" + .OperatorText + ":(" + LeftKey + "):(" + RightKey + ")"
        Case Else: Return ""
        End Select
    End With
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function PointerGuardNativeKey(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As String
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    If ContractNodes(NodeId).ClassId <> 18 Then Return MemorySizeStorageKey(NodeId, WorkLeft)
    ' IDX has its subscript on the left and array storage on the right. Its
    ' offset and scale are compiler-owned byte addressing, not source indices.
    Dim As String BaseKey = MemorySizeStorageKey(ContractNodes(NodeId).RightId, WorkLeft)
    Dim As String IndexKey = PointerGuardIndexValueKey(ContractNodes(NodeId).LeftId, WorkLeft)
    Dim As LongInt ScaleRow = Schema27Find("K", "node", LTrim(Str(NodeId)), "index-scale")
    If Len(BaseKey) = 0 OrElse Len(IndexKey) = 0 OrElse ScaleRow = 0 Then Return ""
    Dim As String KeyText = "index:" + LTrim(Str(ContractNodes(NodeId).ByteOffset)) + ":" + _
        Schema27Value(ScaleRow, 4) + ":(" + BaseKey + "):(" + IndexKey + ")"
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function PointerGuardKey(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As String
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return ""
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), OperandRow = Graph.Entries(Identity).OperandRow
    Dim As String KeyText, KindText = Schema27Value(OperandRow, 2)
    If KindText = "group" Then Return PointerGuardKey(Schema27Find("E", Schema27Value(OperandRow, 4)), Graph, WorkLeft, Depth + 1)
    If KindText = "cast" AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded" Then
        Dim As LongInt InputRow = PointerGuardResolve(Schema27Find("E", Schema27Value(OperandRow, 4)), Graph, WorkLeft)
        KeyText = PointerGuardKey(InputRow, Graph, WorkLeft, Depth + 1)
        ' Preserve pointer reinterpretation and integer widths that cannot
        ' discard bits. A narrowing conversion remains part of the key.
        If PointerGuardCastPreservesValue(InputRow, ExpressionRow) Then Return KeyText
        If Len(KeyText) Then KeyText = "cast:" + Schema27Value(ExpressionRow, 12) + ":" + Schema27Value(ExpressionRow, 14) + ":" + KeyText
    ElseIf Schema27Find("K", "expression", IdentityText, "pointer-dereference-count") > 0 Then
        KeyText = PointerGuardKey(Graph.Entries(Identity).InputRow, Graph, WorkLeft, Depth + 1)
        Dim As LongInt CountRow = Schema27Find("K", "expression", IdentityText, "pointer-dereference-count")
        If Len(KeyText) Then
            For Level As Integer = 1 To CInt(Schema27Number(CountRow, 4))
                KeyText = "d:0:" + KeyText
            Next Level
        End If
    ElseIf Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
           Schema27Find("K", "expression", IdentityText, "array-subscript-symbol") = 0 Then
        Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
        If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) AndAlso _
           ContractSymbols(SymbolId).CanonicalId > 0 Then
            KeyText = "v:" + LTrim(Str(ContractSymbols(SymbolId).CanonicalId)) + ":0"
        End If
    Else
        Dim As LongInt NativeRow = Graph.Entries(Identity).NativeHead
        Do While NativeRow > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As String CandidateKey = PointerGuardNativeKey(Schema27Number(NativeRow, 2), WorkLeft)
            If Len(CandidateKey) Then
                If Len(KeyText) AndAlso KeyText <> CandidateKey Then Return ""
                KeyText = CandidateKey
            End If
            NativeRow = Graph.NativeNext(NativeRow)
        Loop
    End If
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function PointerGuardNullTest(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    ByRef KeyText As String, ByRef EqualNull As Integer, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 OrElse PointerGuardBuiltin(ExpressionRow) = 0 Then Return 0
    Dim As LongInt OperandRow = Graph.Entries(Schema27Number(ExpressionRow, 1)).OperandRow
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If Schema27Value(OperandRow, 2) <> "binary" OrElse (OperationText <> "equal" AndAlso OperationText <> "not-equal") Then Return 0
    Dim As LongInt LeftRow = PointerGuardResolve(Schema27Find("E", Schema27Value(OperandRow, 4)), Graph, WorkLeft)
    Dim As LongInt RightRow = PointerGuardResolve(Schema27Find("E", Schema27Value(OperandRow, 5)), Graph, WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    Dim As LongInt ValueRow, PointerRow
    If (Schema27Number(LeftRow, 12) And &H1E0) <> 0 Then
        PointerRow = LeftRow: ValueRow = RightRow
    ElseIf (Schema27Number(RightRow, 12) And &H1E0) <> 0 Then
        PointerRow = RightRow: ValueRow = LeftRow
    Else
        Return 0
    End If
    If NumericSemanticInteger(ValueRow, Magnitude, NegativeValue) = 0 OrElse Magnitude <> 0 Then Return 0
    KeyText = PointerGuardKey(PointerRow, Graph, WorkLeft)
    EqualNull = (OperationText = "equal")
    Return Len(KeyText) > 0
End Function

' Unknown is zero; the two known truth states are -1 (false) and 1 (true).
' Only zero and all-bits-set constants are treated as normalized bitwise truth.
Private Function PointerGuardTruth(ByVal ExpressionRow As LongInt, ByRef TargetKey As String, _
    ByRef Graph As PointerGuardGraph, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As String KeyText
    Dim As Integer EqualNull
    If PointerGuardNullTest(ExpressionRow, Graph, KeyText, EqualNull, WorkLeft) AndAlso KeyText = TargetKey Then
        Return IIf(EqualNull, 1, -1)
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
    If KindText = "group" OrElse (KindText = "cast" AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded") Then _
        Return PointerGuardTruth(LeftRow, TargetKey, Graph, WorkLeft, Depth + 1)
    If PointerGuardBuiltin(ExpressionRow) = 0 Then Return 0
    Dim As Integer LeftTruth = PointerGuardTruth(LeftRow, TargetKey, Graph, WorkLeft, Depth + 1)
    If KindText = "unary" AndAlso OperationText = "not" Then Return -LeftTruth
    If KindText <> "binary" OrElse Schema20Choice(OperationText, "|and|or|logical-and|logical-or|") = 0 Then Return 0
    Dim As Integer RightTruth = PointerGuardTruth(Schema27Find("E", Schema27Value(OperandRow, 5)), TargetKey, Graph, WorkLeft, Depth + 1)
    If OperationText = "and" OrElse OperationText = "logical-and" Then
        If LeftTruth = -1 OrElse RightTruth = -1 Then Return -1
        If LeftTruth = 1 AndAlso RightTruth = 1 Then Return 1
    Else
        If LeftTruth = 1 OrElse RightTruth = 1 Then Return 1
        If LeftTruth = -1 AndAlso RightTruth = -1 Then Return -1
    End If
    Return 0
End Function

Private Sub PointerGuardPush(ByRef Graph As PointerGuardGraph, ByRef StackCount As LongInt, _
    ByVal Value As LongInt, ByRef WorkLeft As LongInt)
    If Value = 0 Then Exit Sub
    WorkLeft -= 1
    If WorkLeft < 0 Then Exit Sub
    If StackCount >= 2 * POINTER_GUARD_EXPRESSION_LIMIT Then WorkLeft = -1: Exit Sub
    If StackCount > UBound(Graph.Stack) Then ReDim Preserve Graph.Stack(0 To (UBound(Graph.Stack) + 1) * 2 - 1)
    Graph.Stack(StackCount) = Value
    StackCount += 1
End Sub

Private Function PointerGuardNativeInputRead(ByVal NodeId As LongInt, ByRef TargetKey As String, _
    ByRef Graph As PointerGuardGraph, ByRef WorkLeft As LongInt) As Integer
    If PointerGuardActualRead(NodeId, WorkLeft) = 0 Then Return 0
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF Then Return 0
    Dim As LongInt InputId = ContractNodes(NodeId).LeftId
    If InputId < 1 OrElse InputId > UBound(ContractNodes) Then Return 0
    Dim As String OwnerText = Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3)
    If Len(OwnerText) = 0 OrElse Schema27Value(Schema27Find("OWN", "node", LTrim(Str(InputId))), 3) <> OwnerText Then
        WorkLeft = -1: Return 0
    End If
    If ContractNodes(InputId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As String KeyText = MemorySizeStorageKey(InputId, WorkLeft)
        Return (Len(KeyText) > 0 AndAlso KeyText = TargetKey)
    End If
    ' Address-of can cancel the final dereference and leave an intermediate
    ' pointer load with no result-E origin. Its actual native input still has
    ' an independently owned source expression; use that input's full key.
    Dim As LongInt SourceRow = Graph.NodeHeads(InputId)
    Do While SourceRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt Identity = Schema27Number(SourceRow, 4)
        Dim As LongInt InputRow = Graph.Entries(Identity).ExpressionRow
        If (Schema27Number(InputRow, 12) And &H1E0) <> 0 Then
            If Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(Identity))), 3) <> OwnerText Then
                WorkLeft = -1: Return 0
            End If
            Dim As String KeyText = PointerGuardKey(InputRow, Graph, WorkLeft)
            If Len(KeyText) AndAlso KeyText = TargetKey Then Return -1
        End If
        SourceRow = Graph.ExpressionNext(SourceRow)
    Loop
    Return 0
End Function

' Negative stack entries identify selected native nodes; positive entries
' identify original E rows. Calls retain argument reads in their native trees.
' An original short-circuit receipt takes precedence over its lowered IIF tree.
Private Function PointerGuardScan(ByVal ExpressionRow As LongInt, ByRef TargetKey As String, _
    ByRef Graph As PointerGuardGraph, Unevaluated() As UByte, ByRef WorkLeft As LongInt, _
    ByVal StopIdentity As LongInt, ByVal CollectCandidates As Integer, _
    Candidates() As LongInt, ByRef CandidateCount As LongInt) As Integer
    Graph.Generation += 1
    Dim As LongInt Generation = Graph.Generation, StackCount
    PointerGuardPush Graph, StackCount, ExpressionRow, WorkLeft
    Do While StackCount > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1: StackCount -= 1
        Dim As LongInt CurrentRow = Graph.Stack(StackCount)
        If CurrentRow < 0 Then
            Dim As LongInt NodeId = -CurrentRow
            If NodeId > UBound(ContractNodes) Then WorkLeft = -1: Exit Do
            If Graph.NodeSeen(NodeId) = Generation Then Continue Do
            Graph.NodeSeen(NodeId) = Generation
            If CollectCandidates = 0 AndAlso StopIdentity = 0 AndAlso _
               PointerGuardNativeInputRead(NodeId, TargetKey, Graph, WorkLeft) Then Return -1
            Dim As LongInt SourceRow = Graph.NodeHeads(NodeId), BranchRow
            Do While SourceRow > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                Dim As LongInt Identity = Schema27Number(SourceRow, 4)
                Dim As LongInt OriginalRow = Graph.Entries(Identity).ExpressionRow
                Dim As LongInt OperandRow = Graph.Entries(Identity).OperandRow
                Dim As String OperationText = Schema27Value(OperandRow, 3)
                If OperationText = "logical-and" OrElse OperationText = "logical-or" Then
                    If OriginalRow > BranchRow Then BranchRow = OriginalRow
                ElseIf OperandRow > 0 OrElse Graph.Entries(Identity).InputRow > 0 Then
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
        With Graph.Entries(Identity)
            If CollectCandidates = 0 AndAlso StopIdentity = 0 AndAlso .LiveRead Then
                Dim As LongInt NativeRow = .NativeHead
                Do While NativeRow > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1
                    If PointerGuardNativeInputRead(Schema27Number(NativeRow, 2), TargetKey, Graph, WorkLeft) Then Return -1
                    NativeRow = Graph.NativeNext(NativeRow)
                Loop
            End If
            If CollectCandidates = 0 AndAlso StopIdentity = 0 AndAlso .LiveRead AndAlso .InputRow > 0 Then
                Dim As String AccessKey = PointerGuardKey(.InputRow, Graph, WorkLeft)
                If Len(AccessKey) AndAlso AccessKey = TargetKey Then Return -1
                If Len(AccessKey) Then
                    For Level As Integer = 1 To .ReadDepth - 1
                        AccessKey = "d:0:" + AccessKey
                        If AccessKey = TargetKey Then Return -1
                    Next Level
                End If
            End If
            Dim As LongInt OperandRow = .OperandRow
            Dim As String OperationText = Schema27Value(OperandRow, 3), KindText = Schema27Value(OperandRow, 2)
            If CollectCandidates AndAlso KindText = "binary" AndAlso PointerGuardBuiltin(CurrentRow) AndAlso _
               (OperationText = "and" OrElse OperationText = "or") Then
                If CandidateCount > UBound(Candidates) Then ReDim Preserve Candidates(0 To (UBound(Candidates) + 1) * 2 - 1)
                Candidates(CandidateCount) = CurrentRow: CandidateCount += 1
            End If
            If OperandRow > 0 AndAlso Schema27Value(CurrentRow, 11) <> "overloaded" Then
                Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
                Dim As Integer LeftTruth
                If CollectCandidates = 0 Then LeftTruth = PointerGuardTruth(LeftRow, TargetKey, Graph, WorkLeft)
                PointerGuardPush Graph, StackCount, LeftRow, WorkLeft
                If Not (CollectCandidates = 0 AndAlso ((OperationText = "logical-and" AndAlso LeftTruth = -1) OrElse _
                    (OperationText = "logical-or" AndAlso LeftTruth = 1))) Then
                    PointerGuardPush Graph, StackCount, Schema27Find("E", Schema27Value(OperandRow, 5)), WorkLeft
                End If
            Else
                Dim As LongInt NativeRow = .NativeHead
                Do While NativeRow > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1
                    PointerGuardPush Graph, StackCount, -Schema27Number(NativeRow, 2), WorkLeft
                    NativeRow = Graph.NativeNext(NativeRow)
                Loop
            End If
        End With
    Loop
    Return 0
End Function

Private Function PointerGuardKeys(ByVal ExpressionRow As LongInt, ByRef Graph As PointerGuardGraph, _
    Keys() As String, ByRef KeyCount As Integer, ByRef WorkLeft As LongInt) As Integer
    KeyCount = 0
    ReDim Keys(0 To POINTER_GUARD_TEST_LIMIT - 1)
    Graph.Generation += 1
    Dim As LongInt Generation = Graph.Generation, StackCount
    PointerGuardPush Graph, StackCount, ExpressionRow, WorkLeft
    Do While StackCount > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1: StackCount -= 1
        Dim As LongInt CurrentRow = PointerGuardResolve(Graph.Stack(StackCount), Graph, WorkLeft)
        If CurrentRow = 0 Then Continue Do
        Dim As LongInt Identity = Schema27Number(CurrentRow, 1)
        If Graph.ExpressionSeen(Identity) = Generation Then Continue Do
        Graph.ExpressionSeen(Identity) = Generation
        Dim As String KeyText
        Dim As Integer EqualNull
        If PointerGuardNullTest(CurrentRow, Graph, KeyText, EqualNull, WorkLeft) Then
            Dim As Integer Exists
            For Slot As Integer = 0 To KeyCount - 1
                If Keys(Slot) = KeyText Then Exists = -1
            Next Slot
            If Exists = 0 Then
                If KeyCount = POINTER_GUARD_TEST_LIMIT Then WorkLeft = -1: Exit Do
                Keys(KeyCount) = KeyText: KeyCount += 1
            End If
        End If
        Dim As LongInt OperandRow = Graph.Entries(Identity).OperandRow
        If OperandRow > 0 AndAlso Schema27Value(CurrentRow, 11) <> "overloaded" Then
            PointerGuardPush Graph, StackCount, Schema27Find("E", Schema27Value(OperandRow, 4)), WorkLeft
            PointerGuardPush Graph, StackCount, Schema27Find("E", Schema27Value(OperandRow, 5)), WorkLeft
        End If
    Loop
    Return WorkLeft >= 0
End Function

' -------------------------------------------------------------------------
' Owned findings and atomic publication
' -------------------------------------------------------------------------

Private Function PointerGuardOperatorSite(ByVal OperandRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    If Schema27Number(OperandRow, 7) <> 1 Then
        Dim As LongInt OriginRow = Schema27Find("MR", "expression", Schema27Value(OperandRow, 1), "operator")
        If OriginRow = 0 Then OriginRow = Schema27Find("MR", "expression", Schema27Value(OperandRow, 1), "start")
        Dim As LongInt LocationRow
        Dim As String MacroText
        If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) Then Return LocationRow
        Return 0
    End If
    Dim As LongInt SiteRow = Schema27Find("LOC", "expression", Schema27Value(OperandRow, 1), "operator")
    If SiteRow = 0 OrElse Schema27Value(SiteRow, 11) <> "mapped" OrElse _
       Schema27Value(SiteRow, 4) <> Schema27Value(OperandRow, 6) Then
        FailureText = "pointer guard operator location is unavailable": Return 0
    End If
    For Offset As Integer = 0 To 3
        If Schema27Number(SiteRow, 5 + Offset) <> Schema27Number(OperandRow, 9 + Offset) Then
            FailureText = "pointer guard location disagrees with its parser receipt": Return 0
        End If
    Next Offset
    Dim As LongInt LineNumber = Schema27Number(SiteRow, 5), ColumnNumber = Schema27Number(SiteRow, 6)
    If LineNumber < 1 OrElse LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnNumber < 0 OrElse ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "pointer guard reporting coordinates exceed the supported range": Return 0
    End If
    Return SiteRow
End Function

Private Function PointerGuardRule(ByVal IsOr As Integer) As String
    Dim As String RuleId = IIf(IsOr, "FBL-BOOL-003", "FBL-BOOL-001")
    If RuleIsEnabled(RuleId, "bool") Then Return RuleId
    If RuleIsEnabled("FBL603", "control-flow") Then Return "FBL603"
    Return ""
End Function

Private Function PointerGuardMessage(ByVal IsOr As Integer) As String
    If IsOr Then Return "The pointer check and access use eager Or. Put a null check before the access and use OrElse; correct the check's polarity and order where necessary."
    Return "The pointer check and access use eager And. Put a non-null check before the access and use AndAlso; correct the check's polarity and order where necessary."
End Function

Sub RunPointerGuardChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse (RuleIsEnabled("FBL-BOOL-001", "bool") = 0 AndAlso _
       RuleIsEnabled("FBL-BOOL-003", "bool") = 0 AndAlso RuleIsEnabled("FBL603", "control-flow") = 0) Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "pointer guards require a complete current compiler model"
    Else
        Dim As String Capabilities(0 To 3) = {"typed-source-expressions", "parsed-expression-origins", "pointer-access-origins", "if-condition-inputs"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Slot As Integer = 0 To 3
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(Slot)), 3) <> "available" Then
                    FailureText = "original pointer guard observations are unavailable": Exit For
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
    If IndexIfConditionInputs(Inputs(), InputCount) = 0 OrElse Schema27ValidatePointerOrigins() = 0 OrElse _
       BooleanComparisonReceiptsComplete(FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: pointer guard input coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Erase OriginHeads: Erase NextOrigins
    Dim As PointerGuardGraph Graph
    If PointerGuardIndex(Graph, Unevaluated(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PointerGuardFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For InputIndex As LongInt = 1 To InputCount
        Dim As LongInt Candidates(), CandidateCount, UnusedCount
        ReDim Candidates(0 To 31)
        Dim As String EmptyKey
        PointerGuardScan Inputs(InputIndex).ExpressionRow, EmptyKey, Graph, Unevaluated(), WorkLeft, 0, -1, Candidates(), CandidateCount
        For CandidateIndex As LongInt = 0 To CandidateCount - 1
            Dim As LongInt ExpressionRow = Candidates(CandidateIndex)
            Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), OperandRow = Graph.Entries(Identity).OperandRow
            Dim As Integer IsOr = (Schema27Value(OperandRow, 3) = "or"), Found
            Dim As String RuleId = PointerGuardRule(IsOr)
            If Len(RuleId) = 0 Then Continue For
            For Side As Integer = 4 To 5
                Dim As String Keys()
                Dim As Integer KeyCount
                PointerGuardKeys Schema27Find("E", Schema27Value(OperandRow, Side)), Graph, Keys(), KeyCount, WorkLeft
                Dim As LongInt OtherRow = Schema27Find("E", Schema27Value(OperandRow, 9 - Side))
                For Slot As Integer = 0 To KeyCount - 1
                    If PointerGuardScan(Inputs(InputIndex).ExpressionRow, Keys(Slot), Graph, Unevaluated(), WorkLeft, Identity, 0, Candidates(), UnusedCount) AndAlso _
                       PointerGuardScan(OtherRow, Keys(Slot), Graph, Unevaluated(), WorkLeft, 0, 0, Candidates(), UnusedCount) Then Found = -1
                    If Found Then Exit For
                Next Slot
                If Found Then Exit For
            Next Side
            If Found Then
                Dim As LongInt SiteRow = PointerGuardOperatorSite(OperandRow, WorkLeft, FailureText)
                If SiteRow = 0 Then Exit For
                Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(SiteRow, 4))
                Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
                If FileRow = 0 Then FailureText = "pointer guard reporting source is missing": Exit For
                Dim As String SourcePath = Schema27Value(FileRow, 2)
                WorkLeft -= Len(SourcePath) + SizeOf(PointerGuardFinding)
                If WorkLeft < 0 Then Exit For
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                With Pending(PendingCount)
                    .Site.Path = SourcePath
                    .Site.LineNumber = CInt(Schema27Number(SiteRow, 5))
                    .Site.ColumnNumber = CInt(Schema27Number(SiteRow, 6) + 1)
                    .IsOr = IsOr
                End With
                PendingCount += 1
            End If
        Next CandidateIndex
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
    Next InputIndex
    If WorkLeft < 0 Then FailureText = "pointer guard traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            Dim As String RuleId = PointerGuardRule(Pending(Slot).IsOr)
            Dim As String MessageText = PointerGuardMessage(Pending(Slot).IsOr)
            If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: pointer guard finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String RuleId = PointerGuardRule(Pending(Slot).IsOr)
        Dim As String MessageText = PointerGuardMessage(Pending(Slot).IsOr), CategoryText = "bool"
        If RuleId = "FBL603" Then CategoryText = "control-flow"
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, RuleId, MessageText, CategoryText
    Next Slot
End Sub

#EndIf
' end of fb_linter_pointer_guard_rules.bi
