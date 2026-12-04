' Project: fb-linter recursive parameter data flow
' File: fb_linter_recursive_param_graph.bi
' Purpose: Trace compiler variable values into self-call parameter slots.
' Responsibilities: Bounded dependency edges, source expressions and liveness.
' This file intentionally does NOT resolve calls or names from source text.
#Ifndef FB_LINTER_RECURSIVE_PARAM_GRAPH_BI
#Define FB_LINTER_RECURSIVE_PARAM_GRAPH_BI

Const RECURSIVE_PARAM_EDGE_LIMIT As LongInt = 2000000
Const RECURSIVE_PARAM_WORK_LIMIT As LongInt = 128000000
Const RECURSIVE_PARAM_ARGUMENT_NODE As Integer = 22 ' AST_NODECLASS_ARG in ast.bi.
' Native node kinds without common reader aliases, from compiler/ast/ast.bi.
Const RECURSIVE_PARAM_INDEX_NODE As Integer = 18
Const RECURSIVE_PARAM_MEMBER_NODE As Integer = 19
Const RECURSIVE_PARAM_DECL_NODE As Integer = 24
Const RECURSIVE_PARAM_MEMORY_NODE As Integer = 12

Type RecursiveParamEdge
    SourceId As Long
    NextEdge As Long
End Type

Type RecursiveParamGraph
    Owners(Any) As Long
    Aliases(Any) As Long
    FormalIds(Any) As Long
    FormalModes(Any) As String
    Heads(Any) As Long
    Live(Any) As UByte
    RecursiveUse(Any) As UByte
    MemberUses(Any) As UByte
    SourceKnown(Any) As UByte
    NativeSourceHeads(Any) As Long
    NativeSourceNext(Any) As Long
    OriginHeads(Any) As LongInt
    OriginNext(Any) As LongInt
    Edges(Any) As RecursiveParamEdge
    EdgeCount As LongInt
End Type

Private Function RecursiveParamOwner(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerId = EnumCanonicalSymbolId(ContractSymbols(SymbolId).OwnerId)
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse OwnerId < 1 Then Return 0
        With ContractSymbols(OwnerId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return IIf(.OriginText = "source", OwnerId, 0)
            ' FBC gives block locals their native scope symbol as owner. Walk
            ' only that lexical chain; namespace or UDT fields are not locals.
            If .ClassId <> 15 Then Return 0 ' FBC SYMBOL_CLASS_SCOPE.
            OwnerId = EnumCanonicalSymbolId(.OwnerId)
        End With
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function RecursiveParamVariable(ByVal SymbolId As LongInt, ByRef Graph As RecursiveParamGraph, _
    ByRef WorkLeft As LongInt) As LongInt
    SymbolId = EnumCanonicalSymbolId(SymbolId)
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse SymbolId < 1 OrElse SymbolId > UBound(Graph.Owners) Then Return 0
        If Graph.Aliases(SymbolId) = 0 Then Return IIf(Graph.Owners(SymbolId) > 0, SymbolId, 0)
        SymbolId = Graph.Aliases(SymbolId)
    Next Depth
    WorkLeft = -1: Return 0
End Function

' Selected numeric operands can be immutable snapshots of the same parsed
' variable occurrence. Preserve that exact provenance across folding without
' treating a second occurrence of the same variable as an already known use.
Private Sub RecursiveParamClaimReference(ByVal ExpressionRow As LongInt, ByVal VariableId As LongInt, _
    ByRef Graph As RecursiveParamGraph, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If ExpressionRow < 1 OrElse Graph.SourceKnown(ExpressionRow) Then Exit Sub
    Graph.SourceKnown(ExpressionRow) = 1
    ' Address cancellation can leave both the original THIS dereference and
    ' its selected pointer value. The pointer receipt owns that same use even
    ' when it is not represented by a parsed-expression-source edge.
    Dim As LongInt OperandRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "pointer-address-operand")
    If OperandRow = 0 Then OperandRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "pointer-dereference-operand")
    If OperandRow > 0 Then
        Dim As LongInt SourceRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", Schema27Value(SourceRow, 1), "bound-value-symbol"), 4)
        If RecursiveParamVariable(SymbolId, Graph, WorkLeft) = VariableId Then _
            RecursiveParamClaimReference SourceRow, VariableId, Graph, WorkLeft, Depth + 1
    End If
    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), RowIndex = Graph.OriginHeads(Identity)
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt SourceRow = Schema27Find("E", Schema27Value(RowIndex, 4))
        Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", Schema27Value(SourceRow, 1), "bound-value-symbol"), 4)
        If RecursiveParamVariable(SymbolId, Graph, WorkLeft) = VariableId Then _
            RecursiveParamClaimReference SourceRow, VariableId, Graph, WorkLeft, Depth + 1
        RowIndex = Graph.OriginNext(RowIndex)
    Loop
