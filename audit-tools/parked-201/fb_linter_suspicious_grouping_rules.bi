' Project: fb-linter
' File: fb_linter_suspicious_grouping_rules.bi
' Purpose: Review inconsistent identifiers in related built-in operations.
' Responsibilities: Original grouping, typed operand paths and atomic advice.
' This file intentionally does NOT prove intent, equal values or a safe rewrite.
'
' The pattern comes from Clippy's suspicious_operation_groupings. Canonical
' symbols replace spelling comparisons, and the complete operand structure
' must agree. Reference and shared storage can participate because this rule
' compares identities, not the stability of the values read from them.
#Ifndef FB_LINTER_SUSPICIOUS_GROUPING_RULES_BI
#Define FB_LINTER_SUSPICIOUS_GROUPING_RULES_BI

Type SuspiciousGroupingPath
    Shape As String
    Identifiers As String
    IdentifierCount As LongInt
End Type

Type SuspiciousGroupingContext
    OriginHeads(Any) As LongInt
    NextOrigins(Any) As LongInt
    Unevaluated(Any) As UByte
    SourceNodes(Any) As LongInt
    ArraySources(Any) As LongInt
    Paths(Any) As SuspiciousGroupingPath
    Complete(Any) As UByte
    FailureText As String
End Type

Declare Function SuspiciousGroupingSourcePath(ByVal ExpressionRow As LongInt, _
    ByRef GroupingContext As SuspiciousGroupingContext, ByRef Result As SuspiciousGroupingPath, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer

' -------------------------------------------------------------------------
' Original operand structure and canonical identifier order
' -------------------------------------------------------------------------

Private Function SuspiciousGroupingOriginal(ByVal ExpressionRow As LongInt, _
    ByRef GroupingContext As SuspiciousGroupingContext, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String Identity = Schema27Value(ExpressionRow, 1)
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
        ' A field's parser predecessor describes its containing member. It
        ' must not replace the final field, even when lowering merged nodes.
        If Schema27Find("EX", Identity) OrElse _
           Schema27Find("K", "expression", Identity, "bound-value-symbol") OrElse _
           Schema27Find("K", "expression", Identity, "array-subscript-rank") Then Return ExpressionRow
        Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1), PreviousId
        If ExpressionId < 1 OrElse ExpressionId > UBound(GroupingContext.OriginHeads) Then Return 0
        Dim As LongInt OriginRow = GroupingContext.OriginHeads(ExpressionId)
        Do While OriginRow > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
            OriginRow = GroupingContext.NextOrigins(OriginRow)
        Loop
        If PreviousId = 0 Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", LTrim(Str(PreviousId)))
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function SuspiciousGroupingStrip(ByVal ExpressionRow As LongInt, _
    ByRef GroupingContext As SuspiciousGroupingContext, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        ExpressionRow = SuspiciousGroupingOriginal(ExpressionRow, GroupingContext, WorkLeft)
        If ExpressionRow = 0 OrElse WorkLeft < 0 Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        Dim As String Form = Schema27Value(OperandRow, 2)
        If Form <> "group" AndAlso (Form <> "unary" OrElse _
           Schema20Choice(Schema27Value(OperandRow, 3), "|negate|unary-plus|not|") = 0) Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function SuspiciousGroupingSymbol(ByVal SymbolId As LongInt, _
    ByRef Result As SuspiciousGroupingPath) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .CanonicalId < 1 OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Return 0
        Result.Identifiers += LTrim(Str(.CanonicalId)) + Chr(9)
        Result.IdentifierCount += 1
    End With
    Return -1
End Function

Private Sub SuspiciousGroupingAppend(ByRef Result As SuspiciousGroupingPath, _
    ByRef Child As SuspiciousGroupingPath)
    Result.Shape += SelfAssignmentPart(Child.Shape)
    Result.Identifiers += Child.Identifiers
    Result.IdentifierCount += Child.IdentifierCount
End Sub

Private Function SuspiciousGroupingNativePath(ByVal NodeId As LongInt, _
    ByRef GroupingContext As SuspiciousGroupingContext, ByRef Result As SuspiciousGroupingPath, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If GroupingContext.ArraySources(NodeId) Then Return SuspiciousGroupingSourcePath( _
        GroupingContext.ArraySources(NodeId), GroupingContext, Result, WorkLeft, Depth + 1)
    Dim As SuspiciousGroupingPath LeftPart, RightPart
    With ContractNodes(NodeId)
        Result.Shape = SelfAssignmentType(.DataTypeId, .SubTypeId, _
            Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).ModuleOrdinal)
        Select Case .ClassId
        Case 17
            Result.Shape += ":variable:"
            Return SuspiciousGroupingSymbol(.SymbolId, Result)
        Case 16
            If Len(.ConstantKey) = 0 Then Return 0
            Result.Shape += ":literal:" + .ConstantKey
            Return -1
        Case 18
            GroupingContext.FailureText = "original indexed operand links are unavailable": Return 0
        Case 19
            If .SymbolId < 1 OrElse ContractSymbols(.SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
            Result.Shape += ":field:" + LTrim(Str(ContractSymbols(.SymbolId).OwnerId))
        Case 20, 6
            Result.Shape += ":storage:" + LTrim(Str(.ClassId))
        Case 3, 4
            If .OperatorOptionsKnown = 0 Then Return 0
            Result.Shape += ":operation:" + .OperatorText + ":" + LTrim(Str(.OperatorOptions))
        Case 5
            Result.Shape += ":conversion:"
        Case Else
            ' Calls and compiler scaffolding are not identifier-only paths.
            Return 0
        End Select
        If .LeftId = 0 OrElse SuspiciousGroupingNativePath(.LeftId, GroupingContext, LeftPart, WorkLeft, Depth + 1) = 0 Then Return 0
        SuspiciousGroupingAppend Result, LeftPart
        If .ClassId = 19 AndAlso SuspiciousGroupingSymbol(.SymbolId, Result) = 0 Then Return 0
        If .RightId Then
            If SuspiciousGroupingNativePath(.RightId, GroupingContext, RightPart, WorkLeft, Depth + 1) = 0 Then Return 0
            SuspiciousGroupingAppend Result, RightPart
        End If
    End With
    WorkLeft -= Len(Result.Shape) + Len(Result.Identifiers)
    Return (WorkLeft >= 0)
End Function

Private Function SuspiciousGroupingMemberPath(ByVal ExpressionRow As LongInt, _
    ByRef GroupingContext As SuspiciousGroupingContext, ByRef Result As SuspiciousGroupingPath, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer) As Integer
    Dim As LongInt Fields(0 To NUMERIC_SEMANTIC_DEPTH_LIMIT), FieldCount
    Dim As LongInt OriginalRow = ExpressionRow
    Do While ExpressionRow > 0 AndAlso Schema27Number(ExpressionRow, 8) = 19
        WorkLeft -= 1
        If WorkLeft < 0 OrElse FieldCount > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", _
            Schema27Value(ExpressionRow, 1), "bound-value-symbol"), 4)
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
           ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
        Fields(FieldCount) = SymbolId: FieldCount += 1
        Dim As LongInt PreviousId, OriginRow = GroupingContext.OriginHeads(Schema27Number(ExpressionRow, 1))
        Do While OriginRow > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
            OriginRow = GroupingContext.NextOrigins(OriginRow)
        Loop
        If PreviousId = 0 Then Exit Do
        Dim As LongInt PreviousRow = SuspiciousGroupingOriginal( _
            Schema27Find("E", LTrim(Str(PreviousId))), GroupingContext, WorkLeft)
        If PreviousRow = 0 OrElse Schema27Number(PreviousRow, 8) <> 19 Then Exit Do
        ExpressionRow = PreviousRow
    Loop
    Dim As LongInt NodeId = GroupingContext.SourceNodes(Schema27Number(OriginalRow, 1))
    If NodeId = 0 Then GroupingContext.FailureText = "original member operand links are unavailable": Return 0
    If ContractNodes(NodeId).ClassId <> 19 Then Return 0
    If SuspiciousGroupingNativePath(ContractNodes(NodeId).LeftId, GroupingContext, Result, WorkLeft, Depth + 1) = 0 Then Return 0
    ' The native field offset includes nested selections. Original field IDs
    ' retain each selection; byte offsets cannot stand in for those identities.
    For Slot As LongInt = FieldCount - 1 To 0 Step -1
        With ContractSymbols(Fields(Slot))
            Result.Shape = SelfAssignmentPart(Result.Shape) + ":field:" + _
                SelfAssignmentType(.DataTypeId, .SubTypeId, Schema27Rows(OriginalRow).ModuleOrdinal) + ":" + LTrim(Str(.OwnerId))
        End With
        If SuspiciousGroupingSymbol(Fields(Slot), Result) = 0 Then Return 0
    Next Slot
    Return -1
End Function

Private Function SuspiciousGroupingSourcePath(ByVal ExpressionRow As LongInt, _
    ByRef GroupingContext As SuspiciousGroupingContext, ByRef Result As SuspiciousGroupingPath, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = SuspiciousGroupingStrip(ExpressionRow, GroupingContext, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
    If GroupingContext.Complete(ExpressionId) Then Result = GroupingContext.Paths(ExpressionId): Return (Len(Result.Shape) > 0)
    Dim As String Identity = Schema27Value(ExpressionRow, 1)
    Dim As LongInt Operands = Schema27Find("EX", Identity), RankRow = Schema27Find("K", "expression", Identity, "array-subscript-rank")
    Dim As String Form = Schema27Value(Operands, 2)
    Dim As SuspiciousGroupingPath LeftPart, RightPart
    Dim As Integer Valid
    Result.Shape = SelfAssignmentType(Schema27Number(ExpressionRow, 12), Schema27Number(ExpressionRow, 14), Schema27Rows(ExpressionRow).ModuleOrdinal)
    If Form = "binary" OrElse Form = "cast" Then
        If SuspiciousGroupingSourcePath(Schema27Find("E", Schema27Value(Operands, 4)), GroupingContext, LeftPart, WorkLeft, Depth + 1) = 0 Then Return 0
        Result.Shape += ":" + Form + ":" + Schema27Value(Operands, 3)
        SuspiciousGroupingAppend Result, LeftPart
        If Form = "binary" Then
            If SuspiciousGroupingSourcePath(Schema27Find("E", Schema27Value(Operands, 5)), GroupingContext, RightPart, WorkLeft, Depth + 1) = 0 Then Return 0
            SuspiciousGroupingAppend Result, RightPart
        End If
        Valid = -1
    ElseIf RankRow Then
        Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", Identity, "array-storage-symbol"), 4)
        Dim As String Kind = Schema27Value(Schema27Find("K", "expression", Identity, "array-storage-kind"), 4)
        Result.Shape += ":array:" + Kind
        If Kind = "field" Then
            Dim As LongInt ReceiverId = Schema27Number(Schema27Find("K", "expression", Identity, "array-storage-receiver"), 4)
            If SuspiciousGroupingNativePath(ReceiverId, GroupingContext, LeftPart, WorkLeft, Depth + 1) = 0 Then Return 0
            SuspiciousGroupingAppend Result, LeftPart
        ElseIf Kind <> "variable" Then
            Return 0
        End If
        If SuspiciousGroupingSymbol(SymbolId, Result) = 0 Then Return 0
        Dim As LongInt RankCount = Schema27Number(RankRow, 4)
        If RankCount < 1 OrElse RankCount > WorkLeft Then WorkLeft = -1: Return 0
        Result.Shape += ":" + LTrim(Str(RankCount))
        For Ordinal As LongInt = 0 To RankCount - 1
            LeftPart.Shape = "": LeftPart.Identifiers = "": LeftPart.IdentifierCount = 0
            Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", Identity, _
                "array-subscript-index:" + LTrim(Str(Ordinal))), 4))
            If SuspiciousGroupingSourcePath(InputRow, GroupingContext, LeftPart, WorkLeft, Depth + 1) = 0 Then Return 0
            SuspiciousGroupingAppend Result, LeftPart
        Next Ordinal
        Valid = -1
    ElseIf Schema27Number(ExpressionRow, 8) = 19 Then
        Result.Shape = ""
        Valid = SuspiciousGroupingMemberPath(ExpressionRow, GroupingContext, Result, WorkLeft, Depth + 1)
    Else
        Dim As String AtomKind = NumericLiteralProperty(ExpressionRow, "constant-atom-kind")
        If AtomKind = "named-constant" Then
            Result.Shape += ":named-constant:"
            Valid = SuspiciousGroupingSymbol(ValLng(NumericLiteralProperty(ExpressionRow, "constant-symbol")), Result)
        Else
            Result.Shape = ""
            Valid = SuspiciousGroupingNativePath(GroupingContext.SourceNodes(ExpressionId), GroupingContext, Result, WorkLeft, Depth + 1)
        End If
    End If
    WorkLeft -= Len(Result.Shape) + Len(Result.Identifiers)
    If Valid = 0 OrElse WorkLeft < 0 Then Result.Shape = "": Result.Identifiers = "": Result.IdentifierCount = 0
    GroupingContext.Paths(ExpressionId) = Result: GroupingContext.Complete(ExpressionId) = 1
    Return (Len(Result.Shape) > 0)
