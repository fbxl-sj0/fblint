' Project: fb-linter procedure declaration policies
' File: fb_linter_procedure_typing.bi
' Purpose: Review omitted result types using original accepted compiler headers.
' Responsibilities: Prototype/body occurrences, effective dialects and verified sites.
' This file intentionally does NOT parse signatures, infer public API status or rewrite types.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PROCEDURE_TYPING_BI
#Define FB_LINTER_PROCEDURE_TYPING_BI

Const PROCEDURE_TYPING_WORK_LIMIT As LongInt = 8000000

Sub RunProcedureResultTypeChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-DECL-020", "decl") = 0 OrElse _
       Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: result type policy requires complete compiler headers for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original procedure typing inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), KeywordNames(Any), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount, WorkLeft = PROCEDURE_TYPING_WORK_LIMIT
    Dim As Integer FileCount, PendingCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 OrElse _
       EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "procedure keyword identities are unavailable"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending(Any)
    Dim As String Messages(Any)
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "procedure result work budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(PROCEDURE_TYPING_PREFIX)) = PROCEDURE_TYPING_PREFIX Then
            Dim As SemanticProcedureTyping Fact
            If SemanticProcedureTypingDecode(RowIndex, Fact) = 0 Then
                FailureText = "original procedure typing is inconsistent": Exit Do
            End If
            If Fact.KindText = "function" AndAlso Fact.ResultForm = "implicit" Then
                Dim As String ContextId = Schema27Value(Fact.StatementRow, 6)
                Dim As LongInt LanguageId = Schema27Number(Schema27Find("OPT", ContextId, "compiler", "lang"), 4)
                If LanguageId < 1 OrElse LanguageId > 3 Then
                    FailureText = "implicit function result lacks a legacy dialect context": Exit Do
                End If
                If PendingCount > UBound(Pending) Then
                    ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                    ReDim Preserve Messages(0 To UBound(Pending))
                End If
                Dim As String StatementId = Schema27Value(Fact.StatementRow, 1)
                Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementId, "start")
                Dim As LongInt LocationRow
                If OriginRow > 0 Then
                    If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, _
                       Pending(PendingCount).NameText, WorkLeft, FailureText) = 0 OrElse _
                       DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                           FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Else
                    LocationRow = ParsedKeywordLocation(Fact.StatementRow, FailureText)
                    Dim As LongInt TokenId = Schema27Number(Fact.StatementRow, 9)
                    If TokenId < 1 OrElse TokenId > UBound(KeywordNames) OrElse Len(KeywordNames(TokenId)) = 0 Then
                        FailureText = "procedure opening keyword is unavailable": Exit Do
                    End If
                    If LegacyKeywordAtLocation(LocationRow, KeywordNames(TokenId), Pending(PendingCount), _
                       SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
                If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
                    FailureText = "procedure result identity is unavailable": Exit Do
                End If
                Messages(PendingCount) = "Compiler-parsed " + ContractSymbols(SymbolId).VisibilityText + _
                    " Function " + ContractSymbols(SymbolId).NameText + " " + Fact.RoleText + _
                    " omits an explicit result type; "
                If LanguageId = 3 Then
                    Messages(PendingCount) += "add an explicit `AS` type where supported or use a supported type suffix (including a function-name suffix where available)."
                Else
                    Messages(PendingCount) += "add an explicit `AS` type where supported or use a supported type suffix (including a function-name suffix where available)."
                End If
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' Reserve the shared deduplicating publisher's worst-case comparisons
    ' before emitting anything, so a refusal cannot leave partial findings.
    If PendingCount > 0 Then
        If PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
            RecordAnalysisFailure "fb-linter: procedure finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String RuleId = "FBL-DECL-020", CategoryText = "decl"
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            RuleId, Messages(Slot), CategoryText
    Next Slot
End Sub

#EndIf
' end of fb_linter_procedure_typing.bi
