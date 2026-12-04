' Project: fb-linter performance policy
' File: fb_linter_unnecessary_value_param_rules.bi
' Purpose: Review expensive ByVal parameters without mutation through their accepted uses.
' Responsibilities: Original formals, candidate mutability and native copy/lifetime traits.
' This file intentionally does NOT rewrite ABI, infer hidden aliases or offer signature edits.

#Ifndef FB_LINTER_UNNECESSARY_VALUE_PARAM_RULES_BI
#Define FB_LINTER_UNNECESSARY_VALUE_PARAM_RULES_BI
#Include Once "fb_linter_native_lifetime.bi"
#Include Once "fb_linter_native_copy_access.bi"

#Include Once "fb_linter_formal_spans.bi"
#Include Once "fb_linter_parameter_api_index.bi"
#Include Once "fb_linter_native_macro_formals.bi"

Const UNNECESSARY_VALUE_PARAM_RULE As String = "FBL-PERF-002"
Const UNNECESSARY_VALUE_PARAM_CATEGORY As String = "performance"
Const UNNECESSARY_VALUE_PARAM_FINDING_LIMIT As LongInt = 4096

Type UnnecessaryValueParamFinding
    Site As FormalSpanFinding
    NameText As String
End Type

' -------------------------------------------------------------------------
' Expensive types and closed procedure interfaces
' -------------------------------------------------------------------------


