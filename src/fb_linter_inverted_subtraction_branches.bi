' Project: fb-linter numeric policies
' File: fb_linter_inverted_subtraction_branches.bi
' Purpose: Supply actual If result pairs to the inverted subtraction proof.
' Responsibilities: Arm ownership, selected stores, returns and physical sites.
' This file intentionally does NOT infer branch contents from source text.
#Ifndef FB_LINTER_INVERTED_SUBTRACTION_BRANCHES_BI
#Define FB_LINTER_INVERTED_SUBTRACTION_BRANCHES_BI

' BodyFirst names the last executable statement in an arm. A lexical
' Scope also contributes its opening statement to the shared body count.
' Follow only compiler-owned scope parents, and require exactly one leaf plus
' those openings; other statements, labels and declarations remain barriers.
Private Function InvertedSingleArm(ByVal BodySlot As LongInt, _
    Bodies() As EmptyControlBody, BodyStatements() As LongInt, BodyFirst() As LongInt, _
    Statements() As ConditionalBranchStatement, ByRef WorkLeft As LongInt) As LongInt
    If BodySlot < 1 OrElse BodySlot > UBound(Bodies) Then Return 0
    Dim As LongInt Slot = BodyFirst(BodySlot)
    If Slot < 1 OrElse Slot > UBound(Statements) Then Return 0
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(Statements(Slot).RowIndex, 3))
    Dim As LongInt ScopeCount
    Do While BlockRow > 0 AndAlso BlockRow <> Bodies(BodySlot).BlockRow
        WorkLeft -= 1
        ScopeCount += 1
        If WorkLeft < 0 OrElse ScopeCount > CONDITIONAL_TARGET_DEPTH_LIMIT Then Return 0
        If Schema27Value(BlockRow, 5) <> "scope" Then Return 0
        Dim As LongInt ScopeHeader = Schema27Find("ST", Schema27Value(BlockRow, 3))
        Dim As LongInt ScopeEnd = Schema27Find("BEND", Schema27Value(BlockRow, 1))
        If ScopeHeader = 0 OrElse ScopeEnd = 0 OrElse _
           Schema27Rows(ScopeHeader).WorkOrdinal <> BodySlot Then Return 0
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Loop
    If BlockRow <> Bodies(BodySlot).BlockRow OrElse _
       BodyStatements(BodySlot) <> ScopeCount + 1 Then Return 0
    Return Slot
End Function

