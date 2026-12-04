' Project: fb-linter
' File: fb_linter_unused_arguments.bi
' Purpose: Find unused caller-supplied arguments using accepted compiler facts.
' Responsibilities: Formal/body identity, interface exemptions and source sites.
' This file intentionally does NOT parse signatures or automatically remove slots.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_UNUSED_ARGUMENTS_BI
#Define FB_LINTER_UNUSED_ARGUMENTS_BI

Const UNUSED_ARGUMENT_MAX_WORK As LongInt = 5000000
' FBC ast.bi: an OFFSET may carry a procedure address, unlike a direct CALL.
' Procedure-valued nodes are retained separately from ordinary call targets.
Const UNUSED_ARGUMENT_PROC_SCAFFOLD As LongInt = 43

Type UnusedArgumentCandidate
    ProcedureId As LongInt
    DefinitionRow As LongInt
    NameText As String
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Compiler-owned interface and body evidence
' -------------------------------------------------------------------------

Function UnusedArgumentProcedure(ByVal ProcedureId As LongInt) As Integer
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" Then Return 0
        If .ProcedureKind <> "sub" AndAlso .ProcedureKind <> "function" AndAlso _
           .ProcedureKind <> "property-get" AndAlso .ProcedureKind <> "property-set" AndAlso _
           .ProcedureKind <> "constructor" Then Return 0
        If .BodyStartLine < 1 OrElse .BodyEndLine < .BodyStartLine OrElse _
           .BodyHasOperations = 0 OrElse .BodyHasOpaqueCode <> 0 Then Return 0
        If (.StatusFlags And DECLARATION_BUDGET_SYNTHETIC_ROUTINE) <> 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) <> 0 OrElse _
           Len(.AliasText) > 0 Then Return 0
        If (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or CONTRACT_PROC_ATTRIB_NAKED)) <> 0 OrElse _
           .OverrideId <> 0 OrElse .VirtualSlot <> 0 Then Return 0
    End With
    Return -1
End Function

