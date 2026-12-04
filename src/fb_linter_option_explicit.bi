' Project: fb-linter legacy module policy
' File: fb_linter_option_explicit.bi
' Purpose: Review implicit-variable checking in accepted legacy modules.
' Responsibilities: Compiler option snapshots, active content and fresh module sites.
' This file intentionally does NOT parse directives or rewrite compatibility code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_OPTION_EXPLICIT_BI
#Define FB_LINTER_OPTION_EXPLICIT_BI

Type ExplicitModulePolicy
    ContextRow As LongInt
    HasContent As Integer
    NeedsAdvice As Integer
End Type

' Snapshots are emitted in observation order. OPTION EXPLICIT has no inverse
' OPTION route; the committed snapshot is recorded immediately even at EOF.
' Use the last actual context, not the entry context of the OPTION statement.
' Includes and accepted expansions share the compilation module's defaults.
Sub RunOptionExplicitChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL300", "symbols") = 0 OrElse _
       (SelectedRuleCount = 0 AndAlso Options.EnableQbCompat = 0) Then Exit Sub
    If LCase(Right(RootPath, 4)) <> ".bas" Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: OPTION EXPLICIT requires complete compiler contexts for " + RootPath
        Exit Sub
    End If
    Dim As LongInt ModuleCount = Schema27Count("M")
    If ModuleCount < 1 OrElse ModuleCount > FORMAL_SPAN_FILE_LIMIT OrElse _
       Schema27Count("ST") > EMPTY_BODY_STATEMENT_LIMIT Then
        RecordAnalysisFailure "fb-linter: OPTION EXPLICIT module or statement limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As ExplicitModulePolicy Policies()
    ReDim Policies(0 To ModuleCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "option-base-occurrences"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: OPTION EXPLICIT needs committed OPTION contexts for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As String FailureText, KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        RecordAnalysisFailure "fb-linter: OPTION EXPLICIT keyword identities are unavailable for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    Dim As LongInt RowIndex = Schema27First("CTX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "OPTION EXPLICIT context budget exceeded": Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        Dim As LongInt LanguageRow = Schema27Find("OPT", Schema27Value(RowIndex, 1), "compiler", "lang")
        Dim As LongInt ExplicitRow = Schema27Find("OPT", Schema27Value(RowIndex, 1), "language-default", "explicit")
        Dim As LongInt LanguageValue = Schema27Number(LanguageRow, 4), ExplicitValue = Schema27Number(ExplicitRow, 4)
        If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount OrElse LanguageRow = 0 OrElse ExplicitRow = 0 OrElse _
           LanguageValue < 0 OrElse LanguageValue > 3 OrElse (ExplicitValue <> 0 AndAlso ExplicitValue <> -1) Then
            FailureText = "OPTION EXPLICIT has an incomplete or invalid compiler context": Exit Do
        End If
        Policies(ModuleOrdinal).ContextRow = RowIndex
        Policies(ModuleOrdinal).NeedsAdvice = CInt(LanguageValue > 0 AndAlso ExplicitValue = 0)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As OptionBaseOccurrence Entries()
    ReDim Entries(0 To Schema27Count("ST"))
    Dim As LongInt Heads(0 To SCHEMA27_HASH_SIZE - 1), EntryCount
    RowIndex = Schema27First("OPT")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "OPTION EXPLICIT receipt budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "language-default" AndAlso _
           Left(KeyText, Len(OPTION_BASE_KIND_PREFIX)) = OPTION_BASE_KIND_PREFIX Then
            Dim As String IdentityText = Mid(KeyText, Len(OPTION_BASE_KIND_PREFIX) + 1)
            Dim As LongInt StatementId, StatementRow
            If FblintParseSemanticInteger(IdentityText, StatementId) = 0 OrElse StatementId < 1 OrElse _
               IdentityText <> LTrim(Str(StatementId)) Then
                FailureText = "OPTION EXPLICIT receipt identity is invalid": Exit Do
            End If
            StatementRow = Schema27Find("ST", IdentityText)
            Dim As LongInt ContextRow = Schema27Find("CTX", Schema27Value(RowIndex, 1))
            If StatementRow = 0 OrElse EmptyBodyKeyword(StatementRow, KeywordNames()) <> "OPTION" OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               ContextRow < Schema27Find("CTX", Schema27Value(StatementRow, 6)) OrElse _
               (Schema27Number(RowIndex, 4) <> 0 AndAlso Schema27Number(RowIndex, 4) <> 1) Then
                FailureText = "OPTION EXPLICIT receipt has no committed owning statement": Exit Do
            End If
            Dim As LongInt Slot = OptionBaseSlot(StatementRow, Entries(), Heads(), EntryCount, WorkLeft, FailureText, -1)
            If Len(FailureText) Then Exit Do
            If Entries(Slot).KindRow > 0 Then FailureText = "OPTION EXPLICIT has duplicate accepted OPTION receipts": Exit Do
            Entries(Slot).KindRow = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "OPTION EXPLICIT statement budget exceeded": Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        Dim As String Outcome = Schema27Value(EndingRow, 3)
        If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount OrElse EndingRow = 0 OrElse _
           (Outcome <> "parsed" AndAlso Outcome <> "unmatched") Then
            FailureText = "OPTION EXPLICIT module content is not accepted": Exit Do
        End If
        ' Empty separators are unmatched. OPTION alone configures a module,
        ' but does not supply declarations or executable body content. All
        ' other accepted routes, including labels and include bodies, count.
        Dim As String KeywordText = EmptyBodyKeyword(RowIndex, KeywordNames())
        If Len(KeywordText) = 0 AndAlso (Schema27Number(RowIndex, 10) = 1 OrElse Schema27Number(RowIndex, 10) = 2) Then
            FailureText = "OPTION EXPLICIT statement keyword identity is unavailable": Exit Do
        End If
        If Outcome = "parsed" Then
            If KeywordText = "OPTION" Then
                Dim As LongInt Slot = OptionBaseSlot(RowIndex, Entries(), Heads(), EntryCount, WorkLeft, FailureText, 0)
                If Slot = 0 OrElse Entries(Slot).KindRow = 0 Then FailureText = "OPTION EXPLICIT lacks an accepted OPTION context": Exit Do
            Else
                Policies(ModuleOrdinal).HasContent = -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Policies(ModuleOrdinal).ContextRow = 0 Then FailureText = "OPTION EXPLICIT module has no compiler context": Exit For
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    ' A file-level policy deliberately reports at the physical module start,
    ' not a fabricated location for a directive which does not exist. Verify
    ' the accepted revisions before publishing either a finding or silence.
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String ModulePaths()
    ReDim ModulePaths(0 To ModuleCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        ModulePaths(ModuleOrdinal) = Schema27Value(Schema27Find("M", LTrim(Str(ModuleOrdinal))), 1)
        Dim As Integer FoundFile = 0
        For FileSlot As Integer = 1 To FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            If ComparablePath(ModulePaths(ModuleOrdinal)) = ComparablePath(Schema27Value(VerifiedFiles(FileSlot), 2)) Then FoundFile = -1: Exit For
        Next FileSlot
        If FoundFile = 0 OrElse WorkLeft < 0 Then
            RecordAnalysisFailure "fb-linter: OPTION EXPLICIT module revision is unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    If ModuleCount > 0 AndAlso ModuleCount > WorkLeft \ (CLngInt(FindingCount) + ModuleCount) Then
        RecordAnalysisFailure "fb-linter: OPTION EXPLICIT publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Policies(ModuleOrdinal).HasContent = 0 OrElse Policies(ModuleOrdinal).NeedsAdvice = 0 Then Continue For
        ConstantReportAt ModulePaths(ModuleOrdinal), 1, 1, "FBL300", _
            "This compiler-selected legacy module permits implicit variables; consider Option Explicit to catch undeclared-name mistakes. Existing compatibility code is not rewritten.", "symbols"
    Next ModuleOrdinal
End Sub

#EndIf
' end of fb_linter_option_explicit.bi
