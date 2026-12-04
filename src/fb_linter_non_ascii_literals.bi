' Project: fb-linter literal source policies
' File: fb_linter_non_ascii_literals.bi
' Purpose: Apply an opt-in ASCII spelling policy to native string literals.
' Responsibilities: Compiler ownership, escape state, fresh bytes and atomic sites.
' This file intentionally does NOT evaluate escapes, normalize text or rewrite it.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NON_ASCII_LITERALS_BI
#Define FB_LINTER_NON_ASCII_LITERALS_BI

' All scratch belongs to one synchronous root analysis. The native E/LOC range
' selects the expression; this reader only separates its written literal tokens.
' Decoded compiler values cannot establish whether a character was escaped.
Const LITERAL_SOURCE_WORK_LIMIT As LongInt = 268435456
Const LITERAL_SOURCE_RANGE_LIMIT As LongInt = 16777216
Const LITERAL_SOURCE_SITE_LIMIT As Integer = 250000
' DATA's lexer token in the qualified 1.20.4 producer. QB consumes its operands
' as raw data, not ordinary expressions, and exports no literal E ranges.
Const LITERAL_SOURCE_DATA_TOKEN As LongInt = 449

' -------------------------------------------------------------------------
' Native eligibility and decoded physical slices
' -------------------------------------------------------------------------

Function LiteralSourceOrigin(ByVal ExpressionRow As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(ExpressionRow, 13))
    Select Case Schema27Number(ExpressionRow, 8)
    Case FBLINT_SEMANTIC_NODE_CLASS_VAR
        If Schema27Value(SymbolRow, 3) = "variable" AndAlso _
           Schema27Value(SymbolRow, 18) = "compiler" AndAlso _
           (Schema27Number(SymbolRow, 10) And &H00000C01) = &H00000C01 Then Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_CALL
        ' Linux's wider wchar can lower a mixed adjacent literal pair to a
        ' runtime concatenation. It remains a real parser-owned literal range,
        ' not a user routine that happens to return WString.
        If Schema27Value(SymbolRow, 18) = "runtime" Then
            Select Case Schema27Value(SymbolRow, 15)
            Case "fb_WstrConcatAW", "fb_WstrConcatWA": Return -1
            End Select
        End If
    End Select
    FailureText = "literal source has an unsupported native origin"
    Return 0
End Function

