' Project: fb-linter repeated comparison alternatives
' File: fb_linter_repeated_alternatives.bi
' Purpose: Review original comparison groups testing one storage against alternatives.
' Responsibilities: Compiler-owned trees, source freshness and atomic advice.
' This file intentionally does NOT supply a membership operator or an automatic fix.
#Ifndef FB_LINTER_REPEATED_ALTERNATIVES_BI
#Define FB_LINTER_REPEATED_ALTERNATIVES_BI
#Include Once "fb_linter_repeated_alternative_inputs.bi"
#Include Once "fb_linter_repeated_alternative_groups.bi"

Private Function RepeatedAlternativeCarrierMessage(ByVal CarrierKind As Integer) As String
    If CarrierKind = 3 Then Return "Stable comparisons within this expression test the same bound storage against several alternatives, separated by other predicates. Consider factoring those alternatives when clearer; preserve comparison types, short-circuit behavior and the other predicates. No automatic rewrite."
    If CarrierKind = 2 Then Return "This condition compares the same bound storage with several alternatives. Consider CASE alternatives, using CASE ELSE for exclusion tests; preserve evaluation order, scopes, exit targets and cleanup. No automatic rewrite."
    Return "This expression compares the same bound storage with several alternatives. Consider a membership helper or a separate CASE result when clearer; preserve comparison types, evaluation order, scopes and cleanup. No automatic rewrite."
End Function

Sub RunRepeatedAlternativeChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-BOOL-039"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "bool") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: repeated alternatives require complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 8) = {"if-condition-inputs", "original-comparison-storage-trees", "selected-numeric-operands", _
        "parsed-expression-origins", "parsed-macro-expressions", "macro-reference-origins", "bound-expression-symbols", "lowered-ast", "typed-source-expressions"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: repeated alternatives require " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt MemoryBytes = Schema27RowCount * 224 + REPEATED_ALTERNATIVE_KEY_LIMIT + INTERLEAVED_ALTERNATIVE_MEMORY_LIMIT + _
        2 * CLngInt(REPEATED_ALTERNATIVE_FINDING_LIMIT) * SizeOf(FormalSpanFinding)
    If MemoryBytes > REPEATED_ALTERNATIVE_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: repeated alternatives scratch budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    Dim As LongInt WorkLeft = REPEATED_ALTERNATIVE_WORK_LIMIT, InputCount, StoreCount, NodeCount
    Dim As IfConditionInput Inputs()
    Dim As LogicalStorage Stores()
    Dim As Long NodeRows(), Slots()
    If IndexIfConditionInputs(Inputs(), InputCount) = 0 OrElse _
       IndexComparisonStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots()) = 0 Then
        RecordAnalysisFailure "fb-linter: repeated alternatives original input inventory is incomplete for " + RootPath: Exit Sub
    End If
    Dim As RepeatedAlternativeComparison Views()
    If RepeatedAlternativeViews(Stores(), StoreCount, NodeRows(), Views(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "repeated alternative indexing budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long HeaderBlocks()
    Dim As UByte ScopeHazards()
    If RepeatedAlternativeScopes(HeaderBlocks(), ScopeHazards(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "repeated alternative scope budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ' Query-local context owns native-use and original-expression ancestry.
    ' Constant-required declarations and unevaluated type queries are not
    ' executable membership tests. Never infer use from source spelling.
    Dim As SemanticExpressionPolicyIndex Context
    If SemanticExpressionPolicyBuild(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long IfStatements()
    Dim As UByte Candidates(), Covered()
    ReDim IfStatements(0 To Schema27RowCount): ReDim Candidates(0 To Schema27RowCount)
    For InputSlot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        IfStatements(Inputs(InputSlot).ExpressionRow) = CLng(Inputs(InputSlot).StatementRow)
    Next InputSlot
    Dim As LongInt ExpressionRow = Schema27First("E")
    Do While ExpressionRow > 0
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit Do
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If IfStatements(ExpressionRow) > 0 OrElse Schema27Value(OperandRow, 2) = "binary" Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 Then
                FailureText = "repeated alternative expression is unavailable": Exit Do
            End If
            Dim As Integer ConstantDeclaration, HasUse
            If Fact.StatementRow = 0 Then
                If SemanticExpressionHasUse(Fact, Context.Uses(), Context.UseEpoch, HasUse, WorkLeft, FailureText) = 0 Then Exit Do
                If HasUse = 0 Then ExpressionRow = Schema27Rows(ExpressionRow).NextTag: Continue Do
            End If
            If SemanticExpressionPolicyContext(Context, Fact, ConstantDeclaration, HasUse, WorkLeft, FailureText) = 0 Then Exit Do
            If ConstantDeclaration = 0 AndAlso HasUse AndAlso ScopeHazards(Fact.StatementRow) = 0 Then
                Dim As RepeatedAlternativeGroup Group
                Group.StatementRow = Fact.StatementRow
                ' Keep a complete IF's established statement site/message.
                ' Other carriers use the original logical operator's origin.
                Do While SemanticExpressionGetOperation(Fact, Operation) AndAlso Operation.Family = "group"
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    Fact = Operation.OriginalLeft
                Loop
                If SemanticExpressionGetOperation(Fact, Operation) AndAlso Operation.Family = "binary" Then
                    Dim As Integer IsGroup
                    Select Case Operation.OperatorText
                    Case "or", "logical-or": IsGroup = -1
                    Case "and", "logical-and": IsGroup = -1: Group.IsNegative = -1
                    End Select
                    If IsGroup Then
                        Group.SafeEager = -1
                        If RepeatedAlternativeCollect(Fact, Group, Views(), Slots(), WorkLeft, FailureText) AndAlso _
                           Group.LeafCount >= 2 AndAlso (Group.HasEager = 0 OrElse Group.SafeEager) Then
                            Candidates(ExpressionRow) = IIf(IfStatements(ExpressionRow) > 0, 2, 1)
                        ElseIf Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
                            If InterleavedAlternativeGroup(Fact, Views(), Slots(), WorkLeft, FailureText) Then _
                                Candidates(ExpressionRow) = 3
                        End If
                    End If
                End If
            End If
        End If
        ExpressionRow = Schema27Rows(ExpressionRow).NextTag
    Loop
    ' Only maximal proven groups report. An unsupported/effectful enclosing
    ' expression does not hide a valid independent comparison subtree. Native
    ' argument wrappers are not parentage between separate call arguments.
    If Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
        If SemanticExpressionPolicyDescendants(Context, Candidates(), Covered(), WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    Dim As UByte CarrierKinds()
    ReDim CarrierKinds(0 To 31)
    ExpressionRow = Schema27First("E")
    Do While ExpressionRow > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Candidates(ExpressionRow) AndAlso Covered(ExpressionRow) = 0 Then
            If PendingCount >= REPEATED_ALTERNATIVE_FINDING_LIMIT Then FailureText = "repeated alternative finding limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                Dim As LongInt LastSlot = (UBound(Pending) + 1) * 2 - 1
                If LastSlot >= REPEATED_ALTERNATIVE_FINDING_LIMIT Then LastSlot = REPEATED_ALTERNATIVE_FINDING_LIMIT - 1
                ReDim Preserve Pending(0 To LastSlot): ReDim Preserve CarrierKinds(0 To LastSlot)
            End If
            Dim As LongInt LocationRow
            If Candidates(ExpressionRow) = 2 Then
                Dim As String StatementText = Schema27Value(IfStatements(ExpressionRow), 1)
                LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
                Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", StatementText, "start"), 3)
                Dim As String MacroName
                If MacroId > 0 Then
                    If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit Do
                End If
            Else
                Dim As SemanticExpressionFact Fact
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
                   SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                    FailureText = "repeated alternative expression origin is unavailable": Exit Do
                End If
                LocationRow = Origin.LocationRow
            End If
            If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "repeated alternative predicate site is unavailable": Exit Do
            Dim As AssignmentStorage Storage
            Storage.LocationRow = LocationRow
            If SelfAssignmentSite(Storage, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
            CarrierKinds(PendingCount) = Candidates(ExpressionRow)
            PendingCount += 1
        End If
        ExpressionRow = Schema27Rows(ExpressionRow).NextTag
    Loop
    SemanticExpressionPolicyReset Context
    If PendingCount > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
        FileCount = 0: ByteCount = 0
        If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then
            FailureText = "repeated alternative source revalidation failed"
        End If
    End If
    If WorkLeft < 0 Then FailureText = "repeated alternative work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This condition compares the same bound storage with several alternatives. Consider CASE alternatives, using CASE ELSE for exclusion tests; preserve evaluation order, scopes, exit targets and cleanup. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        MessageText = RepeatedAlternativeCarrierMessage(CarrierKinds(Slot))
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: repeated alternative publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        MessageText = RepeatedAlternativeCarrierMessage(CarrierKinds(Slot))
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "bool", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_repeated_alternatives.bi
