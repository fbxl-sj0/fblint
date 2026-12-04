' Project: fb-linter regression tests
' File: test_if_chain_reader.bas
' Purpose: Exercise the production successive IF chain consumer.
' Responsibilities: Exact findings, immutable shared rows and atomic failures.
' This file intentionally does NOT infer expectations from compiler operands.

Sub RunIfChainReader()
    Dim As String GuardModel = Command(1), GuardMode = Mid(Command(2), 7), GuardRoot = Command(3), GuardTypes()
    Dim As LongInt GuardIds(), GuardExpected = ValLng(Command(4)), GuardRow
    Dim As Integer GuardFailure, GuardBudgetOnly
    Dim As Integer GuardCalls = (Left(GuardMode, 5) = "call-")
    If GuardCalls Then GuardMode = Mid(GuardMode, 6)
    InitializeOptions
    Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
    SelectedRules(0) = "FBL-BOOL-008": SelectedRules(1) = "FBL-BOOL-010": SelectedRuleCount = 2
    If GuardCalls Then SelectedRules(0) = "FBL-BOOL-025": SelectedRuleCount = 1
    FblintSemanticAuthoritative = -1
    FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
    FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
    If FblintValidateSchema27Metadata(GuardModel, GuardTypes(), GuardIds()) = 0 Then
        If GuardMode = "reject-model" Then Print "IF chain reject-model passed": End 0
        Print "IF chain model rejected: "; Schema27Failure: End 2
    End If
    If GuardMode = "reject-model" Then Print "IF chain malformed model accepted": End 1
    If CaptureSemanticContracts(GuardModel, GuardTypes(), GuardIds(), "27") = 0 Then End 2
    Schema27FieldCacheBudget = 0
    Select Case GuardMode
    Case "disabled": Options.SemanticAnalysis = 0: GuardExpected = 0
    Case "ignored"
        IgnoredRules(0) = "FBL-BOOL-008": IgnoredRules(1) = "FBL-BOOL-010": IgnoredRuleCount = 2: GuardExpected = 0
        If GuardCalls Then IgnoredRules(0) = "FBL-BOOL-025": IgnoredRuleCount = 1
    Case "unavailable": Schema27FactsComplete = 0: GuardFailure = -1
    Case "missing-contracts": ContractFactsComplete = 0: GuardFailure = -1
    Case "unknown-producer": FblintSemanticCompilerVersion = "unknown": GuardFailure = -1
    Case "source-revision": GuardFailure = -1
    Case "missing-typed-capability", "missing-parser-capability", "missing-if-capability", _
         "missing-call-capability", "missing-binding-capability", "missing-pointer-capability", "missing-array-capability"
        Dim As String CapabilityText = "typed-source-expressions"
        If GuardMode = "missing-parser-capability" Then CapabilityText = "parsed-expression-origins"
        If GuardMode = "missing-if-capability" Then CapabilityText = "if-condition-inputs"
        If GuardMode = "missing-call-capability" Then CapabilityText = "selected-call-argument-inputs"
        If GuardMode = "missing-binding-capability" Then CapabilityText = "bound-expression-symbols"
        If GuardMode = "missing-pointer-capability" Then CapabilityText = "pointer-access-origins"
        If GuardMode = "missing-array-capability" Then CapabilityText = "array-storage-inputs"
        GuardRow = Schema27Find("CAP", "1", CapabilityText)
        If GuardRow = 0 Then End 1
        Schema27Rows(GuardRow).KeyText = "fixture-missing-capability": GuardFailure = -1
    Case "missing-if-origin"
        GuardRow = Schema27First("H")
        Do While GuardRow > 0
            If Schema27Value(GuardRow, 5) = "if-condition" Then Exit Do
            GuardRow = Schema27Rows(GuardRow).NextTag
        Loop
        If GuardRow = 0 Then End 1
        Schema27Rows(GuardRow).LineLength = 0: GuardFailure = -1
    Case "missing-if-group"
        GuardRow = Schema27First("K")
        Do While GuardRow > 0
            If Left(Schema27Value(GuardRow, 3), 24) = "if-condition-expression:" Then Exit Do
            GuardRow = Schema27Rows(GuardRow).NextTag
        Loop
        If GuardRow = 0 Then End 1
        Schema27Rows(GuardRow).LineLength = 0: GuardFailure = -1
    Case "missing-construct", "missing-construct-end"
        GuardRow = Schema27First("BLK")
        Do While GuardRow > 0
            If Schema27Value(GuardRow, 5) = "if" Then Exit Do
            GuardRow = Schema27Rows(GuardRow).NextTag
        Loop
        If GuardRow = 0 Then End 1
        If GuardMode = "missing-construct-end" Then GuardRow = Schema27Find("BEND", Schema27Value(GuardRow, 1))
        If GuardRow = 0 Then End 1
        Schema27Rows(GuardRow).LineLength = 0: GuardFailure = -1
    Case "missing-operand", "missing-location", "missing-ownership"
        GuardRow = Schema27First("ST")
        Do While GuardRow > 0
            If Schema27Number(GuardRow, 9) = SCHEMA27_ELSEIF_CONDITION_TOKEN Then Exit Do
            GuardRow = Schema27Rows(GuardRow).NextTag
        Loop
        If GuardRow = 0 Then End 1
        If GuardMode = "missing-location" Then
            GuardRow = Schema27Find("LOC", "statement", Schema27Value(GuardRow, 1), "opening-token")
            If GuardRow = 0 Then End 1
            Schema27Rows(GuardRow).KeyText = "fixture-missing-location"
        Else
            Dim As String StatementText = Schema27Value(GuardRow, 1)
            GuardRow = Schema27First("K")
            Do While GuardRow > 0
                If Schema27Value(GuardRow, 3) = "if-condition-expression:" + StatementText Then Exit Do
                GuardRow = Schema27Rows(GuardRow).NextTag
            Loop
            If GuardRow = 0 Then End 1
            Dim As String ExpressionText = Schema27Value(GuardRow, 4)
            If GuardMode = "missing-operand" Then GuardRow = Schema27Find("EX", ExpressionText) Else GuardRow = Schema27Find("OWN", "expression", ExpressionText)
            If GuardRow = 0 Then End 1
            Schema27Rows(GuardRow).LineLength = 0
        End If
        GuardFailure = -1
    Case "missing-call-input", "missing-call-default", "missing-call-observation", "foreign-call-target", "foreign-call-owner"
        If GuardCalls = 0 Then End 1
        Dim As LongInt CallId, ArgumentId
        For NodeId As LongInt = 1 To UBound(ContractNodes)
            If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
            If ContractNodes(NodeId).CallKind <> "direct" Then Continue For
            Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If Schema27Number(StatementRow, 9) <> SCHEMA27_IF_CONDITION_TOKEN Then Continue For
            ArgumentId = ContractNodes(NodeId).RightId
            If ArgumentId < 1 Then Continue For
            GuardRow = Schema27Find("K", "node", LTrim(Str(ArgumentId)), "call-argument-expression")
            If GuardRow = 0 Then Continue For
            CallId = NodeId: Exit For
        Next NodeId
        If CallId = 0 Then End 1
        Select Case GuardMode
        Case "missing-call-input": Schema27Rows(GuardRow).LineLength = 0
        Case "missing-call-default"
            GuardRow = Schema27Find("K", "node", LTrim(Str(ArgumentId)), "default-argument")
            If GuardRow = 0 Then End 1
            Schema27Rows(GuardRow).LineLength = 0
        Case "missing-call-observation"
            GuardRow = Schema27First("H")
            Do While GuardRow > 0
                If Schema27Value(GuardRow, 1) = "node" AndAlso Schema27Number(GuardRow, 2) = CallId AndAlso _
                   Schema27Value(GuardRow, 5) = "source-expression" Then Schema27Rows(GuardRow).LineLength = 0
                GuardRow = Schema27Rows(GuardRow).NextTag
            Loop
        Case "foreign-call-target"
            Dim As LongInt OtherId
            For SymbolId As LongInt = 1 To UBound(ContractSymbols)
                If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
                   SymbolId <> ContractNodes(CallId).SymbolId Then OtherId = SymbolId: Exit For
            Next SymbolId
            If OtherId = 0 Then End 1
            ContractNodes(CallId).SymbolId = OtherId
        Case "foreign-call-owner": ContractNodes(CallId).OwnerId = -1
        End Select
        GuardFailure = -1
    Case "publication-budget"
        For Bucket As Integer = 0 To FINDING_HASH_SIZE - 1
            FindingHashBucketCounts(Bucket) = &H7FFFFFFF
        Next Bucket
        GuardFailure = -1
    End Select

    ' Seed scratch with unrelated values and retain every row and alias field.
    ' Repeated consumers must neither erase another pass's work nor change keys.
    Dim As Schema27Record SavedRows()
    Dim As Schema27AliasRecord SavedAliases()
    ReDim SavedRows(0 To Schema27RowCount): ReDim SavedAliases(0 To Schema27AliasCount)
    For GuardRow = 1 To Schema27RowCount
        Schema27Rows(GuardRow).WorkCount = GuardRow Mod 17
        Schema27Rows(GuardRow).WorkValue = GuardRow Mod 19
        Schema27Rows(GuardRow).WorkOrdinal = GuardRow Mod 23
        SavedRows(GuardRow) = Schema27Rows(GuardRow)
    Next GuardRow
    For GuardRow = 1 To Schema27AliasCount
        SavedAliases(GuardRow) = Schema27Aliases(GuardRow)
    Next GuardRow
    Dim As String SavedPool = Schema27LinePool
    If Schema20Choice(GuardMode, "|index-budget|scan-budget|key-budget|expression-limit|stack-limit|") Then
        Dim As PointerGuardGraph BudgetGraph
        Dim As LongInt BudgetWork = FormalSpanWorkBudget(), BudgetMax, BudgetHeads(), BudgetNext(), BudgetCandidates(), BudgetCount
        Dim As UByte BudgetUnevaluated()
        Dim As String BudgetFailure, BudgetKey
        ExpressionProvenanceIndex BudgetMax, BudgetUnevaluated(), BudgetHeads(), BudgetNext(), BudgetWork
        Erase BudgetHeads: Erase BudgetNext
        Select Case GuardMode
        Case "index-budget", "expression-limit"
            If GuardMode = "index-budget" Then
                BudgetWork = 0
            Else
                Schema27TagCounts(Schema27Tag("E")) = POINTER_GUARD_EXPRESSION_LIMIT + 1
            End If
            If PointerGuardIndex(BudgetGraph, BudgetUnevaluated(), BudgetWork, BudgetFailure) Then End 1
            If Len(BudgetFailure) = 0 Then End 1
        Case Else
            If PointerGuardIndex(BudgetGraph, BudgetUnevaluated(), BudgetWork, BudgetFailure) = 0 Then End 1
            BudgetWork = 0
            Dim As LongInt ExpressionRow = Schema27First("E")
            If GuardMode = "scan-budget" Then
                ReDim BudgetCandidates(0 To 31)
                PointerGuardScan ExpressionRow, BudgetKey, BudgetGraph, BudgetUnevaluated(), BudgetWork, 0, -1, BudgetCandidates(), BudgetCount
            ElseIf GuardMode = "key-budget" Then
                If GuardCalls Then
                    BudgetKey = IfChainCallPredicateKey(ExpressionRow, 0, BudgetGraph, BudgetWork, BudgetFailure)
                Else
                    BudgetKey = IfChainPredicateKey(ExpressionRow, 0, BudgetGraph, BudgetWork)
                End If
            Else
                BudgetWork = FormalSpanWorkBudget(): BudgetCount = 2 * POINTER_GUARD_EXPRESSION_LIMIT
                PointerGuardPush BudgetGraph, BudgetCount, ExpressionRow, BudgetWork
            End If
            If BudgetWork >= 0 Then End 1
        End Select
        GuardBudgetOnly = -1: GuardExpected = 0
    End If
    If GuardMode = "foreign-binding" Then
        Dim As IfConditionInput ScopeInputs()
        Dim As LongInt ScopeCount, ScopeWork = FormalSpanWorkBudget()
        If IndexIfConditionInputs(ScopeInputs(), ScopeCount) = 0 Then End 1
        Dim As LongInt CurrentRow = ScopeInputs(2).ExpressionRow, PreviousRow = ScopeInputs(1).ExpressionRow
        Dim As LongInt OtherOwner
        For Slot As LongInt = 1 To ScopeCount
            Dim As LongInt CandidateOwner = Schema27Number(ScopeInputs(Slot).StatementRow, 4)
            If CandidateOwner <> Schema27Number(ScopeInputs(1).StatementRow, 4) Then OtherOwner = CandidateOwner: Exit For
        Next Slot
        If OtherOwner = 0 Then End 1
        ' A valid local symbol from another procedure is not this branch's
        ' stable storage, even when its attributes and numeric type match.
        If IfChainCovered(CurrentRow, PreviousRow, OtherOwner, ScopeWork) Then End 1
        If ScopeWork < 0 Then End 1
        GuardBudgetOnly = -1: GuardExpected = 0
    End If
    If GuardBudgetOnly = 0 Then RunIfChainChecks GuardRoot
    If GuardFailure Then
        If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
            Print "IF chain unexpected publication: "; GuardMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
        End If
    Else
        If OperationalErrorCount <> 0 OrElse FindingCount <> GuardExpected Then
            Print "IF chain unexpected result: "; GuardMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
        End If
        If GuardMode = "repeat" Then
            RunIfChainChecks GuardRoot
            If OperationalErrorCount <> 0 OrElse FindingCount <> GuardExpected Then End 1
        End If
    End If
    If SavedPool <> Schema27LinePool Then End 1
    For GuardRow = 1 To Schema27RowCount
        With Schema27Rows(GuardRow)
            If .LineOffset <> SavedRows(GuardRow).LineOffset OrElse .LineLength <> SavedRows(GuardRow).LineLength OrElse _
               .KeyText <> SavedRows(GuardRow).KeyText OrElse .NextTag <> SavedRows(GuardRow).NextTag OrElse _
               .NextHash <> SavedRows(GuardRow).NextHash OrElse .AliasIndex <> SavedRows(GuardRow).AliasIndex OrElse _
               .ModuleOrdinal <> SavedRows(GuardRow).ModuleOrdinal OrElse .WorkCount <> SavedRows(GuardRow).WorkCount OrElse _
               .WorkValue <> SavedRows(GuardRow).WorkValue OrElse .WorkOrdinal <> SavedRows(GuardRow).WorkOrdinal Then
                Print "IF chain changed shared row: "; GuardRow: End 1
            End If
        End With
    Next GuardRow
    For GuardRow = 1 To Schema27AliasCount
        With Schema27Aliases(GuardRow)
            If .KeyText <> SavedAliases(GuardRow).KeyText OrElse .RowIndex <> SavedAliases(GuardRow).RowIndex OrElse _
               .NextHash <> SavedAliases(GuardRow).NextHash Then End 1
        End With
    Next GuardRow
    Print "IF chain "; GuardMode; " passed; findings="; FindingCount
    End 0
End Sub
' end of test_if_chain_reader.bas
