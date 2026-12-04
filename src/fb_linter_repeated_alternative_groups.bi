' Project: fb-linter repeated comparison alternatives
' File: fb_linter_repeated_alternative_groups.bi
' Purpose: Find repeated alternatives separated by stable Boolean predicates.
' Responsibilities: Original operand order, safe intervening work and typed keys.
' This file intentionally does NOT reorder effects, infer aliases or edit source.
#Ifndef FB_LINTER_REPEATED_ALTERNATIVE_GROUPS_BI
#Define FB_LINTER_REPEATED_ALTERNATIVE_GROUPS_BI

' Scratch belongs to one synchronous query. Recursive walks share the caller's
' work/depth limits; this additional admission cap includes copied key bytes.
Const INTERLEAVED_ALTERNATIVE_MEMORY_LIMIT As LongInt = 32ll * 1024 * 1024

Type InterleavedAlternativeKey
    KeyText As String
    LeafIndex As Long
End Type

Private Function InterleavedAlternativeLeaves(ByRef Fact As SemanticExpressionFact, ByVal StatementRow As LongInt, _
    ByVal IsNegative As Integer, Leaves() As Long, ByRef LeafCount As LongInt, ByRef HasEager As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If Fact.StatementRow <> StatementRow Then FailureText = "interleaved alternative operand ownership is unavailable": Return 0
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) Then
        If Operation.Family = "group" Then _
            Return InterleavedAlternativeLeaves(Operation.OriginalLeft, StatementRow, IsNegative, Leaves(), LeafCount, HasEager, WorkLeft, FailureText, Depth + 1)
        If Operation.Family = "binary" AndAlso Schema27Value(Fact.RowIndex, 11) = "builtin" Then
            Dim As String EagerText = IIf(IsNegative, "and", "or")
            Dim As String ShortText = IIf(IsNegative, "logical-and", "logical-or")
            If Operation.OperatorText = EagerText OrElse Operation.OperatorText = ShortText Then
                If Operation.OperatorText = EagerText Then HasEager = -1
                If InterleavedAlternativeLeaves(Operation.OriginalLeft, StatementRow, IsNegative, Leaves(), LeafCount, HasEager, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
                Return InterleavedAlternativeLeaves(Operation.OriginalRight, StatementRow, IsNegative, Leaves(), LeafCount, HasEager, WorkLeft, FailureText, Depth + 1)
            End If
        End If
    End If
    If LeafCount >= Schema27RowCount OrElse LeafCount >= INTERLEAVED_ALTERNATIVE_MEMORY_LIMIT \ SizeOf(Long) Then
        FailureText = "interleaved alternative leaf limit exceeded": Return 0
    End If
    If LeafCount > UBound(Leaves) Then ReDim Preserve Leaves(0 To (UBound(Leaves) + 1) * 2 - 1)
    Leaves(LeafCount) = CLng(Fact.RowIndex): LeafCount += 1
    Return -1
End Function

' A short-circuit chain consumes truth values. An eager/mixed chain can expose
' raw integer bits, so its intervening predicates must already be normalized.
' Comparisons additionally require the original forest's no-work/no-trap proof.
' Fields, reference loads, calls, arithmetic and floating comparisons do not
' gain purity merely because their source text looks like a predicate.
Private Function InterleavedAlternativeSafe(ByRef Fact As SemanticExpressionFact, Views() As RepeatedAlternativeComparison, _
    Slots() As Long, ByVal AllowRawTruth As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As LongInt Slot = Slots(Fact.RowIndex)
    If Slot > 0 Then Return Views(Slot).Builtin AndAlso Views(Slot).SafeEager
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) Then
        If Operation.Family = "group" Then _
            Return InterleavedAlternativeSafe(Operation.OriginalLeft, Views(), Slots(), AllowRawTruth, WorkLeft, FailureText, Depth + 1)
        If Schema27Value(Fact.RowIndex, 11) <> "builtin" Then Return 0
        If Operation.Family = "unary" AndAlso Operation.OperatorText = "not" Then
            If AllowRawTruth = 0 AndAlso Fact.Primitive <> "boolean" Then Return 0
            Return InterleavedAlternativeSafe(Operation.OriginalLeft, Views(), Slots(), AllowRawTruth, WorkLeft, FailureText, Depth + 1)
        End If
        If Operation.Family <> "binary" Then Return 0
        Dim As Integer ChildRawTruth = AllowRawTruth
        Select Case Operation.OperatorText
        Case "logical-and", "logical-or": ChildRawTruth = -1
        Case "and", "or", "xor", "equivalence"
        Case Else: Return 0
        End Select
        If InterleavedAlternativeSafe(Operation.OriginalLeft, Views(), Slots(), ChildRawTruth, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        Return InterleavedAlternativeSafe(Operation.OriginalRight, Views(), Slots(), ChildRawTruth, WorkLeft, FailureText, Depth + 1)
    End If
    If Fact.PointerDepth = 0 AndAlso Schema20Choice(Fact.Primitive, "|single|double|") Then Return 0
    If Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        If AllowRawTruth = 0 AndAlso Fact.Primitive <> "boolean" Then Return 0
        If RepeatedAlternativeScalarType(Fact.Dtype, Fact.ModuleOrdinal) = 0 Then Return 0
        Return BooleanPredicateStableSymbol(Fact.SymbolId)
    End If
    If Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
       Schema20Choice(Fact.ValueKind, "|signed|unsigned|") AndAlso _
       Schema27Find("K", "expression", LTrim(Str(Fact.Identity)), "original-iif-inputs") = 0 Then
        If AllowRawTruth Then Return -1
        Return Fact.ValueText = "0" OrElse Fact.ValueText = "-1"
    End If
    Return 0
End Function

Private Function InterleavedAlternativeHash(ByRef KeyText As String, ByRef WorkLeft As LongInt) As ULong
    ' FNV-1a uses an unsigned 64-bit product and retains its low 32 bits.
    ' The intermediate cannot overflow; no signed wrap assumption is needed.
    Dim As ULongInt Value = 2166136261ull
    For Position As Integer = 1 To Len(KeyText)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Value = ((Value Xor CULngInt(Asc(KeyText, Position))) * 16777619ull) And &hFFFFFFFFull
    Next Position
    Return CULng(Value)
End Function

Private Function InterleavedAlternativeGroup(ByRef Fact As SemanticExpressionFact, Views() As RepeatedAlternativeComparison, _
    Slots() As Long, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) = 0 OrElse Operation.Family <> "binary" Then Return 0
    Dim As Integer IsNegative
    Select Case Operation.OperatorText
    Case "and", "logical-and": IsNegative = -1
    Case "or", "logical-or"
    Case Else: Return 0
    End Select
    Dim As Long Leaves()
    ReDim Leaves(0 To 31)
    Dim As LongInt LeafCount
    Dim As Integer HasEager
    If InterleavedAlternativeLeaves(Fact, Fact.StatementRow, IsNegative, Leaves(), LeafCount, HasEager, WorkLeft, FailureText) = 0 Then Return 0
    If LeafCount < 3 Then Return 0
    ' Check the ENTIRE sequence before remembering a match. A later unknown
    ' operand must not turn an earlier prefix into a whole-expression proof.
    For LeafIndex As LongInt = 0 To LeafCount - 1
        Dim As SemanticExpressionFact Leaf
        If SemanticExpressionRead(Schema27Number(Leaves(LeafIndex), 1), Leaf) = 0 Then
            FailureText = "interleaved alternative leaf is unavailable": Return 0
        End If
        If InterleavedAlternativeSafe(Leaf, Views(), Slots(), HasEager = 0, WorkLeft, FailureText) = 0 Then Return 0
    Next LeafIndex
    Dim As LongInt BucketCount = 8
    Do While BucketCount < LeafCount * 4
        BucketCount *= 2
    Loop
    Dim As LongInt MemoryBytes = (UBound(Leaves) + 1) * SizeOf(Long) + BucketCount * SizeOf(Long) + _
        LeafCount * 2 * SizeOf(InterleavedAlternativeKey)
    If MemoryBytes > INTERLEAVED_ALTERNATIVE_MEMORY_LIMIT Then
        FailureText = "interleaved alternative index memory limit exceeded": Return 0
    End If
    Dim As Long Buckets()
    Dim As InterleavedAlternativeKey Keys()
    ReDim Buckets(0 To BucketCount - 1): ReDim Keys(0 To LeafCount * 2 - 1)
    Dim As LongInt KeyCount
    For LeafIndex As LongInt = 0 To LeafCount - 1
        Dim As LongInt Slot = Slots(Leaves(LeafIndex))
        If Slot < 1 Then Continue For
        Dim As String RelationText = Schema27Value(Schema27Find("EX", Schema27Value(Leaves(LeafIndex), 1)), 3)
        If RelationText <> IIf(IsNegative, "not-equal", "equal") Then Continue For
        For Side As Integer = 0 To 1
            Dim As String KeyText
            If Side = 0 Then
                If Views(Slot).LeftStorage Then KeyText = Views(Slot).LeftKey
            Else
                If Views(Slot).RightStorage Then KeyText = Views(Slot).RightKey
            End If
            If Len(KeyText) = 0 Then Continue For
            Dim As LongInt Bucket = InterleavedAlternativeHash(KeyText, WorkLeft) And (BucketCount - 1), Visits
            Do While Buckets(Bucket) > 0
                WorkLeft -= Len(KeyText) + 1: Visits += 1
                If WorkLeft < 0 Then Return 0
                If Visits >= BucketCount Then FailureText = "interleaved alternative index is full": Return 0
                Dim As LongInt Existing = Buckets(Bucket) - 1
                If Keys(Existing).KeyText = KeyText Then
                    If Keys(Existing).LeafIndex <> LeafIndex Then Return -1
                    Exit Do
                End If
                Bucket = (Bucket + 1) And (BucketCount - 1)
            Loop
            If WorkLeft < 0 Then Return 0
            If Buckets(Bucket) = 0 Then
                MemoryBytes += Len(KeyText): WorkLeft -= Len(KeyText)
                If MemoryBytes > INTERLEAVED_ALTERNATIVE_MEMORY_LIMIT Then
                    FailureText = "interleaved alternative key memory limit exceeded": Return 0
                End If
                Keys(KeyCount).KeyText = KeyText: Keys(KeyCount).LeafIndex = CLng(LeafIndex)
                Buckets(Bucket) = CLng(KeyCount + 1): KeyCount += 1
            End If
        Next Side
    Next LeafIndex
    Return 0
End Function

#EndIf
' end of fb_linter_repeated_alternative_groups.bi