End Sub

Private Function RecursiveParamReferenceKnown(ByVal ExpressionRow As LongInt, ByVal VariableId As LongInt, _
    ByRef Graph As RecursiveParamGraph, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If Graph.SourceKnown(ExpressionRow) Then Return -1
    Dim As LongInt RowIndex = Graph.OriginHeads(Schema27Number(ExpressionRow, 1))
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt SourceRow = Schema27Find("E", Schema27Value(RowIndex, 4))
        Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", Schema27Value(SourceRow, 1), "bound-value-symbol"), 4)
        If RecursiveParamVariable(SymbolId, Graph, WorkLeft) = VariableId Then
            If RecursiveParamReferenceKnown(SourceRow, VariableId, Graph, WorkLeft, Depth + 1) Then
                Graph.SourceKnown(ExpressionRow) = 1: Return -1
            End If
        End If
        RowIndex = Graph.OriginNext(RowIndex)
    Loop
    Return 0
End Function

Private Sub RecursiveParamDependency(ByVal DestinationId As LongInt, ByVal SourceId As LongInt, _
    ByRef Graph As RecursiveParamGraph, ByRef WorkLeft As LongInt)
    WorkLeft -= 1
    If SourceId < 1 Then Exit Sub
    If DestinationId < 1 OrElse Graph.Owners(SourceId) <> Graph.Owners(DestinationId) Then
        Graph.Live(SourceId) = 1: Exit Sub
    End If
    If Graph.EdgeCount >= RECURSIVE_PARAM_EDGE_LIMIT Then WorkLeft = -1: Exit Sub
    Graph.EdgeCount += 1
    If Graph.EdgeCount > UBound(Graph.Edges) Then ReDim Preserve Graph.Edges(0 To IIf(UBound(Graph.Edges) * 2 > _
        RECURSIVE_PARAM_EDGE_LIMIT, RECURSIVE_PARAM_EDGE_LIMIT, UBound(Graph.Edges) * 2))
    Graph.Edges(Graph.EdgeCount).SourceId = CLng(SourceId)
    Graph.Edges(Graph.EdgeCount).NextEdge = Graph.Heads(DestinationId)
    Graph.Heads(DestinationId) = CLng(Graph.EdgeCount)
End Sub

Private Function RecursiveParamPrimitive(ByVal Dtype As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    If (Dtype And &H1E0) > 0 OrElse (Dtype And 31) = 1 Then Return -1
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    Return Schema20Choice(Schema27Value(TypeRow, 3), "|integer|float|")
End Function

Private Function RecursiveParamOriginal(ByVal ExpressionRow As LongInt, ByRef Graph As RecursiveParamGraph, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("EX", IdentityText) OrElse Schema27Find("K", "expression", IdentityText, "bound-value-symbol") OrElse _
           Schema27Find("K", "expression", IdentityText, "pointer-address-operand") OrElse _
           Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand") OrElse _
           Schema27Find("K", "expression", IdentityText, "pointer-index-operand") Then Return ExpressionRow
        Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), PreviousId
        If Identity < 1 OrElse Identity > UBound(Graph.OriginHeads) Then Return 0
        Dim As LongInt OriginRow = Graph.OriginHeads(Identity)
        Do While OriginRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
            OriginRow = Graph.OriginNext(OriginRow)
        Loop
        If PreviousId = 0 Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", LTrim(Str(PreviousId)))
    Next Depth
    WorkLeft = -1: Return 0
End Function

' Source expressions retain folded uses such as carry*0. Native paths retain
' field bases and reference bindings that do not need an ordinary source EX.
' The two observations share selected symbol identities, not token spellings.
Private Function RecursiveParamSource(ByVal ExpressionRow As LongInt, ByVal DestinationId As LongInt, _
    ByVal IsRecursive As Integer, ByVal Apply As Integer, ByRef Graph As RecursiveParamGraph, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = RecursiveParamOriginal(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Return -1
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt OperationRow = Schema27Find("EX", IdentityText), InputRow
    Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "bound-value-symbol"), 4)
    If SymbolId = 0 AndAlso OperationRow = 0 AndAlso Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then SymbolId = Schema27Number(ExpressionRow, 13)
    If SymbolId > 0 Then
        Dim As LongInt VariableId = RecursiveParamVariable(SymbolId, Graph, WorkLeft)
        If Apply AndAlso VariableId > 0 Then
            RecursiveParamClaimReference ExpressionRow, VariableId, Graph, WorkLeft
            RecursiveParamDependency DestinationId, VariableId, Graph, WorkLeft
            If IsRecursive Then Graph.RecursiveUse(VariableId) = 1
        End If
        Return -1
    End If
    InputRow = Schema27Find("K", "expression", IdentityText, "pointer-address-operand")
    If InputRow = 0 Then InputRow = Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand")
    If InputRow Then Return RecursiveParamSource(Schema27Find("E", Schema27Value(InputRow, 4)), DestinationId, _
        IsRecursive, Apply, Graph, WorkLeft, Depth + 1)
    ' Indexing has additional bounds and alias semantics. Native accesses can
    ' still establish dependencies, while unclassified source uses stay live.
    If Schema27Find("K", "expression", IdentityText, "pointer-index-operand") Then Return 0
    If OperationRow Then
        Dim As String FamilyText = Schema27Value(OperationRow, 2)
        If FamilyText = "binary" Then
            Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperationRow, 4)), RightRow = Schema27Find("E", Schema27Value(OperationRow, 5))
            If Schema27Value(ExpressionRow, 11) = "overloaded" OrElse _
               RecursiveParamPrimitive(Schema27Number(LeftRow, 12), Schema27Rows(LeftRow).ModuleOrdinal) = 0 OrElse _
               RecursiveParamPrimitive(Schema27Number(RightRow, 12), Schema27Rows(RightRow).ModuleOrdinal) = 0 Then Return 0
            If RecursiveParamSource(LeftRow, DestinationId, IsRecursive, Apply, Graph, WorkLeft, Depth + 1) = 0 Then Return 0
            Return RecursiveParamSource(RightRow, DestinationId, IsRecursive, Apply, Graph, WorkLeft, Depth + 1)
        End If
        If FamilyText = "group" OrElse FamilyText = "cast" OrElse FamilyText = "unary" Then _
            Return RecursiveParamSource(Schema27Find("E", Schema27Value(OperationRow, 4)), DestinationId, _
                IsRecursive, Apply, Graph, WorkLeft, Depth + 1)
        Return 0
    End If
    Select Case Schema27Number(ExpressionRow, 8)
    Case FBLINT_SEMANTIC_NODE_CLASS_CALL: Return 0
    Case FBLINT_SEMANTIC_NODE_CLASS_CONST: Return -1
    End Select
    Return 0
