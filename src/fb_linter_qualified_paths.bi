' Project: fb-linter explicit namespace qualification policy
' File: fb_linter_qualified_paths.bi
' Purpose: Review long written paths using native parser qualification groups.
' Responsibilities: Counted journals, original names, fresh sites and namespace exemptions.
' This file intentionally does NOT resolve names, infer dotted paths or rewrite imports.
#Ifndef FB_LINTER_QUALIFIED_PATHS_BI
#Define FB_LINTER_QUALIFIED_PATHS_BI

Const QUALIFIED_PATH_WORK_LIMIT As LongInt = 64000000
Const QUALIFIED_PATH_SCRATCH_LIMIT As LongInt = 128ll * 1024 * 1024
Const QUALIFIED_PATH_SITE_LIMIT As LongInt = 100000
' The producer bounds native qualifier groups to 1024 components plus a leaf.
Const QUALIFIED_PATH_PREFIX_LIMIT As Integer = 1024

Function ParseQualifiedPathMaximum(ByRef OptionName As String, ByRef ValueText As String) As Integer
    Dim As Integer ValueNumber, Invalid = (Len(ValueText) = 0 OrElse Len(ValueText) > 8)
    If Invalid = 0 Then
        For Position As Integer = 1 To Len(ValueText)
            Dim As Integer Code = Asc(ValueText, Position)
            If Code < 48 OrElse Code > 57 Then Invalid = -1: Exit For
            ValueNumber = ValueNumber * 10 + Code - 48
            If ValueNumber > QUALIFIED_PATH_PREFIX_LIMIT + 1 Then Invalid = -1: Exit For
        Next Position
    End If
    If Invalid OrElse ValueNumber = 0 Then
        ' fblint: disable-next-line FBL012 reason: invalid CLI policy is user-facing feedback followed by exit 2
        Print "fb-linter: "; OptionName; " requires an integer from 1 to 1025"
        End 2
    End If
    Return ValueNumber
End Function

