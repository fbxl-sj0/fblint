' Project: fb-linter declaration naming policies
' File: fb_linter_acronym_names.bi
' Purpose: Review capitalized acronyms in original type and enum names.
' Responsibilities: Explicit convention, effective visibility and verified sites.
' This file intentionally does NOT rename symbols or infer spelling from lookup names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ACRONYM_NAMES_BI
#Define FB_LINTER_ACRONYM_NAMES_BI

' BASIC lookup ignores case. This is a selected presentation policy, not an
' error or a request to change ABI identifiers. A project must review all uses
' before adopting the suggested spelling, so no automatic repair is offered.
Function AcronymNameReplacement(ByRef WrittenName As String, ByVal Aggressive As Integer) As String
    Dim As Integer AllUpper = (Len(WrittenName) > 2), RunLength, HasAcronym
    For Position As Integer = 1 To Len(WrittenName)
        If EnumNameUpper(Asc(WrittenName, Position)) = 0 Then AllUpper = 0
    Next Position
    If AllUpper Then Return Left(WrittenName, 1) + LCase(Mid(WrittenName, 2))
    If Aggressive = 0 Then Return ""
    Dim As Integer FirstLetter = 1
    Do While FirstLetter <= Len(WrittenName) AndAlso Mid(WrittenName, FirstLetter, 1) = "_"
        FirstLetter += 1
    Loop
    If FirstLetter > Len(WrittenName) OrElse EnumNameUpper(Asc(WrittenName, FirstLetter)) = 0 Then Return ""
    For Position As Integer = FirstLetter To Len(WrittenName)
        If EnumNameUpper(Asc(WrittenName, Position)) Then
            RunLength += 1
            If RunLength >= 3 Then HasAcronym = -1
        Else
            RunLength = 0
        End If
    Next Position
    If RunLength = 2 Then HasAcronym = -1
    If HasAcronym = 0 Then Return ""
    Dim As String ResultText
    Dim As Integer PreviousUpper
    For Position As Integer = 1 To Len(WrittenName)
        Dim As String LetterText = Mid(WrittenName, Position, 1)
        Dim As Integer UpperFlag = EnumNameUpper(Asc(LetterText))
        If PreviousUpper AndAlso (Position = Len(WrittenName) OrElse _
            EnumNameUpper(Asc(WrittenName, Position + 1))) Then LetterText = LCase(LetterText)
        ResultText += LetterText: PreviousUpper = UpperFlag
    Next Position
    Return ResultText
End Function

Private Function AcronymNameCandidate(ByRef Entry As TypeDeclarationSpelling, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt SymbolId = Schema27Number(Entry.SymbolRow, 1)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
    If ContractSymbols(SymbolId).OriginText <> "source" Then Return 0
    ' Anonymous enum members follow constant conventions, not a named enum's
    ' variant convention. The native enum input, not subtype inference, proves
    ' membership even when Extern exports the member into a namespace.
    Dim As LongInt ApiId = SymbolId
    If Entry.KindText = "enum-member" Then ApiId = ContractSymbols(SymbolId).SubTypeId
    If ApiId < 1 OrElse ApiId > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
    If ContractSymbols(ApiId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM AndAlso _
       (ContractSymbols(ApiId).Attributes And ENUM_SYMBOL_ANONYMOUS) <> 0 Then Return 0
    If DeniedNameForeignOwner(ApiId, WorkLeft) Then Return 0
    If Options.AvoidBreakingExportedApi AndAlso EnumNameExported(ApiId, WorkLeft) Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete original-name evidence and source freshness before publication
' -------------------------------------------------------------------------

Sub RunAcronymNameChecks(ByRef RootPath As String)
    If SemanticAcronymNameRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: acronym names require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("M")
    Do While RowIndex > 0
        If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), TYPE_SPELLING_FEATURE), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: acronym names require original type declaration spellings for " + RootPath
            Exit Sub
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As TypeDeclarationSpelling Inputs()
    Dim As LongInt InputCount, WorkLeft = DENIED_API_WORK_LIMIT, ByteCount
    If IndexTypeDeclarationSpellings(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: original type declaration spelling contract is incomplete for " + RootPath
        Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To InputCount): ReDim Messages(0 To InputCount)
    Dim As Integer PendingCount
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "acronym naming work budget exceeded"
        If Len(FailureText) Then Exit For
        If AcronymNameCandidate(Inputs(Slot), WorkLeft) = 0 Then Continue For
        Dim As FormalSpanFinding OneSite(0 To 0)
        Dim As String PhysicalName, AnchorName
        Dim As LongInt LocationRow = Inputs(Slot).LocationRow
        If Inputs(Slot).MacroId > 0 Then
            If DeniedApiMacroSite(Inputs(Slot).MacroId, LocationRow, AnchorName, WorkLeft, FailureText) = 0 Then Exit For
            OneSite(0).NameText = AnchorName
            If DeniedNameAtLocation(LocationRow, 0, OneSite(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Else
            OneSite(0).NameText = UCase(Inputs(Slot).WrittenName)
            If DeniedNameAtLocation(LocationRow, 0, OneSite(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText, @PhysicalName) = 0 Then Exit For
            If PhysicalName <> Inputs(Slot).WrittenName Then
                FailureText = "original type declaration spelling disagrees with physical source": Exit For
            End If
        End If
        WorkLeft -= Len(Inputs(Slot).WrittenName) * 3
        Dim As String Replacement = AcronymNameReplacement(Inputs(Slot).WrittenName, Options.UpperCaseAcronymsAggressive)
        If Len(Replacement) = 0 Then Continue For
        Pending(PendingCount) = OneSite(0)
        Messages(PendingCount) = "Type or enum declaration '" + Inputs(Slot).WrittenName + _
            "' contains a capitalized acronym; the selected convention prefers '" + Replacement + _
            "'. Review declaration and use spelling together; BASIC lookup remains case-insensitive."
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "acronym ownership is cyclic or work is exhausted"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then _
            FailureText = "acronym naming publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NAME-011", Messages(Slot), "naming"
    Next Slot
End Sub

#EndIf
' end of fb_linter_acronym_names.bi
