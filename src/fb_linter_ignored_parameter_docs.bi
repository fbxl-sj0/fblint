' Project: fb-linter ignored parameter documentation
' File: fb_linter_ignored_parameter_docs.bi
' Purpose: Review comment entries for parameters covered by a configured ignore policy.
' Responsibilities: Native formal identities, explicit entry roles and atomic findings.
' This file intentionally does NOT infer unused values or remove public API documentation.
#Ifndef FB_LINTER_IGNORED_PARAMETER_DOCS_BI
#Define FB_LINTER_IGNORED_PARAMETER_DOCS_BI

Private Function IgnoredDocProject(ByVal SourceSlot As LongInt, ByVal FallbackSlot As LongInt, _
    ByVal TargetHeader As LongInt, Procedures() As ProcedureTypeInput, Coverage() As ParameterDocCoverage, _
    Matches() As ParameterDocCoverage, ByRef Pattern As regex_t, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String SymbolText = Schema27Value(Procedures(SourceSlot).PropertyRow, 2)
    Dim As String StatementText = Schema27Value(Procedures(SourceSlot).StatementRow, 1)
    Dim As LongInt CountRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter-count:" + StatementText)
    Dim As LongInt Count = Schema27Number(CountRow, 4)
    For Ordinal As LongInt = 0 To Count - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ParameterRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter:" + StatementText + ":" + LTrim(Str(Ordinal)))
        Dim As String Payload = Schema27Value(ParameterRow, 4), NameText = FblintTsvField(Payload, 1)
        If FblintTsvField(Payload, 0) = "vararg" Then Continue For
        If Len(NameText) = 0 AndAlso FallbackSlot > 0 Then
            Dim As String FallbackStatement = Schema27Value(Procedures(FallbackSlot).StatementRow, 1)
            ParameterRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter:" + FallbackStatement + ":" + LTrim(Str(Ordinal)))
            NameText = FblintTsvField(Schema27Value(ParameterRow, 4), 1)
        End If
        If Len(NameText) = 0 Then Continue For ' An unnamed slot supplies no naming-policy claim.
        If BudgetIgnoredArgument(NameText, Pattern, -1, WorkLeft) = 0 Then Continue For
        Dim As String KeyText = Chr(0) + UCase(NameText) + Chr(0)
        WorkLeft -= Len(Coverage(TargetHeader).ParameterNames) + Len(Coverage(TargetHeader).TypeNames) + _
            Len(Matches(TargetHeader).ParameterNames) + Len(Matches(TargetHeader).TypeNames) + Len(NameText)
        If WorkLeft < 0 Then Return 0
        If InStr(Coverage(TargetHeader).ParameterNames, KeyText) AndAlso InStr(Matches(TargetHeader).ParameterNames, KeyText) = 0 Then _
            Matches(TargetHeader).ParameterNames += UCase(NameText) + Chr(0)
        If InStr(Coverage(TargetHeader).TypeNames, KeyText) AndAlso InStr(Matches(TargetHeader).TypeNames, KeyText) = 0 Then _
            Matches(TargetHeader).TypeNames += UCase(NameText) + Chr(0)
    Next Ordinal
    Return WorkLeft >= 0 AndAlso Len(FailureText) = 0
End Function

Private Function IgnoredDocList(ByRef NameSet As String, ByRef WorkLeft As LongInt) As String
    Dim As Integer Position = 2
    Dim As String ResultText
    Do While Position <= Len(NameSet)
        Dim As Integer Ending = InStr(Position, NameSet, Chr(0))
        If Ending = 0 Then WorkLeft = -1: Return ""
        WorkLeft -= Ending - Position + 1: If WorkLeft < 0 Then Return ""
        If Len(ResultText) Then ResultText += ", "
        ResultText += Mid(NameSet, Position, Ending - Position)
        Position = Ending + 1
    Loop
    Return ResultText
End Function

Sub RunIgnoredParameterDocumentationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    Dim As Integer CheckDescription = RuleIsEnabled("FBL-DOC-029", "doc"), CheckType = RuleIsEnabled("FBL-DOC-030", "doc")
    If CheckDescription = 0 AndAlso CheckType = 0 Then Exit Sub
    If Len(Options.IgnoredArgumentNames) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: ignored parameter documentation requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 7) = {"procedure-typing-inputs", "procedure-header-parameter-inputs", _
            "accepted-line-comment-markers", "accepted-block-comment-spans", "statement-opening-tokens", _
            "identifier-type-hints", "declaration-typing-inputs", "procedure-callback-inputs"}
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: ignored parameter documentation requires " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = PARAMETER_DOC_WORK_LIMIT, ByteCount, ProcedureCount, HeaderCount, ItemCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As ProcedureTypeInput Procedures(), Headers()
    Dim As ParameterDocHeader Names()
    If ParameterDocHeaders(Procedures(), Names(), ProcedureCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    Dim As PrivateDocHeader Metadata()
    Dim As PrivateDocItem Items()
    If PrivateDocInputs(Headers(), HeaderCount, Metadata(), Items(), ItemCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText, 0) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ParameterDocRegion Regions()
    Dim As ParameterDocGroup Groups()
    Dim As Integer RegionCount, GroupCount
    If ParameterDocRegions(Headers(), HeaderCount, Regions(), RegionCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 OrElse _
       PrivateDocGroups(Regions(), RegionCount, Groups(), GroupCount, SourceBytes(), Metadata(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "ignored parameter documentation ownership is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ParameterDocCoverage Coverage(), Matches()
    ReDim Coverage(0 To HeaderCount), Matches(0 To HeaderCount)
    For Slot As LongInt = 0 To HeaderCount
        ParameterDocCoverageInit Coverage(Slot): ParameterDocCoverageInit Matches(Slot)
    Next Slot
    For GroupId As Integer = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As Integer HeaderSlot = Groups(GroupId).OwnerHeader
        If HeaderSlot = 0 Then Continue For
        Dim As ConstructorDocTextState State
        If ConstructorDocRead(GroupId, Groups(), Regions(), SourceBytes(), State, WorkLeft, FailureText) = 0 Then Exit For
        If State.FileScope Then Continue For
        WorkLeft -= Len(State.Coverage.ParameterNames) + Len(State.Coverage.TypeNames): If WorkLeft < 0 Then Exit For
        ParameterDocCoverageMerge Coverage(HeaderSlot), State.Coverage
    Next GroupId
    Dim As Long TypeHeaders(), ProcedureHeaders(), DeclarationSlots(), DefinitionSlots()
    ReDim TypeHeaders(0 To UBound(ContractSymbols)), ProcedureHeaders(0 To Schema27RowCount), _
        DeclarationSlots(0 To UBound(ContractSymbols)), DefinitionSlots(0 To UBound(ContractSymbols))
    For Slot As LongInt = 1 To ItemCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolId = Items(Slot).SymbolId
        If Metadata(Items(Slot).HeaderSlot).IsContainer Then TypeHeaders(SymbolId) = CLng(Items(Slot).HeaderSlot)
    Next Slot
    For Slot As LongInt = 1 To HeaderCount: ProcedureHeaders(Headers(Slot).StatementRow) = CLng(Slot): Next Slot
    Dim As regex_t Pattern
    Dim As Integer PatternReady
    If regcomp(@Pattern, StrPtr(Options.IgnoredArgumentNames), REG_EXTENDED Or REG_ICASE Or REG_NOSUB) <> 0 Then
        FailureText = "ignored parameter documentation naming pattern is invalid"
    Else
        PatternReady = -1
    End If
    For Slot As LongInt = 1 To ProcedureCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt HeaderSlot = ProcedureHeaders(Procedures(Slot).StatementRow)
        If HeaderSlot Then
            If IgnoredDocProject(Slot, 0, HeaderSlot, Procedures(), Coverage(), Matches(), Pattern, WorkLeft, FailureText) = 0 Then Exit For
        End If
        If Procedures(Slot).KindText = "constructor" Then
            Dim As LongInt SymbolId = Schema27Number(Procedures(Slot).PropertyRow, 2)
            If Procedures(Slot).RoleText = "prototype" Then DeclarationSlots(SymbolId) = CLng(Slot)
            If Procedures(Slot).RoleText = "definition" Then DefinitionSlots(SymbolId) = CLng(Slot)
        End If
    Next Slot
    ' Type-level constructor entries describe the declared API. Keep that scope
    ' distinct from implementation-only names, just as the duplicate policy does.
    For SymbolId As LongInt = 1 To UBound(DeclarationSlots)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt Slot = DeclarationSlots(SymbolId)
        If Slot = 0 Then Slot = DefinitionSlots(SymbolId)
        If Slot = 0 Then Continue For
        Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then FailureText = "ignored constructor documentation owner is missing": Exit For
        Dim As LongInt HeaderSlot = TypeHeaders(OwnerId)
        If HeaderSlot = 0 Then Continue For
        Dim As String SymbolText = LTrim(Str(SymbolId))
        Dim As LongInt Receiver = Schema27Find("G", SymbolText, "-1")
        Dim As LongInt ReceiverType = Schema27Find("NT", "symbol", Schema27Value(Receiver, 2), "value")
        Dim As LongInt Depth = Schema27Number(ReceiverType, 6)
        If Schema27Value(Receiver, 4) = "byref" Then Depth += 1
        If Receiver = 0 OrElse ReceiverType = 0 OrElse Depth <> 1 OrElse Schema27Number(ReceiverType, 5) <> OwnerId Then
            FailureText = "ignored constructor documentation receiver disagrees": Exit For
        End If
        If IgnoredDocProject(Slot, DefinitionSlots(SymbolId), HeaderSlot, Procedures(), Coverage(), Matches(), Pattern, WorkLeft, FailureText) = 0 Then Exit For
    Next SymbolId
    If PatternReady Then regfree @Pattern
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        For Kind As Integer = 1 To 2
            If (Kind = 1 AndAlso CheckDescription = 0) OrElse (Kind = 2 AndAlso CheckType = 0) Then Continue For
            Dim As String NameText
            If Kind = 1 Then NameText = IgnoredDocList(Matches(Slot).ParameterNames, WorkLeft)
            If Kind = 2 Then NameText = IgnoredDocList(Matches(Slot).TypeNames, WorkLeft)
            If Len(NameText) = 0 Then Continue For
            Dim As LongInt Location = Schema27Find("LOC", "statement", Schema27Value(Headers(Slot).StatementRow, 1), "range")
            Dim As KeywordContinuationCursor Cursor
            If KeywordContinuationLocation(Location, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            Dim As FormalSpanFinding Site
            Site.Path = Schema27Value(Cursor.FileRow, 2): Site.LineNumber = Cursor.LineNumber: Site.ColumnNumber = Cursor.ColumnNumber + 1
            If CompilerPolicySdkSource(Site.Path) AndAlso ComparablePath(Site.Path) <> ComparablePath(RootPath) Then Continue For
            Dim As String RuleId = IIf(Kind = 1, "FBL-DOC-029", "FBL-DOC-030")
            Dim As String EntryText = IIf(Kind = 1, "Parameter description entries", "Explicit parameter-type entries")
            Dim As String MessageText = EntryText + " name parameters designated ignored by the configured naming policy: " + NameText + _
                ". Review whether this documentation is intentional for the API; no unused-value claim or automatic removal."
            If PendingCount >= PARAMETER_DOC_ITEM_LIMIT Then FailureText = "ignored parameter documentation finding limit exceeded": Exit For
            PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
        Next Kind
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "ignored parameter documentation work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: ignored parameter documentation publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "doc"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_ignored_parameter_docs.bi
