' Project: fb-linter parameter documentation
' File: fb_linter_parameter_docs.bi
' Purpose: Compare structured comment parameter labels with native formal names.
' Responsibilities: Explicit tag grammar, example exclusions and atomic findings.
' This file intentionally does NOT infer missing descriptions or parameter types.
#Ifndef FB_LINTER_PARAMETER_DOCS_BI
#Define FB_LINTER_PARAMETER_DOCS_BI

#Include Once "fb_linter_parameter_doc_inputs.bi"
#Include Once "fb_linter_parameter_doc_groups.bi"
#Include Once "fb_linter_parameter_doc_coverage.bi"

Private Function ParameterDocColumn(ByRef TextValue As String, ByVal Position As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Cursor = 1, ColumnNumber
    Do While Cursor < Position
        WorkLeft -= 1: If WorkLeft < 0 Then Return -1
        Dim As UInteger CodePoint
        Dim As Integer ByteLength
        If SourceLengthReadScalar(TextValue, Cursor, -1, CodePoint, ByteLength) = 0 Then Return -1
        Cursor += ByteLength: ColumnNumber += IIf(CodePoint > &HFFFF, 2, 1)
    Loop
    If Cursor <> Position Then Return -1
    Return ColumnNumber
End Function

Private Function ParameterDocSpace(ByRef TextValue As String, ByRef Position As Integer) As Integer
    Do While Position <= Len(TextValue)
        Dim As String Ch = Mid(TextValue, Position, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) AndAlso Ch <> Chr(12) Then Exit Do
        Position += 1
    Loop
    Return Position <= Len(TextValue)
End Function

Private Function ParameterDocLine(ByRef TextValue As String, ByRef SourcePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnStart As Integer, ByRef Header As ParameterDocHeader, _
    ByRef FenceKind As Integer, ByRef FileScope As Integer, ByRef Coverage As ParameterDocCoverage, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    WorkLeft -= Len(TextValue) + 1: If WorkLeft < 0 Then Return 0
    Dim As Integer Position = 1
    Do While ParameterDocSpace(TextValue, Position)
        Dim As String Ch = Mid(TextValue, Position, 1)
        If Ch <> "'" AndAlso Ch <> "*" AndAlso Ch <> "!" Then Exit Do
        Position += 1
    Loop
    Dim As String TailText = LCase(Mid(TextValue, Position))
    If Len(Trim(TailText)) Then Coverage.HasText = -1
    If Left(TailText, 3) = "```" OrElse Left(TailText, 3) = "~~~" Then
        Dim As Integer MarkerKind = IIf(Left(TailText, 1) = "`", 1000, 2000), MarkerLength
        Do While MarkerLength < Len(TailText)
            If Mid(TailText, MarkerLength + 1, 1) <> Left(TailText, 1) Then Exit Do
            MarkerLength += 1
        Loop
        If FenceKind = 0 Then
            If MarkerLength > 999 Then FailureText = "parameter documentation example fence is too long": Return 0
            FenceKind = MarkerKind + MarkerLength
        ElseIf FenceKind >= MarkerKind AndAlso FenceKind < MarkerKind + 1000 Then
            If MarkerLength >= FenceKind - MarkerKind AndAlso Len(Trim(Mid(TailText, MarkerLength + 1))) = 0 Then FenceKind = 0
        End If
        Return -1
    End If
    Dim As String CommandText, Marker = Left(TailText, 1)
    Dim As Integer CommandEnd = 2
    If Marker = "@" OrElse Marker = "\" OrElse Marker = ":" Then
        Do While CommandEnd <= Len(TailText)
            Dim As String Ch = Mid(TailText, CommandEnd, 1)
            If Ch < "a" OrElse Ch > "z" Then Exit Do
            CommandEnd += 1
        Loop
        CommandText = Mid(TailText, 2, CommandEnd - 2)
    End If
    If FenceKind Then
        If (FenceKind = 2 AndAlso CommandText = "endcode") OrElse _
           (FenceKind = 3 AndAlso CommandText = "endverbatim") OrElse _
           (FenceKind = 4 AndAlso CommandText = "enduml") Then FenceKind = 0
        Return -1
    End If
    If Marker <> ":" Then
        Select Case CommandText
        Case "code": FenceKind = 2: Return -1
        Case "verbatim": FenceKind = 3: Return -1
        Case "startuml": FenceKind = 4: Return -1
        Case "file", "page", "mainpage", "defgroup", "addtogroup", "fn"
            FileScope = -1: Return -1
        Case "inheritdoc"
            Coverage.HasReference = -1: Return -1
        Case "copydoc", "copydetails"
            If Len(Trim(Mid(TailText, CommandEnd))) Then Coverage.HasReference = -1
            Return -1
        End Select
    End If
    If ParameterDocReference(TextValue, Position, Coverage, WorkLeft) = 0 Then Return 0
    Dim As Integer EntryKind
    Select Case CommandText
    Case "param", "parameter", "arg", "argument", "key", "keyword": EntryKind = 1
    Case "type": EntryKind = 2
    Case Else: Return -1
    End Select
    Position += CommandEnd - 1
    If Position <= Len(TextValue) Then
        Dim As String Ch = Mid(TextValue, Position, 1)
        If Ch <> "[" AndAlso Ch <> " " AndAlso Ch <> Chr(9) Then Return -1
    End If
    ParameterDocSpace TextValue, Position
    Dim As Integer LastNameByte = Len(TextValue), Sphinx = (Marker = ":")
    If Sphinx Then
        Dim As Integer Closing = InStr(Position, TextValue, ":")
        If Closing = 0 Then Return -1
        LastNameByte = Closing - 1
        Do While LastNameByte >= Position
            If Mid(TextValue, LastNameByte, 1) <> " " AndAlso Mid(TextValue, LastNameByte, 1) <> Chr(9) Then Exit Do
            LastNameByte -= 1
        Loop
        If EntryKind = 1 Then
            ' Sphinx's optional leading type belongs to the same entry name.
            ' Separate :type fields never interpret their value as a formal.
            For Index As Integer = Position To LastNameByte
                If Mid(TextValue, Index, 1) = " " OrElse Mid(TextValue, Index, 1) = Chr(9) Then
                    Position = Index + 1: EntryKind = 3
                End If
            Next Index
        End If
    ElseIf EntryKind = 1 Then
        If Mid(TextValue, Position, 1) = "[" Then
            Dim As Integer Closing = InStr(Position + 1, TextValue, "]")
            If Closing = 0 Then Return -1
            Position = Closing + 1: ParameterDocSpace TextValue, Position
        End If
        If Mid(TextValue, Position, 1) = "{" Then
            Dim As Integer Closing = InStr(Position + 1, TextValue, "}")
            If Closing = 0 Then Return -1
            If Len(Trim(Mid(TextValue, Position + 1, Closing - Position - 1))) Then EntryKind = 3
            Position = Closing + 1: ParameterDocSpace TextValue, Position
        End If
    End If
    Do While Position <= LastNameByte
        ParameterDocSpace TextValue, Position
        Dim As Integer FirstNameByte = Position
        Do While Position <= LastNameByte
            Dim As String Ch = Mid(TextValue, Position, 1)
            If Ch = " " OrElse Ch = Chr(9) OrElse Ch = "," OrElse Ch = ":" Then Exit Do
            Position += 1
        Loop
        Dim As String NameText = Mid(TextValue, FirstNameByte, Position - FirstNameByte)
        If Right(NameText, 2) = "()" OrElse Right(NameText, 2) = "[]" Then NameText = Left(NameText, Len(NameText) - 2)
        If Len(NameText) = 0 Then Return -1
        Dim As String FoldedName = UCase(NameText)
        WorkLeft -= Len(Coverage.ParameterNames) + Len(Coverage.TypeNames) + Len(Header.Names)
        If WorkLeft < 0 Then Return 0
        Dim As Integer NewKinds
        If (EntryKind And 1) AndAlso InStr(Coverage.ParameterNames, Chr(0) + FoldedName + Chr(0)) = 0 Then
            Coverage.ParameterNames += FoldedName + Chr(0): NewKinds Or= 1
        End If
        If (EntryKind And 2) AndAlso InStr(Coverage.TypeNames, Chr(0) + FoldedName + Chr(0)) = 0 Then
            Coverage.TypeNames += FoldedName + Chr(0): NewKinds Or= 2
        End If
        Dim As Integer KnownName = InStr(Header.Names, Chr(0) + FoldedName + Chr(0)) <> 0
        If Header.HasInstance AndAlso FoldedName = "THIS" Then KnownName = -1
        If Header.HasVararg AndAlso FoldedName = "..." Then KnownName = -1
        If KnownName = 0 AndAlso Header.HasAnonymous = 0 AndAlso NewKinds Then
            Dim As Integer ColumnOffset = ParameterDocColumn(TextValue, FirstNameByte, WorkLeft)
            If ColumnOffset < 0 Then FailureText = "parameter documentation label coordinate is unavailable": Return 0
            Dim As FormalSpanFinding Site
            Site.Path = SourcePath: Site.LineNumber = LineNumber: Site.ColumnNumber = ColumnStart + ColumnOffset + 1
            For Kind As Integer = 1 To 2
                If (Kind And NewKinds) = 0 Then Continue For
                Dim As String RuleId = IIf(Kind = 1, "FBL-DOC-021", "FBL-DOC-022")
                If RuleIsEnabled(RuleId, "doc") = 0 Then Continue For
                Dim As String MessageText = "Documented parameter '" + NameText + _
                    "' has no matching written formal in this compiler-selected procedure header. Review stale or misspelled documentation."
                If Kind = 2 Then MessageText = "Parameter type entry names '" + NameText + _
                    "', which has no matching written formal in this compiler-selected header. Review the entry's parameter label."
                If PendingCount >= PARAMETER_DOC_ITEM_LIMIT Then FailureText = "parameter documentation finding limit exceeded": Return 0
                PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
            Next Kind
        End If
        If Sphinx AndAlso EntryKind <> 2 Then Exit Do
        ParameterDocSpace TextValue, Position
        If Mid(TextValue, Position, 1) <> "," Then Exit Do
        Position += 1
    Loop
    Return WorkLeft >= 0
End Function

Sub RunParameterDocumentationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse (RuleIsEnabled("FBL-DOC-021", "doc") = 0 AndAlso RuleIsEnabled("FBL-DOC-022", "doc") = 0 AndAlso _
        RuleIsEnabled("FBL-DOC-023", "doc") = 0 AndAlso RuleIsEnabled("FBL-DOC-024", "doc") = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: parameter documentation requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 4) = {"procedure-typing-inputs", "procedure-header-parameter-inputs", _
            "accepted-line-comment-markers", "accepted-block-comment-spans", "statement-opening-tokens"}
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: parameter documentation requires " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = PARAMETER_DOC_WORK_LIMIT, HeaderCount, ByteCount
    Dim As String FailureText
    Dim As ProcedureTypeInput Headers()
    Dim As ParameterDocHeader Names()
    If ParameterDocHeaders(Headers(), Names(), HeaderCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: parameter documentation original formals are incomplete for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    Dim As ParameterDocRegion Regions()
    Dim As ParameterDocGroup Groups()
    Dim As Integer RegionCount, GroupCount
    If ParameterDocRegions(Headers(), HeaderCount, Regions(), RegionCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 OrElse _
       ParameterDocGroups(Regions(), RegionCount, Groups(), GroupCount, SourceBytes(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "parameter documentation ownership budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ParameterDocCoverage Coverage()
    ReDim Coverage(0 To HeaderCount)
    For Slot As LongInt = 1 To HeaderCount: ParameterDocCoverageInit Coverage(Slot): Next Slot
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For GroupId As Integer = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As Integer HeaderSlot = Groups(GroupId).OwnerHeader
        If HeaderSlot = 0 Then Continue For
        Dim As Integer RegionId = Groups(GroupId).FirstRegion, FenceKind, FileScope
        Dim As LongInt SavedCount = PendingCount
        Dim As ParameterDocCoverage GroupCoverage
        ParameterDocCoverageInit GroupCoverage
        Do While RegionId > 0
            Dim As KeywordContinuationCursor Cursor = Regions(RegionId).Cursor
            Dim As String LineText, SourcePath = Schema27Value(Cursor.FileRow, 2)
            Dim As Integer LineNumber = Cursor.LineNumber, ColumnStart = Cursor.ColumnNumber
            Do While Cursor.Offset < Cursor.Limit
                Dim As UInteger CodePoint
                Dim As Integer ByteLength
                If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Exit Do
                If CodePoint = 10 OrElse CodePoint = 13 Then
                    If ParameterDocLine(LineText, SourcePath, LineNumber, ColumnStart, Names(HeaderSlot), FenceKind, FileScope, GroupCoverage, _
                        Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit Do
                    LineText = ""
                    If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Exit Do
                    LineNumber = Cursor.LineNumber: ColumnStart = Cursor.ColumnNumber
                Else
                    LineText += SourceUnicodeScalarText(CodePoint)
                    If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Exit Do
                End If
            Loop
            If Len(FailureText) Then Exit Do
            If ParameterDocLine(LineText, SourcePath, LineNumber, ColumnStart, Names(HeaderSlot), FenceKind, FileScope, GroupCoverage, _
                Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit Do
            RegionId = Regions(RegionId).NextComment
        Loop
        If FileScope Then
            PendingCount = SavedCount
        Else
            ParameterDocCoverageMerge Coverage(HeaderSlot), GroupCoverage
        End If
        If Len(FailureText) Then Exit For
    Next GroupId
    If Len(FailureText) = 0 Then
        If ParameterDocCompleteness(Names(), Coverage(), HeaderCount, Regions(), RegionCount, Pending(), PendingCount, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "parameter documentation completeness budget exceeded"
        End If
    End If
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "parameter documentation work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            Pending(Slot).RuleId, Pending(Slot).MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: parameter documentation publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            Pending(Slot).RuleId, Pending(Slot).MessageText, "doc"
    Next Slot
End Sub

#EndIf
' end of fb_linter_parameter_docs.bi
