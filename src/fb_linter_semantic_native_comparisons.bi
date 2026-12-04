' Project: fb-linter native numeric infrastructure
' File: fb_linter_semantic_native_comparisons.bi
' Purpose: Connect parsed comparisons to their lowered scalar operand views.
' Responsibilities: Owned reverse provenance, native child links and IEEE payloads.
' This file intentionally does NOT infer evaluation order, aliases or truth values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_NATIVE_COMPARISONS_BI
#Define FB_LINTER_SEMANTIC_NATIVE_COMPARISONS_BI
#Include Once "fb_linter_semantic_numeric_values.bi"

' Some valid comparisons have enum or UDT inputs. The producer's parsed
' selected-numeric receipts cover primitive inputs only, but H still connects
' these expressions to the built-in comparison after implicit conversions.
' This index reads those actual native children, not a second coercion table.
' Its arrays belong to one synchronous accepted epoch. Reset or suspension of
' the shared reader invalidates the whole index, including copied query views.
' Match the schema reader's row ceiling and keep the node/link projections
' bounded independently of the full model size.
Const SEMANTIC_COMPARISON_ROW_LIMIT As LongInt = SCHEMA27_ROW_LIMIT
Const SEMANTIC_COMPARISON_NODE_LIMIT As LongInt = 1048576
Const SEMANTIC_COMPARISON_LINK_LIMIT As LongInt = 1048576
Const SEMANTIC_SCALAR_EXPRESSION As Integer = 1
Const SEMANTIC_SCALAR_NODE As Integer = 2
Const SEMANTIC_SCALAR_SYMBOL As Integer = 3
Const SEMANTIC_FLOAT_ZERO As Integer = 1
Const SEMANTIC_FLOAT_FINITE As Integer = 2
Const SEMANTIC_FLOAT_INFINITY As Integer = 3
Const SEMANTIC_FLOAT_NAN As Integer = 4

Type SemanticScalarView
    Epoch As ULongInt
    RowIndex As LongInt
    Identity As LongInt
    ModuleOrdinal As LongInt
    Domain As Integer
    Dtype As LongInt
    SubtypeId As LongInt
    ClassId As LongInt
    Primitive As String
    StorageBytes As LongInt
    ValueKind As String
    ValueText As String
End Type

Type SemanticComparisonLink
    NodeRow As LongInt
    NextLink As LongInt
End Type

Type SemanticNativeComparisonIndex
    Epoch As ULongInt
    Ready As Integer
    ModelRows As LongInt
    LinkCount As LongInt
    FirstExpression(Any) As LongInt
    LeftChild(Any) As LongInt
    RightChild(Any) As LongInt
    Links(Any) As SemanticComparisonLink
End Type

' -------------------------------------------------------------------------
' Typed scalar observations and floating payload classification
' -------------------------------------------------------------------------

Function SemanticScalarLive(ByRef Value As SemanticScalarView) As Integer
    If Schema27FactsComplete = 0 OrElse Value.Epoch = 0 OrElse Value.Epoch <> Schema27Epoch OrElse _
       Value.RowIndex < 1 OrElse Value.RowIndex > Schema27RowCount Then Return 0
    Dim As String TagText
    Select Case Value.Domain
    Case SEMANTIC_SCALAR_EXPRESSION: TagText = "E"
    Case SEMANTIC_SCALAR_NODE: TagText = "N"
    Case SEMANTIC_SCALAR_SYMBOL: TagText = "S"
    Case Else: Return 0
    End Select
    Return (Schema27Value(Value.RowIndex, 0) = TagText AndAlso _
        Schema27Number(Value.RowIndex, 1) = Value.Identity AndAlso _
        Schema27Rows(Value.RowIndex).ModuleOrdinal = Value.ModuleOrdinal)
End Function

