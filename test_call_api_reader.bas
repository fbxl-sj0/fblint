' Project: fb-linter regression tests
' File: test_call_api_reader.bas
' Purpose: Verify native call policies and failure gates in production code.
' Responsibilities: Exact selected-call inputs and atomic publication.
' This file intentionally does NOT provide rule adapters or run sample calls.

Dim As String ApiModelPath = Command(1), ApiMode = Command(2), ApiRoot = Command(3)
Dim As String ApiTypes()
Dim As LongInt ApiIds(), ApiRow, ApiCall, ApiArgument, ApiParameter, ApiProcedure, ApiVirtualCall
Dim As Integer ApiExpected = 7, ApiFailure
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
SelectedRules(0) = "FBL-API-007": SelectedRules(1) = "FBL-API-008"
SelectedRules(2) = "FBL-API-011": SelectedRuleCount = 3
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(ApiModelPath, ApiTypes(), ApiIds()) = 0 Then
    If ApiMode = "reject-model" Then Print "Call API reject-model passed": End 0
    Print "Call API model rejected: "; Schema27Failure: End 2
End If
If ApiMode = "reject-model" Then Print "Call API malformed model accepted": End 1
If CaptureSemanticContracts(ApiModelPath, ApiTypes(), ApiIds(), "27") = 0 Then End 2
If ApiMode = "debug-uncached" Then Schema27FieldCacheBudget = 0
For ApiCall = 1 To UBound(ContractNodes)
    With ContractNodes(ApiCall)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        ApiProcedure = .SymbolId
        If .CallKind = "virtual" Then ApiProcedure = .StaticTargetId
        If ApiProcedure < 1 OrElse ApiProcedure > UBound(ContractSymbols) Then Continue For
        If ContractSymbols(ApiProcedure).NameText <> "PROBE" Then Continue For
        ApiArgument = .RightId
        If ApiArgument > 0 Then ApiParameter = ContractNodes(ApiArgument).SymbolId
        Exit For
    End With
Next ApiCall
If ApiProcedure = 0 OrElse ApiArgument = 0 Then Print "Call API fixture has no Probe argument": End 1
For ApiRow = 1 To UBound(ContractNodes)
    If ContractNodes(ApiRow).CallKind = "virtual" Then ApiVirtualCall = ApiRow: Exit For
Next ApiRow
Select Case ApiMode
Case "debug", "debug-uncached"
    Dim As ParameterApiIndex ApiContext
    Dim As LongInt ApiWork = FormalSpanWorkBudget()
    Dim As String ApiError
    If IndexParameterApis(ApiContext, 0, ApiWork, ApiError, -1) = 0 Then Print ApiError: End 1
    ApiRow = Schema27First("K")
    Do While ApiRow > 0
        If Schema20Choice(Schema27Value(ApiRow, 3), "|call-argument-expression|constant-symbol|constant-atom-kind|bound-value-symbol|") Then
            Print Schema27LineText(ApiRow)
            If Schema27Value(ApiRow, 3) = "bound-value-symbol" Then
                Print "cached="; Schema27Value(ApiRow, 4); " raw="; Schema27UncachedValue(ApiRow, 4); " symbol-row="; Schema27Find("S", Schema27Value(ApiRow, 4))
            End If
        End If
        ApiRow = Schema27Rows(ApiRow).NextTag
    Loop
    For ApiRow = 1 To UBound(ContractSymbols)
        If ApiContext.Slots(ApiRow) > 0 Then
            Print "SLOT "; ApiRow; " owner="; ApiContext.Owners(ApiRow); " type="; ContractSymbols(ApiRow).DataTypeId; " ordinal="; ContractParameters(ApiContext.Slots(ApiRow)-1).Ordinal
        End If
    Next ApiRow
