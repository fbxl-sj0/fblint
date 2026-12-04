' Project: fb-linter option-default advice
' File: fb_linter_option_base.bi
' Purpose: Review compiler-accepted OPTION BASE defaults and redundant repeats.
' Responsibilities: Complete parser receipts, committed values and physical sites.
' This file intentionally does NOT parse numeric operands, infer bugs or rewrite arrays.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_OPTION_BASE_BI
#Define FB_LINTER_OPTION_BASE_BI

Const OPTION_BASE_KIND_PREFIX As String = "option-statement-"
Const OPTION_BASE_VALUE_PREFIX As String = "base-statement-"

Type OptionBaseOccurrence
    StatementRow As LongInt
    KindRow As LongInt
    ValueRow As LongInt
    NextSlot As LongInt
End Type

' The local index joins optional OPT keys across committed contexts to their
' parser statement. ST retains its entry context, so comparing that old base
' would miss repeats and could attribute the next directive's value instead.
' Zero is a sentinel slot. Capacity never exceeds the accepted ST count.
Function OptionBaseSlot(ByVal StatementRow As LongInt, Entries() As OptionBaseOccurrence, _
    Heads() As LongInt, ByRef EntryCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal CreateSlot As Integer) As LongInt
    Dim As Integer Bucket = CInt(StatementRow Mod SCHEMA27_HASH_SIZE)
    Dim As LongInt Slot = Heads(Bucket)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "OPTION occurrence lookup budget exceeded": Return 0
        If Entries(Slot).StatementRow = StatementRow Then Return Slot
        Slot = Entries(Slot).NextSlot
    Loop
    If CreateSlot = 0 Then Return 0
    If EntryCount >= UBound(Entries) Then FailureText = "OPTION occurrence capacity exceeded": Return 0
    EntryCount += 1
    Entries(EntryCount).StatementRow = StatementRow
    Entries(EntryCount).NextSlot = Heads(Bucket)
    Heads(Bucket) = EntryCount
    Return EntryCount
End Function

