' Project: fb-linter
' File: fb_linter_boolean_range_graph.bi
' Purpose: Prove impossible and all-equal cycles in pure comparison conjunctions.
' Responsibilities: Typed graph identities, exact constant order and bounded closure.
' This file intentionally does NOT assume casts preserve order or cross unknown calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_RANGE_GRAPH_BI
#Define FB_LINTER_BOOLEAN_RANGE_GRAPH_BI

' A condition may contain at most 128 distinct selected values. Three byte
' matrices and pair coverage need about 65 KiB; exceeding this bound refuses
' the whole pass rather than publishing proofs for only the smaller prefixes.
Const BOOLEAN_RANGE_GRAPH_LIMIT As Integer = 128

Type BooleanRangeGraphNode
    Operand As BooleanRangeOperand
    Domain As String
End Type

' -------------------------------------------------------------------------
' Stable values belong to their selected comparison domain
' -------------------------------------------------------------------------

Private Function BooleanRangeGraphIdentity(ByRef Operand As BooleanRangeOperand, ByRef Domain As String, _
    Nodes() As BooleanRangeGraphNode, ByRef NodeCount As Integer, ByRef WorkLeft As LongInt) As Integer
    For Identity As Integer = 1 To NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Nodes(Identity).Domain = Domain AndAlso Nodes(Identity).Operand.SubjectKey = Operand.SubjectKey Then Return Identity
    Next Identity
    If NodeCount >= BOOLEAN_RANGE_GRAPH_LIMIT Then WorkLeft = -1: Return 0
    NodeCount += 1: Nodes(NodeCount).Operand = Operand: Nodes(NodeCount).Domain = Domain
    Return NodeCount
End Function

