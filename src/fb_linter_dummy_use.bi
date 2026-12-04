' Project: fb-linter configured local dummy-name policy
' File: fb_linter_dummy_use.bi
' Purpose: Review real uses of locals explicitly named as unused by a project.
' Responsibilities: Original declarations, native roles, macro closure and sites.
' This file intentionally does NOT infer reads, follow aliases or rename code.
#Ifndef FB_LINTER_DUMMY_USE_BI
#Define FB_LINTER_DUMMY_USE_BI
#Include Once "fb_linter_native_macro_access.bi"

' Tables belong to one synchronous accepted model. Reuse the existing native
' declaration and source providers rather than maintain another BASIC parser.
Private Function DummyUseRole(ByRef RoleText As String, ByRef FailureText As String) As Integer
    Select Case RoleText
    Case "write": Return 0
    Case "read", "read-write", "address", "byref", "callee": Return -1
    End Select
    FailureText = "dummy-use source access role is unavailable or invalid"
    Return 0
End Function

Private Function DummyUseReferences(Used() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As UByte MacroRoles()
    If NativeMacroAccessIndex(MacroRoles(), WorkLeft, FailureText) = 0 Then Return 0
    For SymbolId As LongInt = 1 To UBound(MacroRoles)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        ' A write-only occurrence is not a use under the configured dummy policy.
        If (MacroRoles(SymbolId) And (255 Xor 2)) <> 0 Then Used(SymbolId) = 1
    Next SymbolId
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String RoleCapability = Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-access-roles"), 3)
        If Schema20Choice(RoleCapability, "|partial|available|") = 0 Then
            FailureText = "dummy-use requires physical source access roles": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingOrdinal += 1
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 1), CanonicalId = NativeMacroAccessCanonical(SymbolId, FailureText)
            If Len(FailureText) Then Return 0
            Dim As LongInt ClassId = ContractSymbols(SymbolId).ClassId
            If ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                Dim As LongInt AccessRow = Schema27Find("ACC", LTrim(Str(BindingOrdinal)))
                If AccessRow = 0 OrElse Schema27Rows(AccessRow).AliasIndex <> 0 Then
                    FailureText = "dummy-use physical reference lacks a unique access role": Return 0
                End If
                Dim As String RoleText = Schema27Value(AccessRow, 2)
                If DummyUseRole(RoleText, FailureText) Then Used(CanonicalId) = 1
                If Len(FailureText) Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunDummyUseChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-NAME-018"
    If Len(Options.DummyVariableRegex) = 0 OrElse Options.SemanticAnalysis = 0 OrElse RuleIsEnabled(RuleId, "naming") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: dummy-use requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As VariableDeclarationSpelling Inputs()
    Dim As LongInt InputCount, WorkLeft = VARIABLE_NAME_WORK_LIMIT, ByteCount
    Dim As String FailureText
    If IndexLocalNameSpellings(Inputs(), InputCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: dummy-use declaration contract is incomplete for " + RootPath: Exit Sub
    End If
    Dim As UByte Used(), Reported()
    ReDim Used(0 To UBound(ContractSymbols)), Reported(0 To UBound(ContractSymbols))
    If DummyUseReferences(Used(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "dummy-use source access budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As KeywordContinuationCursor VerifiedCursors(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 4
    Dim As NoteRegexState Pattern
    ' The shared notes compiler defaults to caseless matching. This policy
    ' compares accepted declaration spelling, so restore ordinary PCRE2 case
    ' behavior. A project's explicit inline (?i) option can still opt in.
    Dim As String PatternText = "(?-i:" + Options.DummyVariableRegex + ")"
    Pattern.Compiled = NoteRegexCompile(PatternText, FailureText)
    If Pattern.Compiled <> 0 Then
        Pattern.Matches = pcre2_match_data_create_from_pattern(Pattern.Compiled, 0)
        Pattern.Context = pcre2_match_context_create(0)
        If Pattern.Matches = 0 OrElse Pattern.Context = 0 Then FailureText = "dummy-name regex allocation failed"
        If Len(FailureText) = 0 Then
            pcre2_set_match_limit Pattern.Context, 100000
            pcre2_set_recursion_limit Pattern.Context, 128
        End If
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To InputCount): ReDim Messages(0 To InputCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To InputCount
        If Len(FailureText) Then Exit For
        WorkLeft -= Len(Inputs(Slot).WrittenName) + 1
        If WorkLeft < 0 Then FailureText = "dummy-use naming budget exceeded": Exit For
        If LocalNameProcedure(Inputs(Slot).SymbolRow, WorkLeft, FailureText) = 0 Then Continue For
        Dim As FormalSpanFinding Site(0 To 0)
        If GlobalNameSite(Inputs(Slot), Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String WrittenName = Inputs(Slot).WrittenName
        If WrittenName = "_" OrElse (Left(WrittenName, 2) = "__" AndAlso Right(WrittenName, 2) = "__") Then Continue For
        Dim As LongInt CanonicalId = NativeMacroAccessCanonical(Schema27Number(Inputs(Slot).SymbolRow, 1), FailureText)
        If Len(FailureText) Then Exit For
        If Used(CanonicalId) = 0 OrElse Reported(CanonicalId) Then Continue For
        WorkLeft -= CLngInt(Len(WrittenName) + 1) * (Len(Options.DummyVariableRegex) + 1)
        If WorkLeft < 0 Then FailureText = "dummy-name regex budget exceeded": Exit For
        Dim As Long Matched = pcre2_match(Pattern.Compiled, StrPtr(WrittenName), Len(WrittenName), 0, 0, Pattern.Matches, Pattern.Context)
        If Matched = PCRE2_ERROR_NOMATCH Then Continue For
        If Matched <= 0 Then FailureText = "dummy-name regex matching failed": Exit For
        Pending(PendingCount) = Site(0)
        Messages(PendingCount) = "Project-marked dummy local '" + WrittenName + "' has a compiler-resolved value, address or argument use. Review its name or intended use; no automatic rename."
        PendingCount += 1: Reported(CanonicalId) = 1
    Next Slot
    If Pattern.Matches <> 0 Then pcre2_match_data_free Pattern.Matches
    If Pattern.Context <> 0 Then pcre2_match_context_free Pattern.Context
    If Pattern.Compiled <> 0 Then pcre2_code_free Pattern.Compiled
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: dummy-use publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, Messages(Slot), "naming"
    Next Slot
End Sub

#EndIf
' end of fb_linter_dummy_use.bi
