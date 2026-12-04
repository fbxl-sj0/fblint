' Project: fb-linter
' File: fb_linter_repeated_value_keys.bi
' Purpose: Compare original pure values using selected types and storage owners.
' Responsibilities: Canonical operations, immutable constants and bounded native paths.
' This file intentionally does NOT prove a constant result or remove evaluations.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_REPEATED_VALUE_KEYS_BI
#Define FB_LINTER_REPEATED_VALUE_KEYS_BI

Type RepeatedValueContext
    SourceNodes(Any) As LongInt
    ArraySources(Any) As LongInt
    Calls(Any) As LongInt
    ManagedStrings(Any) As UByte
    OriginHeads(Any) As LongInt
    NextOrigins(Any) As LongInt
    Unevaluated(Any) As UByte
    Keys(Any) As String
    NamedConstants(Any) As UByte
    Complete(Any) As UByte
    StorageOriginsComplete As Integer
End Type

Declare Function RepeatedSourceKey(ByVal ExpressionRow As LongInt, ByRef Context As RepeatedValueContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As String

' -------------------------------------------------------------------------
' Actual native storage paths for source fields and indexed reads
' -------------------------------------------------------------------------

Private Function RepeatedNativeKey(ByVal NodeId As LongInt, ByRef Context As RepeatedValueContext, _
    ByRef WorkLeft As LongInt, ByRef NamedConstants As UByte, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    If Context.ArraySources(NodeId) > 0 Then
        ' The native index contains scaled offsets and can erase named indices.
        ' Its validated source link retains the original subscript identities.
        Dim As LongInt ArrayRow = Context.ArraySources(NodeId)
        Dim As String Result = RepeatedSourceKey(ArrayRow, Context, WorkLeft, Depth + 1)
        NamedConstants Or= Context.NamedConstants(ArrayRow)
        Return Result
    End If
    With ContractNodes(NodeId)
        Dim As String Prefix = SelfAssignmentType(.DataTypeId, .SubTypeId, Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).ModuleOrdinal)
        Prefix += ":" + LTrim(Str(.ClassId)) + ":"
        If .ClassId = 16 Then
            If Len(.ConstantKey) Then Return Prefix + .ConstantKey
            Return ""
        End If
        Dim As LongInt SymbolId = .SymbolId
        Dim As String SymbolKey
        If SymbolId Then
            If SymbolId > UBound(ContractSymbols) OrElse ContractSymbols(SymbolId).CanonicalId < 1 Then Return ""
            SymbolKey = LTrim(Str(ContractSymbols(SymbolId).CanonicalId))
        End If
        Select Case .ClassId
        Case 17
            If SymbolId < 1 Then Return ""
            If (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Return ""
            If BooleanPredicateStableSymbol(SymbolId) = 0 Then
                If (ContractSymbols(SymbolId).Attributes And COMPARISON_PAIR_LITERAL_ATTRIB) = 0 AndAlso _
                   Context.ManagedStrings(SymbolId) = 0 Then Return ""
            End If
            Return Prefix + SymbolKey + ":" + LTrim(Str(.ByteOffset))
        Case 19
            If SymbolId < 1 OrElse ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return ""
        Case 18
            If BooleanPredicateStableSymbol(SymbolId) = 0 Then Return ""
            If (ContractSymbols(SymbolId).DataTypeId And &H1E0) Then Return ""
            ' Stable array reads need the original index link consumed above.
            ' A lowered offset alone cannot preserve a named index's intent.
            Context.StorageOriginsComplete = 0
            Return ""
        Case 3, 4
            If .OperatorOptionsKnown = 0 Then Return ""
            Prefix += SelfAssignmentPart(.OperatorText) + LTrim(Str(.OperatorOptions)) + ":"
        Case 5
            For Ordinal As Integer = 0 To 2
                Dim As String PropertyName = IIf(Ordinal = 0, "conversion", IIf(Ordinal = 1, "float-narrowing", "const-conversion"))
                Dim As LongInt PropertyRow = Schema27Find("K", "node", LTrim(Str(NodeId)), PropertyName)
                If PropertyRow = 0 Then Return ""
                Prefix += SelfAssignmentPart(Schema27Value(PropertyRow, 4))
            Next Ordinal
        Case 6
        Case Else
            ' Explicit pointees, calls and compiler scaffolding have no owned
            ' repeated-read proof. FIELD retains the actual receiver below it.
            Return ""
        End Select
        Dim As String LeftPart, RightPart
        If .LeftId Then
            LeftPart = RepeatedNativeKey(.LeftId, Context, WorkLeft, NamedConstants, Depth + 1)
            If Len(LeftPart) = 0 Then Return ""
        End If
        If .RightId Then
            RightPart = RepeatedNativeKey(.RightId, Context, WorkLeft, NamedConstants, Depth + 1)
            If Len(RightPart) = 0 Then Return ""
        End If
        Prefix += SymbolKey + ":" + LTrim(Str(.ByteOffset)) + ":" + _
            SelfAssignmentPart(LeftPart) + SelfAssignmentPart(RightPart)
        WorkLeft -= Len(Prefix)
        Return Prefix
    End With
End Function

Private Sub RepeatedValueIndex(ByRef Context As RepeatedValueContext, ByRef WorkLeft As LongInt)
    Context.StorageOriginsComplete = -1
    Dim As LongInt MaxExpressionId
    ExpressionProvenanceIndex MaxExpressionId, Context.Unevaluated(), Context.OriginHeads(), Context.NextOrigins(), WorkLeft
    ReDim Context.SourceNodes(0 To Schema27RowCount): ReDim Context.Calls(0 To Schema27RowCount)
    ReDim Context.ArraySources(0 To UBound(ContractNodes))
    ReDim Context.Keys(0 To Schema27RowCount): ReDim Context.NamedConstants(0 To Schema27RowCount)
    ReDim Context.Complete(0 To Schema27RowCount): ReDim Context.ManagedStrings(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("G")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt VariableId = Schema27Number(RowIndex, 7)
        If VariableId > 0 AndAlso VariableId <= UBound(Context.ManagedStrings) AndAlso _
           Schema27Value(RowIndex, 4) = "byval" AndAlso ContractSymbols(VariableId).DataTypeId = 17 Then Context.ManagedStrings(VariableId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2), ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso ExpressionRow > 0 Then
                With ContractNodes(NodeId)
                    If .ClassId = 18 AndAlso Schema27Number(ExpressionRow, 8) = 18 AndAlso _
                       .SymbolId = Schema27Number(ExpressionRow, 13) AndAlso _
                       Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "array-subscript-rank") > 0 Then _
                        Context.ArraySources(NodeId) = ExpressionRow
                    If .ClassId = Schema27Number(ExpressionRow, 8) AndAlso .SymbolId = Schema27Number(ExpressionRow, 13) Then
                        Context.SourceNodes(ExpressionRow) = NodeId
                        If .ClassId = 9 Then Context.Calls(ExpressionRow) = NodeId
                    End If
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' -------------------------------------------------------------------------
' Parser relationships retain intent through folding and selected conversions
' -------------------------------------------------------------------------

Private Function RepeatedLiteralKey(ByVal ExpressionRow As LongInt) As String
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    If ValueRow = 0 Then Return ""
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then
        Return "integer:" + LTrim(Str(NegativeValue)) + ":" + LTrim(Str(Magnitude))
    End If
    Return Schema27Value(ValueRow, 3) + ":" + Schema27Value(ValueRow, 4)
End Function

Private Function RepeatedSourceKey(ByVal ExpressionRow As LongInt, ByRef Context As RepeatedValueContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    Dim As LongInt OriginalRow = ExpressionRow
    ' Member-selection provenance points to an earlier containing field. The
    ' final member still owns its field symbol and native offset after lowering.
    Dim As LongInt OriginalIif = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs")
    If OriginalIif = 0 AndAlso (Schema27Number(ExpressionRow, 8) <> 19 OrElse _
       Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "bound-value-symbol") = 0) Then _
        ExpressionRow = ExpressionParsedResult(ExpressionRow, Context.OriginHeads(), Context.NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return ""
    If Context.Complete(ExpressionRow) Then
        Context.NamedConstants(OriginalRow) = Context.NamedConstants(ExpressionRow)
        Return Context.Keys(ExpressionRow)
    End If
    Dim As String Identity = Schema27Value(ExpressionRow, 1)
    Dim As String Prefix = SelfAssignmentType(Schema27Number(ExpressionRow, 12), Schema27Number(ExpressionRow, 14), Schema27Rows(ExpressionRow).ModuleOrdinal)
    Dim As String Result, LeftPart, RightPart
    Dim As LongInt Operands = Schema27Find("EX", Identity), LeftRow, RightRow
    Dim As String Form = Schema27Value(Operands, 2), OperationText = Schema27Value(Operands, 3)
    Select Case Form
    Case "group"
        LeftRow = Schema27Find("E", Schema27Value(Operands, 4))
        Result = RepeatedSourceKey(LeftRow, Context, WorkLeft, Depth + 1)
        Context.NamedConstants(ExpressionRow) = Context.NamedConstants(LeftRow)
    Case "binary", "unary", "cast"
        ' A prefix can read storage through a pointer. Only value operations
        ' inherit a stable operand's purity; dereferences retain alias effects.
        If Form = "unary" AndAlso Not Schema20Choice(OperationText, "|negate|unary-plus|not|") Then Return ""
        LeftRow = Schema27Find("E", Schema27Value(Operands, 4))
        LeftPart = RepeatedSourceKey(LeftRow, Context, WorkLeft, Depth + 1)
        If Form = "binary" Then
            RightRow = Schema27Find("E", Schema27Value(Operands, 5))
            RightPart = RepeatedSourceKey(RightRow, Context, WorkLeft, Depth + 1)
        End If
        Context.NamedConstants(ExpressionRow) = Context.NamedConstants(LeftRow) Or Context.NamedConstants(RightRow)
        If Len(LeftPart) AndAlso (Form <> "binary" OrElse Len(RightPart)) Then
            If Form = "binary" Then
                If OperationText = "greater-than" OrElse OperationText = "greater-or-equal" Then
                    OperationText = NumericReverseComparison(OperationText): Swap LeftPart, RightPart
                Else
                    Dim As ConversionNumericType PrimitiveType
                    Dim As Integer Commutative = Schema20Choice(OperationText, "|logical-and|logical-or|equal|not-equal|")
                    If NumericComparisonType(ExpressionRow, PrimitiveType) AndAlso _
                       Schema20Choice(OperationText, "|add|multiply|and|or|xor|") Then Commutative = -1
                    If Commutative AndAlso LeftPart > RightPart Then Swap LeftPart, RightPart
                End If
            End If
            Result = Prefix + ":" + Form + ":" + OperationText + ":" + SelfAssignmentPart(LeftPart) + SelfAssignmentPart(RightPart)
            If Context.NamedConstants(ExpressionRow) = 0 Then
                Dim As String LiteralPart = RepeatedLiteralKey(ExpressionRow)
                If Len(LiteralPart) Then Result = Prefix + ":literal:" + LiteralPart
            End If
        End If
    Case Else
        Dim As LongInt RankRow = Schema27Find("K", "expression", Identity, "array-subscript-rank")
        Dim As LongInt IifRow = Schema27Find("K", "expression", Identity, "original-iif-inputs")
        If IifRow > 0 Then
            ' All three parser inputs retain their order. Proving every input
            ' pure preserves lazy evaluation without executing either arm.
            Dim As String Payload = Schema27Value(IifRow, 4)
            Result = Prefix + ":iif:"
            For Ordinal As Integer = 0 To 2
                LeftRow = Schema27Find("E", FblintTsvField(Payload, Ordinal))
                LeftPart = RepeatedSourceKey(LeftRow, Context, WorkLeft, Depth + 1)
                Context.NamedConstants(ExpressionRow) Or= Context.NamedConstants(LeftRow)
                If Len(LeftPart) = 0 Then Result = "": Exit For
                Result += SelfAssignmentPart(LeftPart)
            Next Ordinal
        ElseIf RankRow > 0 Then
            Dim As String StorageKind = Schema27Value(Schema27Find("K", "expression", Identity, "array-storage-kind"), 4)
            Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", Identity, "array-storage-symbol"), 4)
            Dim As LongInt ReceiverId = Schema27Number(Schema27Find("K", "expression", Identity, "array-storage-receiver"), 4)
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
                If StorageKind = "variable" AndAlso BooleanPredicateStableSymbol(SymbolId) Then
                    Result = Prefix + ":array:" + LTrim(Str(ContractSymbols(SymbolId).CanonicalId))
                ElseIf StorageKind = "field" AndAlso ReceiverId > 0 Then
                    ' The receiver is a native address snapshot, not an E ID.
                    LeftPart = RepeatedNativeKey(ReceiverId, Context, WorkLeft, Context.NamedConstants(ExpressionRow), Depth + 1)
                    If Len(LeftPart) Then Result = Prefix + ":array-field:" + LTrim(Str(ContractSymbols(SymbolId).CanonicalId)) + SelfAssignmentPart(LeftPart)
                End If
            End If
            Dim As LongInt RankCount = Schema27Number(RankRow, 4)
            If RankCount < 1 OrElse RankCount > WorkLeft Then WorkLeft = -1: Return ""
            If Len(Result) Then
                For Ordinal As LongInt = 0 To RankCount - 1
                    LeftRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", Identity, "array-subscript-index:" + LTrim(Str(Ordinal))), 4))
                    LeftPart = RepeatedSourceKey(LeftRow, Context, WorkLeft, Depth + 1)
                    If Len(LeftPart) = 0 Then Result = "": Exit For
                    Context.NamedConstants(ExpressionRow) Or= Context.NamedConstants(LeftRow)
                    If Context.NamedConstants(LeftRow) = 0 Then
                        Dim As LongInt SelectedRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", Identity, "array-subscript-selected-index:" + LTrim(Str(Ordinal))), 4))
                        Dim As String LiteralPart = RepeatedLiteralKey(SelectedRow)
                        If Len(LiteralPart) Then LeftPart = SelfAssignmentType(Schema27Number(SelectedRow, 12), Schema27Number(SelectedRow, 14), Schema27Rows(ExpressionRow).ModuleOrdinal) + ":literal:" + LiteralPart
                    End If
                    Result += SelfAssignmentPart(LeftPart)
                Next Ordinal
            End If
        ElseIf Schema27Value(Schema27Find("K", "expression", Identity, "constant-atom-kind"), 4) = "named-constant" Then
            Context.NamedConstants(ExpressionRow) = 1
            Result = Prefix + ":constant:" + Schema27Value(Schema27Find("K", "expression", Identity, "constant-symbol"), 4)
        Else
            Dim As String LiteralPart = RepeatedLiteralKey(ExpressionRow)
            Dim As LongInt QueryRow = Schema27Find("K", "expression", Identity, "size-query-operand")
            Dim As LongInt FormatRow = Schema27Find("K", "expression", Identity, "string-intrinsic-kind")
            If QueryRow > 0 Then
                LeftRow = Schema27Find("E", Schema27Value(QueryRow, 4))
                LeftPart = RepeatedSourceKey(LeftRow, Context, WorkLeft, Depth + 1)
                Context.NamedConstants(ExpressionRow) = Context.NamedConstants(LeftRow)
                If Len(LeftPart) AndAlso Len(LiteralPart) Then Result = Prefix + ":query:" + _
                    Schema27Value(Schema27Find("K", "expression", Identity, "size-query-kind"), 4) + SelfAssignmentPart(LeftPart)
            ElseIf Schema20Choice(Schema27Value(FormatRow, 4), "|str|str-qb|wstr|") Then
                LeftRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", Identity, "string-intrinsic-argument-1"), 4))
                LeftPart = RepeatedSourceKey(LeftRow, Context, WorkLeft, Depth + 1)
                Context.NamedConstants(ExpressionRow) = Context.NamedConstants(LeftRow)
                If Len(LeftPart) AndAlso Len(LiteralPart) Then Result = Prefix + ":" + Schema27Value(FormatRow, 4) + ":" + SelfAssignmentPart(LeftPart)
            ElseIf Len(LiteralPart) Then
                Result = Prefix + ":literal:" + LiteralPart
            End If
            If Len(Result) = 0 Then Result = SelfComparisonRuntimeKey(ExpressionRow, Context.Calls(), Context.ManagedStrings(), Context.OriginHeads(), Context.NextOrigins(), WorkLeft)
            If Len(Result) = 0 Then Result = RepeatedNativeKey(Context.SourceNodes(ExpressionRow), Context, WorkLeft, Context.NamedConstants(ExpressionRow), Depth + 1)
        End If
    End Select
    WorkLeft -= Len(Result)
    Context.Complete(ExpressionRow) = 1: Context.Keys(ExpressionRow) = Result
    Context.NamedConstants(OriginalRow) = Context.NamedConstants(ExpressionRow)
    Return Result
End Function

Private Function RepeatedPair(ByVal ExpressionRow As LongInt, ByRef Context As RepeatedValueContext, _
    ByRef Floating As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Operands = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(Operands, 2) <> "binary" OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As ConversionNumericType LeftType, RightType
    Dim As LongInt SelectedLeft = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), 0)
    Dim As LongInt SelectedRight = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), -1)
    Dim As String Domain
    If NumericComparisonType(SelectedLeft, LeftType) AndAlso NumericComparisonType(SelectedRight, RightType) Then
        If LeftType.BitWidth <> RightType.BitWidth OrElse LeftType.IsSigned <> RightType.IsSigned OrElse _
           LeftType.IsFloating <> RightType.IsFloating OrElse LeftType.IsBoolean <> RightType.IsBoolean Then Return 0
        Floating = LeftType.IsFloating
        Domain = "numeric"
    ElseIf BooleanPredicateComparison(ExpressionRow) Then
        Domain = ComparisonPairDomain(ExpressionRow, Floating)
    End If
    If Len(Domain) = 0 Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(Operands, 4)), RightRow = Schema27Find("E", Schema27Value(Operands, 5))
    Dim As String LeftPart = RepeatedSourceKey(LeftRow, Context, WorkLeft)
    Dim As String RightPart = RepeatedSourceKey(RightRow, Context, WorkLeft)
    If Len(LeftPart) = 0 OrElse Len(RightPart) = 0 Then Return 0
    ' Selected constants include the actual promotion. Preserve named subjects
    ' and require pure original keys before accepting a compiler-folded value.
    If Context.NamedConstants(LeftRow) = 0 AndAlso Context.NamedConstants(RightRow) = 0 AndAlso Len(Domain) Then
        Dim As String LeftLiteral = RepeatedLiteralKey(SelectedLeft), RightLiteral = RepeatedLiteralKey(SelectedRight)
        If Len(LeftLiteral) AndAlso Len(RightLiteral) Then Return LeftLiteral = RightLiteral
    End If
    Return LeftPart = RightPart