End Function

' -------------------------------------------------------------------------
' Related binary operations and exceptional identifier positions
' -------------------------------------------------------------------------

Private Function SuspiciousGroupingCollect(ByVal ExpressionRow As LongInt, Nodes() As LongInt, _
    ByRef NodeCount As LongInt, ByRef GroupingContext As SuspiciousGroupingContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = SuspiciousGroupingStrip(ExpressionRow, GroupingContext, WorkLeft)
    Dim As LongInt Operands = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(Operands, 2) <> "binary" Then Return 0
    Dim As LongInt LeftRow = SuspiciousGroupingStrip(Schema27Find("E", Schema27Value(Operands, 4)), GroupingContext, WorkLeft)
    Dim As LongInt RightRow = SuspiciousGroupingStrip(Schema27Find("E", Schema27Value(Operands, 5)), GroupingContext, WorkLeft)
    If Schema27Value(Schema27Find("EX", Schema27Value(LeftRow, 1)), 2) <> "binary" OrElse _
       Schema27Value(Schema27Find("EX", Schema27Value(RightRow, 1)), 2) <> "binary" Then Return 0
    For Side As Integer = 0 To 1
        Dim As LongInt ChildRow = IIf(Side = 0, LeftRow, RightRow)
        If SuspiciousGroupingCollect(ChildRow, Nodes(), NodeCount, GroupingContext, WorkLeft, Depth + 1) = 0 Then
            If WorkLeft < 0 Then Return 0
            If NodeCount >= UBound(Nodes) Then ReDim Preserve Nodes(0 To UBound(Nodes) * 2 + 1)
            NodeCount += 1: Nodes(NodeCount) = ChildRow
        End If
    Next Side
    Return -1
End Function

Private Sub SuspiciousGroupingInspect(Nodes() As LongInt, ByVal NodeCount As LongInt, _
    ByRef FilterOperation As String, ByRef GroupingContext As SuspiciousGroupingContext, Pending() As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt Count, Singles, ExpectedPosition = -1, SameRow, DoubleRow, DoubleCount, FirstPosition, SecondPosition
    For Slot As LongInt = 1 To NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        Dim As LongInt ExpressionRow = Nodes(Slot), ExpressionId = Schema27Number(ExpressionRow, 1)
        Dim As LongInt Operands = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        Dim As String OperationText = Schema27Value(Operands, 3)
        If Len(FilterOperation) AndAlso OperationText <> FilterOperation Then Continue For
        Count += 1
        If GroupingContext.Unevaluated(ExpressionId) OrElse Schema27Find("MR", "expression", Schema27Value(ExpressionRow, 1), "operator") Then Exit Sub
        Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(Operands, 4)), RightRow = Schema27Find("E", Schema27Value(Operands, 5))
        Dim As LongInt SelectedLeft = Schema27Find("E", NumericLiteralProperty(ExpressionRow, "numeric-selected-left-expression"))
        Dim As LongInt SelectedRight = Schema27Find("E", NumericLiteralProperty(ExpressionRow, "numeric-selected-right-expression"))
        Dim As ConversionNumericType LeftType, RightType
        If ConversionExpressionType(SelectedLeft, LeftType) = 0 OrElse ConversionExpressionType(SelectedRight, RightType) = 0 Then Exit Sub
        If Schema27Value(SelectedLeft, 12) <> Schema27Value(SelectedRight, 12) OrElse _
           Schema27Value(SelectedLeft, 14) <> Schema27Value(SelectedRight, 14) Then Exit Sub
        Dim As SuspiciousGroupingPath LeftPath, RightPath
        If SuspiciousGroupingSourcePath(LeftRow, GroupingContext, LeftPath, WorkLeft) = 0 OrElse _
           SuspiciousGroupingSourcePath(RightRow, GroupingContext, RightPath, WorkLeft) = 0 Then Exit Sub
        If LeftPath.Shape <> RightPath.Shape OrElse LeftPath.IdentifierCount <> RightPath.IdentifierCount OrElse _
           LeftPath.IdentifierCount = 0 Then Exit Sub
        Dim As LongInt Differences, Position1, Position2
        For Position As LongInt = 0 To LeftPath.IdentifierCount - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
            If FblintTsvField(LeftPath.Identifiers, Position) <> FblintTsvField(RightPath.Identifiers, Position) Then
                Differences += 1
                If Differences = 1 Then Position1 = Position
                If Differences = 2 Then Position2 = Position
                If Differences > 2 Then Exit Sub
            End If
        Next Position
        Select Case Differences
        Case 0
            ' The dedicated equal/repeated-operand rules own these operations.
            If Schema20Choice(OperationText, "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|subtract|divide|integer-divide|modulo|and|or|xor|logical-and|logical-or|") Then Exit Sub
            SameRow = ExpressionRow
        Case 1
            Singles += 1
            If ExpectedPosition >= 0 AndAlso ExpectedPosition <> Position1 Then Exit Sub
            ExpectedPosition = Position1
        Case 2
            DoubleCount += 1: DoubleRow = ExpressionRow: FirstPosition = Position1: SecondPosition = Position2
        End Select
    Next Slot
    If Count < 2 OrElse Singles = 0 Then Exit Sub
    Dim As LongInt FindingRow
    If SameRow AndAlso DoubleCount = 0 Then
        FindingRow = SameRow
    ElseIf SameRow = 0 AndAlso DoubleCount = 1 AndAlso Singles = Count - 1 AndAlso _
           (ExpectedPosition = FirstPosition OrElse ExpectedPosition = SecondPosition) Then
        FindingRow = DoubleRow
    End If
    If FindingRow Then Pending(Schema27Number(FindingRow, 1)) = FindingRow
End Sub

Private Sub SuspiciousGroupingCheckGroup(Nodes() As LongInt, ByVal NodeCount As LongInt, _
    ByRef GroupingContext As SuspiciousGroupingContext, Pending() As LongInt, ByRef WorkLeft As LongInt)
    Dim As String FilterOperation, SeenOperations = "|"
    SuspiciousGroupingInspect Nodes(), NodeCount, FilterOperation, GroupingContext, Pending(), WorkLeft
    For Slot As LongInt = 1 To NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        FilterOperation = Schema27Value(Schema27Find("EX", Schema27Value(Nodes(Slot), 1)), 3)
        If InStr(SeenOperations, "|" + FilterOperation + "|") Then Continue For
        SeenOperations += FilterOperation + "|"
        SuspiciousGroupingInspect Nodes(), NodeCount, FilterOperation, GroupingContext, Pending(), WorkLeft
    Next Slot
End Sub

' -------------------------------------------------------------------------
' One model-owned pass; validate every site before publishing any finding
' -------------------------------------------------------------------------

Sub RunSuspiciousGroupingChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-NUM-050", "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If NumericPolicyCapabilities(RootPath) = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Capabilities(0 To 2) = {"selected-numeric-operands", "array-subscript-inputs", "if-condition-inputs"}
        For Slot As Integer = 0 To UBound(Capabilities)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(Slot)), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: suspicious grouping operands are unavailable for " + RootPath
                Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT, MaxExpressionId
    Dim As SuspiciousGroupingContext GroupingContext
    ExpressionProvenanceIndex MaxExpressionId, GroupingContext.Unevaluated(), GroupingContext.OriginHeads(), GroupingContext.NextOrigins(), WorkLeft
    ReDim GroupingContext.SourceNodes(0 To MaxExpressionId): ReDim GroupingContext.Paths(0 To MaxExpressionId)
    ReDim GroupingContext.Complete(0 To MaxExpressionId): ReDim GroupingContext.ArraySources(0 To UBound(ContractNodes))
    Dim As LongInt Pending(0 To MaxExpressionId), Nodes(0 To 15), RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2), ExpressionId = Schema27Number(RowIndex, 4)
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            With ContractNodes(NodeId)
                If .ClassId = Schema27Number(ExpressionRow, 8) AndAlso .SymbolId = Schema27Number(ExpressionRow, 13) Then
                    GroupingContext.SourceNodes(ExpressionId) = NodeId
                    If .ClassId = 18 AndAlso Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "array-subscript-rank") Then _
                        GroupingContext.ArraySources(NodeId) = ExpressionRow
                End If
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "binary" Then
            Dim As LongInt NodeCount
            If SuspiciousGroupingCollect(Schema27Find("E", Schema27Value(RowIndex, 1)), Nodes(), NodeCount, GroupingContext, WorkLeft) Then _
                SuspiciousGroupingCheckGroup Nodes(), NodeCount, GroupingContext, Pending(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' The upstream block visitor also combines direct IF conditions. Preserve
    ' compiler block ownership rather than associating nearby source lines.
    Dim As IfConditionInput Conditions()
    Dim As LongInt ConditionCount, ConditionHeads(0 To Schema27RowCount), NextConditions()
    If IndexIfConditionInputs(Conditions(), ConditionCount) = 0 Then GroupingContext.FailureText = "original IF grouping inputs are unavailable"
    ReDim NextConditions(0 To ConditionCount)
    For Slot As LongInt = ConditionCount To 1 Step -1
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt StatementRow = Conditions(Slot).StatementRow
        If Schema27Number(StatementRow, 9) <> SCHEMA27_IF_CONDITION_TOKEN Then Continue For
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
        If BlockRow = 0 Then BlockRow = Schema27Find("S", Schema27Value(StatementRow, 4))
        If BlockRow = 0 Then GroupingContext.FailureText = "IF grouping block ownership is unavailable": Exit For
        NextConditions(Slot) = ConditionHeads(BlockRow): ConditionHeads(BlockRow) = Slot
    Next Slot
    For BlockRow As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If ConditionHeads(BlockRow) = 0 Then Continue For
        Dim As LongInt Slot = ConditionHeads(BlockRow), NodeCount
        Do While Slot > 0 AndAlso WorkLeft >= 0
            SuspiciousGroupingCollect Conditions(Slot).ExpressionRow, Nodes(), NodeCount, GroupingContext, WorkLeft
            Slot = NextConditions(Slot)
        Loop
        SuspiciousGroupingCheckGroup Nodes(), NodeCount, GroupingContext, Pending(), WorkLeft
    Next BlockRow
    If WorkLeft < 0 Then GroupingContext.FailureText = "suspicious grouping work budget exceeded"
    If Len(GroupingContext.FailureText) Then
        Dim As String FailureMessage = "fb-linter: " + GroupingContext.FailureText + " for " + RootPath
        RecordAnalysisFailure FailureMessage
        Exit Sub
    End If
    Dim As NumericPolicyFindingSite Sites()
    Dim As LongInt SiteCount, SiteSlots(0 To MaxExpressionId)
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Pending(ExpressionId) Then SiteCount += 1
    Next ExpressionId
    ReDim Sites(0 To SiteCount)
    Dim As LongInt SiteSlot
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Pending(ExpressionId) = 0 Then Continue For
        SiteSlot += 1: SiteSlots(ExpressionId) = SiteSlot
        If NumericPolicyOriginalSite(Pending(ExpressionId), Sites(SiteSlot)) = 0 Then
            RecordAnalysisFailure "fb-linter: suspicious grouping reporting origin is unavailable for " + RootPath: Exit Sub
        End If
    Next ExpressionId
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Pending(ExpressionId) Then NumericPolicyReport ExpressionId, "FBL-NUM-050", _
            "related built-in operations use inconsistent operand identities; review the exceptional pair for a copy/paste mistake. Preserve operand order and evaluation; no replacement is inferred.", SiteSlots(), Sites()
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_suspicious_grouping_rules.bi
