' Project: fb-linter include policies
' File: fb_linter_anonymous_header_rules.bi
' Purpose: Review anonymous namespaces opened in physical header files.
' Responsibilities: Native occurrence facts, configurable extensions and exact sites.
' This file intentionally does NOT infer linkage, flatten namespaces or offer fixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ANONYMOUS_HEADER_RULES_BI
#Define FB_LINTER_ANONYMOUS_HEADER_RULES_BI

Const ANONYMOUS_HEADER_FINDING_LIMIT As LongInt = 100000

Type AnonymousHeaderFinding
    Site As FormalSpanFinding
    LocationRow As LongInt
    IsHeader As Integer
End Type

' This list describes physical file suffixes, not logical #LINE names. An empty
' entry explicitly selects extensionless headers. No paths or wildcard patterns.
Function ParseAnonymousHeaderExtensions(ByVal Text As String) As String
    Return ParseHeaderExtensions(Text, "anonymous-header-extensions")
End Function

Private Function AnonymousHeaderPath(ByRef Path As String) As Integer
    Return HeaderPathHasExtension(Path, Options.AnonymousHeaderExtensions)
End Function

Sub RunAnonymousHeaderChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-INC-014", "include") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    ' Standalone headers are text-only inputs unless a compilation root was
    ' supplied. Their occurrences are checked through each accepted BAS root.
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    Dim As String FailureText
    Dim As NamespaceDeclarationInput Inputs()
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "anonymous header policy requires a completed compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), NAMESPACE_INPUT_FEATURE), 3) <> "available" Then
                FailureText = "parser-selected namespace declarations are unavailable in this compiler export"
                Exit For
            End If
        Next ModuleOrdinal
        If Len(FailureText) = 0 AndAlso IndexNamespaceDeclarations(Inputs()) = 0 Then _
            FailureText = "namespace declaration receipts are incomplete"
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As AnonymousHeaderFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, WorkLeft = FormalSpanWorkBudget(), BlockRow = Schema27First("BLK")
    Do While BlockRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Inputs(BlockRow).PropertyRow > 0 AndAlso Inputs(BlockRow).AnonymousFlag Then
            If PendingCount >= ANONYMOUS_HEADER_FINDING_LIMIT Then
                FailureText = "anonymous header finding limit exceeded": Exit Do
            End If
            If PendingCount > UBound(Pending) Then
                Dim As LongInt NewCapacity = (UBound(Pending) + 1) * 2
                If NewCapacity > ANONYMOUS_HEADER_FINDING_LIMIT Then NewCapacity = ANONYMOUS_HEADER_FINDING_LIMIT
                ReDim Preserve Pending(0 To NewCapacity - 1)
            End If
            Dim As String StatementId = Schema27Value(Inputs(BlockRow).StatementRow, 1)
            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementId, "opening-token")
            Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", StatementId, "start"), 3)
            If MacroId > 0 Then
                Dim As String MacroName
                If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit Do
            End If
            If Schema27Value(LocationRow, 11) <> "mapped" Then
                FailureText = "anonymous namespace has no physical opening or invocation site": Exit Do
            End If
            Pending(PendingCount).LocationRow = LocationRow: PendingCount += 1
        End If
        BlockRow = Schema27Rows(BlockRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "anonymous header work budget exceeded"

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).Site, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Pending(Slot).IsHeader = AnonymousHeaderPath(Pending(Slot).Site.Path)
    Next Slot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If

    ' FreeBASIC does not promise C++ anonymous-namespace internal linkage. The
    ' policy concerns separately opened header scopes, not automatic privacy.
    Dim As String MessageText = "anonymous namespace in a header opens a separate scope for each including module; prefer a named API namespace or move implementation to a source file."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If Pending(Slot).IsHeader = 0 Then Continue For
            If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                "FBL-INC-014", MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: anonymous header finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        If Pending(Slot).IsHeader Then _
            ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                "FBL-INC-014", MessageText, "include"
    Next Slot
End Sub

#EndIf
' end of fb_linter_anonymous_header_rules.bi