Case "disabled": Options.SemanticAnalysis = 0: ApiExpected = 0
Case "unavailable": Schema27FactsComplete = 0: ApiFailure = -1
Case "contract-unavailable": ContractFactsComplete = 0: ApiFailure = -1
Case "source-revision": ApiFailure = -1
Case "missing-calls", "missing-atoms", "missing-bound", "missing-inputs", "missing-ast"
    Dim As String Capability
    Select Case ApiMode
    Case "missing-calls": Capability = "source-call-bindings"
    Case "missing-atoms": Capability = "parsed-constant-symbols"
    Case "missing-bound": Capability = "bound-expression-symbols"
    Case "missing-inputs": Capability = "selected-call-argument-inputs"
    Case "missing-ast": Capability = "lowered-ast"
    End Select
    ApiRow = Schema27Find("CAP", "1", Capability)
    If ApiRow = 0 Then End 1
    Schema27Rows(ApiRow).KeyText = "fixture-missing-capability": ApiFailure = -1
Case "invalid-callee"
    ContractNodes(ApiCall).SymbolId = UBound(ContractSymbols) + 1: ApiFailure = -1
Case "invalid-argument"
    ContractNodes(ApiCall).RightId = UBound(ContractNodes) + 1: ApiFailure = -1
Case "cyclic-arguments"
    ContractNodes(ApiArgument).RightId = ApiArgument: ApiFailure = -1
Case "invalid-argument-class"
    ContractNodes(ApiArgument).ClassId = 17: ApiFailure = -1
Case "invalid-formal-owner"
    ContractNodes(ApiArgument).SymbolId = ApiProcedure: ApiFailure = -1
Case "missing-original-input"
    ApiRow = Schema27Find("K", "node", LTrim(Str(ApiArgument)), "call-argument-expression")
    If ApiRow = 0 Then End 1
    Schema27Rows(ApiRow).KeyText = "fixture-missing-input": ApiFailure = -1
Case "missing-original-expression"
    ApiRow = Schema27Find("E", Schema27Value(Schema27Find("K", "node", LTrim(Str(ApiArgument)), "call-argument-expression"), 4))
    If ApiRow = 0 Then End 1
    Schema27Rows(ApiRow).KeyText = "fixture-missing-expression": ApiFailure = -1
Case "formal-budget"
    ContractSymbols(ApiProcedure).ExplicitCount = ContractParameterCount + 1: ApiFailure = -1
Case "invalid-virtual-count", "invalid-virtual-type", "invalid-virtual-mode", "invalid-virtual-static-target"
    If ApiVirtualCall = 0 Then End 1
    Dim As LongInt SignatureId = ContractNodes(ApiVirtualCall).SymbolId
    Dim As LongInt SignatureSlot = ContractParameterAt(SignatureId, 1)
    If SignatureSlot < 0 Then End 1
    Select Case ApiMode
    Case "invalid-virtual-count": ContractSymbols(SignatureId).ExplicitCount -= 1
    Case "invalid-virtual-type": ContractSymbols(ContractParameters(SignatureSlot).SymbolId).DataTypeId = 11
    Case "invalid-virtual-mode": ContractParameters(SignatureSlot).ModeText = "byref"
    Case "invalid-virtual-static-target": ContractNodes(ApiVirtualCall).StaticTargetId = ApiProcedure
    End Select
    ApiFailure = -1
End Select
RunCallArgumentRuleChecks ApiRoot
If Left(ApiMode, 5) = "debug" Then
    Print "Call API debug findings="; FindingCount; " failures="; OperationalErrorCount
    End 0
End If
If ApiFailure Then
    If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
        Print "Call API unexpected publication: "; ApiMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
Else
    If OperationalErrorCount <> 0 OrElse FindingCount <> ApiExpected Then
        Print "Call API unexpected result: "; ApiMode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
    End If
    If ApiMode = "repeat" Then
        RunCallArgumentRuleChecks ApiRoot
        If OperationalErrorCount <> 0 OrElse FindingCount <> ApiExpected Then End 1
    End If
End If
Print "Call API "; ApiMode; " passed; findings="; FindingCount
End 0
' end of test_call_api_reader.bas
