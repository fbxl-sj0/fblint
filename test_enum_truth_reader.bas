' Project: fb-linter regression tests
' File: test_enum_truth_reader.bas
' Purpose: Exercise production enum truth checks and native failure boundaries.
' Responsibilities: Exact selection, malformed roles and atomic publication.
' This file intentionally does NOT parse source or duplicate the truth policy.

Dim As String TruthModel = Command(1), TruthMode = Command(2), TruthRoot = Command(3), TruthTypes()
Dim As LongInt TruthIds(), TruthExpected = ValLng(Command(4)), TruthRow
Dim As Integer TruthFailure
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
SelectedRules(0) = "FBL-ENUM-005": SelectedRuleCount = 1
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(TruthModel, TruthTypes(), TruthIds()) = 0 Then
    If TruthMode = "reject-model" Then Print "Enum truth reject-model passed": End 0
    Print "Enum truth model rejected: "; Schema27Failure: End 2
End If
If TruthMode = "reject-model" Then Print "Enum truth malformed model accepted": End 1
If CaptureSemanticContracts(TruthModel, TruthTypes(), TruthIds(), "27") = 0 Then End 2
' Fault injection follows validation. Disable decoded-field caching so the
' test's deliberately damaged row remains observable to the production pass.
Schema27FieldCacheBudget = 0
Select Case TruthMode
Case "disabled": Options.SemanticAnalysis = 0: TruthExpected = 0
Case "ignored": IgnoredRules(0) = "FBL-ENUM-005": IgnoredRuleCount = 1: TruthExpected = 0
Case "unavailable": Schema27FactsComplete = 0: TruthFailure = -1
Case "contract-unavailable": ContractFactsComplete = 0: TruthFailure = -1
Case "unknown-producer": FblintSemanticCompilerVersion = "unknown": TruthFailure = -1
Case "source-revision": TruthFailure = -1
Case "missing-enum-capability", "missing-cast-capability", "missing-assignment-capability", _
     "missing-result-capability", _
     "missing-if-capability", "missing-loop-capability", "missing-iif-capability", _
     "missing-query-capability", "missing-provenance-capability"
    Dim As String CapabilityText
    Select Case TruthMode
    Case "missing-enum-capability": CapabilityText = "enum-declaration-inputs"
    Case "missing-cast-capability": CapabilityText = "explicit-cast-inputs"
    Case "missing-assignment-capability": CapabilityText = "numeric-assignment-targets"
    Case "missing-result-capability": CapabilityText = "numeric-function-result-inputs"
    Case "missing-if-capability": CapabilityText = "if-condition-inputs"
    Case "missing-loop-capability": CapabilityText = "loop-condition-inputs"
    Case "missing-iif-capability": CapabilityText = "original-iif-inputs"
    Case "missing-query-capability": CapabilityText = "unevaluated-query-inputs"
    Case "missing-provenance-capability": CapabilityText = "parsed-expression-origins"
    End Select
    TruthRow = Schema27Find("CAP", "1", CapabilityText)
    If TruthRow = 0 Then End 1
    Schema27Rows(TruthRow).KeyText = "fixture-missing-capability": TruthFailure = -1
Case "invalid-value", "invalid-canonical"
    TruthRow = Schema27First("K")
    Do While TruthRow > 0
        If Schema27Value(TruthRow, 3) = "enum-element-input" Then
            Dim As LongInt RawId = Schema27Number(TruthRow, 2), SymbolId = EnumCanonicalSymbolId(RawId)
            If SymbolId = 0 Then End 1
            If TruthMode = "invalid-value" Then
                ContractSymbols(SymbolId).ConstantKey = ""
            Else
                ContractSymbols(RawId).CanonicalId = UBound(ContractSymbols) + 1
            End If
            TruthFailure = -1: Exit Do
        End If
        TruthRow = Schema27Rows(TruthRow).NextTag
    Loop
    If TruthFailure = 0 Then End 1
Case "missing-range"
    TruthRow = Schema27First("EX")
    Do While TruthRow > 0
        If Schema27Value(TruthRow, 2) = "cast" Then
            Dim As LongInt SiteRow = Schema27Find("E", Schema27Value(TruthRow, 1))
            Dim As LongInt InputRow = Schema27Find("E", Schema27Value(TruthRow, 4))
            If EnumIsScalarType(Schema27Number(SiteRow, 12), FBLINT_SEMANTIC_FBC_DATATYPE_BOOLEAN) AndAlso _
               EnumIsScalarType(Schema27Number(InputRow, 12), FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(SiteRow, 1), "range")
                If LocationRow > 0 Then
                    Schema27Rows(LocationRow).KeyText = "fixture-missing-range": TruthFailure = -1: Exit Do
                End If
            End If
        End If
        TruthRow = Schema27Rows(TruthRow).NextTag
    Loop
    If TruthFailure = 0 Then End 1
