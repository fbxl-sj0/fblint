' Project: fb-linter documentation policies
' File: fb_linter_namespace_comment_rules.bi
' Purpose: Review closing comments on compiler-accepted namespace scopes.
' Responsibilities: Native block ownership, physical comment boundaries and policy.
' This file intentionally does NOT parse namespace declarations or rewrite source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NAMESPACE_COMMENT_RULES_BI
#Define FB_LINTER_NAMESPACE_COMMENT_RULES_BI

Const NAMESPACE_COMMENT_SITE_LIMIT As LongInt = 100000
Const NAMESPACE_COMMENT_NAME_LIMIT As Integer = 65536

Type NamespaceCommentSite
    Site As FormalSpanFinding
    OpeningLocation As LongInt
    ClosingLocation As LongInt
    StatementRow As LongInt
    NameText As String
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Comment grammar, separate from the compiler-owned namespace declaration
' -------------------------------------------------------------------------

Private Function NamespaceCommentWord(ByRef BodyText As String) As String
    BodyText = LTrim(BodyText, Any Chr(9, 32))
    Dim As Integer Position = 1
    Do While Position <= Len(BodyText)
        If Mid(BodyText, Position, 1) = " " OrElse Mid(BodyText, Position, 1) = Chr(9) Then Exit Do
        Position += 1
    Loop
    Dim As String ResultText = Left(BodyText, Position - 1)
    BodyText = LTrim(Mid(BodyText, Position), Any Chr(9, 32))
    Return ResultText
End Function

Private Function NamespaceCommentMatches(ByVal BodyText As String, ByRef NameText As String, _
    ByRef Recognized As Integer) As Integer
    Recognized = 0
    BodyText = UCase(Trim(BodyText, Any Chr(9, 32)))
    Dim As String WordText = NamespaceCommentWord(BodyText)
    If WordText = "END" Then
        WordText = NamespaceCommentWord(BodyText)
        If WordText = "OF" Then WordText = NamespaceCommentWord(BodyText)
    End If
    Dim As Integer AnonymousWord
    If WordText = "ANONYMOUS" OrElse WordText = "UNNAMED" Then
        AnonymousWord = -1: WordText = NamespaceCommentWord(BodyText)
    End If
    If WordText <> "NAMESPACE" AndAlso WordText <> "NAMESPACE." Then Return 0
    If WordText = "NAMESPACE." AndAlso Len(BodyText) Then Return 0
    If Right(BodyText, 1) = "." Then BodyText = RTrim(Left(BodyText, Len(BodyText) - 1), Any Chr(9, 32))
    ' Dots are FreeBASIC's qualification separator. Names compare with the
    ' native case-insensitive identifier rules, not C++ name casing.
    For Position As Integer = 1 To Len(BodyText)
        Dim As Integer Code = Asc(BodyText, Position)
        If (Code >= 65 AndAlso Code <= 90) OrElse (Code >= 48 AndAlso Code <= 57) OrElse _
           Code = 95 OrElse Code = 46 Then Continue For
        Return 0
    Next Position
    Recognized = -1
    Return BodyText = UCase(NameText) AndAlso (Len(NameText) = 0 OrElse AnonymousWord = 0)
End Function

Private Function NamespaceCommentFile(ByVal LocationRow As LongInt) As LongInt
    Return Schema27Find("FILE", Schema27Value(Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3))
End Function

