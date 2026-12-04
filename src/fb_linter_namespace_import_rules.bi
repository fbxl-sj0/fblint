' Project: fb-linter namespace policies
' File: fb_linter_namespace_import_rules.bi
' Purpose: Review compiler-accepted broad and header-global namespace imports.
' Responsibilities: Complete import receipts, real opening sites and atomic advice.
' This file intentionally does NOT infer imports from names or rewrite visibility.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NAMESPACE_IMPORT_RULES_BI
#Define FB_LINTER_NAMESPACE_IMPORT_RULES_BI

Const NAMESPACE_IMPORT_SITE_LIMIT As LongInt = 100000
' Bound the optional resolved-allowance indexing phase to 128 MiB.
Const NAMESPACE_IMPORT_ALLOWANCE_SCRATCH As LongInt = 128ll * 1024 * 1024

Type NamespaceImportFinding
    Site As FormalSpanFinding
    LocationRow As LongInt
    MacroOpening As Integer
    HeaderGlobal As Integer
    StatementRow As LongInt
    NamespaceExempt As Integer
End Type

Declare Function NamespaceImportApplyAllowances(Pending() As NamespaceImportFinding, ByVal PendingCount As LongInt, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, ByVal ByteCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

' A global namespace recipient alone is insufficient: a local procedure or
' SCOPE may import that same namespace without polluting the caller's lookup.
' Native statement/block parents prove direct translation-unit ownership.
Private Function NamespaceImportHeaderGlobal(ByVal StatementRow As LongInt, ByVal SourceRow As LongInt, _
    ByVal ReceiptRow As LongInt, ByRef FailureText As String) As Integer
    If Schema27Number(StatementRow, 2) <> 0 OrElse Schema27Number(StatementRow, 3) <> 0 Then Return 0
    Dim As LongInt RecipientId
    If AssignmentInputDecimal(FblintTsvField(Schema27Value(ReceiptRow, 4), 1), 1, RecipientId) = 0 Then Return 0
    If RecipientId <> Schema27Number(ReceiptRow, 2) Then
        FailureText = "global namespace import has a contradictory receiving namespace": Return 0
    End If
    ' Upstream treats every included file as a header, not only a named suffix.
    ' Extensions decide whether an otherwise main-source file is also a header.
    If Schema27Number(SourceRow, 2) > 0 Then Return -1
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As String FilePath = Schema27Value(FileRow, 2)
    Return HeaderPathHasExtension(FilePath, Options.GlobalImportHeaderExtensions)
End Function

' Native SOP records establish the accepted operation. Header policy closure
' counts prove complete import observations, including a comma list recorded
' once per statement. Keyword identities provide independent missing-row checks;
' source spelling is used only to validate an already selected physical site.
Private Function NamespaceImportCollect(Pending() As NamespaceImportFinding, ByRef PendingCount As LongInt, _
    Policies() As SourceHeaderPolicy, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal HeadersOnly As Integer = 0) As Integer
    Dim As String KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        FailureText = "namespace import keyword identities are unavailable": Return 0
    End If
    ' SOP is append-ordered, not keyed by statement identity in the shared
    ' reader. Resolve its native statement reference once instead of treating
    ' the record ordinal as a statement ID. Row-backed flags remain bounded
    ' by the already validated model, without another source-name scan.
    Dim As Byte ImportStatements()
    ReDim ImportStatements(0 To Schema27RowCount)
    Dim As LongInt OperationRow = Schema27First("SOP")
    Do While OperationRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "namespace import operation budget exceeded": Return 0
        If Schema27Value(OperationRow, 2) = "namespace-import" Then
            Dim As LongInt ImportRow = Schema27Find("ST", Schema27Value(OperationRow, 1))
            If ImportRow < 1 OrElse ImportStatements(ImportRow) Then
                FailureText = "namespace import operation has no unique native statement": Return 0
            End If
            ImportStatements(ImportRow) = -1
        End If
        OperationRow = Schema27Rows(OperationRow).NextTag
    Loop
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "namespace import ownership budget exceeded": Return 0
        Dim As String StatementId = Schema27Value(StatementRow, 1)
        Dim As Integer IsImport = (ImportStatements(StatementRow) <> 0)
        If IsImport <> (EmptyBodyKeyword(StatementRow, KeywordNames()) = "USING") Then
            FailureText = "accepted USING and namespace import operation receipts disagree": Return 0
        End If
        If IsImport Then
            Dim As String SourceId = Schema27Value(StatementRow, 5)
            Dim As LongInt SourceRow = Schema27Find("SRC", SourceId)
            ' Header-import receipts are keyed by the global namespace owner,
            ' even when the receiving namespace or procedure is different.
            Dim As String GlobalId = Schema27Value(Policies(SourceRow).PropertyRow, 2)
            Dim As LongInt ReceiptRow = Schema27Find("K", "symbol", GlobalId, HEADER_IMPORT_PREFIX + StatementId)
            If ReceiptRow = 0 OrElse FblintTsvField(Schema27Value(ReceiptRow, 4), 0) <> SourceId Then
                FailureText = "namespace import has no matching accepted source receipt": Return 0
            End If
            Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", StatementId, "start"), 3)
            ' Missing MR rows have the reader's -1 numeric sentinel. Only a
            ' positive macro identity denotes an expanded opening keyword.
            Dim As Integer HeaderGlobal = (MacroId <= 0 AndAlso NamespaceImportHeaderGlobal(StatementRow, SourceRow, ReceiptRow, FailureText))
            If Len(FailureText) Then Return 0
            ' The header-only convention exempts an expanded opening keyword.
            ' Do not demand its physical anchor, or a local/main-source anchor,
            ' merely to prove a different, unselected broad-import convention.
            If HeadersOnly AndAlso HeaderGlobal = 0 Then
                StatementRow = Schema27Rows(StatementRow).NextTag: Continue Do
            End If
            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementId, "opening-token")
            If MacroId > 0 Then
                Dim As String MacroName
                If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Return 0
            End If
            If Schema27Value(LocationRow, 11) <> "mapped" Then
                FailureText = "namespace import has no physical opening or invocation site": Return 0
            End If
            If PendingCount >= NAMESPACE_IMPORT_SITE_LIMIT Then FailureText = "namespace import site limit exceeded": Return 0
            If PendingCount > UBound(Pending) Then
                Dim As LongInt NewCapacity = (UBound(Pending) + 1) * 2
                If NewCapacity > NAMESPACE_IMPORT_SITE_LIMIT Then NewCapacity = NAMESPACE_IMPORT_SITE_LIMIT
                ReDim Preserve Pending(0 To NewCapacity - 1)
            End If
            Pending(PendingCount).LocationRow = LocationRow
            Pending(PendingCount).StatementRow = StatementRow
            Pending(PendingCount).MacroOpening = (MacroId > 0)
            Pending(PendingCount).HeaderGlobal = HeaderGlobal
            PendingCount += 1
        End If
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    Return -1
End Function

