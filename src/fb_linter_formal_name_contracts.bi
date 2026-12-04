' Project: fb-linter declaration contracts
' File: fb_linter_formal_name_contracts.bi
' Purpose: Compare original formal names in resolved declarations and overrides.
' Responsibilities: Independent name policies, bounded exemptions and verified sites.
' This file intentionally does NOT infer overloads, parse headers or rename APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FORMAL_NAME_CONTRACTS_BI
#Define FB_LINTER_FORMAL_NAME_CONTRACTS_BI

' -------------------------------------------------------------------------
' Configured dummy names use initial matching, not substring matching
' -------------------------------------------------------------------------

Function FormalNameValidateRegex(ByRef OriginText As String, ByRef ValueText As String) As String
    If Len(ValueText) > 2048 OrElse InStr(ValueText, Chr(0)) Then
        Print "fb-linter: "; OriginText; " requires a regex of at most 2048 bytes.": End 2
    End If
    Dim As String FailureText, PatternText = "\A(?:" + ValueText + ")"
    Dim As pcre2_code Ptr Compiled = NoteRegexCompile(PatternText, FailureText)
    If Compiled = 0 Then
        Print "fb-linter: "; OriginText; ": invalid dummy-name regex.": End 2
    End If
    pcre2_code_free Compiled
    Return ValueText
End Function