Function SemanticScalarRead(ByVal Domain As Integer, ByVal Identity As LongInt, _
    ByRef Value As SemanticScalarView, ByRef FailureText As String) As Integer
    Dim As SemanticScalarView EmptyValue
    Value = EmptyValue
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse Identity < 1 OrElse _
       (Domain <> SEMANTIC_SCALAR_EXPRESSION AndAlso Domain <> SEMANTIC_SCALAR_NODE AndAlso _
        Domain <> SEMANTIC_SCALAR_SYMBOL) Then
        FailureText = "native scalar handle is invalid": Return 0
    End If
    Dim As String TagText, DomainText
    Dim As Integer DtypeField, SubtypeField, ClassField
    Select Case Domain
    Case SEMANTIC_SCALAR_EXPRESSION
        TagText = "E": DomainText = "expression": DtypeField = 12: SubtypeField = 14: ClassField = 8
    Case SEMANTIC_SCALAR_NODE
        TagText = "N": DomainText = "node": DtypeField = 8: SubtypeField = 10: ClassField = 4
    Case SEMANTIC_SCALAR_SYMBOL
        ' S describes the declared value type, including BYREF body variables.
        ' It is not the pointer-sized argument slot used by a calling convention.
        TagText = "S": DomainText = "symbol": DtypeField = 4: SubtypeField = 5: ClassField = 3
    End Select
    Dim As String IdentityText = LTrim(Str(Identity))
    Dim As LongInt RowIndex = Schema27Find(TagText, IdentityText)
    Dim As LongInt TypeRow = Schema27Find("NT", DomainText, IdentityText, "value")
    If RowIndex = 0 OrElse TypeRow = 0 Then FailureText = "native scalar type is unavailable": Return 0
    Dim As LongInt Dtype = Schema27Number(RowIndex, DtypeField)
    Dim As LongInt SubtypeId = Schema27Number(RowIndex, SubtypeField)
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Dim As LongInt Depth = (Dtype And &h1e0) Shr 5
    ' Schema 27 carries the producer's exact type-name table. The older
    ' schema-20 name list cannot describe appended target-specific datatypes.
    Dim As String Primitive = Schema27PrimitiveName(Dtype, ModuleOrdinal)
    If Dtype < 0 OrElse Depth > SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT OrElse Schema27Number(TypeRow, 5) <> SubtypeId OrElse _
       Schema27Number(TypeRow, 6) <> Depth OrElse Schema27Value(TypeRow, 4) <> Primitive OrElse _
       Schema27Rows(TypeRow).ModuleOrdinal <> ModuleOrdinal Then
        TraceLog "native scalar owner mismatch: domain=" + DomainText + ", identity=" + IdentityText + _
            ", dtype=" + Str(Dtype) + ", subtype=" + Str(SubtypeId) + ", depth=" + Str(Depth) + _
            ", primitive=" + Primitive + ", owner-subtype=" + Str(Schema27Number(TypeRow, 5)) + _
            ", owner-depth=" + Str(Schema27Number(TypeRow, 6)) + ", owner-primitive=" + Schema27Value(TypeRow, 4) + _
            ", module=" + Str(ModuleOrdinal) + ", owner-module=" + Str(Schema27Rows(TypeRow).ModuleOrdinal)
        FailureText = "native scalar type disagrees with its owner": Return 0
    End If
    Dim As LongInt StorageBytes = -1
    If Depth > 0 Then
        ' Q carries the selected target's pointer width. A pointer is an
        ' indirection of its base type, not a primitive datatype slot.
        Dim As LongInt ContextRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
        StorageBytes = Schema27Number(TypeRow, 9)
        If ContextRow = 0 Then
            FailureText = "native scalar storage has no target context": Return 0
        End If
        Dim As LongInt PointerBytes = Schema27Number(ContextRow, 6)
        If StorageBytes < 1 OrElse PointerBytes < 1 OrElse StorageBytes <> PointerBytes Then
            TraceLog "native pointer storage mismatch: identity=" + IdentityText + _
                ", module=" + Str(ModuleOrdinal) + ", dtype=" + Str(Dtype) + _
                ", storage=" + Str(StorageBytes) + ", target-pointer-bytes=" + Str(PointerBytes)
            FailureText = "native scalar storage disagrees with the target ABI": Return 0
        End If
    ElseIf ExpressionReceiptNumericType(Dtype, ModuleOrdinal) OrElse (Dtype And 31) = 10 Then
        Dim As LongInt AbiRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(Dtype And 31)))
        StorageBytes = Schema27Number(TypeRow, 9)
        If AbiRow = 0 OrElse StorageBytes < 1 OrElse StorageBytes <> Schema27Number(AbiRow, 4) Then
            TraceLog "native scalar storage mismatch: identity=" + IdentityText + _
                ", module=" + Str(ModuleOrdinal) + ", dtype=" + Str(Dtype) + _
                ", storage=" + Str(StorageBytes)
            FailureText = "native scalar storage disagrees with the target ABI": Return 0
        End If
        If Depth = 0 AndAlso ((Primitive = "single" AndAlso StorageBytes <> 4) OrElse _
           (Primitive = "double" AndAlso StorageBytes <> 8)) Then
            FailureText = "native floating scalar width is invalid": Return 0
        End If
    End If
    Value.Epoch = Schema27Epoch: Value.RowIndex = RowIndex: Value.Identity = Identity
    Value.ModuleOrdinal = ModuleOrdinal: Value.Domain = Domain: Value.Dtype = Dtype
    Value.SubtypeId = SubtypeId: Value.Primitive = Primitive: Value.StorageBytes = StorageBytes
    Value.ClassId = Schema27Number(RowIndex, ClassField)
    Dim As LongInt ValueRow = Schema27Find("C", DomainText, IdentityText)
    If ValueRow Then Value.ValueKind = Schema27Value(ValueRow, 3): Value.ValueText = Schema27Value(ValueRow, 4)
    If Domain <> SEMANTIC_SCALAR_SYMBOL AndAlso Value.ClassId = 16 AndAlso ValueRow = 0 Then
        Value = EmptyValue: FailureText = "native scalar constant has no payload": Return 0
    End If
    Return -1
