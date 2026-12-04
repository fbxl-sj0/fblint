' Project: fb-linter regression tests
' File: test_enum_cast_reader.bas
' Purpose: Exercise the production enum cast pass and its failure boundaries.
' Responsibilities: Exact rule selection, native identities and atomic results.
' This file intentionally does NOT parse casts or duplicate the rule policy.

Dim As String EnumCastModel = Command(1), EnumCastMode = Command(2), EnumCastRoot = Command(3)
Dim As String EnumCastTypes()
Dim As LongInt EnumCastIds(), EnumCastExpected = ValLng(Command(4)), EnumCastRow
Dim As Integer EnumCastFailure
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "portable"
SelectedRules(0) = "FBL-ENUM-002": SelectedRuleCount = 1
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(EnumCastModel, EnumCastTypes(), EnumCastIds()) = 0 Then
    If EnumCastMode = "reject-model" Then Print "Enum cast reject-model passed": End 0
    Print "Enum cast model rejected: "; Schema27Failure: End 2
End If
If EnumCastMode = "reject-model" Then Print "Enum cast malformed model accepted": End 1
If CaptureSemanticContracts(EnumCastModel, EnumCastTypes(), EnumCastIds(), "27") = 0 Then End 2
Select Case EnumCastMode
Case "disabled": Options.SemanticAnalysis = 0: EnumCastExpected = 0
Case "ignored": IgnoredRules(0) = "FBL-ENUM-002": IgnoredRuleCount = 1: EnumCastExpected = 0
Case "unavailable": Schema27FactsComplete = 0: EnumCastFailure = -1
Case "contract-unavailable": ContractFactsComplete = 0: EnumCastFailure = -1
Case "unknown-producer": FblintSemanticCompilerVersion = "unknown": EnumCastFailure = -1
Case "source-revision": EnumCastFailure = -1
Case "missing-cast-capability", "missing-enum-capability"
    Dim As String CapabilityText = "explicit-cast-inputs"
    If EnumCastMode = "missing-enum-capability" Then CapabilityText = "enum-declaration-inputs"
    EnumCastRow = Schema27Find("CAP", "1", CapabilityText)
    If EnumCastRow = 0 Then End 1
    Schema27Rows(EnumCastRow).KeyText = "fixture-missing-capability": EnumCastFailure = -1
Case "invalid-value", "invalid-canonical"
    EnumCastRow = Schema27First("K")
    Do While EnumCastRow > 0
        If Schema27Value(EnumCastRow, 3) = "enum-element-input" Then
            Dim As LongInt RawId = Schema27Number(EnumCastRow, 2), SymbolId = EnumCanonicalSymbolId(RawId)
            If SymbolId = 0 Then End 1
            If EnumCastMode = "invalid-value" Then
                ContractSymbols(SymbolId).ConstantKey = ""
            Else
                ContractSymbols(RawId).CanonicalId = UBound(ContractSymbols) + 1
            End If
            EnumCastFailure = -1: Exit Do
        End If
        EnumCastRow = Schema27Rows(EnumCastRow).NextTag
    Loop
    If EnumCastFailure = 0 Then End 1
Case "missing-value", "foreign-operand", "missing-range"
    EnumCastRow = Schema27First("EX")
    Do While EnumCastRow > 0
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(EnumCastRow, 1))
        If Schema27Value(EnumCastRow, 2) = "cast" AndAlso Schema27Number(ExpressionRow, 8) = 16 AndAlso _
           EnumIsScalarType(Schema27Number(ExpressionRow, 12), FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) Then
            Dim As LongInt TargetRow
            Select Case EnumCastMode
            Case "missing-value": TargetRow = Schema27Find("C", "expression", Schema27Value(ExpressionRow, 1))
            Case "missing-range": TargetRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
            Case "foreign-operand": TargetRow = Schema27Find("E", Schema27Value(EnumCastRow, 4))
            End Select
            If TargetRow = 0 Then End 1
            If EnumCastMode = "foreign-operand" Then
                Schema27Rows(TargetRow).ModuleOrdinal = Schema27Count("M") + 1
            Else
                Schema27Rows(TargetRow).KeyText = "fixture-missing-native-fact"
            End If
            EnumCastFailure = -1: Exit Do
        End If
        EnumCastRow = Schema27Rows(EnumCastRow).NextTag
    Loop
    If EnumCastFailure = 0 Then End 1
Case "publication-budget"
    For Bucket As Integer = 0 To FINDING_HASH_SIZE - 1
        FindingHashBucketCounts(Bucket) = &H7FFFFFFF
    Next Bucket
    EnumCastFailure = -1
End Select
RunEnumCastChecks EnumCastRoot
If EnumCastFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "Enum cast unexpected publication: "; EnumCastMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> EnumCastExpected Then
        Print "Enum cast unexpected result: "; EnumCastMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
    If EnumCastMode = "repeat" Then
        RunEnumCastChecks EnumCastRoot
        If OperationalErrorCount <> 0 OrElse FindingCount <> EnumCastExpected Then End 1
    End If
End If
If EnumValueCount <> 0 OrElse UBound(EnumValues) <> -1 OrElse UBound(EnumSummaries) <> -1 Then End 1
Print "Enum cast "; EnumCastMode; " passed; findings="; FindingCount
End 0
' end of test_enum_cast_reader.bas
