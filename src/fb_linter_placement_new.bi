' Project: fb-linter placement New safety
' File: fb_linter_placement_new.bi
' Purpose: Check proved placement New capacity and alignment defects.
' Responsibilities:
'   - Resolve compiler-selected construction types and fixed storage extents.
'   - Prove byte offsets, remaining capacity and target ABI alignment.
' This file intentionally does NOT contain:
'   - Heap-extent guesses, pointer-alias guesses or automatic source rewrites.
' Assumptions: FreeBASIC schema 27 with the required expression capabilities.
' Targets: Native FreeBASIC host build; subjects use the selected compiler ABI.
' Module API: RunPlacementNewChecks is the only public rule entry point.
'
' Only compiler facts participate. Unknown pointer flow, dynamic bounds and
' symbolic offsets remain quiet because a guessed extent would make this
' memory-safety rule less trustworthy than the compiler contract it consumes.
#Ifndef FB_LINTER_PLACEMENT_NEW_BI
#Define FB_LINTER_PLACEMENT_NEW_BI

Const PLACEMENT_NEW_RULE_ID As String = "FBL-PTR-044"
Const PLACEMENT_NEW_WORK_LIMIT As LongInt = 32000000
Const PLACEMENT_NEW_MAX_BYTES As LongInt = &H7FFFFFFF
Const PLACEMENT_NEW_NODE_FIELD As LongInt = 19
Const PLACEMENT_NEW_NODE_INDEX As LongInt = 18
Const PLACEMENT_NEW_MAX_RANK As Integer = 8

Type PlacementNewFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

Type PlacementNewStorageFact
    BaseAlignment As LongInt
    StorageStart As LongInt
    StorageBytes As LongInt
    AddressOffset As LongInt
    ParsedOffset As LongInt
    SupportsPointerOffset As Integer
    OffsetEvidenceMatched As Integer
End Type

' -------------------------------------------------------------------------
' Canonical target layout and integer facts
' -------------------------------------------------------------------------

Private Function PlacementNewNumber(ByVal RowIndex As LongInt, ByVal FieldIndex As Integer, _
    ByVal Minimum As LongInt, ByVal Maximum As LongInt, ByRef Result As LongInt) As Integer
    If RowIndex <= 0 Then Return 0
    Dim As String Text = Schema27Value(RowIndex, FieldIndex)
    If FblintParseSemanticInteger(Text, Result) = 0 OrElse Text <> LTrim(Str(Result)) Then Return 0
    Return (Result >= Minimum AndAlso Result <= Maximum)
End Function

Private Function PlacementNewGcd(ByVal LeftValue As LongInt, ByVal RightValue As LongInt) As LongInt
    If LeftValue < 1 OrElse RightValue < 0 Then Return 0
    If RightValue = 0 Then Return LeftValue
    Do While RightValue <> 0
        Dim As LongInt Remainder = LeftValue Mod RightValue
        LeftValue = RightValue
        RightValue = Remainder
    Loop
    Return LeftValue
End Function

' Return the ABI size and alignment of one selected value. Pointer depth uses
' the target pointer row; aggregate alignment comes from the finalized layout.
Private Function PlacementNewTypeLayout(ByVal ModuleOrdinal As LongInt, ByVal Dtype As LongInt, _
    ByVal SubtypeId As LongInt, _
    ByRef SizeBytes As LongInt, ByRef AlignmentBytes As LongInt) As Integer
    Dim As LongInt BaseType = Dtype And 31
    If (Dtype And &H1E0) <> 0 Then BaseType = 24: SubtypeId = 0
    If BaseType = 20 AndAlso SubtypeId > 0 Then
        Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SubtypeId)))
        Dim As LongInt LayoutRow = Schema27Find("U", LTrim(Str(SubtypeId)))
        If TypeRow = 0 OrElse LayoutRow = 0 OrElse Schema27Value(LayoutRow, 2) <> "type" OrElse _
           Schema27Value(Schema27Find("K", "symbol", LTrim(Str(SubtypeId)), "layout-finalized"), 4) <> "1" Then Return 0
        If PlacementNewNumber(TypeRow, 13, 1, PLACEMENT_NEW_MAX_BYTES, SizeBytes) = 0 OrElse _
           PlacementNewNumber(LayoutRow, 4, 1, PLACEMENT_NEW_MAX_BYTES, AlignmentBytes) = 0 Then Return 0
        Return -1
    End If
    Dim As LongInt PrimitiveRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), _
        LTrim(Str(BaseType)))
    If PrimitiveRow = 0 Then Return 0
    If PlacementNewNumber(PrimitiveRow, 4, 1, PLACEMENT_NEW_MAX_BYTES, SizeBytes) = 0 OrElse _
       PlacementNewNumber(PrimitiveRow, 5, 1, PLACEMENT_NEW_MAX_BYTES, AlignmentBytes) = 0 Then Return 0
    Return -1
