' Project: fb-linter keyword presentation
' File: fb_linter_keyword_gaps.bi
' Purpose: Review horizontal whitespace adjacent to compiler-consumed keywords.
' Responsibilities: Counted token closure, identifier exclusions and atomic findings.
' This file intentionally does NOT recognize keywords from spelling or rewrite files.
#Ifndef FB_LINTER_KEYWORD_GAPS_BI
#Define FB_LINTER_KEYWORD_GAPS_BI

Const KEYWORD_GAP_WORK_LIMIT As LongInt = 134217728
Const KEYWORD_GAP_TOKEN_LIMIT As LongInt = 1000000
Const KEYWORD_GAP_HASH_SIZE As Integer = 65536

Type KeywordGapToken
    LocationRow As LongInt
    ReceiptRow As LongInt
    SourceRow As LongInt
    FirstByte As LongInt
    AfterByte As LongInt
    NextStart As LongInt
    NextEnd As LongInt
    IsIdentifier As Integer
    IsComment As Integer
End Type

' -------------------------------------------------------------------------
' Exact native token and binding boundaries
' -------------------------------------------------------------------------

Private Function KeywordGapHash(ByVal SourceRow As LongInt, ByVal ByteOffset As LongInt) As Integer
    Return CInt(((SourceRow Mod KEYWORD_GAP_HASH_SIZE) * 131 + (ByteOffset Mod KEYWORD_GAP_HASH_SIZE)) Mod KEYWORD_GAP_HASH_SIZE)
End Function