' Read only the physical tail after the last accepted closing keyword. Using
' the verified raw byte domain avoids a second file read or a stale cache view.
' The same scalar reader validates BOMs, UTF-16 sites and legacy opaque bytes.
Private Function NamespaceCommentTail(ByVal LocationRow As LongInt, ByRef TailText As String, _
    ByRef DeclaredUtf8 As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Cursor.Offset = Schema27Number(LocationRow, 10)
    Cursor.LineNumber = Schema27Number(LocationRow, 7): Cursor.ColumnNumber = Schema27Number(LocationRow, 8)
    If Cursor.Offset > Cursor.Limit Then FailureText = "namespace closing range exceeds its source": Return 0
    DeclaredUtf8 = Schema27Value(Cursor.FileRow, 5) <> "unmarked-bytes"
    Dim As KeywordContinuationCursor Look = Cursor
    Dim As UInteger CodePoint
    Dim As Integer ByteLength
    Do While Look.Offset < Look.Limit
        If KeywordContinuationScalar(SourceBytes(Look.FileSlot), Look, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If CodePoint = 10 OrElse CodePoint = 13 Then Exit Do
        If Look.Offset - Cursor.Offset >= LITERAL_SOURCE_RANGE_LIMIT Then
            FailureText = "namespace comment tail exceeds its byte limit": Return 0
        End If
        If KeywordContinuationAdvance(SourceBytes(Look.FileSlot), Look, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    Cursor.Limit = Look.Offset
    Dim As LongInt SpanBytes = Cursor.Limit - Cursor.Offset
    TailText = Space(CInt(SpanBytes * 3))
    If Len(TailText) <> SpanBytes * 3 Then FailureText = "namespace comment allocation failed": Return 0
    Dim As Integer WrittenBytes, WrittenLength
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If CodePoint > &H10FFFF Then
            TailText[WrittenBytes] = CUByte(Asc(SourceBytes(Cursor.FileSlot), CInt(Cursor.Offset + 1)))
            WrittenLength = 1
        Else
            WrittenLength = SourceUnicodeWriteScalar(TailText, WrittenBytes, CodePoint)
            If WrittenLength = 0 Then FailureText = "namespace comment decoded range exceeds its bound": Return 0
        End If
        WrittenBytes += WrittenLength
        If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    TailText = Left(TailText, WrittenBytes)
    Return -1
End Function

Private Function NamespaceCommentReview(ByRef Pending As NamespaceCommentSite, SourceBytes() As String, _
    VerifiedFiles() As LongInt, ByVal FileCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As FormalSpanFinding OpeningSite
    Dim As String OpeningText, ClosingText
    If UnusedRoundingLocation(Pending.OpeningLocation, OpeningSite, OpeningText, SourceBytes(), _
        VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    If UCase(OpeningText) <> "NAMESPACE" Then FailureText = "namespace opening bytes disagree with the native token": Return 0
    If UnusedRoundingLocation(Pending.ClosingLocation, Pending.Site, ClosingText, SourceBytes(), _
        VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0

    ' The native closer already owns END NAMESPACE. Reuse the compound-keyword
    ' gap reader only to validate its written bytes, including continuations
    ' and nested block comments. It does not discover source block ownership.
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(Pending.ClosingLocation, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Cursor.Limit = Schema27Number(Pending.ClosingLocation, 10)
    Dim As FormalSpanFinding ContinuationSite
    Dim As LongInt WordStart
    If KeywordContinuationWord(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) <> "END" OrElse _
       KeywordContinuationGap(SourceBytes(Cursor.FileSlot), Cursor, ContinuationSite, WordStart, WorkLeft, FailureText) <> "NAMESPACE" OrElse _
       Cursor.Offset <> Cursor.Limit OrElse Cursor.LineNumber <> Schema27Number(Pending.ClosingLocation, 7) OrElse _
       Cursor.ColumnNumber <> Schema27Number(Pending.ClosingLocation, 8) Then
        If Len(FailureText) = 0 Then FailureText = "namespace closing bytes disagree with the native keywords"
        Return 0
    End If
    Dim As String ContextId = Schema27Value(Pending.StatementRow, 6)
    Dim As String EscapeText = Schema27Value(Schema27Find("OPT", ContextId, "language-default", "escapestr"), 4)
    Dim As String RemText = Schema27Value(Schema27Find("OPT", ContextId, "language-policy", "remkeyword-active"), 4)
    If Schema20Choice(EscapeText, "|0|1|-1|") = 0 OrElse Schema20Choice(RemText, "|0|1|") = 0 Then
        FailureText = "namespace comment lexical options are unavailable": Return 0
    End If
    Dim As String TailText, MaskText, Tags, BodyText
    Dim As Integer DeclaredUtf8, BlockDepth, EscapeActive = EscapeText <> "0"
    If NamespaceCommentTail(Pending.ClosingLocation, TailText, DeclaredUtf8, SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText) = 0 Then Return 0
    WorkLeft -= Len(TailText)
    If WorkLeft < 0 OrElse SourceMaskLine(TailText, BlockDepth, EscapeActive, MaskText, 0, _
        EscapeActive = 0, @Tags, RemText = "1", -1) = 0 Then
        FailureText = "namespace comment boundaries or work budget unavailable": Return 0
    End If
    Dim As Integer Position = 1
    Do While Position <= Len(TailText)
        Dim As String Ch = Mid(TailText, Position, 1)
        If Ch <> " " AndAlso Ch <> Chr(9) AndAlso Ch <> Chr(12) AndAlso Ch <> ":" Then Exit Do
        Position += 1
    Loop
    Dim As Integer CommentMarker, LineComment, Recognized
    Select Case Asc(Mid(Tags, Position, 1))
    Case SOURCE_COMMENT_LINE_FIRST
        CommentMarker = Position: LineComment = -1
        Dim As Integer MarkerLength = IIf(Mid(TailText, Position, 1) = "'", 1, 3)
        BodyText = Mid(TailText, Position + MarkerLength)
    Case SOURCE_COMMENT_BLOCK_FIRST
        Dim As Integer LastMarker = InStr(Position + 2, Tags, Chr(SOURCE_COMMENT_BLOCK_LAST))
        If LastMarker > 0 Then
            CommentMarker = Position
            BodyText = Mid(TailText, Position + 2, LastMarker - Position - 3)
        End If
    End Select
    If CommentMarker AndAlso NamespaceCommentMatches(BodyText, Pending.NameText, Recognized) Then Return -1
    If Options.AllowOmittingNamespaceComments AndAlso Recognized = 0 Then Return -1

    ' An unrelated block comment is not replaced. An unrelated line comment
    ' would consume any appended marker, so advice locates that existing text.
    If CommentMarker AndAlso (Recognized OrElse LineComment) Then
        Dim As Integer RelativeColumn = SourceCommentUtf16Column(TailText, CommentMarker, DeclaredUtf8)
        If RelativeColumn = 0 OrElse RelativeColumn > CONSTRUCT_METRIC_POSITION_LIMIT - _
            Schema27Number(Pending.ClosingLocation, 8) Then
            FailureText = "namespace comment coordinate exceeds its bound": Return 0
        End If
        Pending.Site.LineNumber = Schema27Number(Pending.ClosingLocation, 7)
        Pending.Site.ColumnNumber = Schema27Number(Pending.ClosingLocation, 8) + RelativeColumn
    End If
    Dim As String SuggestedText = "End Namespace" + Space(Options.NamespaceCommentSpaces) + "' namespace"
    If Len(Pending.NameText) Then SuggestedText += " " + Pending.NameText
    Pending.MessageText = IIf(Recognized, "namespace closing comment names a different scope", "namespace closing comment is missing or unrecognized") + _
        "; expected " + Chr(34) + SuggestedText + Chr(34) + " for the namespace opened at physical line " + LTrim(Str(OpeningSite.LineNumber)) + "."
    Return -1
End Function

' -------------------------------------------------------------------------
' Native occurrence pairs and atomic publication
' -------------------------------------------------------------------------

Sub RunNamespaceCommentChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-DOC-NS-001", "documentation") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    Dim As String FailureText
    Dim As NamespaceDeclarationInput Inputs()
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "namespace comment policy requires a completed compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), NAMESPACE_INPUT_FEATURE), 3) <> "available" Then
                FailureText = "parser-selected namespace declarations are unavailable": Exit For
            End If
        Next ModuleOrdinal
        If Len(FailureText) = 0 AndAlso IndexNamespaceDeclarations(Inputs()) = 0 Then _
            FailureText = "namespace declaration receipts are incomplete"
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As NamespaceCommentSite Pending()
    ReDim Pending(0 To 31)
    Dim As UByte Seen()
    ReDim Seen(0 To Schema27RowCount)
    Dim As LongInt PendingCount, WorkLeft = KEYWORD_CONTINUATION_WORK_LIMIT, EndingRow = Schema27First("BEND")
    Do While EndingRow > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "namespace comment ownership budget exceeded": Exit Do
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(EndingRow, 1))
        If Schema27Value(BlockRow, 5) <> "namespace" Then EndingRow = Schema27Rows(EndingRow).NextTag: Continue Do
        Dim As String ClosingId = Schema27Value(EndingRow, 2)
        Dim As LongInt StatementRow = Schema27Find("ST", ClosingId)
        If StatementRow = 0 Then FailureText = "namespace closing statement is unavailable": Exit Do
        If Seen(StatementRow) Then EndingRow = Schema27Rows(EndingRow).NextTag: Continue Do
        Seen(StatementRow) = 1
        Dim As LongInt InnerRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
        If Schema27Value(InnerRow, 5) <> "namespace" OrElse _
           Inputs(InnerRow).StatementRow <> Inputs(BlockRow).StatementRow Then
            FailureText = "namespace closer disagrees with its opening owner": Exit Do
        End If
        Dim As String OpeningId = Schema27Value(Inputs(InnerRow).StatementRow, 1)
        Dim As LongInt OpeningLocation = Schema27Find("LOC", "statement", OpeningId, "opening-token")
        Dim As LongInt ClosingLocation = Schema27Find("LOC", "statement", ClosingId, "range")
        Dim As Integer MacroOpening = Schema27Number(Schema27Find("MR", "statement", OpeningId, "start"), 3) > 0
        Dim As Integer MacroClosing = Schema27Number(Schema27Find("MR", "statement", ClosingId, "start"), 3) > 0 OrElse _
            Schema27Number(Schema27Find("MR", "statement", ClosingId, "end"), 3) > 0
        ' Match the upstream source-manager exclusions, not a blanket ban on
        ' body macros, name macros or #LINE's independently mapped tokens.
        If MacroOpening OrElse MacroClosing Then EndingRow = Schema27Rows(EndingRow).NextTag: Continue Do
        If OpeningLocation = 0 OrElse ClosingLocation = 0 OrElse Schema27Value(OpeningLocation, 11) <> "mapped" OrElse _
           Schema27Value(ClosingLocation, 11) <> "mapped" Then
            FailureText = "namespace closing policy has no physical keyword range": Exit Do
        End If
        Dim As LongInt OpeningFile = NamespaceCommentFile(OpeningLocation), ClosingFile = NamespaceCommentFile(ClosingLocation)
        If OpeningFile = 0 OrElse ClosingFile = 0 Then FailureText = "namespace physical file identity unavailable": Exit Do
        If OpeningFile <> ClosingFile Then EndingRow = Schema27Rows(EndingRow).NextTag: Continue Do
        Dim As LongInt SpanLines = Schema27Number(ClosingLocation, 7) - Schema27Number(OpeningLocation, 5) + 1
        If SpanLines < 1 Then FailureText = "namespace closing precedes its opening": Exit Do
        If SpanLines <= Options.NamespaceShortLines Then EndingRow = Schema27Rows(EndingRow).NextTag: Continue Do

        Dim As String NameText
        Dim As LongInt CurrentRow = InnerRow
        Do
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "namespace qualification budget exceeded": Exit Do
            If Schema27Value(Schema27Find("BEND", Schema27Value(CurrentRow, 1)), 2) <> ClosingId Then
                FailureText = "qualified namespace blocks have different closers": Exit Do
            End If
            If Inputs(CurrentRow).AnonymousFlag Then
                If CurrentRow <> InnerRow OrElse Len(NameText) Then FailureText = "qualified anonymous namespace receipt is inconsistent"
            Else
                Dim As String PartText = Schema27Value(Inputs(CurrentRow).NamespaceRow, 2)
                If Len(PartText) = 0 OrElse Len(PartText) + Len(NameText) + 1 > NAMESPACE_COMMENT_NAME_LIMIT Then
                    FailureText = "namespace comment name exceeds its bound": Exit Do
                End If
                If Len(NameText) Then NameText = PartText + "." + NameText Else NameText = PartText
            End If
            CurrentRow = Schema27Find("BLK", Schema27Value(CurrentRow, 2))
        Loop While CurrentRow > 0 AndAlso Inputs(CurrentRow).StatementRow = Inputs(InnerRow).StatementRow
        If Len(FailureText) Then Exit Do
        If PendingCount >= NAMESPACE_COMMENT_SITE_LIMIT Then FailureText = "namespace comment site limit exceeded": Exit Do
        If PendingCount > UBound(Pending) Then
            Dim As LongInt NewCapacity = (UBound(Pending) + 1) * 2
            If NewCapacity > NAMESPACE_COMMENT_SITE_LIMIT Then NewCapacity = NAMESPACE_COMMENT_SITE_LIMIT
            ReDim Preserve Pending(0 To NewCapacity - 1)
        End If
        With Pending(PendingCount)
            .OpeningLocation = OpeningLocation: .ClosingLocation = ClosingLocation
            .StatementRow = StatementRow: .NameText = NameText
        End With
        PendingCount += 1
        EndingRow = Schema27Rows(EndingRow).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        If NamespaceCommentReview(Pending(Slot), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If Len(Pending(Slot).MessageText) = 0 Then Continue For
            If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                "FBL-DOC-NS-001", Pending(Slot).MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: namespace comment publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(Pending(Slot).MessageText) Then ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, _
            Pending(Slot).Site.ColumnNumber, "FBL-DOC-NS-001", Pending(Slot).MessageText, "documentation"
    Next Slot
End Sub

#EndIf
' end of fb_linter_namespace_comment_rules.bi
