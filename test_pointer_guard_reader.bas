' Project: fb-linter regression tests
' File: test_pointer_guard_reader.bas
' Purpose: Exercise the production pointer guard graph and failure boundaries.
' Responsibilities: Exact findings, immutable shared rows and atomic publication.
' This file intentionally does NOT infer expected results from the operand graph.

Dim As String GuardModel = Command(1), GuardMode = Command(2), GuardRoot = Command(3), GuardTypes()
Dim As LongInt GuardIds(), GuardExpected = ValLng(Command(4)), GuardRow
Dim As Integer GuardFailure, GuardBudgetOnly
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
SelectedRules(0) = "FBL-BOOL-001": SelectedRules(1) = "FBL-BOOL-003": SelectedRuleCount = 2
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(GuardModel, GuardTypes(), GuardIds()) = 0 Then
    If GuardMode = "reject-model" Then Print "Pointer guard reject-model passed": End 0
    Print "Pointer guard model rejected: "; Schema27Failure: End 2
End If
If GuardMode = "reject-model" Then Print "Pointer guard malformed model accepted": End 1
If CaptureSemanticContracts(GuardModel, GuardTypes(), GuardIds(), "27") = 0 Then End 2
Schema27FieldCacheBudget = 0
Select Case GuardMode
Case "disabled": Options.SemanticAnalysis = 0: GuardExpected = 0
Case "ignored"
    IgnoredRules(0) = "FBL-BOOL-001": IgnoredRules(1) = "FBL-BOOL-003": IgnoredRuleCount = 2: GuardExpected = 0
Case "unavailable": Schema27FactsComplete = 0: GuardFailure = -1
Case "missing-contracts": ContractFactsComplete = 0: GuardFailure = -1
Case "unknown-producer": FblintSemanticCompilerVersion = "unknown": GuardFailure = -1
Case "source-revision": GuardFailure = -1
Case "missing-typed-capability", "missing-parser-capability", "missing-pointer-capability", "missing-if-capability"
    Dim As String CapabilityText = "typed-source-expressions"
    If GuardMode = "missing-parser-capability" Then CapabilityText = "parsed-expression-origins"
    If GuardMode = "missing-pointer-capability" Then CapabilityText = "pointer-access-origins"
    If GuardMode = "missing-if-capability" Then CapabilityText = "if-condition-inputs"
    GuardRow = Schema27Find("CAP", "1", CapabilityText)
    If GuardRow = 0 Then End 1
    Schema27Rows(GuardRow).KeyText = "fixture-missing-capability": GuardFailure = -1
Case "missing-pointer-origin", "missing-if-origin"
    Dim As String RoleText = "pointer-dereference-input"
    If GuardMode = "missing-if-origin" Then RoleText = "if-condition"
    GuardRow = Schema27First("H")
    Do While GuardRow > 0
        If Schema27Value(GuardRow, 5) = RoleText Then Exit Do
        GuardRow = Schema27Rows(GuardRow).NextTag
    Loop
    If GuardRow = 0 Then End 1
    Schema27Rows(GuardRow).LineLength = 0: GuardFailure = -1
Case "missing-pointer-group"
    GuardRow = Schema27First("K")
    Do While GuardRow > 0
        If Schema27Value(GuardRow, 3) = "pointer-dereference-operand" Then Exit Do
        GuardRow = Schema27Rows(GuardRow).NextTag
    Loop
    If GuardRow = 0 Then End 1
    Schema27Rows(GuardRow).KeyText = "fixture-missing-pointer-group": GuardFailure = -1
Case "missing-operand", "missing-location", "missing-ownership"
    GuardRow = Schema27First("EX")
    Do While GuardRow > 0
        If Schema27Value(GuardRow, 2) = "binary" AndAlso Schema27Number(GuardRow, 7) = 1 AndAlso _
           Schema20Choice(Schema27Value(GuardRow, 3), "|and|or|") Then Exit Do
        GuardRow = Schema27Rows(GuardRow).NextTag
    Loop
    If GuardRow = 0 Then End 1
    Select Case GuardMode
    Case "missing-operand": Schema27Rows(GuardRow).LineLength = 0
    Case "missing-location"
        GuardRow = Schema27Find("LOC", "expression", Schema27Value(GuardRow, 1), "operator")
        If GuardRow = 0 Then End 1
        Schema27Rows(GuardRow).KeyText = "fixture-missing-location"
    Case "missing-ownership"
        GuardRow = Schema27Find("OWN", "expression", Schema27Value(GuardRow, 1))
        If GuardRow = 0 Then End 1
        Schema27Rows(GuardRow).KeyText = "fixture-missing-owner"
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
            BudgetKey = PointerGuardKey(ExpressionRow, BudgetGraph, BudgetWork)
        Else
            BudgetWork = FormalSpanWorkBudget(): BudgetCount = 2 * POINTER_GUARD_EXPRESSION_LIMIT
            PointerGuardPush BudgetGraph, BudgetCount, ExpressionRow, BudgetWork
        End If
        If BudgetWork >= 0 Then End 1
    End Select
    GuardBudgetOnly = -1: GuardExpected = 0
End If
If GuardBudgetOnly = 0 Then RunPointerGuardChecks GuardRoot
If GuardFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "Pointer guard unexpected publication: "; GuardMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> GuardExpected Then
        Print "Pointer guard unexpected result: "; GuardMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
    If GuardMode = "repeat" Then
        RunPointerGuardChecks GuardRoot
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
            Print "Pointer guard changed shared row: "; GuardRow: End 1
        End If
    End With
Next GuardRow
For GuardRow = 1 To Schema27AliasCount
    With Schema27Aliases(GuardRow)
        If .KeyText <> SavedAliases(GuardRow).KeyText OrElse .RowIndex <> SavedAliases(GuardRow).RowIndex OrElse _
           .NextHash <> SavedAliases(GuardRow).NextHash Then End 1
    End With
Next GuardRow
Print "Pointer guard "; GuardMode; " passed; findings="; FindingCount
End 0
' end of test_pointer_guard_reader.bas