End Function

' Called before the existing self-comparison pass publishes its staged array.
' Compound equivalence extends that one diagnostic rather than emitting a
' second warning for comparisons already proved by the original storage pass.
Sub ExtendSelfComparisonProofs(Pending() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String)
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If IifExpressionInputsAvailable(ModuleOrdinal) = 0 Then
            FailureText = "original conditional inputs are unavailable": Exit Sub
        End If
    Next ModuleOrdinal
    Dim As RepeatedValueContext Context
    RepeatedValueIndex Context, WorkLeft
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
        If ExpressionRow > 0 AndAlso BooleanPredicateComparison(ExpressionRow) Then
            If Context.Unevaluated(Schema27Number(ExpressionRow, 1)) = 0 Then
                Dim As Integer Floating
                If RepeatedPair(ExpressionRow, Context, Floating, WorkLeft) Then
                    Pending(ExpressionRow) = IIf(Floating, 2, 1)
                ElseIf Pending(ExpressionRow) <> 0 Then
                    ' Earlier comparison forests can fold the index of a field
                    ' receiver. Preserve the parser's named index distinction.
                    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(RowIndex, 5))
                    If Context.NamedConstants(LeftRow) Or Context.NamedConstants(RightRow) Then Pending(ExpressionRow) = 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Context.StorageOriginsComplete = 0 Then FailureText = "original indexed storage links are unavailable"
    If WorkLeft < 0 Then FailureText = "repeated comparison work budget exceeded"
