' Project: fb-linter regression tests
' File: test_parameter_api_reader.bas
' Purpose: Exercise native API failure gates through the production consumer.
' Responsibilities: Accepted models, formal closure and atomic publication.
' This file intentionally does NOT provide rule adapters. The build helper
' appends this entry to fb_linter.bas before its command-line entry point.

Dim As String ApiModelPath = Command(1), ApiMode = Command(2), ApiRoot = Command(3)
Dim As String ApiLatestTypes()
Dim As LongInt ApiCanonicalIds(), ApiRow, ApiParameterId, ApiProcedureId, ApiSlot
Dim As Integer ApiExpected = 7, ApiFailure
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1
SelectedRules(0) = "FBL-API-001": SelectedRules(1) = "FBL-API-006"
SelectedRules(2) = "FBL-API-009": SelectedRules(3) = "FBL-API-010"
SelectedRules(4) = "FBL-API-003": SelectedRuleCount = 5
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(ApiModelPath, ApiLatestTypes(), ApiCanonicalIds()) = 0 Then End 2
If CaptureSemanticContracts(ApiModelPath, ApiLatestTypes(), ApiCanonicalIds(), "27") = 0 Then End 2
For ApiRow = 1 To UBound(ContractSymbols)
    If ContractSymbols(ApiRow).NameText = "PROBE" AndAlso ParameterApiProcedure(ApiRow) Then ApiProcedureId = ApiRow: Exit For
Next ApiRow
If ApiProcedureId = 0 Then Print "API fixture lacks its source procedure": End 1
ApiSlot = ContractSymbols(ApiProcedureId).FirstParameter
Do While ApiSlot > 0
    ApiParameterId = ContractParameters(ApiSlot - 1).SymbolId
    If ContractParameters(ApiSlot - 1).Ordinal = 0 Then Exit Do
    ApiSlot = ContractParameters(ApiSlot - 1).NextParameter
Loop
If ApiSlot = 0 Then End 1

Select Case ApiMode
Case "disabled": Options.SemanticAnalysis = 0: ApiExpected = 0
Case "unavailable": Schema27FactsComplete = 0: ApiFailure = -1
Case "contract-unavailable": ContractFactsComplete = 0: ApiFailure = -1
Case "source-revision": ApiFailure = -1
Case "missing-capability"
    ApiRow = Schema27Find("CAP", "1", "formal-default-inputs")
    If ApiRow = 0 Then End 1
    Schema27Rows(ApiRow).KeyText = "fixture-missing-capability": ApiFailure = -1
Case "missing-ast"
    ApiRow = Schema27Find("CAP", "1", "lowered-ast")
    If ApiRow = 0 Then End 1
    Schema27Rows(ApiRow).KeyText = "fixture-missing-ast": ApiFailure = -1
Case "missing-macro-references"
    ApiRow = Schema27Find("CAP", "1", "macro-reference-origins")
    If ApiRow = 0 Then End 1
    Schema27Rows(ApiRow).KeyText = "fixture-missing-macro-references": ApiFailure = -1
Case "invalid-body-variable"
    For ApiRow = 0 To ContractParameterCount - 1
        If ContractParameters(ApiRow).VariableId > 0 AndAlso _
           ParameterApiPrivate(ContractSymbols(ContractParameters(ApiRow).SymbolId).OwnerId) Then
            ContractParameters(ApiRow).VariableId = UBound(ContractSymbols) + 1: Exit For
        End If
    Next ApiRow
    If ApiRow = ContractParameterCount Then End 1
    ApiFailure = -1
