' Project: fb-linter declaration documentation
' File: fb_linter_procedure_documentation.bi
' Purpose: Compare documented return claims with compiler-selected results.
' Responsibilities: Native header ownership, fresh comments and atomic findings.
' This file intentionally does NOT parse declarations or infer result types.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PROCEDURE_DOCUMENTATION_BI
#Define FB_LINTER_PROCEDURE_DOCUMENTATION_BI

' Documentation attaches to a contiguous leading comment block or a comment
' following the actual signature. Code ends a leading block. This is a source
' convention; native statement receipts decide which code is a procedure.
Const PROCEDURE_DOC_WORK_LIMIT As LongInt = 2000000
Const PROCEDURE_DOC_TAG_LIMIT As LongInt = 100000

Type ProcedureDocClaim
    LineNumber As Integer
    ColumnNumber As Integer
    KindId As Integer
    PrimitiveText As String
    PointerDepth As Integer
    RequireReference As Integer
    RequireConst As Integer
    NextClaim As Long
End Type

Type ProcedureDocSite
    FileRow As LongInt
    FirstLine As Integer
    FirstColumn As Integer
    LastLine As Integer
    LastColumn As Integer
    NextFile As Long
    NextOpening As Long
    NextEnding As Long
End Type

Type ProcedureDocFinding
    Path As String
    LineNumber As Integer
    ColumnNumber As Integer
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Comment tag grammar
' -------------------------------------------------------------------------

Private Function ProcedureDocWord(ByRef TextValue As String, ByRef Position As Integer) As String
    Do While Position <= Len(TextValue)
        If TodoWhitespaceLength(TextValue, Position) = 0 Then Exit Do
        Position += TodoWhitespaceLength(TextValue, Position)
    Loop
    Dim As Integer FirstPosition = Position
    Do While Position <= Len(TextValue)
        Dim As String Ch = Mid(TextValue, Position, 1)
        If (Ch < "A" OrElse Ch > "Z") AndAlso (Ch < "a" OrElse Ch > "z") Then Exit Do
        Position += 1
    Loop
    Return UCase(Mid(TextValue, FirstPosition, Position - FirstPosition))
End Function

Private Function ProcedureDocParseClaim(ByRef Payload As String, ByRef Claim As ProcedureDocClaim) As Integer
    Dim As String TextValue = Trim(Payload)
    If Len(TextValue) = 0 Then Return 0
    Dim As Integer Braced
    If Left(TextValue, 1) = "{" Then
        Dim As Integer ClosingPosition = InStr(2, TextValue, "}")
        If ClosingPosition = 0 Then Return 0
        TextValue = Trim(Mid(TextValue, 2, ClosingPosition - 2)): Braced = -1
    End If
    Dim As Integer Position = 1
    Dim As String WordText = ProcedureDocWord(TextValue, Position)
    If WordText = "" Then Return 0
    Claim.KindId = 2
    ' VOID PTR is a common documentation spelling for FreeBASIC's ANY PTR.
    ' Plain VOID, NONE and NOTHING assert that no value is returned.
    If WordText = "VOID" Then
        Dim As Integer NextPosition = Position
        Dim As String NextWord = ProcedureDocWord(TextValue, NextPosition)
        If NextWord = "PTR" OrElse NextWord = "POINTER" Then WordText = "ANY"
    End If
    If WordText = "NONE" OrElse WordText = "NOTHING" OrElse WordText = "VOID" Then
        Claim.KindId = 1: Return -1
    End If
    If WordText = "BYREF" Then
        Claim.RequireReference = -1: WordText = ProcedureDocWord(TextValue, Position)
    End If
    If WordText = "AS" Then WordText = ProcedureDocWord(TextValue, Position)
    If WordText = "CONST" Then
        Claim.RequireConst = -1: WordText = ProcedureDocWord(TextValue, Position)
    End If
    Dim As Integer UnsignedType = WordText = "UNSIGNED"
    If UnsignedType Then WordText = ProcedureDocWord(TextValue, Position)
    If UnsignedType Then
        Select Case WordText
        Case "BYTE", "SHORT", "INTEGER", "LONG", "LONGINT": WordText = "U" + WordText
        Case Else: WordText = ""
        End Select
    End If
    Select Case WordText
    Case "BOOLEAN", "BYTE", "UBYTE", "SHORT", "USHORT", "INTEGER", "UINTEGER", _
         "LONG", "ULONG", "LONGINT", "ULONGINT", "SINGLE", "DOUBLE", "STRING", _
         "USTRING", "ZSTRING", "WSTRING", "ANY"
        Claim.PrimitiveText = LCase(WordText)
    End Select
    If Len(Claim.PrimitiveText) = 0 Then Return -1
    Do
        WordText = ProcedureDocWord(TextValue, Position)
        If WordText <> "PTR" AndAlso WordText <> "POINTER" Then Exit Do
        Claim.PointerDepth += 1
        If Claim.PointerDepth > 8 Then Return 0
    Loop
    ' Braces describe a whole type. Unknown trailing type syntax has no proved
    ' interpretation, so retain only the general claim that there is a value.
    If Braced AndAlso (Len(WordText) > 0 OrElse Len(Trim(Mid(TextValue, Position))) > 0) Then
        Claim.PrimitiveText = "": Claim.RequireReference = 0: Claim.RequireConst = 0
    End If
    Return -1