End Function

Function SemanticScalarFloating(ByRef Value As SemanticScalarView) As Integer
    If SemanticScalarLive(Value) = 0 OrElse Value.SubtypeId <> 0 OrElse (Value.Dtype And &h1e0) <> 0 Then Return 0
    Return ((Value.Primitive = "single" AndAlso Value.StorageBytes = 4) OrElse _
        (Value.Primitive = "double" AndAlso Value.StorageBytes = 8))
End Function

Function SemanticFloatingPayload(ByRef Payload As String, ByRef ClassId As Integer) As Integer
    ClassId = 0
    If Len(Payload) <> 18 OrElse Left(Payload, 2) <> "0x" Then Return 0
    Dim As ULongInt Bits
    For Position As Integer = 3 To 18
        Dim As Integer Code = Asc(Payload, Position), Digit
        Select Case Code
        Case 48 To 57: Digit = Code - 48
        Case 65 To 70: Digit = Code - 65 + 10
        Case 97 To 102: Digit = Code - 97 + 10
        Case Else: Return 0
        End Select
        Bits = (Bits Shl 4) Or CULngInt(Digit)
    Next Position
    ' C stores Single as an already-rounded value widened to binary64. These
    ' masks inspect the IEEE sign/exponent/fraction without host FP operations,
    ' locale-sensitive parsing, or touching a signaling NaN as a Double.
    Dim As ULongInt Magnitude = Bits And &h7fffffffffffffffull
    Dim As ULongInt Exponent = Magnitude And &h7ff0000000000000ull
    If Magnitude = 0 Then
        ClassId = SEMANTIC_FLOAT_ZERO
    ElseIf Exponent <> &h7ff0000000000000ull Then
        ClassId = SEMANTIC_FLOAT_FINITE
    ElseIf (Magnitude And &h000fffffffffffffull) = 0 Then
        ClassId = SEMANTIC_FLOAT_INFINITY
    Else
        ClassId = SEMANTIC_FLOAT_NAN
    End If
    Return -1
End Function

Function SemanticScalarFloatingClass(ByRef Value As SemanticScalarView, ByRef ClassId As Integer, _
    ByRef FailureText As String) As Integer
    ClassId = 0
    If SemanticScalarFloating(Value) = 0 Then FailureText = "native floating scalar is invalid": Return 0
    If Value.ClassId <> 16 Then Return -1
    If Value.ValueKind <> "float64-bits" OrElse SemanticFloatingPayload(Value.ValueText, ClassId) = 0 Then
        ClassId = 0: FailureText = "native floating payload is invalid": Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Caller-owned reverse source-expression and child indexes
' -------------------------------------------------------------------------

Sub SemanticNativeComparisonsReset(ByRef Index As SemanticNativeComparisonIndex)
    Index.Epoch = 0: Index.Ready = 0: Index.ModelRows = 0: Index.LinkCount = 0
    Erase Index.FirstExpression: Erase Index.LeftChild: Erase Index.RightChild: Erase Index.Links