Private Function QualifiedPathSubject(ByVal SymbolId As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt RowIndex = Schema27Find("S", LTrim(Str(SymbolId)))
    Return RowIndex > 0 AndAlso Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal
End Function

Private Function QualifiedPathLocation(ByVal LocationRow As LongInt, ByRef ExpectedText As String, _
    ByRef Site As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String ActualText
    If UnusedRoundingLocation(LocationRow, Site, ActualText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    WorkLeft -= Len(ActualText) + Len(ExpectedText)
    If WorkLeft < 0 OrElse UCase(ActualText) <> UCase(ExpectedText) Then
        FailureText = "qualified path source token contradicts its native receipt": Return 0
    End If
    Return -1
End Function

Private Function QualifiedPathModule(ByVal ModuleOrdinal As LongInt, ByVal OwnerId As LongInt, ByVal CountsRow As LongInt, _
    Marks() As UByte, Pending() As FormalSpanFinding, Messages() As String, ByRef PendingCount As LongInt, _
    ByRef PendingBytes As LongInt, ByVal BaseBytes As LongInt, Names() As String, ByVal NameCount As Integer, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Values(0 To 6)
    Dim As String Payload = Schema27Value(CountsRow, 4), OwnerText = LTrim(Str(OwnerId)), ModuleText = LTrim(Str(ModuleOrdinal))
    If FblintTsvFieldCount(Payload) <> 4 OrElse UnusedNamespaceNumbers(Payload, Values(), 0, 3) = 0 Then Return 0
    Dim As LongInt PathCount = Values(0), StepCount = Values(1), EndCount = Values(2), EventCount = Values(3)
    If PathCount > UNUSED_NAMESPACE_COUNT_LIMIT OrElse StepCount > UNUSED_NAMESPACE_COUNT_LIMIT OrElse _
       EndCount <> PathCount OrElse EventCount <> PathCount * 2 + StepCount OrElse EventCount > UNUSED_NAMESPACE_COUNT_LIMIT Then Return 0
    Marks(CountsRow) = 2
    Dim As LongInt SeenPaths, SeenSteps, ActivePath, ActiveSteps, PreviousTarget, FirstStatement
    Dim As LongInt StepRows(1 To QUALIFIED_PATH_PREFIX_LIMIT)
    Dim As Integer Generated
    For EventId As LongInt = 1 To EventCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt JournalRow = Schema27Find("K", "symbol", OwnerText, "qualification-event:" + LTrim(Str(EventId)))
        Dim As String KeyText = Schema27Value(JournalRow, 4)
        Dim As LongInt TargetRow = Schema27Find("K", "symbol", OwnerText, KeyText)
        If JournalRow = 0 OrElse TargetRow = 0 OrElse Marks(JournalRow) <> 1 OrElse Marks(TargetRow) <> 1 OrElse _
           JournalRow <= PreviousTarget OrElse TargetRow <= JournalRow Then Return 0
        Marks(JournalRow) = 2: Marks(TargetRow) = 2: PreviousTarget = TargetRow
        Payload = Schema27Value(TargetRow, 4): WorkLeft -= Len(Payload) + Len(KeyText)
        If WorkLeft < 0 Then Return 0
        If KeyText = "qualification-begin:" + LTrim(Str(SeenPaths + 1)) Then
            If ActivePath OrElse FblintTsvFieldCount(Payload) <> 4 OrElse UnusedNamespaceNumbers(Payload, Values(), 0, 3) = 0 Then Return 0
            SeenPaths += 1: ActivePath = SeenPaths: ActiveSteps = 0: Generated = 0
            FirstStatement = Schema27Find("ST", LTrim(Str(Values(0))))
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(1))))
            If FirstStatement = 0 OrElse SourceRow = 0 OrElse Schema27Rows(FirstStatement).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            If Values(2) Then
                Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(Values(2))))
                If BlockRow = 0 OrElse Schema27Rows(BlockRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            End If
        ElseIf ActivePath > 0 AndAlso KeyText = "qualification-step:" + LTrim(Str(ActivePath)) + ":" + LTrim(Str(ActiveSteps + 1)) Then
            If ActiveSteps >= QUALIFIED_PATH_PREFIX_LIMIT OrElse FblintTsvFieldCount(Payload) <> 7 OrElse _
               UnusedNamespaceNumbers(Payload, Values(), 0, 6) = 0 Then Return 0
            SeenSteps += 1: ActiveSteps += 1: StepRows(ActiveSteps) = TargetRow
            If Values(0) <> SeenSteps OrElse QualifiedPathSubject(Values(1), ModuleOrdinal) = 0 OrElse _
               QualifiedPathSubject(Values(3), ModuleOrdinal) = 0 Then Return 0
            Dim As LongInt WrittenId = Values(1), ResolvedId = Values(3)
            Select Case ContractSymbols(ResolvedId).ClassId
            Case UNUSED_NAMESPACE_RAW_NAMESPACE, FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, _
                 FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS, FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM
                ' These are the only qualifier containers consumed by cIdentifier.
            Case Else
                Return 0
            End Select
            With ContractSymbols(WrittenId)
                If .ClassId = CONTRACT_SYMBOL_TYPEDEF Then
                    If .SubTypeId < 1 OrElse .SubTypeId > UBound(ContractSymbols) Then Return 0
                    If ContractSymbols(.SubTypeId).CanonicalId <> ContractSymbols(ResolvedId).CanonicalId Then Return 0
                ElseIf .CanonicalId <> ContractSymbols(ResolvedId).CanonicalId Then
                    Return 0
                End If
            End With
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(4))))
            If SourceRow = 0 OrElse Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Values(4))), "qualification-step:" + ModuleText + ":" + LTrim(Str(SeenSteps)))
            If LocationRow > 0 AndAlso Schema27Rows(LocationRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            If Values(2) Then
                Dim As LongInt MacroRow = Schema27Find("MI", LTrim(Str(Values(2))))
                If MacroRow = 0 OrElse Schema27Rows(MacroRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                Generated = -1
            ElseIf LocationRow = 0 Then
                Return 0
            End If
            Dim As LongInt DotSourceRow = Schema27Find("SRC", LTrim(Str(Values(6))))
            If DotSourceRow = 0 OrElse Schema27Rows(DotSourceRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            Dim As LongInt DotRow = Schema27Find("LOC", "source-context", LTrim(Str(Values(6))), "qualification-dot:" + ModuleText + ":" + LTrim(Str(SeenSteps)))
            If DotRow > 0 AndAlso Schema27Rows(DotRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            If Values(5) Then
                Dim As LongInt MacroRow = Schema27Find("MI", LTrim(Str(Values(5))))
                If MacroRow = 0 OrElse Schema27Rows(MacroRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                Generated = -1
            ElseIf DotRow = 0 Then
                Return 0
            End If
        ElseIf ActivePath > 0 AndAlso KeyText = "qualification-end:" + LTrim(Str(ActivePath)) Then
            If ActiveSteps = 0 OrElse FblintTsvFieldCount(Payload) <> 7 OrElse _
               UnusedNamespaceNumbers(Payload, Values(), 0, 3) = 0 OrElse Values(0) <> ActiveSteps Then Return 0
            If Values(1) Then
                Dim As LongInt MacroRow = Schema27Find("MI", LTrim(Str(Values(1))))
                If MacroRow = 0 OrElse Schema27Rows(MacroRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                Generated = -1
            End If
            ' Loader token counts can include lookahead outside the path.
            ' Only the saved origins of its names and dots establish expansion.
            Dim As LongInt LeafSource
            If AssignmentInputDecimal(FblintTsvField(Payload, 6), 1, LeafSource) = 0 Then Return 0
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(LeafSource)))
            If SourceRow = 0 OrElse Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            Dim As LongInt LeafRow = Schema27Find("LOC", "source-context", LTrim(Str(LeafSource)), "qualification-leaf:" + ModuleText + ":" + LTrim(Str(ActivePath)))
            If LeafRow > 0 AndAlso Schema27Rows(LeafRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            If Generated = 0 Then
                If LeafRow = 0 Then Return 0
                Dim As FormalSpanFinding Site, FirstSite
                Dim As LongInt LastNamespace, LastResolved, PathSegments = ActiveSteps + 1
                Dim As Integer Rooted
                Dim As String LeafText = FblintTsvField(Payload, 4), SuffixText = FblintTsvField(Payload, 5)
                Dim As LongInt SuffixCode
                If AssignmentInputDecimal(SuffixText, 0, SuffixCode) = 0 OrElse SuffixCode > 255 Then Return 0
                If SuffixCode Then LeafText += Chr(SuffixCode)
                If QualifiedPathLocation(LeafRow, LeafText, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
                For StepOrdinal As LongInt = 1 To ActiveSteps
                    Dim As String StepPayload = Schema27Value(StepRows(StepOrdinal), 4)
                    If UnusedNamespaceNumbers(StepPayload, Values(), 0, 6) = 0 Then Return 0
                    Dim As LongInt WrittenId = Values(1), LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Values(4))), "qualification-step:" + ModuleText + ":" + LTrim(Str(Values(0))))
                    Dim As String ExpectedText = ContractSymbols(WrittenId).NameText
                    If QualifiedPathLocation(LocationRow, ExpectedText, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
                    Dim As LongInt DotRow = Schema27Find("LOC", "source-context", LTrim(Str(Values(6))), "qualification-dot:" + ModuleText + ":" + LTrim(Str(Values(0))))
                    Dim As String DotText = "."
                    Dim As FormalSpanFinding DotSite
                    If QualifiedPathLocation(DotRow, DotText, DotSite, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
                    If StepOrdinal = 1 Then
                        FirstSite = Site
                        Dim As LongInt OwnerId = ContractSymbols(WrittenId).OwnerId
                        If ContractSymbols(WrittenId).ClassId = UNUSED_NAMESPACE_RAW_NAMESPACE AndAlso _
                           QualifiedPathSubject(OwnerId, ModuleOrdinal) Then
                            Rooted = ContractSymbols(OwnerId).ClassId = UNUSED_NAMESPACE_RAW_NAMESPACE AndAlso Len(ContractSymbols(OwnerId).NameText) = 0
                        End If
                    End If
                    LastResolved = Values(3)
                    If ContractSymbols(WrittenId).ClassId = UNUSED_NAMESPACE_RAW_NAMESPACE Then LastNamespace = WrittenId
                Next StepOrdinal
                Dim As Integer Exempt
                If LastNamespace AndAlso Rooted Then
                    ' A native enum member is the item named by its enum path,
                    ' rather than one additional module-qualification segment.
                    If ContractSymbols(LastResolved).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM Then PathSegments -= 1
                    Dim As String NamespaceText
                    If UnusedNamespaceQualifiedName(LastNamespace, NamespaceText, WorkLeft) = 0 Then Return 0
                    NamespaceText = UCase(NamespaceText)
                    For Slot As Integer = 0 To NameCount - 1
                        WorkLeft -= Len(NamespaceText) + Len(Names(Slot)) + 1
                        If WorkLeft < 0 Then Return 0
                        If NamespaceText = Names(Slot) OrElse Left(NamespaceText, Len(Names(Slot)) + 1) = Names(Slot) + "." Then Exempt = -1: Exit For
                    Next Slot
                    If Exempt = 0 AndAlso PathSegments > Options.QualifiedPathMaxSegments Then
                        If PendingCount >= QUALIFIED_PATH_SITE_LIMIT Then Return 0
                        If PendingCount > UBound(Pending) Then
                            Dim As LongInt Capacity = (CLngInt(UBound(Pending)) + 1) * 2
                            If BaseBytes + PendingBytes + Capacity * (SizeOf(FormalSpanFinding) + SizeOf(String)) > QUALIFIED_PATH_SCRATCH_LIMIT Then Return 0
                            ReDim Preserve Pending(0 To Capacity - 1)
                            ReDim Preserve Messages(0 To UBound(Pending))
                        End If
                        Pending(PendingCount) = FirstSite
                        Messages(PendingCount) = "Written namespace path has " + LTrim(Str(PathSegments)) + _
                            " segments; configured limit is " + LTrim(Str(Options.QualifiedPathMaxSegments)) + _
                            ". Review qualification against project policy and name conflicts. No automatic rewrite."
                        PendingBytes += Len(FirstSite.Path) + Len(Messages(PendingCount)) + SizeOf(FormalSpanFinding) + SizeOf(String)
                        If BaseBytes + PendingBytes + (CLngInt(UBound(Pending)) + 1) * _
                           (SizeOf(FormalSpanFinding) + SizeOf(String)) > QUALIFIED_PATH_SCRATCH_LIMIT Then Return 0
                        PendingCount += 1
                    End If
                End If
            End If
            ActivePath = 0
        Else
            Return 0
        End If
    Next EventId
    Return ActivePath = 0 AndAlso SeenPaths = PathCount AndAlso SeenSteps = StepCount
End Function

Sub RunQualifiedPathChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NAME-021", "namespace-style") = 0 Then Exit Sub
    Dim As String FailureText = "qualified paths require complete written qualification inputs"
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt Modules = Schema27Count("M"), WorkLeft = QUALIFIED_PATH_WORK_LIMIT, ByteCount
    If Modules < 1 OrElse Modules > 4096 Then RecordAnalysisFailure "fb-linter: qualified path module limit exceeded": Exit Sub
    For ModuleOrdinal As LongInt = 1 To Modules
        If ExpressionReceiptCapability(ModuleOrdinal, "written-qualification-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As String Names()
    Dim As Integer NameCount
    If AllowedNamespaceParse(Options.QualifiedPathExemptNamespaces, Names(), NameCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    FailureText = ""
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    ' Reserve 64 KiB for the bounded name list and one qualifier-group buffer.
    Dim As LongInt BaseBytes = ByteCount + 65536 + (CLngInt(Schema27RowCount) + 1) * SizeOf(UByte) + _
        (Modules + 1) * 2 * SizeOf(Long) + (CLngInt(FORMAL_SPAN_FILE_LIMIT) + 1) * (SizeOf(String) + SizeOf(LongInt))
    If BaseBytes > QUALIFIED_PATH_SCRATCH_LIMIT Then RecordAnalysisFailure "fb-linter: qualified path scratch limit exceeded": Exit Sub
    Dim As UByte Marks()
    Dim As Long Owners(), Counts()
    ReDim Marks(0 To Schema27RowCount), Owners(0 To Modules), Counts(0 To Modules)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(KeyText, 14) = "qualification-" Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, OwnerId = Schema27Number(RowIndex, 2)
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > Modules OrElse QualifiedPathSubject(OwnerId, ModuleOrdinal) = 0 Then Exit Do
            If ContractSymbols(OwnerId).ClassId <> UNUSED_NAMESPACE_RAW_NAMESPACE OrElse _
               Len(ContractSymbols(OwnerId).NameText) OrElse ContractSymbols(OwnerId).OwnerId Then Exit Do
            If Owners(ModuleOrdinal) AndAlso Owners(ModuleOrdinal) <> OwnerId Then Exit Do
            Owners(ModuleOrdinal) = CLng(OwnerId): Marks(RowIndex) = 1
            If KeyText = "qualification-counts:" + LTrim(Str(ModuleOrdinal)) Then
                If Counts(ModuleOrdinal) Then Exit Do
                Counts(ModuleOrdinal) = CLng(RowIndex)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31), Messages(0 To 31)
    Dim As LongInt PendingCount, PendingBytes
    If RowIndex = 0 AndAlso WorkLeft >= 0 Then
        For ModuleOrdinal As LongInt = 1 To Modules
            If Counts(ModuleOrdinal) = 0 OrElse QualifiedPathModule(ModuleOrdinal, Owners(ModuleOrdinal), Counts(ModuleOrdinal), _
                Marks(), Pending(), Messages(), PendingCount, PendingBytes, BaseBytes, Names(), NameCount, _
                SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) = 0 Then FailureText = "qualified path journal is incomplete or contradictory"
                Exit For
            End If
        Next ModuleOrdinal
    Else
        FailureText = "qualified path index is incomplete or exceeds its budget"
    End If
    For Slot As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1
        If Marks(Slot) = 1 OrElse WorkLeft < 0 Then
            If Len(FailureText) = 0 Then FailureText = "qualified path journal closure or budget is incomplete"
            Exit For
        End If
    Next Slot
    FileCount = 0: ByteCount = 0
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-NAME-021", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: qualified path publication limit exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-NAME-021", Messages(Slot), "namespace-style"
    Next Slot
End Sub

#EndIf
' end of fb_linter_qualified_paths.bi