Private Function BooleanRangeGraphCoveredPair(ByVal OperandRow As LongInt, Slots() As Long, _
    Relations() As BooleanRangeRelation, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef FirstSlot As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt LeftRow = ExpressionProvenanceOriginal(Schema27Find("E", Schema27Value(OperandRow, 4)), OriginHeads(), NextOrigins(), WorkLeft)
    Dim As LongInt RightRow = ExpressionProvenanceOriginal(Schema27Find("E", Schema27Value(OperandRow, 5)), OriginHeads(), NextOrigins(), WorkLeft)
    If LeftRow = 0 OrElse RightRow = 0 Then Return 0
    FirstSlot = Slots(LeftRow)
    Dim As LongInt OtherSlot = Slots(RightRow)
    If FirstSlot = 0 OrElse OtherSlot = 0 Then Return 0
    If Len(Relations(FirstSlot).Domain) = 0 OrElse Relations(FirstSlot).Domain <> Relations(OtherSlot).Domain Then Return 0
    If Schema20Choice(Relations(FirstSlot).OperationText, "|less-or-equal|greater-or-equal|") = 0 OrElse _
       Schema20Choice(Relations(OtherSlot).OperationText, "|less-or-equal|greater-or-equal|") = 0 Then Return 0
    Dim As String LeftFirst = Relations(FirstSlot).OriginalLeftKey, LeftSecond = Relations(FirstSlot).OriginalRightKey
    Dim As String RightFirst = Relations(OtherSlot).OriginalLeftKey, RightSecond = Relations(OtherSlot).OriginalRightKey
    If Len(LeftFirst) = 0 OrElse Len(LeftSecond) = 0 OrElse Len(RightFirst) = 0 OrElse Len(RightSecond) = 0 OrElse LeftFirst = LeftSecond Then Return 0
    Dim As String LeftOperation = Relations(FirstSlot).OperationText, RightOperation = Relations(OtherSlot).OperationText
    If LeftFirst > LeftSecond Then Swap LeftFirst, LeftSecond: LeftOperation = NumericReverseComparison(LeftOperation)
    If RightFirst > RightSecond Then Swap RightFirst, RightSecond: RightOperation = NumericReverseComparison(RightOperation)
    ' Use the original forest keys here: the existing pair checker has not
    ' acquired the managed-STRING ABI proof or selected constant interning.
    ' Only suppress a group that its actual two-operand proof will publish.
    Return LeftFirst = RightFirst AndAlso LeftSecond = RightSecond AndAlso LeftOperation <> RightOperation
End Function

Private Function BooleanRangeGraphReview(ByVal RootRow As LongInt, Slots() As Long, _
    Relations() As BooleanRangeRelation, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt) As UByte
    Dim As LongInt Stack(0 To BOOLEAN_RANGE_GRAPH_LIMIT * 2), StackCount = 1
    Stack(0) = RootRow
    Dim As BooleanRangeGraphNode Nodes(0 To BOOLEAN_RANGE_GRAPH_LIMIT)
    Dim As UByte Paths(0 To BOOLEAN_RANGE_GRAPH_LIMIT, 0 To BOOLEAN_RANGE_GRAPH_LIMIT)
    Dim As UByte WeakPaths(0 To BOOLEAN_RANGE_GRAPH_LIMIT, 0 To BOOLEAN_RANGE_GRAPH_LIMIT)
    Dim As UByte Unequal(0 To BOOLEAN_RANGE_GRAPH_LIMIT, 0 To BOOLEAN_RANGE_GRAPH_LIMIT)
    Dim As UByte CoveredPairs(0 To BOOLEAN_RANGE_GRAPH_LIMIT, 0 To BOOLEAN_RANGE_GRAPH_LIMIT)
    Dim As Integer NodeCount, ComparisonCount
    Do While StackCount > 0 AndAlso WorkLeft >= 0
        StackCount -= 1: WorkLeft -= 1
        Dim As LongInt ExpressionRow = ExpressionProvenanceOriginal(Stack(StackCount), OriginHeads(), NextOrigins(), WorkLeft)
        If ExpressionRow = 0 Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        Dim As String OperationText = Schema27Value(OperandRow, 3)
        If Schema27Value(OperandRow, 2) = "binary" AndAlso BooleanAlgebraBuiltin(ExpressionRow) AndAlso _
           (OperationText = "and" OrElse OperationText = "logical-and") Then
            Dim As LongInt FirstSlot
            If BooleanRangeGraphCoveredPair(OperandRow, Slots(), Relations(), OriginHeads(), NextOrigins(), FirstSlot, WorkLeft) Then
                Dim As Integer FirstId = BooleanRangeGraphIdentity(Relations(FirstSlot).LeftOperand, Relations(FirstSlot).Domain, Nodes(), NodeCount, WorkLeft)
                Dim As Integer SecondId = BooleanRangeGraphIdentity(Relations(FirstSlot).RightOperand, Relations(FirstSlot).Domain, Nodes(), NodeCount, WorkLeft)
                If FirstId = 0 OrElse SecondId = 0 Then Return 0
                CoveredPairs(FirstId, SecondId) = 1: CoveredPairs(SecondId, FirstId) = 1
            End If
            If StackCount + 2 > UBound(Stack) + 1 Then WorkLeft = -1: Return 0
            Stack(StackCount) = Schema27Find("E", Schema27Value(OperandRow, 4))
            Stack(StackCount + 1) = Schema27Find("E", Schema27Value(OperandRow, 5))
            StackCount += 2: Continue Do
        End If
        Dim As LongInt Slot = Slots(ExpressionRow)
        ' Every leaf must be a built-in relation over stable values. A call,
        ' an overloaded operator or another condition may change a later read.
        If Slot = 0 OrElse Len(Relations(Slot).Domain) = 0 Then Return 0
        Dim As Integer LeftId = BooleanRangeGraphIdentity(Relations(Slot).LeftOperand, Relations(Slot).Domain, Nodes(), NodeCount, WorkLeft)
        Dim As Integer RightId = BooleanRangeGraphIdentity(Relations(Slot).RightOperand, Relations(Slot).Domain, Nodes(), NodeCount, WorkLeft)
        If LeftId = 0 OrElse RightId = 0 Then Return 0
        If LeftId = RightId Then Return 0
        ComparisonCount += 1
        OperationText = Relations(Slot).OperationText
        Select Case OperationText
        Case "less-than", "less-or-equal"
            Swap LeftId, RightId
        End Select
        Select Case OperationText
        Case "less-than", "greater-than": Paths(LeftId, RightId) = 2
        Case "less-or-equal", "greater-or-equal"
            If Paths(LeftId, RightId) = 0 Then Paths(LeftId, RightId) = 1
            WeakPaths(LeftId, RightId) = 1
        Case "equal"
            If Paths(LeftId, RightId) = 0 Then Paths(LeftId, RightId) = 1
            If Paths(RightId, LeftId) = 0 Then Paths(RightId, LeftId) = 1
        Case "not-equal": Unequal(LeftId, RightId) = 1
        Case Else: Return 0
        End Select
    Loop
    If WorkLeft < 0 OrElse ComparisonCount < 2 Then Return 0

    ' Constant edges use the converted numeric values or final string units.
    ' Domains remain separate, so no path treats a narrowing cast as monotone.
    For LeftId As Integer = 1 To NodeCount
        For RightId As Integer = LeftId + 1 To NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Nodes(LeftId).Operand.ValueKnown = 0 OrElse Nodes(RightId).Operand.ValueKnown = 0 OrElse _
               Nodes(LeftId).Domain <> Nodes(RightId).Domain Then Continue For
            Dim As Integer Ordering
            If Left(Nodes(LeftId).Domain, 7) = "string:" Then
                If Nodes(LeftId).Operand.ValueText < Nodes(RightId).Operand.ValueText Then Ordering = -1
                If Nodes(LeftId).Operand.ValueText > Nodes(RightId).Operand.ValueText Then Ordering = 1
            Else
                Ordering = NumericRangeCompare(Nodes(LeftId).Operand.Value, Nodes(RightId).Operand.Value)
            End If
            If Ordering < 0 Then Paths(RightId, LeftId) = 2
            If Ordering > 0 Then Paths(LeftId, RightId) = 2
        Next RightId
    Next LeftId

    ' An edge points from a larger value to a smaller one. A strict edge in
    ' any closed path makes the conjunction impossible. Ordered comparisons
    ' that are true also exclude NaN, so this proof does not assume total IEEE
    ' order. The separate weak graph finds cycles made solely from <= or >=.
    For ViaId As Integer = 1 To NodeCount
        For LeftId As Integer = 1 To NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Paths(LeftId, ViaId) = 0 AndAlso WeakPaths(LeftId, ViaId) = 0 Then Continue For
            For RightId As Integer = 1 To NodeCount
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Paths(LeftId, ViaId) AndAlso Paths(ViaId, RightId) Then
                    Dim As UByte Strength = IIf(Paths(LeftId, ViaId) = 2 OrElse Paths(ViaId, RightId) = 2, 2, 1)
                    If Strength > Paths(LeftId, RightId) Then Paths(LeftId, RightId) = Strength
                End If
                If WeakPaths(LeftId, ViaId) AndAlso WeakPaths(ViaId, RightId) Then WeakPaths(LeftId, RightId) = 1
            Next RightId
        Next LeftId
    Next ViaId
    For LeftId As Integer = 1 To NodeCount
        If Paths(LeftId, LeftId) = 2 Then Return 1
        For RightId As Integer = 1 To NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Unequal(LeftId, RightId) AndAlso Paths(LeftId, RightId) AndAlso Paths(RightId, LeftId) Then Return 1
        Next RightId
    Next LeftId
    For LeftId As Integer = 1 To NodeCount
        Dim As Integer EqualCount, OtherId
        For RightId As Integer = 1 To NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If WeakPaths(LeftId, RightId) AndAlso WeakPaths(RightId, LeftId) Then
                EqualCount += 1
                If LeftId <> RightId Then OtherId = RightId
            End If
        Next RightId
        If EqualCount >= 3 Then Return 4
        If EqualCount = 2 AndAlso CoveredPairs(LeftId, OtherId) = 0 Then Return 4
    Next LeftId
    Return 0
End Function

#EndIf
' end of fb_linter_boolean_range_graph.bi
