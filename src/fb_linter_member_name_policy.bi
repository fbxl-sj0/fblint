' Project: fb-linter optional member naming policy
' File: fb_linter_member_name_policy.bi
' Purpose: Review mixedCase in accepted TYPE/UNION data members.
' Responsibilities: Native originals, complete quiet evidence and atomic advice.
' This file intentionally does NOT rename public members or impose default styles.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MEMBER_NAME_POLICY_BI
#Define FB_LINTER_MEMBER_NAME_POLICY_BI

Sub RunMemberNamePolicyChecks(ByRef RootPath As String)
    If SemanticMemberNamePolicyEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: member-name policy requires complete native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), MEMBER_NAME_FEATURE), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original member declaration spellings are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As VariableDeclarationSpelling Inputs()
    Dim As LongInt InputCount, WorkLeft = VARIABLE_NAME_WORK_LIMIT, ByteCount
    Dim As String FailureText
    If IndexMemberNameSpellings(Inputs(), InputCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: member-name declaration coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As KeywordContinuationCursor VerifiedCursors(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 4
    Dim As OverrideIgnoredPattern AllowedPatterns(Any)
    Dim As Integer AllowedCount
    If OverrideCompilePatterns(Options.AllowedNamePatterns, AllowedPatterns(), AllowedCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: member-name allowance configuration " + FailureText: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To InputCount): ReDim Messages(0 To InputCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= Len(Inputs(Slot).WrittenName) + 1
        If WorkLeft < 0 Then FailureText = "member-name spelling budget exceeded": Exit For
        Dim As FormalSpanFinding Site(0 To 0)
        ' Foreign, allowed and quiet member spellings are verified too. A
        ' changed receipt cannot silently turn genuine advice into no finding.
        If GlobalNameSite(Inputs(Slot), Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt OwnerRow = MemberNameOwner(Inputs(Slot).SymbolRow)
        Dim As LongInt OwnerId = Schema27Number(OwnerRow, 1)
        Dim As LongInt SymbolId = Schema27Number(Inputs(Slot).SymbolRow, 1)
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) OrElse _
           SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "member-name identity is unavailable": Exit For
        ' A native STATIC member prototype is itself EXTERN until its ordinary
        ' out-of-type definition. That storage flag alone is not a foreign API.
        If Len(ContractSymbols(SymbolId).AliasText) > 0 OrElse _
           (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT) <> 0 OrElse _
           DeniedNameForeignOwner(OwnerId, WorkLeft) Then
            If WorkLeft < 0 Then FailureText = "member-name foreign ancestry exceeded its bound": Exit For
            Continue For
        End If
        If GlobalNameMixedCase(Inputs(Slot).WrittenName) = 0 Then Continue For
        Dim As String CanonicalName = UCase(Inputs(Slot).WrittenName)
        If PolicyNameInList(CanonicalName, Options.AllowedNames, WorkLeft) OrElse _
           DeniedNamePatternMatch(CanonicalName, AllowedPatterns(), AllowedCount, WorkLeft) Then Continue For
        Pending(PendingCount) = Site(0)
        Messages(PendingCount) = "TYPE/UNION member '" + Inputs(Slot).WrittenName + _
            "' is mixedCase; the explicitly selected convention prefers lowercase, snake_case or an uppercase constant name. Review the member API before renaming."
        PendingCount += 1
    Next Slot
    OverrideFreePatterns AllowedPatterns(), AllowedCount
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "member-name allowance budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NAME-017", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: member-name publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NAME-017", Messages(Slot), "naming"
    Next Slot
End Sub

#EndIf
' end of fb_linter_member_name_policy.bi
