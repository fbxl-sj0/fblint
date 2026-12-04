' Project: fb-linter option policies
' File: fb_linter_option_policy_rules.bi
' Purpose: Review accepted OPTION placement, repeats and compatibility defaults.
' Responsibilities: Parser order, directive kinds, routine ownership and fresh sites.
' This file intentionally does NOT parse headers, directives or command strings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_OPTION_POLICY_RULES_BI
#Define FB_LINTER_OPTION_POLICY_RULES_BI

Type OptionModulePolicy
    HasContent As Integer
    HasOption As Integer
    HasPrivate As Integer
    QbRoutine As LongInt
End Type

Sub RunSemanticOptionPolicyChecks(ByRef RootPath As String)
    Dim As Integer CheckLate = RuleIsEnabled("FBL-OPT-001", "opt")
    Dim As Integer CheckRepeat = RuleIsEnabled("FBL-OPT-002", "opt")
    Dim As Integer CheckGosub = RuleIsEnabled("FBL-OPT-007", "opt")
    Dim As Integer CheckPrivate = RuleIsEnabled("FBL-OPT-008", "opt")
    If Options.SemanticAnalysis = 0 OrElse (CheckLate = 0 AndAlso CheckRepeat = 0 AndAlso _
       CheckGosub = 0 AndAlso CheckPrivate = 0) Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: OPTION policies require complete compiler statements for " + RootPath: Exit Sub
    End If
    Dim As LongInt ModuleCount = Schema27Count("M")
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "option-declaration-routes"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: OPTION policies require accepted directive kinds for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As Long Inputs()
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount, WorkLeft = FormalSpanWorkBudget(), ByteCount
    If IndexOptionRoutes(Inputs()) = 0 OrElse IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: OPTION or routine inputs are incomplete for " + RootPath: Exit Sub
    End If
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As OptionModulePolicy Policies()
    ReDim Policies(0 To ModuleCount)
    Dim As DeclarationTypeFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then FailureText = "OPTION module identity is unavailable": Exit Do
        If Inputs(RowIndex) > 0 Then
            Dim As LongInt Route = Schema27Number(Inputs(RowIndex), 4)
            If CheckLate AndAlso Policies(ModuleOrdinal).HasContent Then AddDeclarationTypeFinding Pending(), PendingCount, _
                RowIndex, 0, 0, "FBL-OPT-001", "Accepted OPTION appears after declarations or executable code in its compilation module."
            If CheckRepeat AndAlso Policies(ModuleOrdinal).HasOption Then AddDeclarationTypeFinding Pending(), PendingCount, _
                RowIndex, 0, 0, "FBL-OPT-002", "Another accepted OPTION changes or repeats defaults within the compilation module."
            Policies(ModuleOrdinal).HasOption = -1
            If Route = OPTION_ROUTE_PRIVATE Then Policies(ModuleOrdinal).HasPrivate = -1
            If CheckGosub AndAlso Route = OPTION_ROUTE_GOSUB Then AddDeclarationTypeFinding Pending(), PendingCount, _
                RowIndex, 0, 0, "FBL-OPT-007", "Accepted OPTION GOSUB enables the legacy subroutine default."
        ElseIf Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) = "parsed" Then
            ' Empty separators and preprocessor-only text do not establish a
            ' declaration or executable statement. Included accepted bodies do.
            Policies(ModuleOrdinal).HasContent = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If CheckPrivate Then
        For Slot As LongInt = 1 To HeaderCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            With Headers(Slot)
                If .RoleText <> "definition" Then Continue For
                Dim As LongInt ModuleOrdinal = Schema27Rows(.StatementRow).ModuleOrdinal
                Dim As LongInt ContextRow = Schema27Find("OPT", Schema27Value(.StatementRow, 6), "compiler", "lang")
                ' FB_LANG_QB is the compiler's native dialect code 3. This also
                ' covers command-line selection without a physical #LANG line.
                If Schema27Number(ContextRow, 4) = 3 AndAlso Policies(ModuleOrdinal).QbRoutine = 0 Then _
                    Policies(ModuleOrdinal).QbRoutine = .StatementRow
            End With
        Next Slot
        For ModuleOrdinal As LongInt = 1 To ModuleCount
            If Policies(ModuleOrdinal).QbRoutine > 0 AndAlso Policies(ModuleOrdinal).HasPrivate = 0 Then _
                AddDeclarationTypeFinding Pending(), PendingCount, Policies(ModuleOrdinal).QbRoutine, 0, 0, _
                    "FBL-OPT-008", "QB compatibility module defines routines without an accepted OPTION PRIVATE default; review their intended visibility."
        Next ModuleOrdinal
    End If
    If WorkLeft < 0 Then FailureText = "OPTION traversal budget exceeded"
    If Len(FailureText) OrElse PendingCount < 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            If SiteLine < 1 OrElse PlanFindingPublication(SitePath, SiteLine, SiteColumn, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: OPTION publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, "opt"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_option_policy_rules.bi
