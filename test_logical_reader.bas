' Project: fb-linter regression tests
' File: test_logical_reader.bas
' Purpose: Exercise the production comparison graph and its failure boundaries.
' Responsibilities: Repeatability, immutable rows and atomic publication tests.
' This file intentionally does NOT reconstruct comparisons from source text.

Dim As String ChainModel = Command(1), ChainMode = Command(2), ChainRoot = Command(3), ChainTypes()
Dim As LongInt ChainIds(), ChainExpected = ValLng(Command(4)), ChainRow
Dim As Integer ChainFailure
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
SelectedRules(0) = "FBL-BOOL-013": SelectedRuleCount = 1
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(ChainModel, ChainTypes(), ChainIds()) = 0 Then
    If ChainMode = "reject-model" Then Print "Comparison reject-model passed": End 0
    Print "Comparison model rejected: "; Schema27Failure: End 2
End If
If ChainMode = "reject-model" Then Print "Comparison malformed model accepted": End 1
' Faults are introduced only after the production reader accepts the model.
Schema27FieldCacheBudget = 0
Select Case ChainMode
Case "disabled": Options.SemanticAnalysis = 0: ChainExpected = 0
Case "ignored": IgnoredRules(0) = "FBL-BOOL-013": IgnoredRuleCount = 1: ChainExpected = 0
Case "unavailable": Schema27FactsComplete = 0: ChainFailure = -1
Case "unknown-producer": FblintSemanticCompilerVersion = "unknown": ChainFailure = -1
Case "source-revision": ChainFailure = -1
Case "missing-typed-capability", "missing-parser-capability"
    Dim As String CapabilityText = "typed-source-expressions"
    If ChainMode = "missing-parser-capability" Then CapabilityText = "parsed-expression-origins"
    ChainRow = Schema27Find("CAP", "1", CapabilityText)
    If ChainRow = 0 Then End 1
    Schema27Rows(ChainRow).KeyText = "fixture-missing-capability": ChainFailure = -1
Case "missing-operand", "missing-location", "missing-ownership"
    ChainRow = Schema27First("EX")
    Do While ChainRow > 0
        If Schema27Value(ChainRow, 2) = "binary" AndAlso Schema27Number(ChainRow, 7) = 1 AndAlso _
           LogicalComparisonOperator(Schema27Value(ChainRow, 3)) Then Exit Do
        ChainRow = Schema27Rows(ChainRow).NextTag
    Loop
    If ChainRow = 0 Then End 1
    Select Case ChainMode
    Case "missing-operand": Schema27Rows(ChainRow).LineLength = 0
    Case "missing-location"
        ChainRow = Schema27Find("LOC", "expression", Schema27Value(ChainRow, 1), "operator")
        If ChainRow = 0 Then End 1
        Schema27Rows(ChainRow).KeyText = "fixture-missing-location"
    Case "missing-ownership"
        ChainRow = Schema27Find("OWN", "expression", Schema27Value(ChainRow, 1))
        If ChainRow = 0 Then End 1
        Schema27Rows(ChainRow).KeyText = "fixture-missing-owner"
    End Select
    ChainFailure = -1
Case "publication-budget"
    For Bucket As Integer = 0 To FINDING_HASH_SIZE - 1
        FindingHashBucketCounts(Bucket) = &H7FFFFFFF
    Next Bucket
    ChainFailure = -1
Case "foreign-operand"
    Dim As LongInt EarlierId, EarlierOwner
    ChainRow = Schema27First("EX")
    Do While ChainRow > 0
        If Schema27Value(ChainRow, 2) = "binary" AndAlso LogicalComparisonOperator(Schema27Value(ChainRow, 3)) Then
            Dim As LongInt CurrentOwner = Schema27Find("OWN", "expression", Schema27Value(ChainRow, 1))
            If EarlierId = 0 Then
                EarlierId = Schema27Number(ChainRow, 1): EarlierOwner = CurrentOwner
            ElseIf Schema27Value(CurrentOwner, 3) <> Schema27Value(EarlierOwner, 3) Then
                Dim As String ReplacementText
                For FieldIndex As Integer = 0 To 12
                    If FieldIndex > 0 Then ReplacementText += Chr(9)
                    If FieldIndex = 4 Then
                        ReplacementText += LTrim(Str(EarlierId))
                    Else
                        ReplacementText += FblintTsvField(Schema27LineText(ChainRow), FieldIndex)
                    End If
                Next FieldIndex
                Schema27Rows(ChainRow).LineOffset = Len(Schema27LinePool)
                Schema27Rows(ChainRow).LineLength = Len(ReplacementText)
                Schema27LinePool += ReplacementText
                ChainFailure = -1: Exit Do
            End If
        End If
        ChainRow = Schema27Rows(ChainRow).NextTag
    Loop
    If ChainFailure = 0 Then End 1