Function CollectInvertedSubtractionBranches(ByRef RootPath As String, _
    SourceStatements() As BooleanReplayStatement, Statements() As ConditionalBranchStatement, _
    Bodies() As EmptyControlBody, ByVal BodyCount As LongInt, BodyStatements() As LongInt, _
    BodyFirst() As LongInt, FollowingBodies() As LongInt, Findings() As CompilerBooleanFinding, _
    ByRef FindingCount As LongInt, ByVal IsReplay As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If CompilerInvertedSubtractionEnabled() = 0 Then Return -1
    Dim As ConditionalBranchStatement Results()
    ReDim Results(LBound(Statements) To UBound(Statements))
    For Slot As LongInt = LBound(Statements) To UBound(Statements): Results(Slot) = Statements(Slot): Next Slot
    Dim As ConditionalBranchNode Nodes()
    If IndexConditionalBranchNodes(Nodes(), Results(), WorkLeft, FailureText, -1) = 0 Then Return 0
    Dim As LongInt ResultRows()
    ReDim ResultRows(0 To Schema27RowCount)
    Dim As LongInt PropertyRow = Schema27First("K")
    Do While PropertyRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "inverted subtraction result budget exceeded": Return 0
        If Left(Schema27Value(PropertyRow, 3), Len(RESULT_INPUT_PREFIX)) = RESULT_INPUT_PREFIX Then
            Dim As FunctionResultInput ResultInput
            If ReadFunctionResultInput(PropertyRow, ResultInput, WorkLeft) = 0 OrElse _
               ResultRows(ResultInput.StatementRow) <> 0 Then FailureText = "inverted subtraction result input is invalid": Return 0
            ResultRows(ResultInput.StatementRow) = PropertyRow
        End If
        PropertyRow = Schema27Rows(PropertyRow).NextTag
    Loop
    ' A return conversion can own the statement after the written arithmetic.
    ' Follow only the producer's numeric input link for a synthetic expression;
    ' the actual destination type is still checked below.
    For Slot As LongInt = LBound(Results) To UBound(Results)
        Dim As LongInt ExpressionRow = Results(Slot).ExpressionRow
        If Results(Slot).IsReturn = 0 OrElse ExpressionRow = 0 Then Continue For
        If Schema27Number(ExpressionRow, 2) <> 0 Then Continue For
        Dim As LongInt ConversionRow = Schema27Find("K", "expression", _
            Schema27Value(ExpressionRow, 1), "numeric-conversion-input")
        If ConversionRow = 0 Then Continue For
        Dim As String ConversionPayload = Schema27Value(ConversionRow, 4)
        Dim As LongInt InputId = ValLng(FblintTsvField(ConversionPayload, 0))
        If InputId < 1 Then Continue For
        Dim As LongInt InputRow = Schema27Find("E", LTrim(Str(InputId)))
        If InputRow = 0 Then Continue For
        If Schema27Rows(InputRow).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal Then Continue For
        Results(Slot).ExpressionRow = InputRow
    Next Slot
    For Slot As LongInt = LBound(Results) To UBound(Results)
        If Results(Slot).AssignmentCount <> 1 OrElse Results(Slot).ExpressionRow > 0 OrElse Results(Slot).IsReturn Then Continue For
        Dim As LongInt StoreId = Results(Slot).AssignmentId
        Results(Slot).ExpressionRow = InvertedSubtractionSourceResult(Nodes(StoreId).RightId, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
    Next Slot
    For BodySlot As LongInt = 1 To BodyCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "inverted subtraction branch budget exceeded": Return 0
        If Bodies(BodySlot).Kind <> EMPTY_BODY_IF Then Continue For
        Dim As LongInt FirstSlot = InvertedSingleArm(BodySlot, Bodies(), BodyStatements(), BodyFirst(), Results(), WorkLeft)
        If FirstSlot = 0 Then Continue For
        Dim As LongInt HeaderSlot = Schema27Rows(Bodies(BodySlot).HeaderRow).WorkValue
        If HeaderSlot < 1 OrElse HeaderSlot > UBound(Results) Then FailureText = "inverted subtraction header is unavailable": Return 0
        If ((SourceStatements(HeaderSlot).NeedsEager <> 0) <> (IsReplay <> 0)) Then Continue For
        Dim As LongInt SecondSlot = 0
        Dim As LongInt FollowingBody = FollowingBodies(BodySlot)
        If FollowingBody > 0 Then
            If Bodies(FollowingBody).Kind <> EMPTY_BODY_ELSE Then Continue For
            SecondSlot = InvertedSingleArm(FollowingBody, Bodies(), BodyStatements(), BodyFirst(), Results(), WorkLeft)
        ElseIf Results(FirstSlot).IsReturn Then
            Dim As LongInt BlockRow = Bodies(BodySlot).BlockRow
            Dim As LongInt EndingRow = Schema27Find("BEND", Schema27Value(BlockRow, 1))
            Dim As LongInt FollowingRow = Schema27Rows(Bodies(BodySlot).HeaderRow).NextTag
            Do While FollowingRow > 0 AndAlso FollowingRow < EndingRow
                WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "inverted subtraction return budget exceeded": Return 0
                FollowingRow = Schema27Rows(FollowingRow).NextTag
            Loop
            If FollowingRow > 0 AndAlso Schema27Value(FollowingRow, 3) = Schema27Value(BlockRow, 2) AndAlso _
               Schema27Value(FollowingRow, 4) = Schema27Value(Bodies(BodySlot).HeaderRow, 4) Then
                SecondSlot = Schema27Rows(FollowingRow).WorkValue
                If SecondSlot > 0 AndAlso Results(SecondSlot).IsReturn = 0 Then SecondSlot = 0
            End If
        End If
        If FirstSlot < 1 OrElse SecondSlot < 1 OrElse FirstSlot > UBound(Results) OrElse SecondSlot > UBound(Results) Then Continue For
        Dim As LongInt FirstProperty = ResultRows(Results(FirstSlot).RowIndex)
        Dim As LongInt SecondProperty = ResultRows(Results(SecondSlot).RowIndex)
        If FirstProperty > 0 AndAlso SecondProperty > 0 AndAlso _
           Results(FirstSlot).IsReturn = 0 AndAlso Results(SecondSlot).IsReturn = 0 Then
            Dim As FunctionResultInput FirstInput, SecondInput
            If ReadFunctionResultInput(FirstProperty, FirstInput, WorkLeft) = 0 OrElse _
               ReadFunctionResultInput(SecondProperty, SecondInput, WorkLeft) = 0 Then _
                FailureText = "inverted subtraction result input changed": Return 0
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(FirstInput.ProcedureId)
            If ProcedureId > 0 AndAlso ProcedureId <= UBound(ContractSymbols) AndAlso _
               ProcedureId = EnumCanonicalSymbolId(SecondInput.ProcedureId) AndAlso _
               FirstInput.StyleText = SecondInput.StyleText AndAlso _
               FirstInput.ReferenceForm = "value" AndAlso SecondInput.ReferenceForm = "value" Then
                Dim As LongInt FirstExpression = Schema27Find("E", LTrim(Str(FirstInput.ExpressionId)))
                Dim As LongInt SecondExpression = Schema27Find("E", LTrim(Str(SecondInput.ExpressionId)))
                If FirstExpression > 0 AndAlso SecondExpression > 0 Then
                    If InvertedSubtractionMatch(Statements(HeaderSlot).ExpressionRow, FirstExpression, SecondExpression, _
                       ContractSymbols(ProcedureId).DataTypeId, Schema27Rows(FirstProperty).ModuleOrdinal, WorkLeft, FailureText) Then
                        With SourceStatements(HeaderSlot)
                            If AppendCompilerBooleanFinding(Findings(), FindingCount, "FBL-NUM-060", "num", _
                               .ConditionalPath, .ConditionalLine, .ConditionalColumn, _
                               "integer branch selects reversed subtraction that can wrap before result conversion; review the operand order.", FailureText) = 0 Then Return 0
                        End With
                    End If
                    If Len(FailureText) Then Return 0
                End If
            End If
            Continue For
        End If
        If Results(FirstSlot).AssignmentCount <> 1 OrElse Results(SecondSlot).AssignmentCount <> 1 OrElse _
           Results(FirstSlot).IsReturn <> Results(SecondSlot).IsReturn Then Continue For
        Dim As LongInt FirstStore = Results(FirstSlot).AssignmentId
        Dim As LongInt SecondStore = Results(SecondSlot).AssignmentId
        If InvertedSubtractionTargetSafe(Nodes(FirstStore).LeftId, WorkLeft, FailureText, 0) = 0 OrElse _
           InvertedSubtractionTargetSafe(Nodes(SecondStore).LeftId, WorkLeft, FailureText, 0) = 0 Then Continue For
        Dim As String FirstKey = ConditionalTargetKey(Nodes(FirstStore).LeftId, Nodes(), 0, WorkLeft, FailureText)
        Dim As String SecondKey = ConditionalTargetKey(Nodes(SecondStore).LeftId, Nodes(), 0, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Len(FirstKey) = 0 OrElse FirstKey <> SecondKey Then Continue For
        Dim As LongInt DestinationRow = Nodes(Nodes(FirstStore).LeftId).RowIndex
        Dim As LongInt TargetDtype = Schema27Number(DestinationRow, 8)
        Dim As LongInt ConditionRow = Statements(HeaderSlot).ExpressionRow
        If InvertedSubtractionMatch(ConditionRow, Results(FirstSlot).ExpressionRow, Results(SecondSlot).ExpressionRow, _
            TargetDtype, Schema27Rows(DestinationRow).ModuleOrdinal, WorkLeft, FailureText) Then
            With SourceStatements(HeaderSlot)
                Dim As String RuleId = "FBL-NUM-060", Category = "num"
                Dim As String MessageText = "integer branch selects reversed subtraction that can wrap before result conversion; review the operand order."
                If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, Category, .ConditionalPath, _
                    .ConditionalLine, .ConditionalColumn, MessageText, FailureText) = 0 Then Return 0
            End With
        End If
        If Len(FailureText) Then Return 0
    Next BodySlot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "inverted subtraction branch budget exceeded"
    If Len(FailureText) Then Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_inverted_subtraction_branches.bi