Private Function KeywordGapFind(Tokens() As KeywordGapToken, Heads() As LongInt, _
    ByVal SourceRow As LongInt, ByVal ByteOffset As LongInt, ByVal AtEnd As Integer, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt Slot = Heads(KeywordGapHash(SourceRow, ByteOffset))
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Tokens(Slot)
            If .SourceRow = SourceRow AndAlso IIf(AtEnd, .AfterByte, .FirstByte) = ByteOffset Then Return Slot
            Slot = IIf(AtEnd, .NextEnd, .NextStart)
        End With
    Loop
    Return 0
End Function

Private Function KeywordGapAdd(Tokens() As KeywordGapToken, Starts() As LongInt, Ends() As LongInt, _
    ByRef TokenCount As LongInt, ByVal LocationRow As LongInt, ByVal IsComment As Integer) As Integer
    If TokenCount >= KEYWORD_GAP_TOKEN_LIMIT OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    If SourceRow = 0 OrElse Schema27Number(LocationRow, 5) <> Schema27Number(LocationRow, 7) Then Return 0
    If TokenCount + 1 > UBound(Tokens) Then ReDim Preserve Tokens(0 To (UBound(Tokens) + 1) * 2 - 1)
    TokenCount += 1
    With Tokens(TokenCount)
        .LocationRow = LocationRow: .SourceRow = SourceRow
        .FirstByte = Schema27Number(LocationRow, 9): .AfterByte = Schema27Number(LocationRow, 10)
        .IsComment = IsComment
        Dim As Integer Bucket = KeywordGapHash(SourceRow, .FirstByte)
        .NextStart = Starts(Bucket): Starts(Bucket) = TokenCount
        Bucket = KeywordGapHash(SourceRow, .AfterByte)
        .NextEnd = Ends(Bucket): Ends(Bucket) = TokenCount
    End With
    Return -1
End Function

Private Function KeywordGapPayload(ByRef Payload As String, Fields() As String) As Integer
    Dim As Integer Position = 1
    For FieldIndex As Integer = 0 To 6
        Dim As Integer After = InStr(Position, Payload, ":")
        If After = 0 Then Return 0
        Fields(FieldIndex) = Mid(Payload, Position, After - Position)
        If Schema20Decimal(Fields(FieldIndex), 0) = 0 Then Return 0
        Position = After + 1
    Next FieldIndex
    Fields(7) = Mid(Payload, Position)
    If Len(Fields(7)) < 1 OrElse Len(Fields(7)) > 128 Then Return 0
    For CharIndex As Integer = 1 To Len(Fields(7))
        Dim As Integer CharCode = Asc(UCase(Fields(7)), CharIndex)
        If (CharCode < 65 OrElse CharCode > 90) AndAlso CharCode <> 95 AndAlso _
           (CharIndex = 1 OrElse CharCode < 48 OrElse CharCode > 57) Then Return 0
    Next CharIndex
    Return Schema20Choice(Fields(5), "|1|2|5|") AndAlso ValLng(Fields(6)) > 255
End Function

Private Function KeywordGapIndex(Tokens() As KeywordGapToken, Starts() As LongInt, Ends() As LongInt, _
    ByRef TokenCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M"), ExpectedCount
    Dim As LongInt Counts(), Owners()
    ReDim Counts(0 To ModuleCount): ReDim Owners(0 To ModuleCount)
    Dim As LongInt RowIndex = Schema27First("K"), ReceiptCount
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(PropertyText, 23) = "consumed-keyword-count:" Then
            If PropertyText <> "consumed-keyword-count:" + LTrim(Str(ModuleOrdinal)) OrElse _
               ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount OrElse Owners(ModuleOrdinal) > 0 OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema20Decimal(Schema27Value(RowIndex, 4), 0) = 0 Then Return 0
            Counts(ModuleOrdinal) = Schema27Number(RowIndex, 4)
            Owners(ModuleOrdinal) = Schema27Number(RowIndex, 2)
            If Counts(ModuleOrdinal) > KEYWORD_GAP_TOKEN_LIMIT - ExpectedCount Then Return 0
            ExpectedCount += Counts(ModuleOrdinal)
        ElseIf Left(PropertyText, 17) = "consumed-keyword:" Then
            ReceiptCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ReceiptCount <> ExpectedCount Then Return 0
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Owners(ModuleOrdinal) = 0 OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "consumed-lexical-keywords"), 3) <> "available" Then Return 0
        For Ordinal As LongInt = 1 To Counts(ModuleOrdinal)
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Dim As String PropertyText = "consumed-keyword:" + LTrim(Str(ModuleOrdinal)) + ":" + LTrim(Str(Ordinal))
            RowIndex = Schema27Find("K", "symbol", LTrim(Str(Owners(ModuleOrdinal))), PropertyText)
            Dim As String Fields(0 To 7), Payload = Schema27Value(RowIndex, 4)
            If RowIndex = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> ModuleOrdinal OrElse KeywordGapPayload(Payload, Fields()) = 0 Then Return 0
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", Fields(0), PropertyText)
            ' The lexer payload retains decoder columns. LOC deliberately
            ' converts those to editor UTF-16 columns, including on byte-wide
            ' Windows WSTRING hosts. Their ASCII token widths agree, but their
            ' absolute columns need not agree after a non-BMP source scalar.
            If Schema27Value(LocationRow, 4) <> Fields(0) OrElse Schema27Number(LocationRow, 5) <> ValLng(Fields(1)) OrElse _
               Schema27Number(LocationRow, 7) <> ValLng(Fields(3)) OrElse Fields(1) <> Fields(3) OrElse _
               ValLng(Fields(4)) - ValLng(Fields(2)) <> Len(Fields(7)) OrElse _
               Schema27Number(LocationRow, 8) - Schema27Number(LocationRow, 6) <> Len(Fields(7)) Then Return 0
            If KeywordGapAdd(Tokens(), Starts(), Ends(), TokenCount, LocationRow, 0) = 0 Then Return 0
            Tokens(TokenCount).ReceiptRow = RowIndex
        Next Ordinal
    Next ModuleOrdinal
    ' Names such as PRINT may retain a quirk-keyword lexical class in a plain
    ' TYPE. The accepted binding range, not the spelling, establishes that use.
    RowIndex = Schema27First("LOC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 11) = "mapped" Then
            Dim As String OwnerKind = Schema27Value(RowIndex, 1)
            If OwnerKind = "binding" AndAlso Schema27Value(RowIndex, 3) = "range" Then
                Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
                Dim As LongInt Slot = KeywordGapFind(Tokens(), Starts(), SourceRow, Schema27Number(RowIndex, 9), 0, WorkLeft)
                Do While Slot > 0
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Return 0
                    With Tokens(Slot)
                        If .SourceRow = SourceRow AndAlso .FirstByte = Schema27Number(RowIndex, 9) AndAlso _
                           .AfterByte = Schema27Number(RowIndex, 10) Then .IsIdentifier = -1
                        Slot = .NextStart
                    End With
                Loop
            ElseIf OwnerKind = "comment" AndAlso Schema27Value(RowIndex, 3) = "marker" Then
                If KeywordGapAdd(Tokens(), Starts(), Ends(), TokenCount, RowIndex, -1) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Original code units, independent of the source's byte order and BOM
' -------------------------------------------------------------------------

Private Function KeywordGapUnit(ByRef RawText As String, ByVal Offset As LongInt, _
    ByVal UnitWidth As Integer, ByVal BigEndian As Integer) As ULong
    If Offset < 0 OrElse Offset > Len(RawText) - UnitWidth Then Return &HFFFFFFFFUL
    If UnitWidth = 1 Then Return RawText[Offset]
    Return SourceUnicodeUnit(RawText, CInt(Offset) + 1, UnitWidth, BigEndian)
End Function

Private Function KeywordGapSpace(ByVal UnitValue As ULong) As Integer
    ' BASIC accepts these horizontal separators: space, tab and form feed.
    Return UnitValue = 32 OrElse UnitValue = 9 OrElse UnitValue = 12
End Function

Private Sub KeywordGapPending(Pending() As OriginalNameFinding, ByRef PendingCount As LongInt, _
    ByVal LocationRow As LongInt, ByVal RuleId As String, ByVal BeforeToken As Integer, ByVal Units As LongInt)
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    With Pending(PendingCount)
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        .Site.Path = Schema27Value(FileRow, 2)
        .Site.LineNumber = CInt(Schema27Number(LocationRow, 5))
        .Site.ColumnNumber = CInt(IIf(BeforeToken, Schema27Number(LocationRow, 6) - Units, Schema27Number(LocationRow, 8))) + 1
        .RuleId = RuleId
        .MessageText = IIf(Right(RuleId, 3) = "042" OrElse Right(RuleId, 3) = "043", "Tab", "Multiple spaces") + _
            IIf(BeforeToken, " before", " after") + " compiler-selected keyword; use one space."
    End With
    PendingCount += 1
End Sub

Sub RunKeywordGapChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer Enabled(0 To 3), AnyEnabled
    Dim As String RuleIds(0 To 3) = {"FBL-FMT-040", "FBL-FMT-041", "FBL-FMT-042", "FBL-FMT-043"}
    For RuleSlot As Integer = 0 To 3
        Enabled(RuleSlot) = RuleIsEnabled(RuleIds(RuleSlot), "format")
        AnyEnabled Or= Enabled(RuleSlot)
    Next RuleSlot
    If AnyEnabled = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: keyword spacing requires complete native facts for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = KEYWORD_GAP_WORK_LIMIT, TokenCount, ByteCount
    Dim As KeywordGapToken Tokens(Any)
    Dim As LongInt Starts(0 To KEYWORD_GAP_HASH_SIZE - 1), Ends(0 To KEYWORD_GAP_HASH_SIZE - 1)
    ReDim Tokens(0 To 255)
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If KeywordGapIndex(Tokens(), Starts(), Ends(), TokenCount, WorkLeft, FailureText) = 0 Then _
        FailureText = "keyword spacing consumed-token closure unavailable"
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As OriginalNameFinding Pending(Any)
    Dim As LongInt PendingCount
    ReDim Pending(0 To 255)
    For Slot As LongInt = 1 To TokenCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With Tokens(Slot)
            If .IsComment OrElse .IsIdentifier Then Continue For
            Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(.SourceRow, 3))
            Dim As Integer FileSlot = 1
            Do While FileSlot <= FileCount
                WorkLeft -= 1
                If WorkLeft < 0 OrElse VerifiedFiles(FileSlot) = FileRow Then Exit Do
                FileSlot += 1
            Loop
            If FileSlot > FileCount OrElse WorkLeft < 0 Then FailureText = "keyword spacing source unavailable": Exit For
            Dim As Integer UnitWidth = 1, BigEndian, BomBytes
            Select Case Schema27Value(FileRow, 5)
            Case "utf-16le": UnitWidth = 2: BomBytes = 2
            Case "utf-16be": UnitWidth = 2: BomBytes = 2: BigEndian = -1
            Case "utf-32le": UnitWidth = 4: BomBytes = 4
            Case "utf-32be": UnitWidth = 4: BomBytes = 4: BigEndian = -1
            Case "utf-8-bom": BomBytes = 3
            Case "unmarked-bytes"
            Case Else: FailureText = "keyword spacing source encoding unavailable": Exit For
            End Select
            ' Byte ranges have already been checked by the native coordinate
            ' reader. Verify every keyword unit too, using its counted receipt.
            Dim As String Payload = Schema27Value(.ReceiptRow, 4)
            Dim As String Fields(0 To 7)
            If KeywordGapPayload(Payload, Fields()) = 0 OrElse .AfterByte - .FirstByte <> Len(Fields(7)) * UnitWidth Then
                FailureText = "keyword spacing token revision mismatch": Exit For
            End If
            For CharIndex As Integer = 1 To Len(Fields(7))
                WorkLeft -= 1
                Dim As ULong UnitValue = KeywordGapUnit(SourceBytes(FileSlot), .FirstByte + (CharIndex - 1) * UnitWidth, UnitWidth, BigEndian)
                If UnitValue > 127 OrElse UCase(Chr(UnitValue)) <> UCase(Mid(Fields(7), CharIndex, 1)) Then
                    FailureText = "keyword spacing spelling disagrees with source": Exit For
                End If
            Next CharIndex
            If Len(FailureText) Then Exit For
            For Side As Integer = 0 To 1
                Dim As LongInt Boundary = IIf(Side, .FirstByte, .AfterByte), Position = Boundary
                Dim As Integer HasTab, Direction = IIf(Side, -UnitWidth, UnitWidth)
                Do
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit Do
                    Dim As LongInt AtByte = IIf(Side, Position - UnitWidth, Position)
                    Dim As ULong UnitValue = KeywordGapUnit(SourceBytes(FileSlot), AtByte, UnitWidth, BigEndian)
                    If KeywordGapSpace(UnitValue) = 0 Then Exit Do
                    If UnitValue = 9 Then HasTab = -1
                    Position += Direction
                Loop
                Dim As LongInt Units = Abs(Position - Boundary) \ UnitWidth
                If Units = 0 OrElse (Units = 1 AndAlso HasTab = 0) Then Continue For
                Dim As ULong Neighbor = KeywordGapUnit(SourceBytes(FileSlot), IIf(Side, Position - UnitWidth, Position), UnitWidth, BigEndian)
                If Side Then
                    ' Indentation is not whitespace between program tokens.
                    If Position <= BomBytes OrElse Neighbor = 10 OrElse Neighbor = 13 Then Continue For
                    Dim As LongInt Previous = KeywordGapFind(Tokens(), Ends(), .SourceRow, Position, -1, WorkLeft)
                    If Previous > 0 AndAlso Tokens(Previous).IsIdentifier = 0 AndAlso Tokens(Previous).IsComment = 0 Then Continue For
                Else
                    Dim As LongInt CommentSlot = KeywordGapFind(Tokens(), Starts(), .SourceRow, Position, 0, WorkLeft)
                    If CommentSlot > 0 AndAlso Tokens(CommentSlot).IsComment Then Continue For
                    If Neighbor = 39 OrElse (Neighbor = 47 AndAlso _
                       KeywordGapUnit(SourceBytes(FileSlot), Position + UnitWidth, UnitWidth, BigEndian) = 39) Then Continue For
                End If
                Dim As Integer RuleSlot = Side + IIf(HasTab, 2, 0)
                If Enabled(RuleSlot) Then KeywordGapPending Pending(), PendingCount, .LocationRow, _
                    RuleIds(RuleSlot), Side, Units
            Next Side
        End With
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "keyword spacing work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: keyword spacing publication budget exceeded": Exit Sub
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "format"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_keyword_gaps.bi