End Function

Private Function PlacementNewConstant(ByVal ExpressionId As LongInt, ByRef Value As LongInt) As Integer
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
       (Fact.ValueKind <> "signed" AndAlso Fact.ValueKind <> "unsigned") Then Return 0
    Return FblintParseSemanticSignedInteger(Fact.ValueText, Value)
End Function

' Parser provenance may cross a member-access receiver while reconstructing a
' source expression. Placement storage can follow the predecessor only while
' its selected type remains identical to the compiler-owned expression type.
Private Function PlacementNewParsedResult(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To 128
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
        If Schema27Find("EX", IdentityText) > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "size-query-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "array-bound-kind") > 0 Then Return ExpressionRow
        Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
        If ExpressionId < 1 OrElse ExpressionId > UBound(OriginHeads) Then Return 0
        Dim As LongInt OriginRow = OriginHeads(ExpressionId), PreviousId
        Do While OriginRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
            OriginRow = NextOrigins(OriginRow)
        Loop
        If PreviousId = 0 Then Return ExpressionRow
        Dim As LongInt PreviousRow = Schema27Find("E", LTrim(Str(PreviousId)))
        If PreviousRow = 0 Then Return 0
        If Schema27Rows(PreviousRow).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal OrElse _
           Schema27Number(PreviousRow, 12) <> Schema27Number(ExpressionRow, 12) OrElse _
           Schema27Number(PreviousRow, 14) <> Schema27Number(ExpressionRow, 14) Then Return ExpressionRow
        ExpressionRow = PreviousRow
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' -------------------------------------------------------------------------
' Exact source storage
' -------------------------------------------------------------------------

Private Function PlacementNewNodeOffset(ByVal NodeId As LongInt, ByRef Value As LongInt, _
    ByRef FailureText As String) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        FailureText = "placement New source node is invalid": Return 0
    Dim As LongInt RowIndex = Schema27Find("K", "node", LTrim(Str(NodeId)), "byte-offset")
    If PlacementNewNumber(RowIndex, 4, -PLACEMENT_NEW_MAX_BYTES, _
       PLACEMENT_NEW_MAX_BYTES, Value) = 0 OrElse ContractNodes(NodeId).ByteOffset <> Value Then
        FailureText = "placement New source byte offset is unavailable": Return 0
    End If
    Return -1
End Function

' A typed source expression can feed several lowered nodes, but the exact
' storage expression must have one compatible source node in its own module.
Private Function PlacementNewSourceNode(ByVal OperandRow As LongInt, ByRef FailureText As String, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OperandId = Schema27Number(OperandRow, 1)
    Dim As LongInt ExpectedClass = Schema27Number(OperandRow, 8)
    Dim As LongInt ExpectedSymbol = Schema27Number(OperandRow, 13)
    Dim As LongInt ResultId, RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "placement New source-node budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Number(RowIndex, 4) = OperandId AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt CandidateId = Schema27Number(RowIndex, 2)
            Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(CandidateId)))
            If CandidateId > 0 AndAlso CandidateId <= UBound(ContractNodes) AndAlso _
               NodeRow > 0 AndAlso Schema27Rows(NodeRow).ModuleOrdinal = Schema27Rows(OperandRow).ModuleOrdinal AndAlso _
               ContractNodes(CandidateId).ClassId = ExpectedClass AndAlso _
               ContractNodes(CandidateId).SymbolId = ExpectedSymbol Then
                If ResultId = 0 Then
                    ResultId = CandidateId
                ElseIf ResultId <> CandidateId Then
                    FailureText = "placement New source nodes disagree": Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ResultId = 0 Then
        TraceLog "placement New source node unavailable: expression=" + _
            LTrim(Str(OperandId)) + " class=" + LTrim(Str(ExpectedClass)) + _
            " symbol=" + LTrim(Str(ExpectedSymbol))
        FailureText = "placement New source node is unavailable"
    End If
    Return ResultId