End Sub

Sub CollectRepeatedOperationSites(Pending() As UByte, Sites() As RepeatedOperationSite, _
    ByRef SiteCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String)
    SiteCount = 0
    For ExpressionRow As LongInt = 1 To UBound(Pending)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "repeated operation site budget exceeded": Exit Sub
        If Pending(ExpressionRow) Then SiteCount += 1
    Next ExpressionRow
    ' Allocate only proved sites, rather than one string record per model row.
    ReDim Sites(0 To SiteCount)
    Dim As LongInt Slot
    For ExpressionRow As LongInt = 1 To UBound(Pending)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "repeated operation site budget exceeded": Exit Sub
        If Pending(ExpressionRow) = 0 Then Continue For
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
            FailureText = "repeated operation reporting origin is unavailable": Exit Sub
        End If
        If Origin.LineNumber < 1 OrElse Origin.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           Origin.ColumnNumber < 1 OrElse Origin.ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "repeated operation reporting origin exceeds position bounds": Exit Sub
        End If
        Slot += 1
        With Sites(Slot)
            .ExpressionRow = ExpressionRow
            .Path = Origin.Path
            .LineNumber = CInt(Origin.LineNumber)
            .ColumnNumber = CInt(Origin.ColumnNumber)
        End With
    Next ExpressionRow
End Sub

#EndIf
' end of fb_linter_repeated_value_keys.bi