Case "missing-if-input", "missing-loop-input", "missing-iif-input", "missing-assignment-kind"
    TruthRow = Schema27First("K")
    Do While TruthRow > 0
        Dim As String PropertyText = Schema27Value(TruthRow, 3)
        If (TruthMode = "missing-if-input" AndAlso Left(PropertyText, 24) = "if-condition-expression:") OrElse _
           (TruthMode = "missing-loop-input" AndAlso Left(PropertyText, 26) = "loop-condition-expression:" AndAlso Schema27Value(TruthRow, 4) <> "0") OrElse _
           (TruthMode = "missing-iif-input" AndAlso PropertyText = "original-iif-inputs") OrElse _
           (TruthMode = "missing-assignment-kind" AndAlso PropertyText = "assignment-kind" AndAlso _
            EnumIsScalarType(Schema27Number(Schema27Find("K", "expression", Schema27Value(TruthRow, 2), "assignment-target-dtype"), 4), FBLINT_SEMANTIC_FBC_DATATYPE_BOOLEAN)) Then
            Schema27Rows(TruthRow).LineLength = 0: TruthFailure = -1: Exit Do
        End If
        TruthRow = Schema27Rows(TruthRow).NextTag
    Loop
    If TruthFailure = 0 Then End 1
Case "publication-budget"
    For Bucket As Integer = 0 To FINDING_HASH_SIZE - 1
        FindingHashBucketCounts(Bucket) = &H7FFFFFFF
    Next Bucket
    TruthFailure = -1
Case "condition-budget"
    Dim As UByte BudgetUnevaluated(), BudgetReported()
    Dim As FormalSpanFinding BudgetPending()
    Dim As String BudgetMessages(), BudgetFailure
    Dim As LongInt BudgetCount, BudgetWork
    If EnumTruthConditions(TruthRoot, BudgetUnevaluated(), BudgetReported(), BudgetPending(), _
        BudgetMessages(), BudgetCount, BudgetWork, BudgetFailure) Then End 1
    If Len(BudgetFailure) = 0 OrElse FindingCount <> 0 Then End 1
    Print "Enum truth condition-budget passed": End 0
Case "query-provenance"
    Dim As LongInt QueryMax, QueryHeads(), QueryNext(), QueryWork = FormalSpanWorkBudget(), QueryCount
    Dim As UByte QueryUnevaluated()
    ExpressionProvenanceIndex QueryMax, QueryUnevaluated(), QueryHeads(), QueryNext(), QueryWork
    If QueryWork < 0 Then End 1
    TruthRow = Schema27First("K")
    Do While TruthRow > 0
        If Schema27Value(TruthRow, 3) = "original-iif-inputs" Then
            Dim As LongInt ResultId = Schema27Number(TruthRow, 2)
            If QueryUnevaluated(ResultId) Then
                Dim As String QueryPayload = Schema27Value(TruthRow, 4)
                For Ordinal As Integer = 0 To 2
                    Dim As LongInt InputId
                    If FblintParseSemanticInteger(FblintTsvField(QueryPayload, Ordinal), InputId) = 0 Then End 1
                    If QueryUnevaluated(InputId) = 0 Then End 1
                Next Ordinal
                QueryCount += 1
            End If
        End If
        TruthRow = Schema27Rows(TruthRow).NextTag
    Loop
    If QueryCount <> 3 Then Print "Enum truth unexpected query count: "; QueryCount: End 1
    Print "Enum truth query-provenance passed": End 0
End Select
RunEnumTruthChecks TruthRoot
If TruthFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "Enum truth unexpected publication: "; TruthMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> TruthExpected Then
        Print "Enum truth unexpected result: "; TruthMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
    If TruthMode = "repeat" Then
        RunEnumTruthChecks TruthRoot
        If OperationalErrorCount <> 0 OrElse FindingCount <> TruthExpected Then End 1
    End If
End If
If EnumValueCount <> 0 OrElse UBound(EnumValues) <> -1 OrElse UBound(EnumSummaries) <> -1 Then End 1
Print "Enum truth "; TruthMode; " passed; findings="; FindingCount
End 0
' end of test_enum_truth_reader.bas