End Function

Private Function ProcedureDocAddClaims(ByRef SourceLine As String, ByRef CommentTags As String, _
    ByVal LineNumber As Integer, Claims() As ProcedureDocClaim, ByRef Count As LongInt, _
    ByRef FirstClaim As Long, ByRef LastClaim As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Position = 1, ColumnByte = 1, PhysicalColumn = 1
    FirstClaim = 0: LastClaim = 0
    Do While Position <= Len(SourceLine)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Asc(CommentTags, Position) = 0 OrElse UCase(Mid(SourceLine, Position, 8)) <> "@RETURNS" Then
            Position += 1: Continue Do
        End If
        If Position > 1 AndAlso ParserIsIdentChar(Mid(SourceLine, Position - 1, 1)) Then Position += 1: Continue Do
        If Position + 8 <= Len(SourceLine) AndAlso ParserIsIdentChar(Mid(SourceLine, Position + 8, 1)) Then Position += 8: Continue Do
        Dim As Integer EndingPosition = Position + 8
        Do While EndingPosition <= Len(SourceLine)
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Asc(CommentTags, EndingPosition) = 0 OrElse Asc(CommentTags, EndingPosition) = SOURCE_COMMENT_BLOCK_LAST Then Exit Do
            EndingPosition += 1
        Loop
        Dim As String Payload = Mid(SourceLine, Position + 8, EndingPosition - Position - 8)
        ' Charge the bounded grammar pass as well as delimiter discovery.
        ' Many tags on one line must not bypass the total work allowance.
        WorkLeft -= Len(Payload): If WorkLeft < 0 Then Return 0
        If Right(Payload, 1) = "'" Then Payload = Left(Payload, Len(Payload) - 1)
        Dim As ProcedureDocClaim Claim
        If ProcedureDocParseClaim(Payload, Claim) Then
            If Count >= PROCEDURE_DOC_TAG_LIMIT Then Return 0
            Count += 1
            If Count > UBound(Claims) Then ReDim Preserve Claims(0 To IIf(UBound(Claims) < PROCEDURE_DOC_TAG_LIMIT \ 2, _
                UBound(Claims) * 2, PROCEDURE_DOC_TAG_LIMIT))
            Claim.LineNumber = LineNumber
            Claim.ColumnNumber = TodoPhysicalColumn(SourceLine, Position, ColumnByte, PhysicalColumn)
            Claims(Count) = Claim
            If FirstClaim = 0 Then FirstClaim = CLng(Count)
            If LastClaim > 0 Then Claims(LastClaim).NextClaim = CLng(Count)
            LastClaim = CLng(Count)
        End If
        Position += 8
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Native result descriptors and physical header sites
' -------------------------------------------------------------------------

Private Function ProcedureDocSignedInteger(ByRef PrimitiveText As String) As Integer
    Return PrimitiveText = "byte" OrElse PrimitiveText = "short" OrElse PrimitiveText = "integer" OrElse _
        PrimitiveText = "long" OrElse PrimitiveText = "longint"
End Function

Private Function ProcedureDocPrimitiveId(ByRef PrimitiveText As String) As Integer
    For TypeId As Integer = 0 To 28
        If Schema20PrimitiveName(TypeId) = PrimitiveText Then Return TypeId
    Next TypeId
    Return -1
End Function

Private Function ProcedureDocMismatch(ByRef Header As ProcedureTypeInput, ByRef Claim As ProcedureDocClaim, _
    ByRef MessageText As String) As Integer
    Dim As String SymbolId = Schema27Value(Header.PropertyRow, 2)
    Dim As LongInt TypeRow = Schema27Find("T", SymbolId), NativeRow = Schema27Find("NT", "symbol", SymbolId, "value")
    Dim As LongInt SignatureRow = Schema27Find("F", SymbolId)
    Dim As Integer HasResult = Schema27Number(TypeRow, 6) <> 0
    If Claim.KindId = 1 AndAlso HasResult Then
        MessageText = "@returns documents no value, but the compiler-selected procedure has a result.": Return -1
    ElseIf Claim.KindId = 2 AndAlso HasResult = 0 Then
        MessageText = "@returns documents a value, but the compiler-selected procedure has no result.": Return -1
    End If
    If Claim.KindId <> 2 Then Return 0
    ' NT qualifiers run from the value through each dereference. A leading
    ' CONST in the comment qualifies the base type, the last exported bit.
    ' Qualifiers can be compared even when a nominal name is prose-only.
    If (Claim.RequireReference AndAlso Schema27Number(SignatureRow, 6) = 0) OrElse _
       (Claim.RequireConst AndAlso Right(Schema27Value(NativeRow, 8), 1) <> "1") Then
        MessageText = "@returns type disagrees with the compiler-selected result '" + Schema27Value(TypeRow, 5) + "'.": Return -1
    End If
    If Len(Claim.PrimitiveText) = 0 Then Return 0
    Dim As String ExpectedPrimitive = Claim.PrimitiveText
    If ExpectedPrimitive = "integer" OrElse ExpectedPrimitive = "uinteger" Then
        Dim As String ContextId = Schema27Value(Header.StatementRow, 6)
        Dim As LongInt KeywordRow = Schema27Find("OPT", ContextId, "language-policy", "integerkeyworddtype")
        Dim As LongInt KeywordType = Schema27Number(KeywordRow, 4)
        If KeywordRow = 0 OrElse (KeywordType <> 5 AndAlso KeywordType <> 8) Then Return 1
        If ExpectedPrimitive = "uinteger" Then KeywordType += 1
        ExpectedPrimitive = Schema20PrimitiveName(CInt(KeywordType))
    End If
    Dim As String ActualPrimitive = Schema27Value(NativeRow, 4)
    Dim As Integer ExpectedId = ProcedureDocPrimitiveId(ExpectedPrimitive), SameType = ActualPrimitive = ExpectedPrimitive
    If SameType = 0 AndAlso ExpectedId >= 0 AndAlso Claim.PointerDepth = 0 AndAlso Schema27Number(NativeRow, 6) = 0 Then
        Dim As String ExpectedSigned = ExpectedPrimitive, ActualSigned = ActualPrimitive
        Dim As Integer ExpectedUnsigned = Left(ExpectedSigned, 1) = "u", ActualUnsigned = Left(ActualSigned, 1) = "u"
        If ExpectedUnsigned Then ExpectedSigned = Mid(ExpectedSigned, 2)
        If ActualUnsigned Then ActualSigned = Mid(ActualSigned, 2)
        ' Compiler primitive widths establish target-equivalent integer types.
        ' Boolean, enums and character/string storage retain their own identities.
        If ExpectedUnsigned = ActualUnsigned AndAlso ProcedureDocSignedInteger(ExpectedSigned) AndAlso ProcedureDocSignedInteger(ActualSigned) Then
            Dim As String ModuleId = LTrim(Str(Schema27Rows(Header.PropertyRow).ModuleOrdinal))
            Dim As LongInt WidthRow = Schema27Find("Y", ModuleId, LTrim(Str(ExpectedId)))
            If WidthRow = 0 Then Return 1
            SameType = Schema27Value(WidthRow, 4) = Schema27Value(NativeRow, 9)
        End If
    End If
    If ExpectedPrimitive = "any" AndAlso Claim.PointerDepth = 0 Then SameType = -1
    If SameType = 0 OrElse (Claim.PointerDepth <> Schema27Number(NativeRow, 6) AndAlso _
       (ExpectedPrimitive <> "any" OrElse Claim.PointerDepth <> 0)) Then
        MessageText = "@returns type disagrees with the compiler-selected result '" + Schema27Value(TypeRow, 5) + "'.": Return -1
    End If
    Return 0
End Function

' Only a committed native option snapshot establishes plain-string escapes.
Private Function ProcedureDocLexicalFlags(ByVal ContextRow As LongInt, ByRef EscapeActive As Integer, _
    ByRef RemKeywordActive As Integer) As Integer
    If ContextRow = 0 Then Return 0
    Dim As LongInt OptionRow = Schema27Find("OPT", Schema27Value(ContextRow, 1), "language-default", "escapestr")
    Dim As String FlagText = Schema27Value(OptionRow, 4)
    If OptionRow = 0 OrElse Schema20Choice(FlagText, "|0|1|-1|") = 0 Then Return 0
    EscapeActive = FlagText <> "0"
    OptionRow = Schema27Find("OPT", Schema27Value(ContextRow, 1), "language-policy", "remkeyword-active")
    FlagText = Schema27Value(OptionRow, 4)
    If OptionRow = 0 OrElse Schema20Choice(FlagText, "|0|1|") = 0 Then Return 0
    RemKeywordActive = FlagText = "1"
    Return -1
End Function

Private Function ProcedureDocLocate(ByRef RootPath As String, ByRef Header As ProcedureTypeInput, _
    ByRef Site As ProcedureDocSite, ByRef WorkLeft As LongInt) As Integer
    Dim As String StatementId = Schema27Value(Header.StatementRow, 1)
    Dim As LongInt OpeningRow = Schema27Find("LOC", "statement", StatementId, "opening-token")
    Dim As LongInt RangeRow = Schema27Find("LOC", "statement", StatementId, "range")
    If OpeningRow > 0 Then
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(OpeningRow, 4))
        Site.FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If DeclarationTypeCoordinates(OpeningRow, 5, 6, Site.FirstLine, Site.FirstColumn) = 0 Then Return 0
        If RangeRow > 0 Then DeclarationTypeCoordinates RangeRow, 7, 8, Site.LastLine, Site.LastColumn
    Else
        Dim As String SitePath = RootPath
        EmptyBodyReportSite RootPath, Header.StatementRow, SitePath, Site.FirstLine, Site.FirstColumn
        Dim As LongInt FileRow = Schema27First("FILE")
        Do While FileRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Schema27Value(FileRow, 2) = SitePath Then Site.FileRow = FileRow: Exit Do
            FileRow = Schema27Rows(FileRow).NextTag
        Loop
    End If
    Return Site.FileRow > 0 AndAlso Site.FirstLine > 0