Function LiteralSourceDecode(ByRef RawText As String, ByVal FileRow As LongInt, _
    ByVal LocationRow As LongInt, ByRef SourceText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As KeywordContinuationCursor Cursor
    KeywordContinuationEncoding FileRow, Cursor
    Cursor.Offset = Schema27Number(LocationRow, 9): Cursor.Limit = Schema27Number(LocationRow, 10)
    Dim As LongInt SpanBytes = Cursor.Limit - Cursor.Offset
    If Cursor.Offset < 0 OrElse SpanBytes < 1 OrElse SpanBytes > LITERAL_SOURCE_RANGE_LIMIT OrElse _
       Cursor.Limit > Len(RawText) Then
        FailureText = "literal source byte range is unavailable": Return 0
    End If
    Cursor.LineNumber = CInt(Schema27Number(LocationRow, 5))
    Cursor.ColumnNumber = CInt(Schema27Number(LocationRow, 6))
    ' UTF-16 can expand to three UTF-8 bytes per unit. Reserve once, rather than
    ' repeatedly reallocating a growing expression, including continued joins.
    SourceText = Space(CInt(SpanBytes * 3))
    If Len(SourceText) <> SpanBytes * 3 Then FailureText = "literal source allocation failed": Return 0
    Dim As Integer WrittenBytes, ByteLength, WrittenLength
    Dim As UInteger CodePoint
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationScalar(RawText, Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If CodePoint > &H10FFFF Then
            ' An undeclared legacy byte is opaque, not a Unicode scalar. Keep
            ' its spelling and single source column; it is still non-ASCII.
            SourceText[WrittenBytes] = CUByte(Asc(RawText, CInt(Cursor.Offset + 1)))
            WrittenLength = 1
        Else
            WrittenLength = SourceUnicodeWriteScalar(SourceText, WrittenBytes, CodePoint)
            If WrittenLength = 0 Then FailureText = "literal decoded range exceeds its bound": Return 0
        End If
        WrittenBytes += WrittenLength
        If KeywordContinuationAdvance(RawText, Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If Cursor.LineNumber <> Schema27Number(LocationRow, 7) OrElse _
       Cursor.ColumnNumber <> Schema27Number(LocationRow, 8) Then
        FailureText = "literal source bytes disagree with physical coordinates": Return 0
    End If
    SourceText = Left(SourceText, WrittenBytes)
    Return -1
End Function

Function LiteralSourceStage(ByRef SourceText As String, ByRef SourcePath As String, _
    ByVal LocationRow As LongInt, ByVal EscapesActive As Integer, ByVal DeclaredUtf8 As Integer, _
    Pending() As FormalSpanFinding, ByRef PendingCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer StartByte = 1, EndByte, Position, EndPosition, ByteLength, BlockDepth
    Dim As Integer LineNumber = CInt(Schema27Number(LocationRow, 5))
    Dim As Integer ColumnNumber = CInt(Schema27Number(LocationRow, 6)) + 1
    Dim As String SourceLine, MaskedLine
    Do While StartByte <= Len(SourceText)
        EndByte = StartByte
        Do While EndByte <= Len(SourceText)
            If Asc(SourceText, EndByte) = 10 OrElse Asc(SourceText, EndByte) = 13 Then Exit Do
            EndByte += 1
        Loop
        SourceLine = Mid(SourceText, StartByte, EndByte - StartByte)
        WorkLeft -= Len(SourceLine)
        ' A committed OPT receipt proves the plain-string mode even in a
        ' legacy dialect. The shared lexer still owns explicit !/$ prefixes,
        ' nested comments and the discarded tail after a lone underscore.
        If WorkLeft < 0 OrElse SourceMaskLine(SourceLine, BlockDepth, EscapesActive, _
            MaskedLine, 0, EscapesActive = 0, 0, -1, -1) = 0 Then
            FailureText = "literal source token boundaries are unavailable": Return 0
        End If
        Position = 1
        Do While Position <= Len(SourceLine)
            Dim As Integer FirstColumn = ColumnNumber, NonAscii, OpenPosition = Position
            Dim As Integer IsLiteral = (Mid(MaskedLine, Position, 1) = "?")
            EndPosition = Position
            If IsLiteral Then
                Dim As Integer LiteralEscapes = EscapesActive
                Select Case Mid(SourceLine, Position, 1)
                Case "!": LiteralEscapes = -1: OpenPosition += 1
                Case "$": LiteralEscapes = 0: OpenPosition += 1
                End Select
                EndPosition = StringLiteralQuotedEnd(SourceLine, OpenPosition, LiteralEscapes)
                If EndPosition < OpenPosition Then FailureText = "literal closing token is unavailable": Return 0
            End If
            Dim As UInteger CodePoint
            Do While Position <= EndPosition
                WorkLeft -= 1
                If WorkLeft < 0 OrElse SourceLengthReadScalar(SourceLine, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then
                    FailureText = "literal source scalar is unavailable": Return 0
                End If
                If CodePoint > &H7F Then NonAscii = -1
                Dim As Integer Units = IIf(CodePoint > &HFFFF AndAlso CodePoint <= &H10FFFF, 2, 1)
                If ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT - Units Then
                    FailureText = "literal source column exceeds its bound": Return 0
                End If
                ColumnNumber += Units: Position += ByteLength
            Loop
            ' Only the '?' opening marker claims a literal. Non-ASCII text
            ' in a comment or between tokens never establishes that claim.
            If NonAscii AndAlso IsLiteral Then
                If PendingCount >= LITERAL_SOURCE_SITE_LIMIT Then FailureText = "literal source site limit exceeded": Return 0
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                With Pending(PendingCount)
                    .Path = SourcePath: .LineNumber = LineNumber: .ColumnNumber = FirstColumn
                End With
                PendingCount += 1
            End If
        Loop
        StartByte = EndByte + 1
        If Mid(SourceText, EndByte, 2) = Chr(13, 10) Then StartByte += 1
        LineNumber += 1: ColumnNumber = 1
    Loop
    If BlockDepth <> 0 Then FailureText = "literal source comment boundary is incomplete": Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Coverage preflight and atomic finding publication
' -------------------------------------------------------------------------

Sub RunNonAsciiLiteralChecks(ByRef RootPath As String)
    If SemanticLiteralSourceRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: non-ASCII literal policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = LITERAL_SOURCE_WORK_LIMIT, RowIndex = Schema27First("MI")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal macro work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 7) = "normal" OrElse Schema27Value(RowIndex, 7) = "evaluation" Then
            FailureText = "non-ASCII literal policy cannot verify macro-expanded literal source": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal statement work budget exceeded": Exit Do
        Dim As LongInt ContextRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "compiler", "lang")
        If Schema27Number(RowIndex, 9) = LITERAL_SOURCE_DATA_TOKEN AndAlso Schema27Number(ContextRow, 4) = 3 Then
            FailureText = "non-ASCII literal policy cannot verify QB raw DATA source": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal expression work budget exceeded": Exit Do
        If (Schema27Number(RowIndex, 12) <> 4 AndAlso Schema27Number(RowIndex, 12) <> 7) OrElse _
           Len(Schema27Value(RowIndex, 10)) > 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(RowIndex, 1), "range")
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 OrElse _
           Schema27Number(LocationRow, 5) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           Schema27Number(LocationRow, 6) >= CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "literal source physical origin is unavailable": Exit Do
        End If
        Dim As Integer FileSlot = 1
        Do While FileSlot <= FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "literal file lookup budget exceeded": Exit Do
            If VerifiedFiles(FileSlot) = FileRow Then Exit Do
            FileSlot += 1
        Loop
        If Len(FailureText) Then Exit Do
        If FileSlot > FileCount Then FailureText = "literal source file is unavailable": Exit Do
        Dim As String SourceText
        If LiteralSourceDecode(SourceBytes(FileSlot), FileRow, LocationRow, SourceText, WorkLeft, FailureText) = 0 Then Exit Do
        ' A named Const use or folded intrinsic can refer to the same pool.
        ' Only a written quote or its explicit prefix selects literal spelling.
        If Left(SourceText, 1) = Chr(ASCII_DOUBLE_QUOTE) OrElse Left(SourceText, 2) = "!" + Chr(ASCII_DOUBLE_QUOTE) OrElse _
           Left(SourceText, 2) = "$" + Chr(ASCII_DOUBLE_QUOTE) Then
            If LiteralSourceOrigin(RowIndex, FailureText) = 0 Then Exit Do
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value( _
                Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1)), 3))
            Dim As LongInt EscapeRow = Schema27Find("OPT", Schema27Value(StatementRow, 6), "language-default", "escapestr")
            Dim As String EscapeText = Schema27Value(EscapeRow, 4)
            If StatementRow = 0 OrElse (EscapeText <> "0" AndAlso EscapeText <> "-1") Then
                FailureText = "literal source effective escape mode is unavailable": Exit Do
            End If
            Dim As String SourcePath = Schema27Value(FileRow, 2)
            If LiteralSourceStage(SourceText, SourcePath, LocationRow, EscapeText = "-1", _
                Schema27Value(FileRow, 5) <> "unmarked-bytes", Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: literal publication work budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-STR-019", "Opt-in ASCII source policy: this compiler-confirmed literal contains non-ASCII spelling. Use a visible representation only after checking the literal's type and encoding; no automatic escape rewrite is safe.", "str"
    Next Slot
End Sub

#EndIf
' end of fb_linter_non_ascii_literals.bi
