' Project: fb-linter optional module naming policy
' File: fb_linter_global_name_policy.bi
' Purpose: Review mixed-case names in accepted module and namespace variables.
' Responsibilities: Original spelling, real ownership, allowances and atomic advice.
' This file intentionally does NOT infer declarations, rename APIs or impose PEP 8.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_GLOBAL_NAME_POLICY_BI
#Define FB_LINTER_GLOBAL_NAME_POLICY_BI

Function GlobalNameMixedCase(ByRef WrittenName As String) As Integer
    Dim As Integer First = 1
    ' Ruff ignores one private-name prefix, not an arbitrary run of underscores.
    If Left(WrittenName, 1) = "_" Then First = 2
    If First > Len(WrittenName) Then Return 0
    Dim As Integer Code = Asc(WrittenName, First)
    If Code < Asc("a") OrElse Code > Asc("z") Then Return 0
    For Position As Integer = First + 1 To Len(WrittenName)
        Code = Asc(WrittenName, Position)
        If Code >= Asc("A") AndAlso Code <= Asc("Z") Then Return -1
    Next Position
    Return 0
End Function

Function GlobalNameSite(ByRef Declaration As VariableDeclarationSpelling, Site() As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, VerifiedCursors() As KeywordContinuationCursor, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt LocationRow = Declaration.LocationRow
    Dim As String AnchorName, WrittenName
    If Declaration.MacroId > 0 Then
        If DeniedApiMacroSite(Declaration.MacroId, LocationRow, AnchorName, WorkLeft, FailureText) = 0 Then Return 0
        Site(0).NameText = AnchorName
    Else
        Site(0).NameText = UCase(Declaration.WrittenName)
    End If
    If DeniedNameAtLocation(LocationRow, 0, Site(), SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText, @WrittenName, 128) = 0 Then Return 0
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    If EmptyCommentStart(SourceBytes(Cursor.FileSlot), Cursor, VerifiedCursors(Cursor.FileSlot), WorkLeft, FailureText) = 0 Then Return 0
    If Declaration.MacroId = 0 Then
        If PolicyNormalizeName(WrittenName, -1) = 0 OrElse WrittenName <> Declaration.WrittenName Then
            FailureText = "original variable spelling disagrees with physical source": Return 0
        End If
    End If
    Return -1
End Function

Sub RunGlobalNamePolicyChecks(ByRef RootPath As String)
    If SemanticGlobalNamePolicyEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: global-name policy requires complete native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original variable declaration spellings are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As VariableDeclarationSpelling Inputs()
    Dim As LongInt InputCount
    If IndexVariableDeclarationSpellings(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: variable spelling contract is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = VARIABLE_NAME_WORK_LIMIT, ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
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
        RecordAnalysisFailure "fb-linter: global-name allowance configuration " + FailureText: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To InputCount): ReDim Messages(0 To InputCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= Len(Inputs(Slot).WrittenName) + 1
        If WorkLeft < 0 Then FailureText = "global-name spelling budget exceeded": Exit For
        If VariableNameGlobal(Inputs(Slot).SymbolRow) = 0 Then Continue For
        ' Verify quiet spellings too. Uppercasing a damaged receipt must not
        ' turn a real mixed-case declaration into an apparently clean model.
        Dim As FormalSpanFinding Site(0 To 0)
        If GlobalNameSite(Inputs(Slot), Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If GlobalNameMixedCase(Inputs(Slot).WrittenName) = 0 Then Continue For
        Dim As String CanonicalName = UCase(Inputs(Slot).WrittenName)
        If PolicyNameInList(CanonicalName, Options.AllowedNames, WorkLeft) OrElse _
           DeniedNamePatternMatch(CanonicalName, AllowedPatterns(), AllowedCount, WorkLeft) Then Continue For
        Pending(PendingCount) = Site(0)
        Messages(PendingCount) = "Module/namespace variable '" + Inputs(Slot).WrittenName + _
            "' is mixedCase; the explicitly selected convention prefers lowercase or snake_case. No automatic rename is safe."
        PendingCount += 1
    Next Slot
    OverrideFreePatterns AllowedPatterns(), AllowedCount
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "global-name allowance budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NAME-012", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: global-name publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NAME-012", Messages(Slot), "naming"
    Next Slot
End Sub

#EndIf
' end of fb_linter_global_name_policy.bi