End Function

Private Sub RecursiveParamClaim(ByVal NodeId As LongInt, ByVal DestinationId As LongInt, ByVal IsRecursive As Integer, _
    ByRef Graph As RecursiveParamGraph, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Graph.NativeSourceHeads(NodeId)
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
        If RecursiveParamSource(ExpressionRow, DestinationId, IsRecursive, 0, Graph, WorkLeft) Then _
            RecursiveParamSource ExpressionRow, DestinationId, IsRecursive, -1, Graph, WorkLeft
        RowIndex = Graph.NativeSourceNext(RowIndex)
    Loop
End Sub

' Dependencies point from a value which is observed to the values used to
' compute it. A queue reaches each variable once, including dependency cycles.
Private Sub RecursiveParamPropagate(Flags() As UByte, ByRef Graph As RecursiveParamGraph, ByRef WorkLeft As LongInt)
    Dim As Long Queue()
    ReDim Queue(0 To UBound(Flags))
    Dim As LongInt FirstSlot, LastSlot
    For VariableId As LongInt = 1 To UBound(Flags)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Flags(VariableId) Then Queue(LastSlot) = CLng(VariableId): LastSlot += 1
    Next VariableId
    Do While FirstSlot < LastSlot AndAlso WorkLeft >= 0
        Dim As LongInt Edge = Graph.Heads(Queue(FirstSlot))
        FirstSlot += 1
        Do While Edge > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As LongInt SourceId = Graph.Edges(Edge).SourceId
            If Flags(SourceId) = 0 Then Flags(SourceId) = 1: Queue(LastSlot) = CLng(SourceId): LastSlot += 1
            Edge = Graph.Edges(Edge).NextEdge
        Loop
    Loop
End Sub

#EndIf
' end of fb_linter_recursive_param_graph.bi