End Sub

Function SemanticNativeComparisonsLive(ByRef Index As SemanticNativeComparisonIndex) As Integer
    Return (Schema27FactsComplete <> 0 AndAlso Index.Ready <> 0 AndAlso Index.Epoch <> 0 AndAlso _
        Index.Epoch = Schema27Epoch AndAlso Index.ModelRows = Schema27RowCount AndAlso _
        Index.ModelRows > 0 AndAlso Index.ModelRows <= SEMANTIC_COMPARISON_ROW_LIMIT AndAlso _
        Index.LinkCount >= 0 AndAlso Index.LinkCount <= SEMANTIC_COMPARISON_LINK_LIMIT AndAlso _
        LBound(Index.FirstExpression) = 0 AndAlso UBound(Index.FirstExpression) = Index.ModelRows AndAlso _
        LBound(Index.LeftChild) = 0 AndAlso UBound(Index.LeftChild) = Index.ModelRows AndAlso _
        LBound(Index.RightChild) = 0 AndAlso UBound(Index.RightChild) = Index.ModelRows AndAlso _
        LBound(Index.Links) = 0 AndAlso UBound(Index.Links) = Schema27Count("H"))
End Function

Function SemanticNativeComparisonsBuild(ByRef Index As SemanticNativeComparisonIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    SemanticNativeComparisonsReset Index
    If SemanticValueSpendWork(WorkLeft, "native comparison initialization budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse Schema27RowCount < 1 OrElse _
       Schema27RowCount > SEMANTIC_COMPARISON_ROW_LIMIT OrElse Schema27Count("N") > SEMANTIC_COMPARISON_NODE_LIMIT OrElse _
       Schema27Count("H") > SEMANTIC_COMPARISON_LINK_LIMIT Then
        FailureText = "native comparisons require a bounded accepted model": Return 0
    End If
    Index.Epoch = Schema27Epoch: Index.ModelRows = Schema27RowCount
    ReDim Index.FirstExpression(0 To Index.ModelRows)
    ReDim Index.LeftChild(0 To Index.ModelRows): ReDim Index.RightChild(0 To Index.ModelRows)
    ReDim Index.Links(0 To Schema27Count("H"))
    Dim As LongInt RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "native comparison child budget exceeded", FailureText) = 0 Then GoTo NativeComparisonsFailed
        Dim As String EdgeText = Schema27Value(RowIndex, 3)
        If EdgeText = "left" OrElse EdgeText = "right" Then
            Dim As LongInt ParentRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            If ParentRow = 0 OrElse Schema27Rows(ParentRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                FailureText = "native comparison child ownership is invalid": GoTo NativeComparisonsFailed
            End If
            If EdgeText = "left" Then
                If Index.LeftChild(ParentRow) Then FailureText = "native left child is repeated": GoTo NativeComparisonsFailed
                Index.LeftChild(ParentRow) = RowIndex
            Else
                If Index.RightChild(ParentRow) Then FailureText = "native right child is repeated": GoTo NativeComparisonsFailed
                Index.RightChild(ParentRow) = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "native comparison provenance budget exceeded", FailureText) = 0 Then GoTo NativeComparisonsFailed
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If NodeRow = 0 OrElse ExpressionRow = 0 OrElse Schema27Value(RowIndex, 6) <> "0" OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal Then
                FailureText = "native comparison source ownership is invalid": GoTo NativeComparisonsFailed
            End If
            Index.LinkCount += 1
            Index.Links(Index.LinkCount).NodeRow = NodeRow
            Index.Links(Index.LinkCount).NextLink = Index.FirstExpression(ExpressionRow)
            Index.FirstExpression(ExpressionRow) = Index.LinkCount
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Index.Ready = -1: FailureText = ""
    Return -1
NativeComparisonsFailed:
    SemanticNativeComparisonsReset Index
    Return 0
End Function

Function SemanticNativeComparisonOperands(ByRef Index As SemanticNativeComparisonIndex, _
    ByRef Expression As SemanticExpressionFact, ByRef LeftValue As SemanticScalarView, _
    ByRef RightValue As SemanticScalarView, ByRef Found As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticScalarView EmptyValue
    LeftValue = EmptyValue: RightValue = EmptyValue: Found = 0
    If SemanticValueSpendWork(WorkLeft, "native comparison query budget exceeded", FailureText) = 0 Then Return 0
    If SemanticNativeComparisonsLive(Index) = 0 OrElse SemanticExpressionLive(Expression) = 0 OrElse _
       Expression.OperatorRow = 0 OrElse Schema27Value(Expression.OperatorRow, 2) <> "binary" Then
        FailureText = "native comparison query handle is invalid": Return 0
    End If
    Dim As String OperatorText = Schema27Value(Expression.OperatorRow, 3)
    If OperatorText <> "equal" AndAlso OperatorText <> "not-equal" Then Return -1
    Dim As LongInt LinkSlot = Index.FirstExpression(Expression.RowIndex)
    Dim As LongInt Visits
    If LinkSlot < 0 Then FailureText = "native comparison provenance link is negative": Return 0
    Do While LinkSlot > 0
        If SemanticValueSpendWork(WorkLeft, "native comparison observation budget exceeded", FailureText) = 0 Then GoTo NativeComparisonQueryFailed
        Visits += 1
        If LinkSlot > Index.LinkCount OrElse Visits > Index.LinkCount Then
            FailureText = "native comparison provenance link is invalid": GoTo NativeComparisonQueryFailed
        End If
        Dim As LongInt NodeRow = Index.Links(LinkSlot).NodeRow
        If NodeRow < 1 OrElse NodeRow > Index.ModelRows OrElse Schema27Value(NodeRow, 0) <> "N" OrElse _
           Schema27Rows(NodeRow).ModuleOrdinal <> Expression.ModuleOrdinal Then
            FailureText = "native comparison observation owner is invalid": GoTo NativeComparisonQueryFailed
        End If
        Dim As String NativeOperator = Schema27Value(NodeRow, 6)
        If Schema27Number(NodeRow, 4) = 3 AndAlso Schema27Value(NodeRow, 7) = "builtin" AndAlso _
           (NativeOperator = "equal" OrElse NativeOperator = "not-equal") Then
            ' Conditional lowering can invert EQ to NE. This query exposes
            ' operand types only, not the source operator's truth or ordering.
            Dim As SemanticScalarView ActualLeft, ActualRight
            Dim As LongInt LeftRow = Index.LeftChild(NodeRow), RightRow = Index.RightChild(NodeRow)
            If LeftRow = 0 OrElse RightRow = 0 Then FailureText = "native comparison operands are missing": GoTo NativeComparisonQueryFailed
            If SemanticScalarRead(SEMANTIC_SCALAR_NODE, Schema27Number(LeftRow, 1), ActualLeft, FailureText) = 0 OrElse _
               SemanticScalarRead(SEMANTIC_SCALAR_NODE, Schema27Number(RightRow, 1), ActualRight, FailureText) = 0 Then GoTo NativeComparisonQueryFailed
            If Found Then
                If LeftValue.Dtype <> ActualLeft.Dtype OrElse RightValue.Dtype <> ActualRight.Dtype OrElse _
                   LeftValue.SubtypeId <> ActualLeft.SubtypeId OrElse RightValue.SubtypeId <> ActualRight.SubtypeId OrElse _
                   LeftValue.StorageBytes <> ActualLeft.StorageBytes OrElse RightValue.StorageBytes <> ActualRight.StorageBytes OrElse _
                   LeftValue.ValueKind <> ActualLeft.ValueKind OrElse RightValue.ValueKind <> ActualRight.ValueKind OrElse _
                   LeftValue.ValueText <> ActualLeft.ValueText OrElse RightValue.ValueText <> ActualRight.ValueText Then
                    FailureText = "native comparison observations disagree": GoTo NativeComparisonQueryFailed
                End If
            Else
                LeftValue = ActualLeft: RightValue = ActualRight: Found = -1
            End If
        End If
        LinkSlot = Index.Links(LinkSlot).NextLink
        If LinkSlot < 0 Then FailureText = "native comparison provenance link is negative": GoTo NativeComparisonQueryFailed
    Loop
    Return -1
NativeComparisonQueryFailed:
    LeftValue = EmptyValue: RightValue = EmptyValue: Found = 0
    Return 0
End Function

#EndIf
' end of fb_linter_semantic_native_comparisons.bi