End Function

Private Function ProcedureDocQueue(ByVal HeaderSlot As Long, ByVal FirstClaim As Long, ByRef SourcePath As String, _
    Headers() As ProcedureTypeInput, Claims() As ProcedureDocClaim, Pending() As ProcedureDocFinding, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByVal MinimumColumn As Integer = 0, _
    ByVal MaximumColumn As Integer = CONSTRUCT_METRIC_POSITION_LIMIT) As Integer
    Do While FirstClaim > 0
        WorkLeft -= 1: If WorkLeft < 0 OrElse PendingCount >= PROCEDURE_DOC_TAG_LIMIT Then Return 0
        If Claims(FirstClaim).ColumnNumber < MinimumColumn OrElse Claims(FirstClaim).ColumnNumber >= MaximumColumn Then
            FirstClaim = Claims(FirstClaim).NextClaim: Continue Do
        End If
        Dim As String MessageText
        Dim As Integer Mismatch = ProcedureDocMismatch(Headers(HeaderSlot), Claims(FirstClaim), MessageText)
        If Mismatch = 1 Then Return 0
        If Mismatch Then
            PendingCount += 1
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To IIf(UBound(Pending) < PROCEDURE_DOC_TAG_LIMIT \ 2, _
                UBound(Pending) * 2, PROCEDURE_DOC_TAG_LIMIT))
            With Pending(PendingCount)
                .Path = SourcePath: .LineNumber = Claims(FirstClaim).LineNumber
                .ColumnNumber = Claims(FirstClaim).ColumnNumber: .MessageText = MessageText
            End With
        End If
        FirstClaim = Claims(FirstClaim).NextClaim
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Fresh comment views and complete publication
' -------------------------------------------------------------------------

