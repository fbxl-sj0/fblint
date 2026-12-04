' Project: fb-linter regression tests
' File: test_enum_declaration_reader.bas
' Purpose: Exercise native enum declaration policies and failure boundaries.
' Responsibilities: Real models, exact selection and atomic publication.
' This file intentionally does NOT implement a rule adapter or parse enum bodies.

Dim As String EnumPolicyModel = Command(1), EnumPolicyMode = Command(2), EnumPolicyRoot = Command(3)
Dim As String EnumPolicyTypes()
Dim As LongInt EnumPolicyIds(), EnumPolicyRow, EnumPolicyExpected = ValLng(Command(4))
Dim As Integer EnumPolicyFailure
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
SelectedRules(0) = "FBL-ENUM-001": SelectedRules(1) = "FBL-ENUM-003": SelectedRuleCount = 2
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(EnumPolicyModel, EnumPolicyTypes(), EnumPolicyIds()) = 0 Then
    If EnumPolicyMode = "reject-model" Then Print "Enum declaration reject-model passed": End 0
    Print "Enum declaration model rejected: "; Schema27Failure: End 2
End If
If EnumPolicyMode = "reject-model" Then Print "Enum declaration malformed model accepted": End 1
If CaptureSemanticContracts(EnumPolicyModel, EnumPolicyTypes(), EnumPolicyIds(), "27") = 0 Then End 2
Select Case EnumPolicyMode
Case "disabled": Options.SemanticAnalysis = 0: EnumPolicyExpected = 0
Case "unavailable": Schema27FactsComplete = 0: EnumPolicyFailure = -1
Case "contract-unavailable": ContractFactsComplete = 0: EnumPolicyFailure = -1
Case "source-revision": EnumPolicyFailure = -1
Case "missing-capability"
    EnumPolicyRow = Schema27Find("CAP", "1", "enum-declaration-inputs")
    If EnumPolicyRow = 0 Then End 1
    Schema27Rows(EnumPolicyRow).KeyText = "fixture-missing-capability": EnumPolicyFailure = -1
Case "invalid-value", "invalid-canonical"
    EnumPolicyRow = Schema27First("K")
    Do While EnumPolicyRow > 0
        If Schema27Value(EnumPolicyRow, 3) = "enum-element-input" Then
            Dim As LongInt RawId = Schema27Number(EnumPolicyRow, 2), SymbolId = EnumCanonicalSymbolId(RawId)
            If SymbolId = 0 Then End 1
            If EnumPolicyMode = "invalid-value" Then
                ContractSymbols(SymbolId).ConstantKey = ""
            Else
                ContractSymbols(RawId).CanonicalId = UBound(ContractSymbols) + 1
            End If
            EnumPolicyFailure = -1: Exit Do
        End If
        EnumPolicyRow = Schema27Rows(EnumPolicyRow).NextTag
    Loop
    If EnumPolicyFailure = 0 Then End 1
Case "publication-budget"
    For Bucket As Integer = 0 To FINDING_HASH_SIZE - 1
        FindingHashBucketCounts(Bucket) = &H7FFFFFFF
    Next Bucket
    EnumPolicyFailure = -1
Case "value-budget"
    Dim As EnumDeclarationInput BudgetGroups()
    Dim As EnumElementInput BudgetInputs()
    Dim As LongInt BudgetGroupCount, BudgetInputCount, BudgetWork
    If IndexEnumDeclarations(BudgetGroups(), BudgetGroupCount, BudgetInputs(), BudgetInputCount) = 0 Then End 2
    If EnumBuildValueIndex(BudgetGroups(), BudgetGroupCount, BudgetInputs(), BudgetInputCount, BudgetWork) Then End 1
    For Slot As LongInt = 0 To UBound(EnumSummaries)
        If EnumSummaries(Slot).Complete Then End 1
    Next Slot
    Print "Enum declaration value-budget passed": End 0
End Select
RunEnumDeclarationChecks EnumPolicyRoot
If EnumPolicyFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "Enum declaration unexpected publication: "; EnumPolicyMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> EnumPolicyExpected Then
        Print "Enum declaration unexpected result: "; EnumPolicyMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
    If EnumPolicyMode = "repeat" Then
        RunEnumDeclarationChecks EnumPolicyRoot
        If OperationalErrorCount <> 0 OrElse FindingCount <> EnumPolicyExpected Then End 1
    End If
End If
Print "Enum declaration "; EnumPolicyMode; " passed; findings="; FindingCount
End 0
' end of test_enum_declaration_reader.bas
