' Project: fb-linter configured macro policy
' File: fb_linter_denied_macros.bi
' Purpose: Review selected expansions of configured compiler macro identities.
' Responsibilities: Definition histories, completed uses and honest source anchors.
' This file intentionally does NOT parse replacements or replay macro callbacks.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DENIED_MACROS_BI
#Define FB_LINTER_DENIED_MACROS_BI

' FreeBASIC puts defines in its global hash even inside a Namespace. A source
' type suffix is not part of the stored identity. Configuration uses that
' canonical name; namespace paths would invent a lookup the lexer never does.
Function ParseDeniedMacroList(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Result = ParseDeniedApiList(OptionName, ValueText)
    Dim As DeniedApiEntry Entries(Any)
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount
    Dim As String FailureText, RuleId = "FBL-PP-004"
    If DeniedApiEntries(Result, RuleId, Entries(), EntryCount, FailureText) = 0 Then End 2
    For Index As Integer = 0 To EntryCount - 1
        If InStr(Entries(Index).PathText, ".") Then
            Print "fb-linter: "; OptionName; " requires global canonical macro names, not namespace paths"
            End 2
        End If
    Next Index
    Return Result
End Function

Function DeniedMacroPolicyIndex(ByRef NameText As String, Entries() As DeniedApiEntry, _
    ByVal EntryCount As Integer, ByRef WorkLeft As LongInt) As Integer
    For Index As Integer = 0 To EntryCount - 1
        WorkLeft -= Len(NameText) + Len(Entries(Index).PathText) + 1
        If WorkLeft < 0 Then Return -1
        If Entries(Index).PathText = NameText Then Return Index
    Next Index
    Return -1
End Function

' -------------------------------------------------------------------------
' Accepted definitions and selected completed expansions
' -------------------------------------------------------------------------

Sub RunDisallowedMacroChecks(ByRef RootPath As String)
    If SemanticDeniedMacroRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: configured macro policy requires complete compiler identities for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As LongInt CapabilityRow = Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "macro-expansions")
        If Schema27Value(CapabilityRow, 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: configured macro policy requires macro-expansions for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeniedApiEntry Entries(Any)
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount, PolicyIndex
    Dim As String FailureText, RuleId = "FBL-PP-004", NameText
    If DeniedApiEntries(Options.DisallowedMacros, RuleId, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: macro configuration " + FailureText: Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT
    ' Unused builtins still have completed T snapshots. Retired/redefined
    ' source macros also retain MD histories. Neither declaration alone warns.
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "macro identity work budget exceeded": Exit For
        If ContractSymbols(SymbolId).ClassId <> SYMBOL_POLICY_DEFINE_CLASS Then Continue For
        NameText = ContractSymbols(SymbolId).NameText
        PolicyIndex = DeniedMacroPolicyIndex(NameText, Entries(), EntryCount, WorkLeft)
        If PolicyIndex >= 0 Then Entries(PolicyIndex).FoundSymbol = -1
    Next SymbolId
    Dim As LongInt RowIndex = Schema27First("MD")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        NameText = UCase(Schema27Value(RowIndex, 5))
        Dim As LongInt DefinitionSymbol = Schema27Number(RowIndex, 2)
        If DefinitionSymbol < 1 OrElse DefinitionSymbol > UBound(ContractSymbols) Then
            FailureText = "macro definition symbol is unavailable": Exit Do
        End If
        If ContractSymbols(DefinitionSymbol).ClassId <> SYMBOL_POLICY_DEFINE_CLASS OrElse _
           ContractSymbols(DefinitionSymbol).NameText <> NameText Then
            FailureText = "macro definition disagrees with its compiler symbol": Exit Do
        End If
        PolicyIndex = DeniedMacroPolicyIndex(NameText, Entries(), EntryCount, WorkLeft)
        If WorkLeft < 0 Then FailureText = "macro definition work budget exceeded": Exit Do
        If PolicyIndex >= 0 Then Entries(PolicyIndex).FoundSymbol = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Index As Integer = 0 To EntryCount - 1
        If Len(FailureText) Then Exit For
        If Entries(Index).FoundSymbol = 0 AndAlso Entries(Index).AllowInvalid = 0 Then
            FailureText = "configured macro is not declared: " + Entries(Index).PathText: Exit For
        End If
    Next Index
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt ByteCount
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending(Any)
    Dim As Integer PendingPolicies(Any)
    ReDim Pending(0 To 31): ReDim PendingPolicies(0 To 31)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    RowIndex = Schema27First("MI")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "macro use work budget exceeded": Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(RowIndex, 3))
        Dim As LongInt ResultRow = Schema27Find("ME", IdentityText)
        ' A function-like name without invocation, or a skipped branch attempt,
        ' is not a completed active expansion. Evaluation callbacks are actual
        ' compiler work too, but are never executed again by this consumer.
        If Schema27Value(RowIndex, 7) = "inactive" OrElse Schema27Value(ResultRow, 2) <> "expanded" Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        NameText = UCase(Schema27Value(DefinitionRow, 5))
        PolicyIndex = DeniedMacroPolicyIndex(NameText, Entries(), EntryCount, WorkLeft)
        If WorkLeft < 0 Then FailureText = "macro use matching budget exceeded": Exit Do
        If PolicyIndex < 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
            ReDim Preserve PendingPolicies(0 To UBound(Pending))
        End If
        Dim As LongInt LocationRow
        If DeniedApiMacroSite(Schema27Number(RowIndex, 1), LocationRow, Pending(PendingCount).NameText, _
            WorkLeft, FailureText, -1) = 0 Then Exit Do
        If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit Do
        PendingPolicies(PendingCount) = PolicyIndex
        PendingCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        If PendingCount > WorkLeft \ _
           (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
            RecordAnalysisFailure "fb-linter: macro publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String CategoryText = "preproc", MessageText
    For Slot As Integer = 0 To PendingCount - 1
        With Entries(PendingPolicies(Slot))
            MessageText = "Use of configured forbidden macro '" + .PathText + "'."
            If Len(.ReasonText) Then MessageText += " " + .ReasonText
            If Len(.ReplacementText) Then MessageText += " Review replacement: " + .ReplacementText + "."
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                RuleId, MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_denied_macros.bi