Sub RunProcedureDocumentationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticProcedureDocumentationRulesEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ProcedureInputAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: procedure documentation inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: procedure documentation inputs are incomplete for " + RootPath: Exit Sub
    End If
    Dim As ProcedureDocSite Sites()
    Dim As Long FileHeads()
    ReDim Sites(0 To HeaderCount): ReDim FileHeads(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = PROCEDURE_DOC_WORK_LIMIT, TotalBytes, PendingCount
    Dim As ProcedureDocFinding Pending()
    ReDim Pending(0 To 32)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1
        If ProcedureDocLocate(RootPath, Headers(Slot), Sites(Slot), WorkLeft) Then
            Sites(Slot).NextFile = FileHeads(Sites(Slot).FileRow): FileHeads(Sites(Slot).FileRow) = CLng(Slot)
        End If
    Next Slot
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: procedure documentation header budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt FileRow = Schema27First("FILE")
    Do While FileRow > 0
        Dim As Long HeaderSlot = FileHeads(FileRow)
        If HeaderSlot = 0 Then FileRow = Schema27Rows(FileRow).NextTag: Continue Do
        Dim As String SourcePath = Schema27Value(FileRow, 2), RawText, DecodedText, FailureText
        Dim As LongInt ByteCount = Schema27Number(FileRow, 3)
        If Schema27Value(FileRow, 6) <> "regular" OrElse ByteCount > SOURCE_UNICODE_MAX_BYTES - TotalBytes OrElse _
           FixReadBytes(SourcePath, RawText) = 0 OrElse Len(RawText) <> ByteCount OrElse _
           SourceRevisionDigest(RawText) <> Schema27Value(FileRow, 4) Then
            RecordAnalysisFailure "fb-linter: procedure documentation source revision is unavailable or changed for " + SourcePath: Exit Sub
        End If
        TotalBytes += ByteCount
        If Left(Schema27Value(FileRow, 5), 6) = "utf-16" OrElse Left(Schema27Value(FileRow, 5), 6) = "utf-32" Then
            If SourceUnicodeDecodeWide(RawText, DecodedText, FailureText) = 0 Then
                RecordAnalysisFailure "fb-linter: invalid procedure documentation encoding for " + SourcePath: Exit Sub
            End If
        Else
            DecodedText = RawText
            If Left(DecodedText, 3) = Chr(&HEF, &HBB, &HBF) Then DecodedText = Mid(DecodedText, 4)
        End If
        RawText = ""
        If InStr(UCase(DecodedText), "@RETURNS") = 0 Then FileRow = Schema27Rows(FileRow).NextTag: Continue Do
        Dim As FixSourceLine Lines()
        Dim As Integer LineCount
        If InStr(DecodedText, Chr(0)) > 0 OrElse FixSplitPhysicalLines(DecodedText, Lines(), LineCount) = 0 OrElse _
           LineCount > SOURCE_UNICODE_MAX_LINES Then
            RecordAnalysisFailure "fb-linter: invalid procedure documentation source for " + SourcePath: Exit Sub
        End If
        DecodedText = ""
        Dim As Long Openings(), Endings()
        Dim As LongInt ContextRows()
        Dim As UByte InactiveLines()
        ReDim Openings(0 To LineCount): ReDim Endings(0 To LineCount)
        ReDim ContextRows(0 To LineCount)
        ReDim InactiveLines(0 To LineCount)
        ' The compiler skips inactive text without validating its literals.
        ' Use its physical PPS extents instead of lexing skipped declarations
        ' or letting their comment tags attach to the next active header.
        Dim As LongInt SkippedRow = Schema27First("PPS")
        Do While SkippedRow > 0
            WorkLeft -= 1
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(SkippedRow, 3))
            If Schema27Value(SourceRow, 3) = Schema27Value(FileRow, 1) AndAlso Schema27Number(SkippedRow, 4) = 1 Then
                Dim As LongInt FirstSkipped = Schema27Number(SkippedRow, 6), LastSkipped = Schema27Number(SkippedRow, 8) - 1
                If FirstSkipped < 1 OrElse LastSkipped > LineCount OrElse WorkLeft < LastSkipped - FirstSkipped + 1 Then
                    RecordAnalysisFailure "fb-linter: procedure documentation inactive source range unavailable for " + SourcePath: Exit Sub
                End If
                For SkippedLine As LongInt = FirstSkipped To LastSkipped
                    InactiveLines(SkippedLine) = 1: WorkLeft -= 1
                Next SkippedLine
            End If
            If WorkLeft < 0 Then
                RecordAnalysisFailure "fb-linter: procedure documentation inactive source budget exceeded for " + SourcePath: Exit Sub
            End If
            SkippedRow = Schema27Rows(SkippedRow).NextTag
        Loop
        ' Accepted statement entry contexts also cover an include inheriting
        ' OPTION ESCAPE, or an option introduced through a macro. Comment
        ' lexing must use that committed configuration, not a guessed default.
        Dim As LongInt StatementRow = Schema27First("ST"), FirstContextLine = LineCount + 1
        Do While StatementRow > 0
            WorkLeft -= 1
            Dim As LongInt OpeningRow = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(OpeningRow, 4))
            If Schema27Value(SourceRow, 3) = Schema27Value(FileRow, 1) Then
                Dim As Integer ContextLine, ContextColumn
                If DeclarationTypeCoordinates(OpeningRow, 5, 6, ContextLine, ContextColumn) = 0 OrElse ContextLine > LineCount Then
                    RecordAnalysisFailure "fb-linter: procedure documentation option source range unavailable for " + SourcePath: Exit Sub
                End If
                If ContextRows(ContextLine) = 0 Then ContextRows(ContextLine) = Schema27Find("CTX", Schema27Value(StatementRow, 6))
                If ContextLine < FirstContextLine Then FirstContextLine = ContextLine
            End If
            If WorkLeft < 0 Then
                RecordAnalysisFailure "fb-linter: procedure documentation option context budget exceeded for " + SourcePath: Exit Sub
            End If
            StatementRow = Schema27Rows(StatementRow).NextTag
        Loop
        Dim As Integer KnownNoEscape = -1
        Do While HeaderSlot > 0
            With Sites(HeaderSlot)
                If .FirstLine > LineCount OrElse .LastLine > LineCount Then
                    RecordAnalysisFailure "fb-linter: procedure documentation header exceeds source revision for " + SourcePath: Exit Sub
                End If
                .NextOpening = Openings(.FirstLine): Openings(.FirstLine) = HeaderSlot
                If .LastLine > 0 Then .NextEnding = Endings(.LastLine): Endings(.LastLine) = HeaderSlot
            End With
            If ContextRows(Sites(HeaderSlot).FirstLine) = 0 Then
                ContextRows(Sites(HeaderSlot).FirstLine) = Schema27Find("CTX", Schema27Value(Headers(HeaderSlot).StatementRow, 6))
            End If
            If Sites(HeaderSlot).FirstLine < FirstContextLine Then FirstContextLine = Sites(HeaderSlot).FirstLine
            HeaderSlot = Sites(HeaderSlot).NextFile
        Loop
        Dim As Integer BlockDepth, EscapeActive, RemKeywordActive
        If FirstContextLine > LineCount OrElse ProcedureDocLexicalFlags(ContextRows(FirstContextLine), EscapeActive, RemKeywordActive) = 0 Then
            RecordAnalysisFailure "fb-linter: procedure documentation lexical option context unavailable for " + SourcePath: Exit Sub
        End If
        Dim As ProcedureDocClaim Claims()
        ReDim Claims(0 To 32)
        Dim As LongInt ClaimCount
        Dim As Long LeadingFirst, LeadingLast
        For LineNumber As Integer = 1 To LineCount
            If InactiveLines(LineNumber) Then
                LeadingFirst = 0: LeadingLast = 0: Continue For
            End If
            If ContextRows(LineNumber) > 0 Then
                If ProcedureDocLexicalFlags(ContextRows(LineNumber), EscapeActive, RemKeywordActive) = 0 Then
                    RecordAnalysisFailure "fb-linter: procedure documentation lexical option context unavailable for " + SourcePath: Exit Sub
                End If
            End If
            KnownNoEscape = EscapeActive = 0
            Dim As String SourceLine = Lines(LineNumber - 1).Text, MaskedLine, CommentTags
            WorkLeft -= Len(SourceLine) + 1
            If WorkLeft < 0 OrElse SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskedLine, 0, KnownNoEscape, @CommentTags, RemKeywordActive) = 0 Then
                RecordAnalysisFailure "fb-linter: procedure documentation comment boundaries or work budget unavailable for " + SourcePath: Exit Sub
            End If
            Dim As Long FirstClaim, LastClaim
            If ProcedureDocAddClaims(SourceLine, CommentTags, LineNumber, Claims(), ClaimCount, FirstClaim, LastClaim, WorkLeft) = 0 Then
                RecordAnalysisFailure "fb-linter: procedure documentation tag budget exceeded for " + SourcePath: Exit Sub
            End If
            If Len(Trim(MaskedLine)) = 0 Then
                If FirstClaim > 0 Then
                    If LeadingFirst = 0 Then LeadingFirst = FirstClaim
                    If LeadingLast > 0 Then Claims(LeadingLast).NextClaim = FirstClaim
                    LeadingLast = LastClaim
                End If
                Continue For
            End If
            Dim As Integer BytePosition = 1, CodePosition = 1, CodeColumn = 1
            Do While CodePosition <= Len(MaskedLine)
                If Mid(MaskedLine, CodePosition, 1) <> " " AndAlso Mid(MaskedLine, CodePosition, 1) <> Chr(9) Then Exit Do
                CodePosition += 1
            Loop
            CodeColumn = TodoPhysicalColumn(SourceLine, CodePosition, BytePosition, CodeColumn)
            HeaderSlot = Openings(LineNumber)
            Dim As Long UniqueOpening
            Dim As Integer OpeningCount
            Do While HeaderSlot > 0
                WorkLeft -= 1
                If Sites(HeaderSlot).FirstColumn = CodeColumn Then
                    OpeningCount += 1: UniqueOpening = HeaderSlot
                End If
                HeaderSlot = Sites(HeaderSlot).NextOpening
            Loop
            If OpeningCount = 1 Then
                If ProcedureDocQueue(UniqueOpening, LeadingFirst, SourcePath, Headers(), Claims(), Pending(), PendingCount, WorkLeft) = 0 OrElse _
                   ProcedureDocQueue(UniqueOpening, FirstClaim, SourcePath, Headers(), Claims(), Pending(), PendingCount, WorkLeft, 0, CodeColumn) = 0 Then
                    RecordAnalysisFailure "fb-linter: procedure documentation comparison budget or type context unavailable for " + SourcePath: Exit Sub
                End If
            End If
            LeadingFirst = 0: LeadingLast = 0
            HeaderSlot = Endings(LineNumber)
            Do While HeaderSlot > 0
                WorkLeft -= 1
                Dim As Integer EndByte = 1, EndColumn = 1
                Do While EndByte <= Len(SourceLine) AndAlso EndColumn < Sites(HeaderSlot).LastColumn
                    Dim As Integer NextByte = EndByte + 1
                    EndColumn = TodoPhysicalColumn(SourceLine, NextByte, EndByte, EndColumn)
                Loop
                If Len(Trim(Mid(MaskedLine, EndByte))) = 0 Then
                    If ProcedureDocQueue(HeaderSlot, FirstClaim, SourcePath, Headers(), Claims(), Pending(), PendingCount, WorkLeft, Sites(HeaderSlot).LastColumn) = 0 Then
                        RecordAnalysisFailure "fb-linter: procedure documentation comparison budget exceeded for " + SourcePath: Exit Sub
                    End If
                End If
                HeaderSlot = Sites(HeaderSlot).NextEnding
            Loop
        Next LineNumber
        If BlockDepth <> 0 Then
            RecordAnalysisFailure "fb-linter: unterminated procedure documentation comment for " + SourcePath: Exit Sub
        End If
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If WorkLeft < 0 OrElse (PendingCount > 0 AndAlso _
       PendingCount > WorkLeft \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount)) Then
        RecordAnalysisFailure "fb-linter: procedure documentation publication budget exceeded for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL-DECL-015", .MessageText, "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_procedure_documentation.bi
