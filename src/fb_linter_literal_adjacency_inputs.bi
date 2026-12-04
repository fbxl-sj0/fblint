' Project: fb-linter compiler literal inputs
' File: fb_linter_literal_adjacency_inputs.bi
' Purpose: Validate counted original-token edges for implicitly adjacent literals.
' Responsibilities: Complete module headers, independent edges and decreasing-ID ownership.
' This file intentionally does NOT infer groups from text, values or nearby expression IDs.
#Ifndef FB_LINTER_LITERAL_ADJACENCY_INPUTS_BI
#Define FB_LINTER_LITERAL_ADJACENCY_INPUTS_BI

Type LiteralAdjacencyIndex
    LeftRows(Any) As Long
    RightRows(Any) As Long
    LiteralSlots(Any) As Long
End Type

Function LiteralAdjacencyBuild(ByRef Index As LiteralAdjacencyIndex, Inputs() As ParsedLiteralInput, _
    ByVal InputCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Index.LeftRows(0 To Schema27RowCount), Index.RightRows(0 To Schema27RowCount), Index.LiteralSlots(0 To Schema27RowCount)
    Dim As Long Counts(), Headers(), Declared()
    Dim As UByte Edges()
    ReDim Counts(0 To Schema27Count("M")), Headers(0 To Schema27Count("M")), Declared(0 To Schema27Count("M"))
    ReDim Edges(0 To Schema27RowCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "literal adjacency input budget exceeded": Return 0
        If Inputs(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt RowIndex = Schema27Find("E", LTrim(Str(Inputs(Slot).ExpressionId)))
        If RowIndex = 0 OrElse Index.LiteralSlots(RowIndex) <> 0 Then FailureText = "literal adjacency token identity is missing or repeated": Return 0
        Index.LiteralSlots(RowIndex) = CLng(Slot)
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "literal adjacency property budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If KeyText = "string-literal-adjacency-count" Then
            Dim As LongInt CountValue
            Dim As LongInt NamespaceRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(NamespaceRow, 3) <> 8 OrElse _
               Schema27Rows(NamespaceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 4), 0, CountValue) = 0 OrElse CountValue > Schema27RowCount Then
                FailureText = "literal adjacency module count is inconsistent": Return 0
            End If
            Headers(ModuleOrdinal) += 1: Declared(ModuleOrdinal) = CLng(CountValue)
        ElseIf KeyText = "string-literal-adjacency-input" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt LeftId, RightId, StatementId, RootId
            If Schema27Value(RowIndex, 1) <> "expression" OrElse FblintTsvFieldCount(Payload) <> 3 OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 2), 1, RootId) = 0 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 0), 1, LeftId) = 0 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, RightId) = 0 OrElse _
               AssignmentInputDecimal(FblintTsvField(Payload, 2), 1, StatementId) = 0 OrElse _
               LeftId >= RootId OrElse RightId >= RootId OrElse LeftId = RightId Then
                FailureText = "literal adjacency payload is inconsistent": Return 0
            End If
            Dim As SemanticExpressionFact RootFact, LeftFact, RightFact
            If SemanticExpressionRead(RootId, RootFact) = 0 OrElse SemanticExpressionRead(LeftId, LeftFact) = 0 OrElse _
               SemanticExpressionRead(RightId, RightFact) = 0 Then FailureText = "literal adjacency expression is unavailable": Return 0
            If RootFact.ModuleOrdinal <> ModuleOrdinal OrElse LeftFact.ModuleOrdinal <> ModuleOrdinal OrElse RightFact.ModuleOrdinal <> ModuleOrdinal OrElse _
               RootFact.StatementRow = 0 OrElse RootFact.StatementRow <> LeftFact.StatementRow OrElse RootFact.StatementRow <> RightFact.StatementRow OrElse _
               Schema27Number(RootFact.StatementRow, 1) <> StatementId OrElse RootFact.OperatorRow > 0 OrElse _
               Index.LeftRows(RootFact.RowIndex) > 0 OrElse Index.LiteralSlots(RootFact.RowIndex) > 0 Then
                FailureText = "literal adjacency statement or result ownership is inconsistent": Return 0
            End If
            Index.LeftRows(RootFact.RowIndex) = CLng(LeftFact.RowIndex): Index.RightRows(RootFact.RowIndex) = CLng(RightFact.RowIndex)
            Counts(ModuleOrdinal) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "literal adjacency edge budget exceeded": Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If Left(RoleText, Len("string-literal-adjacency-")) = "string-literal-adjacency-" Then
            Dim As LongInt RootRow = Schema27Find("E", Schema27Value(RowIndex, 2)), ChildRow
            Dim As UByte EdgeBit
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               RootRow = 0 OrElse Index.LeftRows(RootRow) = 0 Then FailureText = "literal adjacency independent edge has no input owner": Return 0
            Select Case RoleText
            Case "string-literal-adjacency-left": ChildRow = Index.LeftRows(RootRow): EdgeBit = 1
            Case "string-literal-adjacency-right": ChildRow = Index.RightRows(RootRow): EdgeBit = 2
            Case Else: FailureText = "literal adjacency edge role is unknown": Return 0
            End Select
            If (Edges(RootRow) And EdgeBit) <> 0 OrElse Schema27Value(RowIndex, 4) <> Schema27Value(ChildRow, 1) OrElse _
               Schema27Value(RowIndex, 6) <> IIf(EdgeBit = 1, "0", "1") OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(RootRow).ModuleOrdinal Then
                FailureText = "literal adjacency independent edge disagrees": Return 0
            End If
            Edges(RootRow) Or= EdgeBit
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Headers(ModuleOrdinal) <> 1 OrElse Counts(ModuleOrdinal) <> Declared(ModuleOrdinal) Then FailureText = "literal adjacency counted coverage is incomplete": Return 0
    Next ModuleOrdinal
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "literal adjacency closure budget exceeded": Return 0
        If Index.LeftRows(RowIndex) > 0 Then
            Dim As Long LeftRow = Index.LeftRows(RowIndex), RightRow = Index.RightRows(RowIndex)
            If Edges(RowIndex) <> 3 OrElse Index.LiteralSlots(RightRow) = 0 OrElse _
               (Index.LiteralSlots(LeftRow) = 0 AndAlso Index.LeftRows(LeftRow) = 0) Then
                FailureText = "literal adjacency group does not close over original tokens": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function LiteralAdjacencySelect(ByRef InputFact As SemanticExpressionFact, ByRef Index As LiteralAdjacencyIndex, _
    Selected() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(InputFact, Current, WorkLeft) = 0 Then FailureText = "regex pattern grouping is unavailable": Return 0
    For Depth As Integer = 0 To 127
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "regex pattern provenance budget exceeded": Return 0
        If Index.LeftRows(Current.RowIndex) > 0 Then
            Dim As LongInt RowIndex = Current.RowIndex
            Do While Index.LeftRows(RowIndex) > 0
                WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "regex literal adjacency traversal budget exceeded": Return 0
                Selected(Index.LiteralSlots(Index.RightRows(RowIndex))) = 1
                RowIndex = Index.LeftRows(RowIndex)
            Loop
            Selected(Index.LiteralSlots(RowIndex)) = 1
            Return -1
        End If
        If Index.LiteralSlots(Current.RowIndex) > 0 Then Selected(Index.LiteralSlots(Current.RowIndex)) = 1: Return -1
        If Current.OperatorRow > 0 OrElse (Current.ClassId <> 17 AndAlso Current.ClassId <> 9) Then Return -1
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        If Schema27Find("K", "expression", IdentityText, "string-intrinsic-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "constant-atom-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "bound-value-symbol") > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Current, Previous) = 0 Then
            ' A pooled literal without token/group or a known nonliteral origin
            ' cannot establish absence. Missing all join edges must not silently
            ' turn an adjacent pattern into a clean result.
            If Current.ValueKind = "bytes" OrElse Current.ValueKind = "wide-units" Then FailureText = "regex literal source origin is incomplete": Return 0
            Return -1
        End If
        If Previous.Identity >= Current.Identity OrElse Previous.StatementRow <> Current.StatementRow OrElse _
           Previous.ClassId <> Current.ClassId OrElse Previous.SymbolId <> Current.SymbolId OrElse SemanticExpressionSameType(Previous, Current) = 0 Then
            If Current.ValueKind = "bytes" OrElse Current.ValueKind = "wide-units" Then FailureText = "regex literal source snapshot is inconsistent": Return 0
            Return -1
        End If
        Current = Previous
    Next Depth
    FailureText = "regex literal provenance depth exceeded": Return 0
End Function

#EndIf
' end of fb_linter_literal_adjacency_inputs.bi
