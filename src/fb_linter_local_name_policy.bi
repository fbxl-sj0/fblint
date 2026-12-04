' Project: fb-linter optional local naming policy
' File: fb_linter_local_name_policy.bi
' Purpose: Review uppercase letters in accepted procedure-local variable names.
' Responsibilities: Native local ownership, original case, allowances and atomic advice.
' This file intentionally does NOT rename locals or impose Python styles on profiles.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LOCAL_NAME_POLICY_BI
#Define FB_LINTER_LOCAL_NAME_POLICY_BI

Function LocalNameHasUppercase(ByRef WrittenName As String) As Integer
    ' FreeBASIC identifiers are ASCII. Ruff permits uncased underscores and
    ' digits too; testing for uppercase preserves that exact useful predicate.
    For Position As Integer = 1 To Len(WrittenName)
        Dim As Integer Code = Asc(WrittenName, Position)
        If Code >= Asc("A") AndAlso Code <= Asc("Z") Then Return -1
    Next Position
    Return 0
End Function

Sub RunLocalNamePolicyChecks(ByRef RootPath As String)
    If SemanticLocalNamePolicyEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: local-name policy requires complete native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original local variable declaration spellings are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As VariableDeclarationSpelling Inputs()
    Dim As LongInt InputCount, WorkLeft = VARIABLE_NAME_WORK_LIMIT, ByteCount
    Dim As String FailureText
    If IndexLocalNameSpellings(Inputs(), InputCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "local-name declaration coverage budget exceeded"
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
    Dim As OverrideIgnoredPattern AllowedPatterns(Any)
    Dim As Integer AllowedCount
    If OverrideCompilePatterns(Options.AllowedNamePatterns, AllowedPatterns(), AllowedCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: local-name allowance configuration " + FailureText: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To InputCount): ReDim Messages(0 To InputCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= Len(Inputs(Slot).WrittenName) + 1
        If WorkLeft < 0 Then FailureText = "local-name spelling budget exceeded": Exit For
        If LocalNameProcedure(Inputs(Slot).SymbolRow, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        Dim As FormalSpanFinding Site(0 To 0)
        ' Quiet declarations are checked too, including accepted 128-byte
        ' prefixes. A damaged case-only receipt must not suppress real advice.
        If GlobalNameSite(Inputs(Slot), Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If LocalNameHasUppercase(Inputs(Slot).WrittenName) = 0 Then Continue For
        Dim As String CanonicalName = UCase(Inputs(Slot).WrittenName)
        If PolicyNameInList(CanonicalName, Options.AllowedNames, WorkLeft) OrElse _
           DeniedNamePatternMatch(CanonicalName, AllowedPatterns(), AllowedCount, WorkLeft) Then Continue For
        Pending(PendingCount) = Site(0)
        Messages(PendingCount) = "Procedure-local variable '" + Inputs(Slot).WrittenName + _
            "' contains uppercase letters; the explicitly selected convention prefers lowercase or snake_case. No automatic rename is offered."
        PendingCount += 1
    Next Slot
    OverrideFreePatterns AllowedPatterns(), AllowedCount
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "local-name allowance budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NAME-013", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: local-name publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NAME-013", Messages(Slot), "naming"
    Next Slot
End Sub

#EndIf
' end of fb_linter_local_name_policy.bi
