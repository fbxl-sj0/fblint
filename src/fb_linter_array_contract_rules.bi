' Project: fb-linter
' File: fb_linter_array_contract_rules.bi
' Purpose: Review fixed descriptors supplied to source procedures that resize them.
' Responsibilities: Selected callees, body variables and actual BYDESC arguments.
' This file intentionally does NOT reject ordinary fixed-array BYDESC calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_CONTRACT_RULES_BI
#Define FB_LINTER_ARRAY_CONTRACT_RULES_BI

Sub RunArrayContractChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       RuleIsEnabled("FBL-ARR-010", "arr") = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: array call inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt Aliases(), VariableParameters(), DescriptorOwners()
    Dim As UByte ResizedParameters(), Pending()
    ReDim Aliases(0 To UBound(ContractSymbols)): ReDim VariableParameters(0 To UBound(ContractSymbols))
    ReDim DescriptorOwners(0 To UBound(ContractSymbols))
    ReDim ResizedParameters(0 To ContractParameterCount): ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "array-descriptor" Then
            Dim As LongInt DescriptorId = ContractResolveSymbol(Schema27Number(RowIndex, 4), Aliases(), WorkLeft)
            If DescriptorId > 0 Then DescriptorOwners(DescriptorId) = ContractResolveSymbol(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Store index+1 because zero is a valid parameter index in the contracts.
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractParameters(ParameterIndex).ModeText <> "bydesc" Then Continue For
        Dim As LongInt VariableId = ContractParameters(ParameterIndex).VariableId
        If VariableId > 0 Then VariableParameters(VariableId) = ParameterIndex + 1
    Next ParameterIndex
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ArrayResizeRuntime(NodeId) = 0 OrElse Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As LongInt ArrayId = ArrayStorageArgument(MemorySizeArgument(NodeId, 0, WorkLeft), DescriptorOwners(), Aliases(), WorkLeft)
        If ArrayId < 1 OrElse VariableParameters(ArrayId) < 1 Then Continue For
        Dim As LongInt OwnerId = ContractNodes(NodeId).OwnerId
        If OwnerId < 1 OrElse ContractSymbols(OwnerId).BodyHasOpaqueCode OrElse ContractSymbols(ArrayId).OwnerId <> OwnerId Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If ArrayStorageUnconditional(StatementRow, WorkLeft) Then ResizedParameters(VariableParameters(ArrayId) - 1) = 1
    Next NodeId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse ContractNodes(NodeId).CallKind <> "direct" OrElse _
           Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
        If ProcedureId < 1 OrElse ContractSymbols(ProcedureId).OriginText <> "source" OrElse ContractSymbols(ProcedureId).BodyHasOpaqueCode Then Continue For
        Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
        Do While ParameterIndex >= 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If ResizedParameters(ParameterIndex) Then
                Dim As LongInt InputRow = MemorySemanticArgumentExpression(NodeId, ContractParameters(ParameterIndex).Ordinal, WorkLeft)
                Dim As LongInt ArrayId = ContractResolveSymbol(Schema27Number(InputRow, 13), Aliases(), WorkLeft)
                If ArrayId > 0 AndAlso ContractSymbols(ArrayId).ArrayRank > 0 AndAlso ContractSymbols(ArrayId).ArrayIsRuntime = 0 AndAlso _
                   (ContractSymbols(ArrayId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse ContractSymbols(ArrayId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD) Then _
                    Pending(InputRow) = 1
            End If
            ParameterIndex = ContractParameters(ParameterIndex).NextParameter - 1
        Loop
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: array contract work budget exceeded for " + RootPath: Exit Sub
    For InputRow As LongInt = 1 To UBound(Pending)
        If Pending(InputRow) Then NumericSemanticReport RootPath, InputRow, 0, "FBL-ARR-010", _
            "selected BYDESC callee resizes this fixed array descriptor; the runtime rejects resizing fixed storage.", "arr"
    Next InputRow
End Sub

#EndIf
' end of fb_linter_array_contract_rules.bi