Sub RunNamespaceImportChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer BroadEnabled = RuleIsEnabled("FBL-INC-015", "include")
    Dim As Integer HeaderEnabled = RuleIsEnabled("FBL-INC-016", "include")
    If BroadEnabled = 0 AndAlso HeaderEnabled = 0 Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    Dim As String FailureText
    If BroadEnabled AndAlso Len(Options.AllowedUsingNamespaces) AndAlso _
       (CLngInt(Schema27RowCount) + 1) * (SizeOf(SourceHeaderPolicy) + 4 * SizeOf(Long) + SizeOf(LongInt)) + _
       SCHEMA27_HASH_SIZE * SizeOf(Long) + FORMAL_SPAN_BYTE_LIMIT > NAMESPACE_IMPORT_ALLOWANCE_SCRATCH Then
        RecordAnalysisFailure "fb-linter: allowed USING source-policy index exceeds its scratch limit": Exit Sub
    End If
    Dim As SourceHeaderPolicy Policies()
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "namespace import policy requires a completed compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-header-policy-inputs"), 3) <> "available" Then
                FailureText = "accepted namespace import coverage is unavailable": Exit For
            End If
        Next ModuleOrdinal
        If Len(FailureText) = 0 AndAlso IndexSourceHeaderPolicies(Policies()) = 0 Then _
            FailureText = "namespace import source closure receipts are incomplete"
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As NamespaceImportFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, WorkLeft = FormalSpanWorkBudget()
    NamespaceImportCollect Pending(), PendingCount, Policies(), WorkLeft, FailureText, (BroadEnabled = 0)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    ' Silence also depends on a current source revision: an old no-import model
    ' must not hide a newly written import. Verify the complete declared view.
    If Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).Site, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If Pending(Slot).MacroOpening = 0 AndAlso UCase(AnchorText) <> "USING" Then
            FailureText = "namespace import opening bytes disagree with the native token": Exit For
        End If
    Next Slot
    If Len(FailureText) = 0 AndAlso BroadEnabled AndAlso Len(Options.AllowedUsingNamespaces) Then
        Erase Policies
        If NamespaceImportApplyAllowances(Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "allowed USING namespace proof is incomplete"
        End If
        FileCount = 0: ByteCount = 0
        If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    ' FreeBASIC has no C++ selective using-declaration or user-defined literal
    ' namespace exemption. Qualified names are the applicable alternative. All
    ' explicit scopes are covered; procedure-local imports are not silently exempt.
    Dim As String MessageText = "explicit USING makes all members of a namespace visible; prefer qualified names when broad namespace imports are not part of the project policy."
    Dim As String HeaderMessage = "global USING in a header changes name lookup for every including module; keep imports local or prefer qualified names."
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If BroadEnabled AndAlso Pending(Slot).NamespaceExempt = 0 Then
                If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                    "FBL-INC-015", MessageText) = 0 Then Exit For
            End If
            If HeaderEnabled AndAlso Pending(Slot).HeaderGlobal Then
                If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                    "FBL-INC-016", HeaderMessage) = 0 Then Exit For
            End If
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: namespace import publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        If BroadEnabled AndAlso Pending(Slot).NamespaceExempt = 0 Then ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-INC-015", MessageText, "include"
        If HeaderEnabled AndAlso Pending(Slot).HeaderGlobal Then ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, _
            Pending(Slot).Site.ColumnNumber, "FBL-INC-016", HeaderMessage, "include"
    Next Slot
End Sub

#EndIf
' end of fb_linter_namespace_import_rules.bi
