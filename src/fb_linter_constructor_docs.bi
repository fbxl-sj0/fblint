' Project: fb-linter constructor documentation
' File: fb_linter_constructor_docs.bi
' Purpose: Find parameter documentation duplicated on a type and its constructor.
' Responsibilities: Native ownership, original ordinal joins and atomic publication.
' This file intentionally does NOT infer constructor identity from source names.
#Ifndef FB_LINTER_CONSTRUCTOR_DOCS_BI
#Define FB_LINTER_CONSTRUCTOR_DOCS_BI

#Include Once "fb_linter_constructor_doc_text.bi"

Type ConstructorDocProcedure
    Representative As LongInt
    TypeSource As LongInt
    OwnerId As LongInt
    Count As LongInt
    TypeOrdinals As String
    ProcedureOrdinals As String
End Type

Private Function ConstructorDocOrdinal(ByRef Entries As String, ByVal Ordinal As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String KeyText = LTrim(Str(Ordinal))
    WorkLeft -= Len(Entries) + Len(KeyText) + 1: If WorkLeft < 0 Then Return 0
    If InStr(Entries, Chr(0) + KeyText + Chr(0)) = 0 Then Entries += KeyText + Chr(0)
    Return -1
End Function

Private Function ConstructorDocRead(ByVal GroupId As Integer, Groups() As ParameterDocGroup, _
    Regions() As ParameterDocRegion, SourceBytes() As String, ByRef State As ConstructorDocTextState, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ParameterDocCoverageInit State.Coverage
    Dim As PrivateUseFinding Scratch()
    Dim As LongInt ScratchCount
    ReDim Scratch(0 To 0)
    Dim As Integer RegionId = Groups(GroupId).FirstRegion
    Do While RegionId > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As KeywordContinuationCursor Cursor = Regions(RegionId).Cursor
        Dim As String LineText, SourcePath = Schema27Value(Cursor.FileRow, 2)
        Dim As Integer LineNumber = Cursor.LineNumber, ColumnStart = Cursor.ColumnNumber
        Do While Cursor.Offset < Cursor.Limit
            Dim As UInteger CodePoint
            Dim As Integer ByteLength
            If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
            If CodePoint = 10 OrElse CodePoint = 13 Then
                If ConstructorDocTextLine(LineText, SourcePath, LineNumber, ColumnStart, State, Scratch(), ScratchCount, WorkLeft, FailureText) = 0 Then Return 0
                LineText = ""
                If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
                LineNumber = Cursor.LineNumber: ColumnStart = Cursor.ColumnNumber
            Else
                LineText += SourceUnicodeScalarText(CodePoint)
                If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
            End If
        Loop
        If ConstructorDocTextLine(LineText, SourcePath, LineNumber, ColumnStart, State, Scratch(), ScratchCount, WorkLeft, FailureText) = 0 Then Return 0
        RegionId = Regions(RegionId).NextComment
    Loop
    If State.FileScope = 0 AndAlso State.FenceKind = 0 AndAlso Len(State.PendingNames) Then _
        Return ConstructorDocNames(State.PendingNames, State.Coverage, WorkLeft)
    Return -1
End Function

Sub RunConstructorDocumentationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-DOC-028", "doc") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: constructor documentation requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 7) = {"procedure-typing-inputs", "procedure-header-parameter-inputs", _
            "accepted-line-comment-markers", "accepted-block-comment-spans", "statement-opening-tokens", _
            "identifier-type-hints", "declaration-typing-inputs", "procedure-callback-inputs"}
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: constructor documentation requires " + Required(Index) + " for " + RootPath: Exit Sub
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
        If Len(FailureText) = 0 Then FailureText = "constructor documentation ownership is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ParameterDocCoverage Coverage()
    ReDim Coverage(0 To HeaderCount)
    For Slot As LongInt = 0 To HeaderCount: ParameterDocCoverageInit Coverage(Slot): Next Slot
    For GroupId As Integer = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As Integer HeaderSlot = Groups(GroupId).OwnerHeader
        If HeaderSlot = 0 Then Continue For
        Dim As ConstructorDocTextState State
        If ConstructorDocRead(GroupId, Groups(), Regions(), SourceBytes(), State, WorkLeft, FailureText) = 0 Then Exit For
        If State.FileScope Then Continue For
        WorkLeft -= Len(State.Coverage.ParameterNames) + Len(State.Coverage.TypeNames)
        If WorkLeft < 0 Then Exit For
        ParameterDocCoverageMerge Coverage(HeaderSlot), State.Coverage
    Next GroupId
    Dim As Long TypeHeaders(), ProcedureHeaders()
    ReDim TypeHeaders(0 To UBound(ContractSymbols)), ProcedureHeaders(0 To Schema27RowCount)
    For Slot As LongInt = 1 To ItemCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolId = Items(Slot).SymbolId, HeaderSlot = Items(Slot).HeaderSlot
        If ContractSymbols(SymbolId).ClassId = 9 OrElse ContractSymbols(SymbolId).ClassId = 10 Then TypeHeaders(SymbolId) = CLng(HeaderSlot)
    Next Slot
    For Slot As LongInt = 1 To HeaderCount: ProcedureHeaders(Headers(Slot).StatementRow) = CLng(Slot): Next Slot
    Dim As ConstructorDocProcedure Constructors()
    ReDim Constructors(0 To UBound(ContractSymbols))
    For Slot As LongInt = 1 To ProcedureCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Procedures(Slot).KindText <> "constructor" Then Continue For
        Dim As LongInt SymbolId = Schema27Number(Procedures(Slot).PropertyRow, 2), OwnerId = ContractSymbols(SymbolId).OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then FailureText = "constructor aggregate owner is missing": Exit For
        ' Independently connect the procedure owner to its selected hidden THIS
        ' formal. An aggregate-looking name is not evidence of constructor scope.
        Dim As String ProcedureText = LTrim(Str(SymbolId))
        Dim As LongInt ReceiverRow = Schema27Find("G", ProcedureText, "-1")
        Dim As LongInt ReceiverType = Schema27Find("NT", "symbol", Schema27Value(ReceiverRow, 2), "value")
        Dim As LongInt ReceiverDepth = Schema27Number(ReceiverType, 6)
        If Schema27Value(ReceiverRow, 4) = "byref" Then ReceiverDepth += 1
        If ReceiverRow = 0 OrElse ReceiverType = 0 OrElse ReceiverDepth <> 1 OrElse _
           Schema27Number(ReceiverType, 5) <> OwnerId Then FailureText = "constructor receiver and aggregate owner disagree": Exit For
        Dim As LongInt TypeHeader = TypeHeaders(OwnerId), DocHeader = ProcedureHeaders(Procedures(Slot).StatementRow)
        If TypeHeader = 0 OrElse DocHeader = 0 Then Continue For
        Dim As String SymbolText = LTrim(Str(SymbolId)), StatementText = Schema27Value(Procedures(Slot).StatementRow, 1)
        Dim As LongInt CountRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter-count:" + StatementText)
        Dim As LongInt Count = Schema27Number(CountRow, 4)
        With Constructors(SymbolId)
            If .Representative = 0 Then
                .Representative = Slot: .TypeSource = Slot: .OwnerId = OwnerId: .Count = Count
                .TypeOrdinals = Chr(0): .ProcedureOrdinals = Chr(0)
            ElseIf .OwnerId <> OwnerId OrElse .Count <> Count Then
                FailureText = "constructor original signatures disagree": Exit For
            End If
            If Procedures(Slot).RoleText = "definition" Then .Representative = Slot
            If Procedures(Slot).RoleText = "prototype" Then .TypeSource = Slot
            For Ordinal As LongInt = 0 To Count - 1
                Dim As LongInt ParameterRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter:" + StatementText + ":" + LTrim(Str(Ordinal)))
                Dim As String Payload = Schema27Value(ParameterRow, 4), NameText = UCase(FblintTsvField(Payload, 1))
                If FblintTsvField(Payload, 0) = "vararg" OrElse Len(NameText) = 0 Then Continue For
                WorkLeft -= Len(Coverage(DocHeader).ParameterNames) + 1
                If WorkLeft < 0 Then Exit For
                If InStr(Coverage(DocHeader).ParameterNames, Chr(0) + NameText + Chr(0)) Then
                    If ConstructorDocOrdinal(.ProcedureOrdinals, Ordinal, WorkLeft) = 0 Then Exit For
                End If
            Next Ordinal
        End With
    Next Slot
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For SymbolId As LongInt = 1 To UBound(Constructors)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Constructors(SymbolId)
            If .Representative = 0 Then Continue For
            Dim As String DuplicateNames, SymbolText = LTrim(Str(SymbolId))
            Dim As String StatementText = Schema27Value(Procedures(.Representative).StatementRow, 1)
            Dim As String TypeStatement = Schema27Value(Procedures(.TypeSource).StatementRow, 1)
            Dim As LongInt TypeHeader = TypeHeaders(.OwnerId)
            ' A type's parameter labels describe its declared constructor API.
            ' Do not union implementation names into that scope: a definition
            ' may rename or swap labels without changing the native positions.
            For Ordinal As LongInt = 0 To .Count - 1
                Dim As LongInt ParameterRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter:" + TypeStatement + ":" + LTrim(Str(Ordinal)))
                Dim As String Payload = Schema27Value(ParameterRow, 4), NameText = UCase(FblintTsvField(Payload, 1))
                If FblintTsvField(Payload, 0) = "vararg" Then Continue For
                If Len(NameText) = 0 Then
                    ParameterRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter:" + StatementText + ":" + LTrim(Str(Ordinal)))
                    NameText = UCase(FblintTsvField(Schema27Value(ParameterRow, 4), 1))
                End If
                If Len(NameText) = 0 Then Continue For
                WorkLeft -= Len(Coverage(TypeHeader).ParameterNames) + 1: If WorkLeft < 0 Then Exit For
                If InStr(Coverage(TypeHeader).ParameterNames, Chr(0) + NameText + Chr(0)) Then
                    If ConstructorDocOrdinal(.TypeOrdinals, Ordinal, WorkLeft) = 0 Then Exit For
                End If
            Next Ordinal
            For Ordinal As LongInt = 0 To .Count - 1
                Dim As String KeyText = Chr(0) + LTrim(Str(Ordinal)) + Chr(0)
                WorkLeft -= Len(.TypeOrdinals) + Len(.ProcedureOrdinals) + 1: If WorkLeft < 0 Then Exit For
                If InStr(.TypeOrdinals, KeyText) = 0 OrElse InStr(.ProcedureOrdinals, KeyText) = 0 Then Continue For
                Dim As LongInt ParameterRow = Schema27Find("K", "symbol", SymbolText, "procedure-header-parameter:" + StatementText + ":" + LTrim(Str(Ordinal)))
                Dim As String NameText = FblintTsvField(Schema27Value(ParameterRow, 4), 1)
                If Len(NameText) = 0 Then NameText = "parameter " + LTrim(Str(Ordinal + 1))
                If Len(DuplicateNames) Then DuplicateNames += ", "
                DuplicateNames += NameText
            Next Ordinal
            If Len(DuplicateNames) = 0 Then Continue For
            Dim As LongInt RegionRow = Schema27Find("LOC", "statement", StatementText, "range")
            Dim As KeywordContinuationCursor Cursor
            If KeywordContinuationLocation(RegionRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            Dim As FormalSpanFinding Site
            Site.Path = Schema27Value(Cursor.FileRow, 2): Site.LineNumber = Cursor.LineNumber: Site.ColumnNumber = Cursor.ColumnNumber + 1
            If CompilerPolicySdkSource(Site.Path) AndAlso ComparablePath(Site.Path) <> ComparablePath(RootPath) Then Continue For
            Dim As String MessageText = "Constructor parameter entries duplicate type-level documentation for: " + DuplicateNames + _
                ". Keep one authoritative description or make the documentation relationship explicit; no automatic deletion."
            If PendingCount >= PARAMETER_DOC_ITEM_LIMIT Then FailureText = "constructor documentation finding limit exceeded": Exit For
            PrivateUseAppend Pending(), PendingCount, Site, "FBL-DOC-028", MessageText, WorkLeft
        End With
    Next SymbolId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "constructor documentation work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: constructor documentation publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "doc"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_constructor_docs.bi