Function FormalNameDummyMatch(ByRef State As NoteRegexState, ByRef NameText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= CLngInt(Len(NameText) + 1) * (Len(Options.OverrideDummyNamesRegex) + 1)
    If WorkLeft < 0 Then FailureText = "formal name regex budget exceeded": Return 0
    Dim As Long MatchResult = pcre2_match(State.Compiled, StrPtr(NameText), Len(NameText), _
        0, PCRE2_ANCHORED, State.Matches, State.Context)
    If MatchResult = PCRE2_ERROR_NOMATCH Then Return 0
    If MatchResult <= 0 Then FailureText = "formal name regex matching failed": Return 0
    Return -1
End Function

Function FormalNameReference(ByVal ParameterId As LongInt, ByVal PreferDefinition As Integer, _
    Prototypes() As LongInt, Definitions() As LongInt) As LongInt
    If PreferDefinition Then
        If Definitions(ParameterId) > 0 Then Return Definitions(ParameterId) - 1
        Return Prototypes(ParameterId) - 1
    End If
    If Prototypes(ParameterId) > 0 Then Return Prototypes(ParameterId) - 1
    Return Definitions(ParameterId) - 1
End Function

Private Function FormalKeywordIndexBuild(Heads() As LongInt, NextSymbols() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Heads(0 To SCHEMA27_HASH_SIZE - 1)
    ReDim NextSymbols(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal keyword index budget exceeded": Return 0
        If ContractSymbols(SymbolId).ClassId <> 6 OrElse Len(ContractSymbols(SymbolId).NameText) = 0 Then Continue For
        Dim As LongInt Bucket = Schema27Bucket(ContractSymbols(SymbolId).NameText)
        NextSymbols(SymbolId) = Heads(Bucket)
        Heads(Bucket) = SymbolId
    Next SymbolId
    Return -1
End Function

Private Function FormalNameIsKeyword(ByRef NameText As String, Heads() As LongInt, _
    NextSymbols() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String KeywordName = UCase(NameText)
    Dim As LongInt SymbolId = Heads(Schema27Bucket(KeywordName))
    Do While SymbolId > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal keyword lookup budget exceeded": Return 0
        If ContractSymbols(SymbolId).NameText = KeywordName Then Return -1
        SymbolId = NextSymbols(SymbolId)
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Original declarations remain distinct after the compiler merges G slots
' -------------------------------------------------------------------------

Sub RunFormalNameContractChecks(ByRef RootPath As String)
    Dim As Integer CheckDeclarations = (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-API-012", "api")
    Dim As Integer CheckOverrides = (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-API-015", "api")
    If (CheckDeclarations = 0 AndAlso CheckOverrides = 0) OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: formal name contracts require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-parameter-spans"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original formal name contracts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = ORIGINAL_NAME_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, FormalCount, PendingCount
    Dim As OriginalNameFact Formals(Any)
    Dim As OriginalNameFinding Pending(Any)
    Dim As LongInt Aliases(Any), Prototypes(Any), Definitions(Any), Heads(Any)
    Dim As LongInt KeywordHeads(Any), KeywordNext(Any)
    ReDim Formals(0 To 31): ReDim Pending(0 To 31)
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim Prototypes(0 To UBound(ContractSymbols)): ReDim Definitions(0 To UBound(ContractSymbols))
    ReDim Heads(0 To UBound(ContractSymbols))
    If FormalKeywordIndexBuild(KeywordHeads(), KeywordNext(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal contract alias budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal contract collection budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           (Schema27Value(RowIndex, 3) = "formal-span-kind" OrElse Schema27Value(RowIndex, 3) = "formal-accepted-mode") AndAlso _
           Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "formal-role") = 0 Then
            FailureText = "original formal role receipt is missing": Exit Do
        End If
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "formal-role" Then
            Dim As OriginalNameFact Fact
            If OriginalNameFormal(RowIndex, Aliases(), Fact, WorkLeft, FailureText) = 0 Then Exit Do
            Dim As LongInt OwnerId = ContractSymbols(Fact.SymbolId).OwnerId
            If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then
                FailureText = "formal contract canonical owner is missing": Exit Do
            End If
            If ContractSymbols(OwnerId).ProcedureKind = "procedure-pointer" OrElse _
               ContractSymbols(OwnerId).OriginText <> "source" Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            If FormalCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
                FailureText = "formal contract identity count exceeded": Exit Do
            End If
            If FormalCount > UBound(Formals) Then ReDim Preserve Formals(0 To (UBound(Formals) + 1) * 2)
            Fact.NextFormal = Heads(Fact.SymbolId)
            Formals(FormalCount) = Fact: Heads(Fact.SymbolId) = FormalCount + 1
            ' LLVM treats unnamed slots as compatible. Keyword-shaped names in
            ' FB prototypes cannot be written in bodies and are exempt too.
            If Len(Fact.NameText) > 0 Then
                Dim As Integer IsKeyword = FormalNameIsKeyword(Fact.NameText, KeywordHeads(), KeywordNext(), WorkLeft, FailureText)
                If Len(FailureText) Then Exit Do
                If IsKeyword = 0 Then
                    If Fact.RoleSlot = 0 AndAlso Prototypes(Fact.SymbolId) = 0 Then Prototypes(Fact.SymbolId) = FormalCount + 1
                    If Fact.RoleSlot = 1 AndAlso Definitions(Fact.SymbolId) = 0 Then Definitions(Fact.SymbolId) = FormalCount + 1
                Else
                    Formals(FormalCount).NameText = ""
                End If
            End If
            FormalCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Canonical G membership detects loss of both K role/span rows. Merely
    ' checking the K rows that survived would turn a truncated signature quiet.
    For ParameterSlot As LongInt = 0 To ContractParameterCount - 1
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal contract membership budget exceeded": Exit For
        Dim As LongInt ParameterId = ContractParameters(ParameterSlot).SymbolId
        Dim As LongInt OwnerId = ContractSymbols(ParameterId).OwnerId
        If ContractSymbols(OwnerId).OriginText = "source" AndAlso _
           ContractSymbols(OwnerId).ProcedureKind <> "procedure-pointer" AndAlso Heads(ParameterId) = 0 Then
            FailureText = "original caller-supplied formal is missing": Exit For
        End If
    Next ParameterSlot
    Dim As NoteRegexState DummyState
    If CheckOverrides AndAlso Len(FailureText) = 0 Then
        Dim As String PatternText = "\A(?:" + Options.OverrideDummyNamesRegex + ")"
        DummyState.Compiled = NoteRegexCompile(PatternText, FailureText)
        If DummyState.Compiled <> 0 Then
            DummyState.Matches = pcre2_match_data_create_from_pattern(DummyState.Compiled, 0)
            DummyState.Context = pcre2_match_context_create(0)
            If DummyState.Matches = 0 OrElse DummyState.Context = 0 Then
                FailureText = "formal regex allocation failed"
            Else
                ' Shared limits keep project patterns from monopolizing the
                ' gate. Total work is separately charged to this root batch.
                pcre2_set_match_limit DummyState.Context, 100000
                pcre2_set_recursion_limit DummyState.Context, 256
            End If
        End If
    End If
    TraceLog "formal name contracts: originals=" + LTrim(Str(FormalCount)) + ", declarations=" + _
        LTrim(Str(CheckDeclarations)) + ", overrides=" + LTrim(Str(CheckOverrides))
    For ParameterId As LongInt = 1 To UBound(Heads)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal name comparison budget exceeded": Exit For
        If Heads(ParameterId) = 0 Then Continue For
        If CheckDeclarations Then
            Dim As LongInt ReferenceIndex = FormalNameReference(ParameterId, -1, Prototypes(), Definitions())
            If TraceEnabled() Then TraceLog "formal name slot " + LTrim(Str(ParameterId)) + ": prototype=" + _
                LTrim(Str(Prototypes(ParameterId))) + ", definition=" + LTrim(Str(Definitions(ParameterId)))
            If ReferenceIndex >= 0 Then
                Dim As LongInt Peer = Heads(ParameterId)
                Do While Peer > 0
                    WorkLeft -= 1
                    If WorkLeft < 0 Then FailureText = "formal declaration comparison budget exceeded": Exit Do
                    Dim As Integer PeerIndex = Peer - 1
                    If PeerIndex <> ReferenceIndex AndAlso Len(Formals(PeerIndex).NameText) > 0 Then
                        Dim As Integer NamesAgree = (Formals(PeerIndex).NameText = Formals(ReferenceIndex).NameText)
                        If Options.DeclarationNamesStrict = 0 Then _
                            NamesAgree = ContractNamesAgree(Formals(PeerIndex).NameText, Formals(ReferenceIndex).NameText)
                        If NamesAgree = 0 AndAlso (Options.DeclarationNamesIgnoreMacros = 0 OrElse _
                           (Formals(PeerIndex).MacroId <= 0 AndAlso Formals(ReferenceIndex).MacroId <= 0)) Then
                            Dim As String RuleId = "FBL-API-012"
                            Dim As String MessageText = "Original parameter name " + Formals(PeerIndex).NameText + _
                                " differs from " + Formals(ReferenceIndex).NameText + " in the same compiler-resolved formal slot."
                            If OriginalNameQueue(Formals(PeerIndex), RuleId, MessageText, Pending(), PendingCount, _
                               SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                        End If
                    End If
                    Peer = Formals(PeerIndex).NextFormal
                Loop
            End If
        End If
        If CheckOverrides = 0 OrElse Len(FailureText) Then Continue For
        Dim As LongInt ProcedureId = ContractSymbols(ParameterId).OwnerId
        Dim As LongInt BaseId = ContractSymbols(ProcedureId).OverrideId
        If BaseId = 0 Then Continue For
        If BaseId < 1 OrElse BaseId > UBound(ContractSymbols) OrElse _
           ContractSymbols(ProcedureId).VirtualSlot <= 0 OrElse _
           ContractSymbols(ProcedureId).VirtualSlot <> ContractSymbols(BaseId).VirtualSlot OrElse _
           ContractSymbols(ProcedureId).ExplicitCount <> ContractSymbols(BaseId).ExplicitCount Then
            FailureText = "formal contract override slot is inconsistent": Exit For
        End If
        Dim As LongInt FormalSlot = ContractSymbols(ProcedureId).FirstParameter - 1
        Do While FormalSlot >= 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse FormalSlot >= ContractParameterCount Then
                FailureText = "formal contract parameter membership is inconsistent": Exit Do
            End If
            If ContractParameters(FormalSlot).SymbolId = ParameterId Then Exit Do
            FormalSlot = ContractParameters(FormalSlot).NextParameter - 1
        Loop
        If Len(FailureText) Then Exit For
        If FormalSlot < 0 Then FailureText = "formal contract parameter slot is missing": Exit For
        Dim As LongInt BaseSlot = ContractParameterAt(BaseId, ContractParameters(FormalSlot).Ordinal)
        If BaseSlot < 0 Then FailureText = "formal contract inherited slot is missing": Exit For
        Dim As LongInt BaseParameterId = ContractParameters(BaseSlot).SymbolId
        If Heads(BaseParameterId) = 0 Then FailureText = "original inherited formal is missing": Exit For
        ' In FB the prototype is the written interface, separate from the
        ' implementation. API-012 reviews that split; API-015 compares exposed
        ' original interfaces once per inherited slot, without duplicating it.
        Dim As LongInt DerivedIndex = FormalNameReference(ParameterId, 0, Prototypes(), Definitions())
        Dim As LongInt BaseIndex = FormalNameReference(BaseParameterId, 0, Prototypes(), Definitions())
        If DerivedIndex < 0 OrElse BaseIndex < 0 Then Continue For
        If Formals(DerivedIndex).NameText = Formals(BaseIndex).NameText Then Continue For
        If FormalNameDummyMatch(DummyState, Formals(DerivedIndex).NameText, WorkLeft, FailureText) OrElse _
           FormalNameDummyMatch(DummyState, Formals(BaseIndex).NameText, WorkLeft, FailureText) Then Continue For
        If Len(FailureText) Then Exit For
        Dim As String RuleId = "FBL-API-015"
        Dim As String MessageText = "Override interface parameter name " + Formals(DerivedIndex).NameText + _
            " differs from " + Formals(BaseIndex).NameText + _
            " in the inherited compiler-defined slot; positional calls remain valid, but API descriptions can drift."
        OriginalNameQueue Formals(DerivedIndex), RuleId, MessageText, Pending(), PendingCount, SourceBytes(), _
            VerifiedFiles(), FileCount, WorkLeft, FailureText
    Next ParameterId
    NoteRegexClose DummyState
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "formal contract budget exceeded"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then FailureText = "formal contract publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For FindingSlot As Integer = 0 To PendingCount - 1
        With Pending(FindingSlot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "api"
        End With
    Next FindingSlot
End Sub

#EndIf
' end of fb_linter_formal_name_contracts.bi