Case "index-budget", "graph-budget", "expression-limit"
    Dim As LogicalComparisonNode BudgetNodes()
    Dim As FormalSpanFinding BudgetPending()
    Dim As LongInt BudgetMax, BudgetCount, BudgetWork
    Dim As String BudgetFailure
    If ChainMode = "graph-budget" Then
        BudgetWork = FormalSpanWorkBudget()
        If LogicalIndexComparisons(BudgetNodes(), BudgetMax, BudgetWork, BudgetFailure) = 0 Then End 1
        BudgetWork = 0
        If LogicalCollectComparisons(BudgetNodes(), BudgetMax, BudgetPending(), BudgetCount, BudgetWork, BudgetFailure) Then End 1
    Else
        If ChainMode = "expression-limit" Then
            Schema27TagCounts(Schema27Tag("E")) = LOGICAL_EXPRESSION_LIMIT + 1
            BudgetWork = FormalSpanWorkBudget()
        End If
        If LogicalIndexComparisons(BudgetNodes(), BudgetMax, BudgetWork, BudgetFailure) Then End 1
    End If
    If Len(BudgetFailure) = 0 OrElse FindingCount <> 0 Then End 1
    Print "Comparison "; ChainMode; " passed": End 0
End Select

' Seed scratch with unrelated values and retain every row and alias field.
' Repeated consumers must neither erase another pass's work nor change keys.
Dim As Schema27Record SavedRows()
Dim As Schema27AliasRecord SavedAliases()
ReDim SavedRows(0 To Schema27RowCount): ReDim SavedAliases(0 To Schema27AliasCount)
For ChainRow = 1 To Schema27RowCount
    Schema27Rows(ChainRow).WorkCount = ChainRow Mod 17
    Schema27Rows(ChainRow).WorkValue = ChainRow Mod 19
    Schema27Rows(ChainRow).WorkOrdinal = ChainRow Mod 23
    SavedRows(ChainRow) = Schema27Rows(ChainRow)
Next ChainRow
For ChainRow = 1 To Schema27AliasCount
    SavedAliases(ChainRow) = Schema27Aliases(ChainRow)
Next ChainRow
Dim As String SavedPool = Schema27LinePool
RunLogicalExpressionRuleChecks ChainRoot
If ChainFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "Comparison unexpected publication: "; ChainMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> ChainExpected Then
        Print "Comparison unexpected result: "; ChainMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
    If ChainMode = "repeat" Then
        RunLogicalExpressionRuleChecks ChainRoot
        If OperationalErrorCount <> 0 OrElse FindingCount <> ChainExpected Then End 1
    End If
End If
If SavedPool <> Schema27LinePool Then End 1
For ChainRow = 1 To Schema27RowCount
    With Schema27Rows(ChainRow)
        If .LineOffset <> SavedRows(ChainRow).LineOffset OrElse .LineLength <> SavedRows(ChainRow).LineLength OrElse _
           .KeyText <> SavedRows(ChainRow).KeyText OrElse .NextTag <> SavedRows(ChainRow).NextTag OrElse _
           .NextHash <> SavedRows(ChainRow).NextHash OrElse .AliasIndex <> SavedRows(ChainRow).AliasIndex OrElse _
           .ModuleOrdinal <> SavedRows(ChainRow).ModuleOrdinal OrElse .WorkCount <> SavedRows(ChainRow).WorkCount OrElse _
           .WorkValue <> SavedRows(ChainRow).WorkValue OrElse .WorkOrdinal <> SavedRows(ChainRow).WorkOrdinal Then
            Print "Comparison changed shared row: "; ChainRow: End 1
        End If
    End With
Next ChainRow
For ChainRow = 1 To Schema27AliasCount
    With Schema27Aliases(ChainRow)
        If .KeyText <> SavedAliases(ChainRow).KeyText OrElse .RowIndex <> SavedAliases(ChainRow).RowIndex OrElse _
           .NextHash <> SavedAliases(ChainRow).NextHash Then End 1
    End With
Next ChainRow
Print "Comparison "; ChainMode; " passed; findings="; FindingCount
End 0
' end of test_logical_reader.bas