Sub UnusedArgumentCallbackTargets(Targets() As Integer, ByRef WorkLeft As LongInt)
    Dim As LongInt SymbolId
    ' Sparse compiler IDs reserve index zero as the invalid/no-symbol value.
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        SymbolId = ContractNodes(NodeId).SymbolId
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Continue For
        If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Continue For
        Select Case ContractNodes(NodeId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL, 0, 15, 21, 24, 30, 33, 34, 35, UNUSED_ARGUMENT_PROC_SCAFFOLD
            ' Calls do not make a procedure a callback. Compiler scaffolding
            ' does not supply a callable value to user code either.
            Continue For
        Case Else
            ' An address/value can escape this translation unit's call graph.
            ' Keep its established callback signature rather than guessing
            ' that an unreferenced slot can be removed from the interface.
            Targets(SymbolId) = -1
        End Select
    Next NodeId
End Sub

Function UnusedArgumentSite(ByVal DefinitionRow As LongInt, ByRef SitePath As String, _
    ByRef SiteLine As LongInt, ByRef SiteColumn As LongInt) As Integer
    If DefinitionRow < 1 Then Return 0
    ' DCL's original range may name a #Line virtual file. LOC joins that
    ' exact declaration ID to the verified physical FILE/SRC observation.
    Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", Schema27Value(DefinitionRow, 1), "range")
    If Schema27Value(LocationRow, 11) = "mapped" Then
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If FileRow = 0 Then Return 0
        SitePath = Schema27Value(FileRow, 2)
        SiteLine = Schema27Number(LocationRow, 5)
        SiteColumn = Schema27Number(LocationRow, 6)
    ElseIf Schema27Number(DefinitionRow, 5) = 1 Then
        SitePath = Schema27Value(DefinitionRow, 6)
        SiteLine = Schema27Number(DefinitionRow, 7)
        SiteColumn = Schema27Number(DefinitionRow, 8)
    Else
        Return 0
    End If
    Return (Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso _
        SiteLine <= CONSTRUCT_METRIC_POSITION_LIMIT AndAlso SiteColumn >= 0 AndAlso _
        SiteColumn < CONSTRUCT_METRIC_POSITION_LIMIT)
End Function

' -------------------------------------------------------------------------
' One bounded scan, followed by reporting only after complete analysis
' -------------------------------------------------------------------------

Sub RunUnusedArgumentChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-DATA-001", "data-flow") = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> RootPath OrElse ContractParameterCount < 1 Then Exit Sub
    Dim As LongInt WorkLeft = UNUSED_ARGUMENT_MAX_WORK
    Dim As LongInt ProcedureId, ParameterIndex, ParameterId, VariableId, DefinitionRow
    Dim As LongInt CandidateCount
    Dim As String NameText, DefinitionName
    Dim As String FailureText
    Dim As regex_t Pattern
    Dim As Integer PatternReady
    ReDim As Integer CallbackTargets(0 To UBound(ContractSymbols))
    ReDim As UnusedArgumentCandidate Candidates(0 To ContractParameterCount - 1)
    If Len(Options.IgnoredArgumentNames) Then
        If regcomp(@Pattern, StrPtr(Options.IgnoredArgumentNames), REG_EXTENDED Or REG_ICASE Or REG_NOSUB) <> 0 Then
            RecordAnalysisFailure "fb-linter: unused-argument ignore pattern could not be compiled"
            Exit Sub
        End If
        PatternReady = -1
    End If
    UnusedArgumentCallbackTargets CallbackTargets(), WorkLeft
    For ProcedureId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If UnusedArgumentProcedure(ProcedureId) = 0 OrElse CallbackTargets(ProcedureId) Then Continue For
        ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
        Do While ParameterIndex >= 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse ParameterIndex >= ContractParameterCount Then
                WorkLeft = -1
                Exit Do
            End If
            With ContractParameters(ParameterIndex)
                If .ModeText <> "vararg" Then
                    ParameterId = .SymbolId
                    VariableId = .VariableId
                    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
                       VariableId < 1 OrElse VariableId > UBound(ContractSymbols) Then
                        FailureText = "missing formal/body-variable identity"
                        Exit Do
                    End If
                    If ContractSymbols(VariableId).OwnerId <> ProcedureId OrElse _
                       ContractSymbols(ParameterId).OwnerId <> ProcedureId OrElse _
                       ContractSymbols(ParameterId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
                       ContractSymbols(VariableId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then
                        FailureText = "inconsistent parameter ownership"
                        Exit Do
                    End If
                    If ContractSymbols(ParameterId).HasBindingReference = 0 AndAlso _
                       ContractSymbols(ParameterId).HasAstValueReference = 0 AndAlso _
                       ContractSymbols(VariableId).HasBindingReference = 0 AndAlso _
                       ContractSymbols(VariableId).HasAstValueReference = 0 Then
                        NameText = ContractSymbols(VariableId).NameText
                        If BudgetIgnoredArgument(NameText, Pattern, PatternReady, WorkLeft) = 0 Then
                            DefinitionRow = Schema27Find("DCL", LTrim(Str(ContractSymbols(ParameterId).ParameterDefinitionRowId)))
                            ' DCL keeps the written name, including legacy type
                            ' suffixes. Identity still comes exclusively from G.
                            ' Macro-only definitions can have no DCL at all.
                            ' Their G identities still prove the unused slot;
                            ' reporting must then use the compiler's body site.
                            If DefinitionRow > 0 Then
                                DefinitionName = UCase(Schema27Value(DefinitionRow, 4))
                                WorkLeft -= Len(DefinitionName) + Len(NameText)
                                If WorkLeft < 0 Then Exit Do
                                If PolicyNormalizeName(DefinitionName, InStr(NameText, ".") > 0) = 0 OrElse _
                                   PolicyNormalizeName(NameText, InStr(NameText, ".") > 0) = 0 OrElse _
                                   DefinitionName <> NameText Then
                                    FailureText = "inconsistent parameter-definition receipt"
                                    Exit Do
                                End If
                            End If
                            If CandidateCount >= ContractParameterCount Then
                                FailureText = "parameter candidate count exceeds retained identities"
                                Exit Do
                            End If
                            Candidates(CandidateCount).ProcedureId = ProcedureId
                            Candidates(CandidateCount).DefinitionRow = DefinitionRow
                            Candidates(CandidateCount).NameText = NameText
                            CandidateCount += 1
                        End If
                    End If
                End If
                ParameterIndex = .NextParameter - 1
            End With
        Loop
        If Len(FailureText) Then Exit For
    Next ProcedureId
    If PatternReady Then regfree @Pattern
    If WorkLeft < 0 OrElse Len(FailureText) Then
        If WorkLeft < 0 Then FailureText = "analysis work budget exceeded"
        RecordAnalysisFailure "fb-linter: unused-argument " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As String MessageText, ProcedureName, SitePath
    Dim As LongInt SiteLine, SiteColumn
    ' Preparing names can traverse owner and overload chains. Finish that
    ' bounded work before any finding is emitted, just like identity checks.
    For I As LongInt = 0 To CandidateCount - 1
        ProcedureId = Candidates(I).ProcedureId
        DefinitionRow = Candidates(I).DefinitionRow
        NameText = Schema27Value(DefinitionRow, 4)
        If DefinitionRow = 0 Then
            ' The candidate's body spelling is retained below, without a
            ' source-range claim or a second name-based identity search.
            NameText = Candidates(I).NameText
        End If
        ProcedureName = BudgetProcedureName(ProcedureId, WorkLeft)
        WorkLeft -= Len(NameText) + Len(ProcedureName)
        If WorkLeft < 0 Then
            RecordAnalysisFailure "fb-linter: unused-argument analysis work budget exceeded for " + RootPath
            Exit Sub
        End If
        Candidates(I).MessageText = "Parameter '" + NameText + "' has no compiler-bound source or AST use in '" + _
            ProcedureName + "'. Retain any externally required API signature; no automatic removal is offered."
    Next I
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    For I As LongInt = 0 To CandidateCount - 1
        ProcedureId = Candidates(I).ProcedureId
        DefinitionRow = Candidates(I).DefinitionRow
        MessageText = Candidates(I).MessageText
        If UnusedArgumentSite(DefinitionRow, SitePath, SiteLine, SiteColumn) Then
            ContractReportAt RootPath, SitePath, SiteLine, SiteColumn, "FBL-DATA-001", "data-flow", MessageText
        Else
            MessageText += " The definition has no physical parameter range; anchored to its compiler-owned body."
            ContractReportBody RootPath, ProcedureId, "FBL-DATA-001", "data-flow", MessageText
        End If
    Next I
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources
    Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_unused_arguments.bi
