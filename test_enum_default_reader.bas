' Project: fb-linter regression tests
' File: test_enum_default_reader.bas
' Purpose: Exercise production enum default storage and its failure boundaries.
' Responsibilities: Exact selection, native receipts and atomic publication.
' This file intentionally does NOT duplicate the storage policy or parse source.

Dim As String EnumDefaultModel = Command(1), EnumDefaultMode = Command(2), EnumDefaultRoot = Command(3)
Dim As String EnumDefaultTypes()
Dim As LongInt EnumDefaultIds(), EnumDefaultExpected = ValLng(Command(4)), EnumDefaultRow
Dim As Integer EnumDefaultFailure
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
SelectedRules(0) = "FBL-ENUM-004": SelectedRuleCount = 1
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(EnumDefaultModel, EnumDefaultTypes(), EnumDefaultIds()) = 0 Then
    If EnumDefaultMode = "reject-model" Then Print "Enum default reject-model passed": End 0
    Print "Enum default model rejected: "; Schema27Failure: End 2
End If
If EnumDefaultMode = "reject-model" Then Print "Enum default malformed model accepted": End 1
If CaptureSemanticContracts(EnumDefaultModel, EnumDefaultTypes(), EnumDefaultIds(), "27") = 0 Then End 2
Select Case EnumDefaultMode
Case "disabled": Options.SemanticAnalysis = 0: EnumDefaultExpected = 0
Case "ignored": IgnoredRules(0) = "FBL-ENUM-004": IgnoredRuleCount = 1: EnumDefaultExpected = 0
Case "unavailable": Schema27FactsComplete = 0: EnumDefaultFailure = -1
Case "contract-unavailable": ContractFactsComplete = 0: EnumDefaultFailure = -1
Case "unknown-producer": FblintSemanticCompilerVersion = "unknown": EnumDefaultFailure = -1
Case "source-revision": EnumDefaultFailure = -1
Case "missing-declaration-capability", "missing-enum-capability"
    Dim As String CapabilityText = "declaration-typing-inputs"
    If EnumDefaultMode = "missing-enum-capability" Then CapabilityText = "enum-declaration-inputs"
    EnumDefaultRow = Schema27Find("CAP", "1", CapabilityText)
    If EnumDefaultRow = 0 Then End 1
    Schema27Rows(EnumDefaultRow).KeyText = "fixture-missing-capability": EnumDefaultFailure = -1
Case "invalid-value", "invalid-canonical"
    EnumDefaultRow = Schema27First("K")
    Do While EnumDefaultRow > 0
        If Schema27Value(EnumDefaultRow, 3) = "enum-element-input" Then
            Dim As LongInt RawId = Schema27Number(EnumDefaultRow, 2), SymbolId = EnumCanonicalSymbolId(RawId)
            If SymbolId = 0 Then End 1
            If EnumDefaultMode = "invalid-value" Then
                ContractSymbols(SymbolId).ConstantKey = ""
            Else
                ContractSymbols(RawId).CanonicalId = UBound(ContractSymbols) + 1
            End If
            EnumDefaultFailure = -1: Exit Do
        End If
        EnumDefaultRow = Schema27Rows(EnumDefaultRow).NextTag
    Loop
    If EnumDefaultFailure = 0 Then End 1
Case "missing-declaration-range", "missing-contract-range"
    Dim As DeclarationInputGroup RangeGroups()
    Dim As DeclarationTypeInput RangeInputs()
    Dim As LongInt RangeGroupCount, RangeInputCount
    If IndexDeclarationTypes(RangeGroups(), RangeGroupCount, RangeInputs(), RangeInputCount) = 0 Then End 2
    Dim As Integer RangeChanged
    For Slot As LongInt = 1 To RangeInputCount
        With RangeInputs(Slot)
            Dim As String KindText = RangeGroups(.GroupSlot).KindText
            If EnumDefaultMode = "missing-contract-range" Then
                If KindText <> "extern" Then Continue For
            Else
                If Schema20Choice(KindText, "|dim|static|common|") = 0 Then Continue For
            End If
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(.SourceId)), Schema27Value(.PropertyRow, 3))
            If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Continue For
            Schema27Rows(LocationRow).KeyText = "fixture-missing-declaration-range": RangeChanged = -1
            If EnumDefaultMode = "missing-declaration-range" Then EnumDefaultFailure = -1
            Exit For
        End With
    Next Slot
    If RangeChanged = 0 Then End 1
Case "invalid-node", "node-cycle"
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM AndAlso .IsZeroFill AndAlso .FillByte = 0 Then
                If EnumDefaultMode = "invalid-node" Then
                    .LeftId = UBound(ContractNodes) + 1
                Else
                    .LeftId = NodeId
                End If
                EnumDefaultFailure = -1: Exit For
            End If
        End With
    Next NodeId
    If EnumDefaultFailure = 0 Then End 1
Case "publication-budget"
    For Bucket As Integer = 0 To FINDING_HASH_SIZE - 1
        FindingHashBucketCounts(Bucket) = &H7FFFFFFF
    Next Bucket
    EnumDefaultFailure = -1
Case "declaration-budget"
    Dim As UByte BudgetKinds()
    Dim As Long BudgetBindings(), BudgetLocations()
    Dim As LongInt BudgetWork
    Dim As String BudgetFailure
    If EnumDefaultDeclarations(BudgetKinds(), BudgetBindings(), BudgetLocations(), BudgetWork, BudgetFailure) Then End 1
    If Len(BudgetFailure) = 0 OrElse FindingCount <> 0 Then End 1
    Print "Enum default declaration-budget passed": End 0
End Select
RunEnumDefaultChecks EnumDefaultRoot
If EnumDefaultFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "Enum default unexpected publication: "; EnumDefaultMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> EnumDefaultExpected Then
        Print "Enum default unexpected result: "; EnumDefaultMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
    If EnumDefaultMode = "repeat" Then
        RunEnumDefaultChecks EnumDefaultRoot
        If OperationalErrorCount <> 0 OrElse FindingCount <> EnumDefaultExpected Then End 1
    End If
End If
If EnumValueCount <> 0 OrElse UBound(EnumValues) <> -1 OrElse UBound(EnumSummaries) <> -1 Then End 1
Print "Enum default "; EnumDefaultMode; " passed; findings="; FindingCount
End 0
' end of test_enum_default_reader.bas