Private Function UnnecessaryValueParamExpensive(ByVal ParameterId As LongInt, _
    States() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    With ContractSymbols(ParameterId)
        Return NativeCopyTypeCost(ParameterId, States(), WorkLeft, FailureText)
    End With
End Function

Private Function UnnecessaryValueParamProcedure(ByVal ProcedureId As LongInt) As Integer
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" OrElse _
           .BodyHasOpaqueCode OrElse .BodyStartLine < 1 OrElse .BodyEndLine < .BodyStartLine OrElse _
           .OverrideId <> 0 Then Return 0
        If Options.AvoidBreakingExportedApi AndAlso _
           ((.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT) <> 0 OrElse _
            Len(.AliasText) > 0 OrElse (.ProcedureAttributes And _
            (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT)) <> 0) Then Return 0
        Return (Schema20Choice(.ProcedureKind, "|sub|function|operator|property|constructor|") <> 0)
    End With
End Function

' Mutability belongs to the candidate value, not every other statement in its
' body. Selected argument formals distinguish const/value calls from mutable
' references. Interface changes remain review advice and never automatic edits.
Private Function UnnecessaryValueParamIndex(ByRef Context As ParameterApiIndex, _
    ParameterUnsafe() As UByte, DefinitionCounts() As UByte, _
    ParameterDefinitionCounts() As UByte, CopyTypeStates() As UByte, GeneratedFormals() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Bound = UBound(ContractSymbols), VariableParameters()
    Dim As UByte Candidates(), ReadBindings(), NativeUnsafe()
    ReDim VariableParameters(0 To Bound), Candidates(0 To Bound)
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt Slot = Context.Slots(ParameterId)
        If Slot = 0 OrElse ContractParameters(Slot - 1).ModeText <> "byval" Then Continue For
        If UnnecessaryValueParamExpensive(ParameterId, CopyTypeStates(), WorkLeft, FailureText) = 0 Then
            If Len(FailureText) > 0 Then Return 0
            Continue For
        End If
        Dim As LongInt VariableId = ContractParameters(Slot - 1).VariableId
        If VariableId < 1 OrElse VariableId > Bound OrElse VariableParameters(VariableId) <> 0 Then
            FailureText = "value-parameter body identity is invalid": Return 0
        End If
        VariableParameters(VariableId) = ParameterId: Candidates(VariableId) = 1
    Next ParameterId
    If NativeCopyReadAccess(Candidates(), ReadBindings(), NativeUnsafe(), WorkLeft, FailureText) = 0 Then Return 0
    For VariableId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If NativeUnsafe(VariableId) AndAlso VariableParameters(VariableId) > 0 Then _
            ParameterUnsafe(VariableParameters(VariableId)) = 1
    Next VariableId
    Dim As LongInt RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = ParameterApiCanonical(Schema27Number(RowIndex, 2))
        If SymbolId > 0 AndAlso SymbolId <= Bound Then
            If Schema27Value(RowIndex, 3) = "procedure-definition" Then
                If DefinitionCounts(SymbolId) = 255 Then FailureText = "value-parameter definition count overflow": Return 0
                DefinitionCounts(SymbolId) += 1
            ElseIf Schema27Value(RowIndex, 3) = "parameter-definition" Then
                If ParameterDefinitionCounts(SymbolId) = 255 Then FailureText = "value-parameter formal count overflow": Return 0
                ParameterDefinitionCounts(SymbolId) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Integer NeedGenerated
    For ParameterId As LongInt = 1 To Bound
        If ContractSymbols(ParameterId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso Schema27Value(Schema27Find("K", "symbol", _
           LTrim(Str(ParameterId)), "formal-span-kind"), 4) = "generated" Then NeedGenerated = -1
    Next ParameterId
    If NeedGenerated Then
        Dim As UByte NativeDefinitions(), NativeParameters()
        If NativeMacroFormalDefinitions(NativeDefinitions(), NativeParameters(), GeneratedFormals(), WorkLeft, FailureText) = 0 Then Return 0
        For SymbolId As LongInt = 1 To Bound
            If DefinitionCounts(SymbolId) = 0 Then DefinitionCounts(SymbolId) = NativeDefinitions(SymbolId)
            If ParameterDefinitionCounts(SymbolId) = 0 Then ParameterDefinitionCounts(SymbolId) = NativeParameters(SymbolId)
        Next SymbolId
    End If
    Dim As LongInt BindingId
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt VariableId = ParameterApiCanonical(Schema27Number(RowIndex, 1))
            If VariableId > 0 AndAlso VariableId <= Bound Then
                Dim As LongInt ParameterId = VariableParameters(VariableId)
                If ParameterId > 0 Then
                    If NativeUnsafe(VariableId) OrElse ReadBindings(BindingId) = 0 Then ParameterUnsafe(ParameterId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic diagnostic pass
' -------------------------------------------------------------------------

Sub RunUnnecessaryValueParamChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(UNNECESSARY_VALUE_PARAM_RULE, _
           UNNECESSARY_VALUE_PARAM_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: value-parameter compiler facts are unavailable for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "formal-passing-modes"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "source-call-bindings"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "direct-source-writes"), 3) <> "available" OrElse _
           Schema20Choice(Schema27Value(Schema27Find("CAP", ModuleText, _
               "source-access-roles"), 3), "|partial|available|") = 0 Then
            RecordAnalysisFailure "fb-linter: value-parameter source contracts are incomplete for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = 8 * SCHEMA27_ROW_LIMIT, Bound = UBound(ContractSymbols)
    Dim As UByte CopyTypeStates()
    ReDim CopyTypeStates(0 To Bound)
    Dim As String FailureText
    Dim As ParameterApiIndex Context
    If IndexParameterApis(Context, 0, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt GeneratedFormals()
    ReDim GeneratedFormals(0 To Bound)
    Dim As UByte ParameterUnsafe()
    Dim As UByte DefinitionCounts(), ParameterDefinitionCounts()
    ReDim ParameterUnsafe(0 To Bound)
    ReDim DefinitionCounts(0 To Bound)
    ReDim ParameterDefinitionCounts(0 To Bound)
    If UnnecessaryValueParamIndex(Context, ParameterUnsafe(), _
       DefinitionCounts(), ParameterDefinitionCounts(), CopyTypeStates(), GeneratedFormals(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "value-parameter work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If

    Dim As UnnecessaryValueParamFinding Findings(0 To UNNECESSARY_VALUE_PARAM_FINDING_LIMIT - 1)
    Dim As LongInt FindingCount
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt Slot = Context.Slots(ParameterId)
        If Slot = 0 Then Continue For
        Dim As LongInt ProcedureId = Context.Owners(ParameterId)
        With ContractParameters(Slot - 1)
            If .ModeText <> "byval" OrElse .VariableId < 1 OrElse _
               .VariableId > Bound Then Continue For
        End With
        If UnnecessaryValueParamProcedure(ProcedureId) = 0 OrElse _
           DefinitionCounts(ProcedureId) <> 1 OrElse _
           ParameterDefinitionCounts(ParameterId) <> 1 OrElse ParameterUnsafe(ParameterId) OrElse _
           Schema27Value(Schema27Find("K", "symbol", LTrim(Str(ParameterId)), _
               "formal-written-mode"), 4) <> "1" OrElse _
           Schema20Choice(Schema27Value(Schema27Find("K", "symbol", LTrim(Str(ParameterId)), _
               "formal-span-kind"), 4), "|physical|generated|") = 0 OrElse _
           UnnecessaryValueParamExpensive(ParameterId, CopyTypeStates(), WorkLeft, FailureText) = 0 Then Continue For
        Dim As LongInt VariableId = ContractParameters(Slot - 1).VariableId
        If Schema27Value(Schema27Find("K", "symbol", LTrim(Str(VariableId)), _
           "direct-source-write"), 4) <> "0" Then Continue For
        If FindingCount >= UNNECESSARY_VALUE_PARAM_FINDING_LIMIT Then _
            FailureText = "value-parameter finding limit exceeded": Exit For
        If GeneratedFormals(ParameterId) > 0 Then
            If NativeMacroFormalSite(GeneratedFormals(ParameterId), Findings(FindingCount).Site, WorkLeft, FailureText) = 0 Then Exit For
        Else
            If ParameterApiSite(RootPath, Context, ParameterId, ProcedureId, _
               Findings(FindingCount).Site, FailureText) = 0 Then Exit For
        End If
        Findings(FindingCount).NameText = ParameterApiName(ParameterId, _
            ContractParameters(Slot - 1).Ordinal)
        If GeneratedFormals(ParameterId) > 0 AndAlso Len(Findings(FindingCount).Site.NameText) > 0 Then _
            Findings(FindingCount).NameText = Findings(FindingCount).Site.NameText
        FindingCount += 1
    Next ParameterId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "value-parameter work budget exceeded"
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For IndexValue As LongInt = 0 To FindingCount - 1
        With Findings(IndexValue)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                UNNECESSARY_VALUE_PARAM_RULE, "ByVal parameter '" + _
                .NameText + "' is expensive to copy and not modified through its accepted uses; " + _
                "review ByRef As Const while preserving ABI, value snapshots, copy and lifetime effects.", UNNECESSARY_VALUE_PARAM_CATEGORY
        End With
    Next IndexValue
End Sub

#EndIf
' end of fb_linter_unnecessary_value_param_rules.bi