' OPT's fourth value is serialized compiler state, not a FreeBASIC expression.
' Validate its integer domain here: Schema27Number's zero fallback cannot prove
' that a missing or malformed receipt actually committed the default zero.
Function OptionBaseInteger(ByVal RecordRow As LongInt, ByRef Value As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String ValueText = Schema27Value(RecordRow, 4)
    WorkLeft -= Len(ValueText) + 1
    If RecordRow = 0 OrElse WorkLeft < 0 OrElse FblintParseSemanticInteger(ValueText, Value) = 0 OrElse _
       Value < -2147483648LL OrElse Value > 2147483647LL Then
        FailureText = "OPTION scalar receipt is unavailable or outside its integer domain": Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete accepted OPTION membership and actual committed scalar values
' -------------------------------------------------------------------------

Sub RunOptionBaseChecks(ByRef RootPath As String)
    Dim As Integer CheckNonzero = RuleIsEnabled("FBL-OPT-004", "opt")
    Dim As Integer CheckRedundant = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-OPT-009", "opt"))
    If Options.SemanticAnalysis = 0 OrElse (CheckNonzero = 0 AndAlso CheckRedundant = 0) Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: OPTION BASE requires complete compiler statements for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "option-base-occurrences"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "statement-opening-tokens"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: OPTION BASE requires compiler occurrence and opening-token receipts for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As String KeywordNames(), FailureText
    If EmptyBodyKeywordNames(KeywordNames()) = 0 OrElse Schema27Count("ST") > EMPTY_BODY_STATEMENT_LIMIT Then
        RecordAnalysisFailure "fb-linter: OPTION keyword identities or statement bounds are unavailable for " + RootPath: Exit Sub
    End If
    Dim As OptionBaseOccurrence Entries()
    ReDim Entries(0 To Schema27Count("ST"))
    Dim As LongInt Heads(0 To SCHEMA27_HASH_SIZE - 1), EntryCount
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT
    Dim As LongInt RowIndex = Schema27First("OPT")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "OPTION receipt work budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3), IdentityText
        Dim As Integer IsKind = 0, IsReceipt = 0
        If Schema27Value(RowIndex, 2) = "language-default" Then
            If Left(KeyText, Len(OPTION_BASE_KIND_PREFIX)) = OPTION_BASE_KIND_PREFIX Then
                IdentityText = Mid(KeyText, Len(OPTION_BASE_KIND_PREFIX) + 1): IsKind = -1: IsReceipt = -1
            ElseIf Left(KeyText, Len(OPTION_BASE_VALUE_PREFIX)) = OPTION_BASE_VALUE_PREFIX Then
                IdentityText = Mid(KeyText, Len(OPTION_BASE_VALUE_PREFIX) + 1): IsReceipt = -1
            End If
        End If
        If IsReceipt Then
            Dim As LongInt StatementId
            WorkLeft -= Len(KeyText)
            If WorkLeft < 0 OrElse FblintParseSemanticInteger(IdentityText, StatementId) = 0 OrElse StatementId < 1 OrElse _
               IdentityText <> LTrim(Str(StatementId)) Then
                FailureText = "OPTION receipt statement identity is invalid": Exit Do
            End If
            Dim As LongInt StatementRow = Schema27Find("ST", IdentityText)
            Dim As LongInt ContextRow = Schema27Find("CTX", Schema27Value(RowIndex, 1))
            If StatementRow = 0 OrElse EmptyBodyKeyword(StatementRow, KeywordNames()) <> "OPTION" OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Value(ContextRow, 2) <> Schema27Value(StatementRow, 7) Then
                FailureText = "OPTION receipt does not own an OPTION in its module": Exit Do
            End If
            Dim As LongInt Slot = OptionBaseSlot(StatementRow, Entries(), Heads(), EntryCount, WorkLeft, FailureText, -1)
            If Len(FailureText) Then Exit Do
            If IsKind Then
                If Entries(Slot).KindRow > 0 Then FailureText = "OPTION has duplicate parser receipts": Exit Do
                Entries(Slot).KindRow = RowIndex
            Else
                If Entries(Slot).ValueRow > 0 Then FailureText = "OPTION BASE has duplicate value receipts": Exit Do
                Entries(Slot).ValueRow = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending()
    Dim As String Messages(), RuleIds()
    ' Nonzero advice and a repeated zero cannot both describe one occurrence.
    ReDim Pending(0 To EntryCount): ReDim Messages(0 To EntryCount): ReDim RuleIds(0 To EntryCount)
    Dim As Integer PendingCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount, SourcesReady
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "OPTION statement validation budget exceeded": Exit Do
        Dim As String KeywordText = EmptyBodyKeyword(RowIndex, KeywordNames())
        If Len(KeywordText) = 0 AndAlso (Schema27Number(RowIndex, 10) = 1 OrElse Schema27Number(RowIndex, 10) = 2) Then
            FailureText = "compiler statement keyword identity is unavailable": Exit Do
        End If
        If KeywordText = "OPTION" Then
            Dim As LongInt Slot = OptionBaseSlot(RowIndex, Entries(), Heads(), EntryCount, WorkLeft, FailureText, 0)
            If Slot = 0 OrElse Entries(Slot).KindRow = 0 Then FailureText = "OPTION lacks its accepted parser receipt": Exit Do
            Dim As LongInt KindRow = Entries(Slot).KindRow, ValueRow = Entries(Slot).ValueRow
            Dim As LongInt LanguageRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "compiler", "lang")
            Dim As LongInt LanguageValue = Schema27Number(LanguageRow, 4), KindValue
            If OptionBaseInteger(KindRow, KindValue, WorkLeft, FailureText) = 0 Then Exit Do
            If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) <> "parsed" OrElse _
               LanguageRow = 0 OrElse LanguageValue < 1 OrElse LanguageValue > 3 OrElse KindValue < 0 OrElse KindValue > 1 Then
                FailureText = "OPTION lacks an accepted route or known dialect": Exit Do
            End If
            If KindValue = 0 Then
                If ValueRow > 0 Then FailureText = "non-BASE OPTION has a BASE receipt": Exit Do
            Else
                If ValueRow = 0 OrElse Schema27Value(ValueRow, 1) <> Schema27Value(KindRow, 1) Then
                    FailureText = "OPTION BASE lacks its committed value receipt": Exit Do
                End If
                Dim As LongInt Value, CommittedBase
                Dim As LongInt BaseRow = Schema27Find("OPT", Schema27Value(KindRow, 1), "language-default", "base")
                If OptionBaseInteger(ValueRow, Value, WorkLeft, FailureText) = 0 OrElse _
                   OptionBaseInteger(BaseRow, CommittedBase, WorkLeft, FailureText) = 0 Then Exit Do
                If Value <> CommittedBase Then
                    FailureText = "OPTION BASE value disagrees with the committed compiler context": Exit Do
                End If
                Dim As String WantedRule
                If CheckNonzero AndAlso Value <> 0 Then WantedRule = "FBL-OPT-004"
                If CheckRedundant Then
                    ' FreeBASIC permits sequential defaults. BASE 0 after BASE 1
                    ' restores state, unlike another BASE 0 entered at zero.
                    Dim As LongInt EntryBase
                    Dim As LongInt EntryRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "language-default", "base")
                    If OptionBaseInteger(EntryRow, EntryBase, WorkLeft, FailureText) = 0 Then Exit Do
                    If Value = 0 AndAlso EntryBase = 0 Then WantedRule = "FBL-OPT-009"
                End If
                If Len(WantedRule) Then
                    If SourcesReady = 0 Then
                        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
                        If Len(FailureText) Then Exit Do
                        SourcesReady = -1
                    End If
                    Dim As LongInt LocationRow = 0
                    Dim As LongInt ExpansionId = Schema27Number(Schema27Find("MR", "statement", Schema27Value(RowIndex, 1), "start"), 3)
                    Pending(PendingCount).NameText = KeywordText
                    If ExpansionId > 0 Then
                        If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "macro-reference-origins"), 3) <> "available" Then
                            FailureText = "OPTION expansion origins are unavailable": Exit Do
                        End If
                        If DeniedApiMacroSite(ExpansionId, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                        If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Else
                        LocationRow = ParsedKeywordLocation(RowIndex, FailureText)
                        If Len(FailureText) Then Exit Do
                        If LegacyKeywordAtLocation(LocationRow, KeywordText, Pending(PendingCount), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                    RuleIds(PendingCount) = WantedRule
                    If WantedRule = "FBL-OPT-004" Then
                        Messages(PendingCount) = "Compiler-parsed OPTION BASE commits default lower bound " + LTrim(Str(Value)) + _
                            "; prefer explicit bounds where compatibility permits. This is policy advice, not proof of an indexing defect."
                    Else
                        Messages(PendingCount) = "Compiler-parsed OPTION BASE leaves the existing default zero unchanged; omit it only if your project prefers implicit defaults."
                    End If
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: OPTION publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            RuleIds(Slot), Messages(Slot), "opt"
    Next Slot
End Sub

#EndIf
' end of fb_linter_option_base.bi