End Function

Private Function PlacementNewSourceBase(ByVal SourceNode As LongInt, ByVal StorageSymbol As LongInt, _
    ByRef BaseSymbol As LongInt, ByRef AbsoluteOffset As LongInt, _
    ByRef FailureText As String) As Integer
    If SourceNode < 1 OrElse SourceNode > UBound(ContractNodes) Then Return 0
    Dim As LongInt OffsetPart, VariableNode
    With ContractNodes(SourceNode)
        If .SymbolId <> StorageSymbol Then _
            FailureText = "placement New source storage disagrees": Return 0
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            VariableNode = SourceNode
        Case PLACEMENT_NEW_NODE_FIELD
            VariableNode = .LeftId
        Case PLACEMENT_NEW_NODE_INDEX
            If PlacementNewNodeOffset(SourceNode, OffsetPart, FailureText) = 0 Then Return 0
            If .RightId > 0 AndAlso .RightId <= UBound(ContractNodes) AndAlso _
               ContractNodes(.RightId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                VariableNode = .RightId
            ElseIf .LeftId > 0 AndAlso .LeftId <= UBound(ContractNodes) AndAlso _
               ContractNodes(.LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                VariableNode = .LeftId
            Else
                Return 0
            End If
        Case Else
            Return 0
        End Select
    End With
    If VariableNode < 1 OrElse VariableNode > UBound(ContractNodes) OrElse _
       ContractNodes(VariableNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt VariableOffset
    If PlacementNewNodeOffset(VariableNode, VariableOffset, FailureText) = 0 Then Return 0
    If (OffsetPart > 0 AndAlso VariableOffset > PLACEMENT_NEW_MAX_BYTES - OffsetPart) OrElse _
       (OffsetPart < 0 AndAlso VariableOffset < -PLACEMENT_NEW_MAX_BYTES - OffsetPart) Then Return 0
    BaseSymbol = ContractNodes(VariableNode).SymbolId
    AbsoluteOffset = VariableOffset + OffsetPart
    Return (BaseSymbol > 0)
End Function

Private Function PlacementNewReceiverBase(ByVal ReceiverId As LongInt, ByRef BaseSymbol As LongInt, _
    ByRef ReceiverOffset As LongInt, ByRef FailureText As String) As Integer
    If ReceiverId < 1 OrElse ReceiverId > UBound(ContractNodes) OrElse _
       ContractNodes(ReceiverId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Return 0
    Dim As LongInt NodeId = ContractNodes(ReceiverId).LeftId
    For Depth As Integer = 0 To 16
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            BaseSymbol = ContractNodes(NodeId).SymbolId
            Return PlacementNewNodeOffset(NodeId, ReceiverOffset, FailureText)
        End If
        If ContractNodes(NodeId).ClassId <> PLACEMENT_NEW_NODE_FIELD Then Return 0
        NodeId = ContractNodes(NodeId).LeftId
    Next Depth
    Return 0
End Function

' Recover every fixed dimension and independently cross-check the compiler's
' selected indexes. This avoids assuming that a one-dimensional source view
' describes a multidimensional buffer.
Private Function PlacementNewArrayShape(ByVal SymbolId As LongInt, ByRef ExpressionText As String, _
    ByVal ElementBytes As LongInt, ByRef IsArray As Integer, ByRef TotalBytes As LongInt, _
    ByRef RelativeBytes As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt LowerBounds(0 To PLACEMENT_NEW_MAX_RANK - 1)
    Dim As LongInt UpperBounds(0 To PLACEMENT_NEW_MAX_RANK - 1)
    Dim As Integer Seen(0 To PLACEMENT_NEW_MAX_RANK - 1)
    Dim As LongInt Rank, RowIndex = Schema27First("A")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "placement New array-bound budget exceeded": Return 0
        If Schema27Number(RowIndex, 1) = SymbolId Then
            Dim As LongInt CandidateRank, Dimension, LowerBound, UpperBound
            If PlacementNewNumber(RowIndex, 2, 1, PLACEMENT_NEW_MAX_RANK, CandidateRank) = 0 OrElse _
               PlacementNewNumber(RowIndex, 3, 0, PLACEMENT_NEW_MAX_RANK - 1, Dimension) = 0 Then
                FailureText = "placement New array shape is invalid": Return 0
            End If
            If Rank = 0 Then
                Rank = CandidateRank
            ElseIf Rank <> CandidateRank Then
                FailureText = "placement New array ranks disagree": Return 0
            End If
            If Schema27Value(RowIndex, 4) <> "fixed" Then Return 0
            If PlacementNewNumber(RowIndex, 5, -PLACEMENT_NEW_MAX_BYTES, _
               PLACEMENT_NEW_MAX_BYTES, LowerBound) = 0 OrElse _
               PlacementNewNumber(RowIndex, 6, -PLACEMENT_NEW_MAX_BYTES, _
               PLACEMENT_NEW_MAX_BYTES, UpperBound) = 0 OrElse UpperBound < LowerBound Then
                FailureText = "placement New array bounds are invalid": Return 0
            End If
            If Seen(Dimension) Then
                If LowerBounds(Dimension) <> LowerBound OrElse UpperBounds(Dimension) <> UpperBound Then _
                    FailureText = "placement New array bounds disagree": Return 0
            Else
                Seen(Dimension) = -1
                LowerBounds(Dimension) = LowerBound
                UpperBounds(Dimension) = UpperBound
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Rank = 0 Then IsArray = 0: TotalBytes = ElementBytes: RelativeBytes = 0: Return -1
    IsArray = -1
    Dim As LongInt TotalElements = 1, LinearIndex
    Dim As LongInt SubscriptRow = Schema27Find("K", "expression", ExpressionText, "array-subscript-rank")
    If SubscriptRow > 0 Then
        Dim As LongInt SubscriptRank
        If PlacementNewNumber(SubscriptRow, 4, 1, PLACEMENT_NEW_MAX_RANK, SubscriptRank) = 0 OrElse _
           SubscriptRank <> Rank OrElse Schema27Number(Schema27Find("K", "expression", ExpressionText, _
           "array-subscript-symbol"), 4) <> SymbolId Then
            FailureText = "placement New array selection is invalid": Return 0
        End If
    End If
    For Dimension As Integer = 0 To Rank - 1
        If Seen(Dimension) = 0 Then FailureText = "placement New array dimension is missing": Return 0
        Dim As LongInt DimensionElements = UpperBounds(Dimension) - LowerBounds(Dimension) + 1
        If DimensionElements < 1 OrElse TotalElements > PLACEMENT_NEW_MAX_BYTES \ DimensionElements Then Return 0
        TotalElements *= DimensionElements
        If SubscriptRow > 0 Then
            Dim As LongInt IndexRow = Schema27Find("K", "expression", ExpressionText, _
                "array-subscript-selected-index:" + LTrim(Str(Dimension)))
            If IndexRow = 0 Then FailureText = "placement New selected index is missing": Return 0
            Dim As LongInt IndexValue
            If PlacementNewConstant(Schema27Number(IndexRow, 4), IndexValue) = 0 Then Return 0
            If IndexValue < LowerBounds(Dimension) OrElse IndexValue > UpperBounds(Dimension) Then Return 0
            If LinearIndex > PLACEMENT_NEW_MAX_BYTES \ DimensionElements Then Return 0
            LinearIndex = LinearIndex * DimensionElements + IndexValue - LowerBounds(Dimension)
        End If
    Next Dimension
    If TotalElements > PLACEMENT_NEW_MAX_BYTES \ ElementBytes OrElse _
       LinearIndex > PLACEMENT_NEW_MAX_BYTES \ ElementBytes Then Return 0
    TotalBytes = TotalElements * ElementBytes
    RelativeBytes = LinearIndex * ElementBytes
    Return -1
End Function

Private Function PlacementNewAddressStorage(ByVal PointerRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef Result As PlacementNewStorageFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    PointerRow = PlacementNewParsedResult(PointerRow, OriginHeads(), NextOrigins(), WorkLeft)
    If PointerRow = 0 Then Return 0
    Dim As String PointerText = Schema27Value(PointerRow, 1)
    If Schema27Value(Schema27Find("K", "expression", PointerText, "pointer-address-kind"), 4) <> "address-of" Then Return 0
    Dim As LongInt OperandProperty = Schema27Find("K", "expression", PointerText, "pointer-address-operand")
    Dim As LongInt OperandId
    If PlacementNewNumber(OperandProperty, 4, 1, Schema27Count("E"), OperandId) = 0 Then _
        FailureText = "placement New address operand is invalid": Return 0
    Dim As LongInt OperandRow = PlacementNewParsedResult(Schema27Find("E", LTrim(Str(OperandId))), _
        OriginHeads(), NextOrigins(), WorkLeft)
    If OperandRow = 0 Then FailureText = "placement New address operand is unavailable": Return 0
    Dim As String OperandText = Schema27Value(OperandRow, 1)
    Dim As LongInt SymbolId = Schema27Number(OperandRow, 13)
    Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SymbolId)))
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse TypeRow = 0 Then _
        FailureText = "placement New storage symbol is unavailable": Return 0

    Dim As LongInt ElementBytes, ElementAlignment
    If PlacementNewTypeLayout(Schema27Rows(TypeRow).ModuleOrdinal, Schema27Number(TypeRow, 6), _
       Schema27Number(TypeRow, 7), _
       ElementBytes, ElementAlignment) = 0 Then Return 0
    If ElementBytes <> Schema27Number(TypeRow, 13) Then Return 0
    Dim As LongInt SourceNode = PlacementNewSourceNode(OperandRow, FailureText, WorkLeft)
    If SourceNode = 0 Then Return 0
    Dim As LongInt BaseSymbol, AbsoluteOffset
    If PlacementNewSourceBase(SourceNode, SymbolId, BaseSymbol, AbsoluteOffset, FailureText) = 0 Then Return 0
    Dim As LongInt BaseTypeRow = Schema27Find("T", LTrim(Str(BaseSymbol)))
    Dim As LongInt BaseBytes
    If BaseTypeRow = 0 OrElse Schema27Value(BaseTypeRow, 3) <> "variable" OrElse _
       PlacementNewTypeLayout(Schema27Rows(BaseTypeRow).ModuleOrdinal, _
       Schema27Number(BaseTypeRow, 6), Schema27Number(BaseTypeRow, 7), _
       BaseBytes, Result.BaseAlignment) = 0 Then Return 0

    Dim As Integer IsArray
    Dim As LongInt RelativeBytes
    If PlacementNewArrayShape(SymbolId, OperandText, ElementBytes, IsArray, _
       Result.StorageBytes, RelativeBytes, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String SymbolClass = Schema27Value(TypeRow, 3)
    If IsArray Then
        Dim As LongInt StorageSymbolRow = Schema27Find("K", "expression", OperandText, "array-storage-symbol")
        Dim As LongInt ReceiverRow = Schema27Find("K", "expression", OperandText, "array-storage-receiver")
        If StorageSymbolRow = 0 OrElse ReceiverRow = 0 OrElse _
           Schema27Number(StorageSymbolRow, 4) <> SymbolId Then
            TraceLog "placement New array storage unavailable: expression=" + OperandText + _
                " symbol=" + LTrim(Str(SymbolId))
            FailureText = "placement New array storage is unavailable": Return 0
        End If
        If SymbolClass = "variable" Then
            If BaseSymbol <> SymbolId OrElse Schema27Value(ReceiverRow, 4) <> "0" Then _
                FailureText = "placement New array base disagrees": Return 0
            Result.StorageStart = 0
        ElseIf SymbolClass = "field" Then
            Dim As LongInt ReceiverId, ReceiverBase, ReceiverOffset, FieldOffset
            If PlacementNewNumber(ReceiverRow, 4, 1, UBound(ContractNodes), ReceiverId) = 0 OrElse _
               PlacementNewReceiverBase(ReceiverId, ReceiverBase, ReceiverOffset, FailureText) = 0 Then Return 0
            If ReceiverBase <> BaseSymbol OrElse _
               PlacementNewNumber(TypeRow, 14, 0, PLACEMENT_NEW_MAX_BYTES, FieldOffset) = 0 OrElse _
               ReceiverOffset > PLACEMENT_NEW_MAX_BYTES - FieldOffset Then
                FailureText = "placement New field storage disagrees": Return 0
            End If
            Result.StorageStart = ReceiverOffset + FieldOffset
        Else
            Return 0
        End If
        If Result.StorageStart > PLACEMENT_NEW_MAX_BYTES - RelativeBytes Then Return 0
        Result.ParsedOffset = Result.StorageStart + RelativeBytes
        Result.SupportsPointerOffset = -1
    Else
        If SymbolClass = "variable" Then
            If BaseSymbol <> SymbolId Then _
                FailureText = "placement New scalar base disagrees": Return 0
            Result.StorageStart = 0
            Result.ParsedOffset = 0
            Result.SupportsPointerOffset = -1
        ElseIf SymbolClass = "field" Then
            Result.StorageStart = AbsoluteOffset
            Result.ParsedOffset = AbsoluteOffset
            Result.SupportsPointerOffset = 0
        Else
            Return 0
        End If
    End If
    Result.AddressOffset = AbsoluteOffset
    Result.OffsetEvidenceMatched = (Result.AddressOffset = Result.ParsedOffset)
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded placement-pointer expressions
' -------------------------------------------------------------------------

Private Function PlacementNewPointeeBytes(ByVal ExpressionRow As LongInt, _
    ByRef SizeBytes As LongInt) As Integer
    Dim As LongInt Dtype = Schema27Number(ExpressionRow, 12)
    If (Dtype And &H1E0) = 0 OrElse Dtype < &H20 Then Return 0
    Dim As LongInt AlignmentBytes
    Return PlacementNewTypeLayout(Schema27Rows(ExpressionRow).ModuleOrdinal, _
        Dtype - &H20, Schema27Number(ExpressionRow, 14), _
        SizeBytes, AlignmentBytes)
End Function

Private Function PlacementNewStorage(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef Result As PlacementNewStorageFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "placement New pointer budget exceeded": Return 0
    If Depth > 16 OrElse ExpressionRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt OperatorRow = Schema27Find("EX", IdentityText)
    If OperatorRow = 0 Then
        Return PlacementNewAddressStorage(ExpressionRow, OriginHeads(), NextOrigins(), _
            Result, WorkLeft, FailureText)
    End If
    Dim As String FamilyText = Schema27Value(OperatorRow, 2)
    Dim As String OperatorText = Schema27Value(OperatorRow, 3)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperatorRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperatorRow, 5))
    If FamilyText = "cast" AndAlso OperatorText = "cast" AndAlso LeftRow > 0 AndAlso RightRow = 0 Then
        If (Schema27Number(ExpressionRow, 12) And &H1E0) = 0 OrElse _
           (Schema27Number(LeftRow, 12) And &H1E0) = 0 Then Return 0
        Return PlacementNewStorage(LeftRow, OriginHeads(), NextOrigins(), Result, _
            WorkLeft, FailureText, Depth + 1)
    End If
    If FamilyText <> "binary" OrElse (OperatorText <> "add" AndAlso OperatorText <> "subtract") OrElse _
       LeftRow = 0 OrElse RightRow = 0 Then Return 0
    Dim As LongInt PointerRow, IntegerRow
    Dim As Integer NegateOffset
    If (Schema27Number(LeftRow, 12) And &H1E0) <> 0 Then
        PointerRow = LeftRow: IntegerRow = RightRow
        NegateOffset = (OperatorText = "subtract")
    ElseIf OperatorText = "add" AndAlso (Schema27Number(RightRow, 12) And &H1E0) <> 0 Then
        PointerRow = RightRow: IntegerRow = LeftRow
    Else
        Return 0
    End If
    Dim As LongInt ElementOffset, PointeeBytes
    If PlacementNewConstant(Schema27Number(IntegerRow, 1), ElementOffset) = 0 OrElse _
       PlacementNewPointeeBytes(PointerRow, PointeeBytes) = 0 Then Return 0
    If NegateOffset Then ElementOffset = -ElementOffset
    If ElementOffset > PLACEMENT_NEW_MAX_BYTES \ PointeeBytes OrElse _
       ElementOffset < -(PLACEMENT_NEW_MAX_BYTES \ PointeeBytes) Then Return 0
    Dim As LongInt ByteOffset = ElementOffset * PointeeBytes
    If PlacementNewStorage(PointerRow, OriginHeads(), NextOrigins(), Result, _
       WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    If Result.SupportsPointerOffset = 0 Then Return 0
    If ByteOffset > 0 AndAlso Result.ParsedOffset > PLACEMENT_NEW_MAX_BYTES - ByteOffset Then Return 0
    If ByteOffset < 0 AndAlso Result.ParsedOffset < -PLACEMENT_NEW_MAX_BYTES - ByteOffset Then Return 0
    Result.ParsedOffset += ByteOffset
    If Result.AddressOffset = Result.ParsedOffset Then Result.OffsetEvidenceMatched = -1
    Return -1
End Function

' -------------------------------------------------------------------------
' Rule driver and atomic publication
' -------------------------------------------------------------------------

Sub RunPlacementNewChecks(ByRef RootPath As String)
    Dim As String RuleId = PLACEMENT_NEW_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-storage-families") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-pointer-addresses") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "array-storage-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: placement New inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = PLACEMENT_NEW_WORK_LIMIT, MaxExpressionId
    Dim As UByte Unevaluated()
    Dim As LongInt OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: placement New provenance budget exceeded for " + RootPath: Exit Sub
    Dim As PlacementNewFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount, RowIndex = Schema27First("K")
    Dim As LongInt Dtype, SubtypeId, ElementBytes, RequiredAlignment, ElementCount
    Dim As LongInt RequiredBytes, PlacementId, PlacementRow, AvailableBytes, StorageAlignment
    Dim As LongInt StorageEnd, AlignmentOffset
    Dim As String FailureText, TemporaryText, CountText, MessageText, KindText
    Dim As SemanticExpressionFact PlacementFact
    Dim As SemanticExpressionOrigin Origin
    Dim As PlacementNewStorageFact Storage
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "placement New work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> _
           "memory-new-placement" OrElse Schema27Value(RowIndex, 4) <> "1" Then GoTo PlacementNewNext
        TemporaryText = Schema27Value(RowIndex, 2)
        Dtype = 0: SubtypeId = 0: ElementBytes = 0: RequiredAlignment = 0: ElementCount = 0
        If PlacementNewNumber(Schema27Find("K", "symbol", TemporaryText, "memory-new-dtype"), 4, _
           0, &H1FF, Dtype) = 0 OrElse PlacementNewNumber(Schema27Find("K", "symbol", TemporaryText, _
           "memory-new-subtype"), 4, 0, UBound(ContractSymbols), SubtypeId) = 0 Then _
            FailureText = "placement New target type is invalid": Exit Do
        KindText = Schema27Value(Schema27Find("K", "symbol", TemporaryText, _
            "memory-new-kind"), 4)
        If KindText <> "scalar" AndAlso KindText <> "array" Then _
            FailureText = "placement New storage kind is invalid": Exit Do
        If PlacementNewTypeLayout(Schema27Rows(RowIndex).ModuleOrdinal, Dtype, SubtypeId, _
           ElementBytes, RequiredAlignment) = 0 Then GoTo PlacementNewNext
        CountText = Schema27Value(Schema27Find("K", "symbol", TemporaryText, "memory-new-elements"), 4)
        If CountText = "unknown" Then
            If KindText <> "array" Then FailureText = "placement New scalar count is unavailable": Exit Do
            GoTo PlacementNewNext
        End If
        If FblintParseSemanticInteger(CountText, ElementCount) = 0 OrElse _
           CountText <> LTrim(Str(ElementCount)) OrElse ElementCount < 1 Then _
            FailureText = "placement New element count is invalid": Exit Do
        If (KindText = "scalar" AndAlso ElementCount <> 1) OrElse _
           ElementCount > PLACEMENT_NEW_MAX_BYTES \ ElementBytes Then GoTo PlacementNewNext
        RequiredBytes = ElementCount * ElementBytes
        PlacementId = 0
        If PlacementNewNumber(Schema27Find("K", "symbol", TemporaryText, "memory-new-placement-operand"), _
           4, 1, MaxExpressionId, PlacementId) = 0 Then FailureText = "placement New operand is invalid": Exit Do
        PlacementRow = Schema27Find("E", LTrim(Str(PlacementId)))
        If PlacementRow = 0 Then FailureText = "placement New operand is unavailable": Exit Do
        Storage.BaseAlignment = 0: Storage.StorageStart = 0: Storage.StorageBytes = 0
        Storage.AddressOffset = 0: Storage.ParsedOffset = 0
        Storage.SupportsPointerOffset = 0: Storage.OffsetEvidenceMatched = 0
        If PlacementNewStorage(PlacementRow, OriginHeads(), NextOrigins(), Storage, _
           WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit Do
            GoTo PlacementNewNext
        End If
        If Storage.OffsetEvidenceMatched = 0 Then
            TraceLog "placement New offset mismatch: parsed=" + _
                LTrim(Str(Storage.ParsedOffset)) + " lowered=" + _
                LTrim(Str(Storage.AddressOffset)) + " expression=" + LTrim(Str(PlacementId))
            FailureText = "placement New source offset disagrees": Exit Do
        End If
        Storage.AddressOffset = Storage.ParsedOffset
        If Storage.StorageStart > PLACEMENT_NEW_MAX_BYTES - Storage.StorageBytes Then GoTo PlacementNewNext
        StorageEnd = Storage.StorageStart + Storage.StorageBytes
        If Storage.AddressOffset < Storage.StorageStart Then
            AvailableBytes = 0
        Else
            AvailableBytes = StorageEnd - Storage.AddressOffset
        End If
        AlignmentOffset = Storage.AddressOffset
        If AlignmentOffset < 0 Then AlignmentOffset = -AlignmentOffset
        StorageAlignment = PlacementNewGcd(Storage.BaseAlignment, AlignmentOffset)
        If StorageAlignment = 0 Then GoTo PlacementNewNext
        MessageText = ""
        If AvailableBytes < RequiredBytes Then
            MessageText = "placement New requires " + LTrim(Str(RequiredBytes)) + _
                " bytes but only " + LTrim(Str(AvailableBytes)) + " bytes remain in the proved destination storage."
        ElseIf StorageAlignment < RequiredAlignment Then
            MessageText = "placement New requires " + LTrim(Str(RequiredAlignment)) + _
                "-byte alignment but the proved destination guarantees only " + _
                LTrim(Str(StorageAlignment)) + "-byte alignment."
        Else
            GoTo PlacementNewNext
        End If
        If SemanticExpressionRead(PlacementId, PlacementFact) = 0 OrElse _
           SemanticExpressionGetOrigin(PlacementFact, Origin, WorkLeft) = 0 Then _
            FailureText = "placement New source location is unavailable": Exit Do
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Pending(PendingCount).Path = Origin.Path
        Pending(PendingCount).LineNumber = Origin.LineNumber
        Pending(PendingCount).ColumnNumber = Origin.ColumnNumber
        Pending(PendingCount).MessageText = MessageText
        PendingCount += 1
PlacementNewNext:
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    BeginFindingPublicationPlan WorkLeft
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next FindingIndex
    If FinishFindingPublicationPlan() = 0 Then _
        RecordAnalysisFailure "fb-linter: placement New publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .MessageText, "ptr", SEVERITY_WARNING
        End With
    Next FindingIndex
End Sub

#EndIf
' end of fb_linter_placement_new.bi