Case "read-parent-budget"
    For ApiRow = 1 To UBound(ContractNodes)
        With ContractNodes(ApiRow)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso .LeftId > 0 AndAlso _
               .OwnerId > 0 AndAlso .ParentId > 0 Then
                If ParameterApiPrivate(.OwnerId) AndAlso _
                   ContractNodes(.ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
                    ContractNodes(.ParentId).ParentId = .ParentId: Exit For
                End If
            End If
        End With
    Next ApiRow
    If ApiRow > UBound(ContractNodes) Then End 1
    ApiFailure = -1
Case "slot-budget"
    ContractParameterCount = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES + 1: ApiFailure = -1
Case "count-budget"
    ContractSymbols(ApiProcedureId).ExplicitCount = ContractParameterCount + 1: ApiFailure = -1
Case "missing-slot"
    ContractSymbols(ApiProcedureId).FirstParameter = ContractParameters(ContractSymbols(ApiProcedureId).FirstParameter - 1).NextParameter
    ApiFailure = -1
Case "cyclic-slots"
    ContractParameters(ApiSlot - 1).NextParameter = ApiSlot: ApiFailure = -1
Case "invalid-identity"
    ContractParameters(ApiSlot - 1).SymbolId = UBound(ContractSymbols) + 1: ApiFailure = -1
Case "invalid-ordinal"
    ContractParameters(ApiSlot - 1).Ordinal = ContractSymbols(ApiProcedureId).ExplicitCount: ApiFailure = -1
Case "missing-default-node"
    ContractSymbols(ApiParameterId).DefaultNodeId = 0: ApiFailure = -1
Case "missing-original-default"
    Dim As LongInt PreviousRow
    ApiRow = Schema27First("K")
    Do While ApiRow > 0
        If Schema27Value(ApiRow, 1) = "symbol" AndAlso Schema27Value(ApiRow, 2) = LTrim(Str(ApiParameterId)) AndAlso _
           Schema27Value(ApiRow, 3) = "formal-default-expression" Then Exit Do
        PreviousRow = ApiRow: ApiRow = Schema27Rows(ApiRow).NextTag
    Loop
    If ApiRow = 0 Then End 1
    If PreviousRow > 0 Then
        Schema27Rows(PreviousRow).NextTag = Schema27Rows(ApiRow).NextTag
    Else
        Schema27TagHeads(Schema27Tag("K")) = Schema27Rows(ApiRow).NextTag
    End If
    ApiFailure = -1
Case "invalid-formal-class"
    ContractSymbols(ApiParameterId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR: ApiFailure = -1
Case "invalid-formal-mode"
    ContractParameters(ApiSlot - 1).ModeText = "fixture-invalid-mode": ApiFailure = -1
Case "missing-original-expression"
    ApiRow = Schema27Find("K", "symbol", LTrim(Str(ApiParameterId)), "formal-default-expression")
    If ApiRow = 0 Then End 1
    ApiRow = Schema27Find("E", Schema27Value(ApiRow, 4))
    If ApiRow = 0 Then End 1
    Schema27Rows(ApiRow).KeyText = "fixture-missing-default-expression": ApiFailure = -1
Case "nonoptional-default"
    ContractParameters(ApiSlot - 1).OptionalFlag = 0: ApiFailure = -1
Case "duplicate-ordinal"
    Dim As LongInt OtherSlot = ContractSymbols(ApiProcedureId).FirstParameter
    Do While OtherSlot > 0
        If OtherSlot <> ApiSlot Then ContractParameters(OtherSlot - 1).Ordinal = 0: Exit Do
        OtherSlot = ContractParameters(OtherSlot - 1).NextParameter
    Loop
    If OtherSlot = 0 Then End 1
    ApiFailure = -1
End Select

RunParameterApiChecks ApiRoot
If ApiFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "API unexpected publication: "; ApiMode; " failures="; OperationalErrorCount; " findings="; FindingCount
        End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> ApiExpected Then
        Print "API unexpected result: "; ApiMode; " failures="; OperationalErrorCount; " findings="; FindingCount
        End 1
    End If
    If ApiMode = "repeat" Then
        RunParameterApiChecks ApiRoot
        If OperationalErrorCount <> 0 OrElse FindingCount <> ApiExpected Then End 1
    End If
End If
Print "Parameter API "; ApiMode; " passed; findings="; FindingCount
End 0
' end of test_parameter_api_reader.bas
