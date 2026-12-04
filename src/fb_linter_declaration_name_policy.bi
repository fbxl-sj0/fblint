' Project: fb-linter optional declaration naming policies
' File: fb_linter_declaration_name_policy.bi
' Purpose: Review type CapWords and lowercase procedure/formal conventions.
' Responsibilities: Original case, ABI/override exceptions and atomic advice.
' This file intentionally does NOT rename APIs or change default profiles.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DECLARATION_NAME_POLICY_BI
#Define FB_LINTER_DECLARATION_NAME_POLICY_BI

Function DeclarationNameCapWords(ByRef WrittenName As String) As Integer
    Dim As Integer First = 1
    Do While First <= Len(WrittenName) AndAlso Mid(WrittenName, First, 1) = "_"
        First += 1
    Loop
    If First > Len(WrittenName) Then Return 0
    Dim As Integer Code = Asc(WrittenName, First)
    If Code < Asc("A") OrElse Code > Asc("Z") Then Return 0
    ' Ruff accepts acronym runs and digits. It rejects separators after the
    ' private prefix, not imperfect guesses about where words should split.
    Return InStr(First, WrittenName, "_") = 0
End Function

Sub RunDeclarationNamePolicyChecks(ByRef RootPath As String)
    If SemanticDeclarationNamePoliciesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: declaration naming requires complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = DECLARATION_NAME_WORK_LIMIT, InputCount, ByteCount
    Dim As String FailureText
    Dim As DeclarationNameInput Inputs()
    If IndexDeclarationNamingInputs(Inputs(), InputCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "original declaration naming contract is incomplete"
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
    Dim As OverrideIgnoredPattern AllowedPatterns()
    Dim As Integer AllowedCount
    If OverrideCompilePatterns(Options.AllowedNamePatterns, AllowedPatterns(), AllowedCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: declaration naming allowance " + FailureText: Exit Sub
    End If
    Dim As OriginalNameFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= Len(Inputs(Slot).Spelling.WrittenName) + 1
        If WorkLeft < 0 Then FailureText = "declaration naming work budget exceeded": Exit For
        Dim As FormalSpanFinding Site(0 To 0)
        ' Validate quiet and exempt occurrences before applying the policy.
        ' A forged lowercase receipt must not turn a damaged model into clean.
        If GlobalNameSite(Inputs(Slot).Spelling, Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt SymbolId = Inputs(Slot).SymbolId
        If DeniedNameForeignOwner(SymbolId, WorkLeft) Then Continue For
        If Inputs(Slot).PolicyNumber <> 14 AndAlso ContractSymbols(SymbolId).OverrideId > 0 Then Continue For
        Dim As String WrittenName = Inputs(Slot).Spelling.WrittenName
        If Inputs(Slot).PolicyNumber = 14 Then
            If DeclarationNameCapWords(WrittenName) Then Continue For
        Else
            If LocalNameHasUppercase(WrittenName) = 0 Then Continue For
        End If
        Dim As String CanonicalName = UCase(WrittenName)
        If PolicyNameInList(CanonicalName, Options.AllowedNames, WorkLeft) OrElse _
           DeniedNamePatternMatch(CanonicalName, AllowedPatterns(), AllowedCount, WorkLeft) Then Continue For
        Dim As String KindText = "Type", Convention = "CapWords"
        If Inputs(Slot).PolicyNumber = 15 Then KindText = "Procedure": Convention = "lowercase or snake_case"
        If Inputs(Slot).PolicyNumber = 16 Then KindText = "Formal parameter": Convention = "lowercase or snake_case"
        Pending(PendingCount).Site = Site(0)
        Pending(PendingCount).RuleId = "FBL-NAME-0" + LTrim(Str(Inputs(Slot).PolicyNumber))
        Pending(PendingCount).MessageText = KindText + " '" + WrittenName + _
            "' does not follow the explicitly selected " + Convention + " convention. No automatic rename is safe."
        PendingCount += 1
    Next Slot
    OverrideFreePatterns AllowedPatterns(), AllowedCount
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "declaration naming allowance/ancestry budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: declaration naming publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "naming"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_declaration_name_policy.bi
