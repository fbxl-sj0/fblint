' Project: fb-linter
' File: fb_linter_keyword_continuations.bi
' Purpose: Review continuations between compiler-owned compound keyword parts.
' Responsibilities: Accepted ownership, fresh physical gaps and atomic advice.
' This file intentionally does NOT parse statements, expand macros or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_KEYWORD_CONTINUATIONS_BI
#Define FB_LINTER_KEYWORD_CONTINUATIONS_BI

' Each invocation owns its cursors, macro index and pending sites. The accepted
' model is read-only and single-threaded. Native ownership decides which syntax
' is present; this reader only checks the written gap between its keyword parts.
Const KEYWORD_CONTINUATION_WORK_LIMIT As LongInt = 268435456
Const KEYWORD_CONTINUATION_SITE_LIMIT As Integer = 250000
Const KEYWORD_CONTINUATION_HASH_BUCKETS As Integer = 65536
' DESTRUCTOR is the longest compound part currently checked (10 letters).
Const KEYWORD_CONTINUATION_WORD_LIMIT As Integer = 16
' One byte per validated wire row bounds auxiliary ownership storage to the
' schema's row limit, instead of three native-width arrays on 64-bit hosts.
Const KEYWORD_CONTINUATION_CLOSER As UByte = 1
Const KEYWORD_CONTINUATION_HANDLER As UByte = 2
Const KEYWORD_CONTINUATION_OPTION As UByte = 4

Type KeywordContinuationCursor
    FileRow As LongInt
    SourceRow As LongInt
    FileSlot As Integer
    Offset As LongInt
    Limit As LongInt
    LineNumber As Integer
    ColumnNumber As Integer
    UnitBytes As Integer
    BigEndian As Integer
    DeclaredUtf8 As Integer
End Type

Type KeywordContinuationMacro
    SourceRow As LongInt
    FirstByte As LongInt
    MacroRow As LongInt
    NextHash As Integer
End Type

' -------------------------------------------------------------------------
' Bounded physical scalar reader, preserving the producer's raw byte domain
' -------------------------------------------------------------------------

Function KeywordContinuationScalar(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor, _
    ByRef CodePoint As UInteger, ByRef ByteLength As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "keyword gap work budget exceeded": Return 0
    If Cursor.Offset < 0 OrElse Cursor.Limit > Len(RawText) OrElse Cursor.Offset >= Cursor.Limit Then Return 0
    Dim As Integer Position = CInt(Cursor.Offset + 1)
    ByteLength = Cursor.UnitBytes
    If ByteLength = 0 Then
        If SourceLengthReadScalar(RawText, Position, Cursor.DeclaredUtf8, CodePoint, ByteLength) = 0 Then
            FailureText = "keyword source scalar unavailable": Return 0
        End If
    Else
        If ByteLength > Cursor.Limit - Cursor.Offset Then FailureText = "truncated keyword source unit": Return 0
        CodePoint = SourceUnicodeUnit(RawText, Position, ByteLength, Cursor.BigEndian)
        If ByteLength = 2 AndAlso CodePoint >= &HD800 AndAlso CodePoint <= &HDBFF Then
            If Cursor.Limit - Cursor.Offset < 4 Then FailureText = "truncated keyword source surrogate": Return 0
            Dim As UInteger LowUnit = SourceUnicodeUnit(RawText, Position + 2, 2, Cursor.BigEndian)
            If LowUnit < &HDC00 OrElse LowUnit > &HDFFF Then FailureText = "invalid keyword source surrogate": Return 0
            CodePoint = ((CodePoint - &HD800) Shl 10) + LowUnit - &HDC00 + &H10000
            ByteLength = 4
        ElseIf CodePoint > &H10FFFF OrElse (CodePoint >= &HD800 AndAlso CodePoint <= &HDFFF) Then
            FailureText = "invalid keyword source scalar": Return 0
        End If
    End If
    If ByteLength > Cursor.Limit - Cursor.Offset Then FailureText = "keyword scalar exceeds native range": Return 0
    If CodePoint = 0 Then FailureText = "keyword source contains NUL": Return 0
    Return -1
End Function

Function KeywordContinuationAdvance(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As UInteger CodePoint, NextPoint
    Dim As Integer ByteLength, NextLength
    If KeywordContinuationScalar(RawText, Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
    Cursor.Offset += ByteLength
    If CodePoint = 13 AndAlso Cursor.Offset < Cursor.Limit Then
        If KeywordContinuationScalar(RawText, Cursor, NextPoint, NextLength, WorkLeft, FailureText) = 0 Then Return 0
        If NextPoint = 10 Then Cursor.Offset += NextLength
    End If
    If CodePoint = 10 OrElse CodePoint = 13 Then
        If Cursor.LineNumber >= SOURCE_UNICODE_MAX_LINES Then
            If Cursor.Offset < Cursor.Limit Then FailureText = "keyword source line limit exceeded": Return 0
        End If
        Cursor.LineNumber += 1: Cursor.ColumnNumber = 0
    Else
        Dim As Integer Units = IIf(CodePoint > &HFFFF AndAlso CodePoint <= &H10FFFF, 2, 1)
        If Cursor.ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT - Units Then
            FailureText = "keyword source column limit exceeded": Return 0
        End If
        Cursor.ColumnNumber += Units
    End If
    Return -1
End Function

Sub KeywordContinuationEncoding(ByVal FileRow As LongInt, ByRef Cursor As KeywordContinuationCursor)
    Select Case Schema27Value(FileRow, 5)
    Case "utf-8-bom": Cursor.DeclaredUtf8 = -1: Cursor.Offset = 3
    Case "utf-16le": Cursor.UnitBytes = 2: Cursor.Offset = 2
    Case "utf-16be": Cursor.UnitBytes = 2: Cursor.BigEndian = -1: Cursor.Offset = 2
    Case "utf-32le": Cursor.UnitBytes = 4: Cursor.Offset = 4
    Case "utf-32be": Cursor.UnitBytes = 4: Cursor.BigEndian = -1: Cursor.Offset = 4
    End Select
End Sub

Function KeywordContinuationSources(SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByRef FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ByteCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Return 0
    For Slot As Integer = 1 To FileCount
        Dim As KeywordContinuationCursor Cursor
        Cursor.LineNumber = 1: Cursor.Limit = Len(SourceBytes(Slot))
        KeywordContinuationEncoding VerifiedFiles(Slot), Cursor
        Do While Cursor.Offset < Cursor.Limit
            If KeywordContinuationAdvance(SourceBytes(Slot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
        Loop
    Next Slot
    Return -1
End Function

Function KeywordContinuationLocation(ByVal LocationRow As LongInt, ByRef Cursor As KeywordContinuationCursor, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Cursor.SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Cursor.FileRow = Schema27Find("FILE", Schema27Value(Cursor.SourceRow, 3))
    For Slot As Integer = 1 To FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "keyword source lookup budget exceeded": Return 0
        If VerifiedFiles(Slot) = Cursor.FileRow Then Cursor.FileSlot = Slot: Exit For
    Next Slot
    If Cursor.FileSlot = 0 Then FailureText = "keyword source revision unavailable": Return 0
    KeywordContinuationEncoding Cursor.FileRow, Cursor
    Cursor.Offset = Schema27Number(LocationRow, 9)
    Cursor.Limit = Len(SourceBytes(Cursor.FileSlot))
    Cursor.LineNumber = Schema27Number(LocationRow, 5): Cursor.ColumnNumber = Schema27Number(LocationRow, 6)
    If Cursor.Offset < 0 OrElse Cursor.Offset >= Cursor.Limit OrElse Cursor.LineNumber < 1 OrElse Cursor.ColumnNumber < 0 Then
        FailureText = "keyword opening coordinates unavailable": Return 0
    End If
    Return -1
End Function

Function KeywordContinuationIdent(ByVal CodePoint As UInteger) As Integer
    Return ((CodePoint >= 65 AndAlso CodePoint <= 90) OrElse (CodePoint >= 97 AndAlso CodePoint <= 122) OrElse _
        (CodePoint >= 48 AndAlso CodePoint <= 57) OrElse CodePoint = 95)
End Function

Function KeywordContinuationWord(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String ResultText
    Dim As UInteger CodePoint
    Dim As Integer ByteLength
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationScalar(RawText, Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return ""
        If KeywordContinuationIdent(CodePoint) = 0 Then Exit Do
        If Len(ResultText) >= KEYWORD_CONTINUATION_WORD_LIMIT Then Return ""
        ResultText += Chr(CodePoint)
        If KeywordContinuationAdvance(RawText, Cursor, WorkLeft, FailureText) = 0 Then Return ""
    Loop
    ' Suffixes and periods belong to identifiers, not a written keyword part.
    If CodePoint = 37 OrElse CodePoint = 38 OrElse CodePoint = 33 OrElse CodePoint = 35 OrElse _
       CodePoint = 36 OrElse CodePoint = 46 Then Return ""
    Return UCase(ResultText)
End Function

' Native hSkipWhitespace discards the whole tail after a continuation marker,
' even quotes and additional underscores. A newline inside a nested block is
' whitespace without an underscore. Neither block prose nor discarded tail
' text creates another keyword or another reported continuation.
Function KeywordContinuationGap(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor, _
    ByRef Marker As FormalSpanFinding, ByRef WordStart As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As Integer BlockDepth, SkipTail
    Dim As UInteger CodePoint, NextPoint
    Dim As Integer ByteLength, NextLength
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationScalar(RawText, Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return ""
        Dim As KeywordContinuationCursor Look = Cursor
        Look.Offset += ByteLength
        NextPoint = 0
        If Look.Offset < Look.Limit Then
            If KeywordContinuationScalar(RawText, Look, NextPoint, NextLength, WorkLeft, FailureText) = 0 Then Return ""
        End If
        If SkipTail Then
            If CodePoint = 10 OrElse CodePoint = 13 Then SkipTail = 0
        ElseIf BlockDepth > 0 Then
            If CodePoint = 47 AndAlso NextPoint = 39 Then
                BlockDepth += 1
                If KeywordContinuationAdvance(RawText, Cursor, WorkLeft, FailureText) = 0 Then Return ""
            ElseIf CodePoint = 39 AndAlso NextPoint = 47 Then
                BlockDepth -= 1
                If KeywordContinuationAdvance(RawText, Cursor, WorkLeft, FailureText) = 0 Then Return ""
            End If
        ElseIf CodePoint = 47 AndAlso NextPoint = 39 Then
            BlockDepth = 1
            If KeywordContinuationAdvance(RawText, Cursor, WorkLeft, FailureText) = 0 Then Return ""
        ElseIf CodePoint = 95 AndAlso KeywordContinuationIdent(NextPoint) = 0 Then
            ' _## is token-pasting input, not a continuation marker.
            If NextPoint = 35 Then
                Look.Offset += NextLength
                If Look.Offset < Look.Limit Then
                    If KeywordContinuationScalar(RawText, Look, NextPoint, NextLength, WorkLeft, FailureText) = 0 Then Return ""
                    If NextPoint = 35 Then Return ""
                End If
            End If
            If Marker.LineNumber = 0 Then
                Marker.Path = Schema27Value(Cursor.FileRow, 2)
                Marker.LineNumber = Cursor.LineNumber: Marker.ColumnNumber = Cursor.ColumnNumber + 1
            End If
            SkipTail = -1
        ElseIf CodePoint <> 9 AndAlso CodePoint <> 32 Then
            If CodePoint = 10 OrElse CodePoint = 13 Then Return ""
            WordStart = Cursor.Offset
            Return KeywordContinuationWord(RawText, Cursor, WorkLeft, FailureText)
        End If
        If KeywordContinuationAdvance(RawText, Cursor, WorkLeft, FailureText) = 0 Then Return ""
    Loop
    Return ""
End Function

' -------------------------------------------------------------------------
' Compiler ownership and macro exclusions, independent of physical spelling
' -------------------------------------------------------------------------

Function KeywordContinuationBucket(ByVal SourceRow As LongInt, ByVal Offset As LongInt) As Integer
    Return CInt((CULngInt(SourceRow) * 131u + CULngInt(Offset)) Mod KEYWORD_CONTINUATION_HASH_BUCKETS)
End Function

Function KeywordContinuationWritten(ByVal SourceRow As LongInt, ByVal Offset As LongInt, _
    ByVal StatementRow As LongInt, ByVal EndingRow As LongInt, Macros() As KeywordContinuationMacro, _
    Heads() As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Index = Heads(KeywordContinuationBucket(SourceRow, Offset)) - 1
    Do While Index >= 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Macros(Index)
            If .SourceRow = SourceRow AndAlso .FirstByte = Offset AndAlso _
               .MacroRow > StatementRow AndAlso .MacroRow < EndingRow Then Return 0
            Index = .NextHash - 1
        End With
    Loop
    Return -1
End Function

Sub KeywordContinuationRemember(ByRef Marker As FormalSpanFinding, ByRef PairText As String, _
    Pending() As FormalSpanFinding, ByRef PendingCount As Integer, ByRef FailureText As String)
    If Marker.LineNumber = 0 Then Exit Sub
    If PendingCount >= KEYWORD_CONTINUATION_SITE_LIMIT Then FailureText = "keyword continuation site limit exceeded": Exit Sub
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    Pending(PendingCount) = Marker: Pending(PendingCount).NameText = PairText
    PendingCount += 1
End Sub

Function KeywordContinuationPart(ByRef FirstWord As String, ByRef NextWord As String) As Integer
    Select Case FirstWord
    Case "END"
        Return Schema20Choice(NextWord, "|IF|WHILE|SELECT|SUB|FUNCTION|PROPERTY|OPERATOR|CONSTRUCTOR|DESTRUCTOR|SCOPE|WITH|NAMESPACE|EXTERN|")
    Case "EXIT"
        Return Schema20Choice(NextWord, "|FOR|DO|WHILE|SELECT|SUB|FUNCTION|PROPERTY|OPERATOR|CONSTRUCTOR|DESTRUCTOR|")
    Case "CONTINUE": Return Schema20Choice(NextWord, "|FOR|DO|WHILE|")
    Case "SELECT": Return (NextWord = "CASE")
    Case "OPTION"
        Return Schema20Choice(NextWord, "|BYVAL|DYNAMIC|STATIC|GOSUB|EXPLICIT|PRIVATE|ESCAPE|BASE|NOKEYWORD|NOGOSUB|")
    Case "ON": Return (NextWord = "LOCAL" OrElse NextWord = "ERROR")
    End Select
    Return 0
End Function

' TYPE/UNION/ENUM and inline-IF closers are consumed inside their enclosing
' dispatch, not separate END statements. The construct anchors the final part.
' A candidate must end exactly at that boundary, with only native gap syntax
' after END. An earlier body word cannot consume the real closing END token.
' Keep the first complete suffix: later END text may be discarded marker tail.
Sub KeywordContinuationSuffix(ByVal BlockRow As LongInt, ByRef KindText As String, _
    ByVal StatementRow As LongInt, ByVal EndingRow As LongInt, SourceBytes() As String, _
    VerifiedFiles() As LongInt, ByVal FileCount As Integer, Macros() As KeywordContinuationMacro, _
    Heads() As Integer, Pending() As FormalSpanFinding, ByRef PendingCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    Dim As LongInt LocationRow = Schema27Find("LOC", "construct", Schema27Value(BlockRow, 1), "range")
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Sub
    Cursor.Limit = Schema27Number(LocationRow, 10)
    Dim As UInteger PreviousPoint, CodePoint
    Dim As Integer ByteLength
    Dim As String WantedPart = UCase(KindText)
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Exit Sub
        If (CodePoint = 69 OrElse CodePoint = 101) AndAlso KeywordContinuationIdent(PreviousPoint) = 0 Then
            Dim As KeywordContinuationCursor Probe = Cursor
            Dim As LongInt FirstWordStart = Probe.Offset
            Dim As LongInt SecondWordStart
            Dim As String FirstWord = KeywordContinuationWord(SourceBytes(Probe.FileSlot), Probe, WorkLeft, FailureText)
            If FirstWord = "END" Then
                Dim As FormalSpanFinding Marker
                Dim As String SecondWord = KeywordContinuationGap(SourceBytes(Probe.FileSlot), Probe, Marker, SecondWordStart, WorkLeft, FailureText)
                If SecondWord = WantedPart AndAlso Probe.Offset = Cursor.Limit AndAlso _
                   KeywordContinuationWritten(Cursor.SourceRow, FirstWordStart, StatementRow, EndingRow, Macros(), Heads(), WorkLeft) AndAlso _
                   KeywordContinuationWritten(Cursor.SourceRow, SecondWordStart, StatementRow, EndingRow, Macros(), Heads(), WorkLeft) Then
                    Dim As String PairText = "END " + SecondWord
                    KeywordContinuationRemember Marker, PairText, Pending(), PendingCount, FailureText
                    Exit Sub
                End If
            End If
            If Len(FailureText) Then Exit Sub
        End If
        PreviousPoint = CodePoint
        If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Exit Sub
    Loop
End Sub

' -------------------------------------------------------------------------
' One accepted-root pass and atomic publication with physical suppressions
' -------------------------------------------------------------------------

Function KeywordContinuationOptionReceipt(ByVal ReceiptRow As LongInt, ByRef KeyText As String, _
    Proof() As UByte, KeywordNames() As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Const OptionPrefix As String = "option-statement-"
    Dim As String IdentityText = Mid(KeyText, Len(OptionPrefix) + 1)
    Dim As LongInt StatementId
    WorkLeft -= Len(KeyText)
    If WorkLeft < 0 OrElse FblintParseSemanticInteger(IdentityText, StatementId) = 0 OrElse _
       StatementId < 1 OrElse IdentityText <> LTrim(Str(StatementId)) Then
        FailureText = "keyword OPTION receipt identity is invalid": Return 0
    End If
    Dim As LongInt OwnerRow = Schema27Find("ST", IdentityText)
    Dim As LongInt ContextRow = Schema27Find("CTX", Schema27Value(ReceiptRow, 1))
    If OwnerRow = 0 OrElse EmptyBodyKeyword(OwnerRow, KeywordNames()) <> "OPTION" OrElse _
       Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(ReceiptRow).ModuleOrdinal OrElse _
       Schema27Value(ContextRow, 2) <> Schema27Value(OwnerRow, 7) Then
        FailureText = "keyword OPTION receipt has no accepted owner": Return 0
    End If
    Dim As String KindText = Schema27Value(ReceiptRow, 4)
    Dim As LongInt KindValue
    If FblintParseSemanticInteger(KindText, KindValue) = 0 OrElse KindValue < 0 OrElse KindValue > 1 Then
        FailureText = "keyword OPTION receipt kind is unavailable": Return 0
    End If
    If Proof(OwnerRow) And KEYWORD_CONTINUATION_OPTION Then
        FailureText = "keyword OPTION has duplicate parser receipts": Return 0
    End If
    Proof(OwnerRow) Or= KEYWORD_CONTINUATION_OPTION
    Return -1
End Function

Function KeywordContinuationOwnership(Proof() As UByte, Macros() As KeywordContinuationMacro, _
    Heads() As Integer, KeywordNames() As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Proof(0 To Schema27RowCount)
    ' These optional families must be advertised complete. A missing receipt
    ' cannot establish that an accepted OPTION had nothing worth checking.
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "keyword capability budget exceeded": Return 0
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "option-base-occurrences"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "statement-opening-tokens"), 3) <> "available" Then
            FailureText = "keyword OPTION and opening-token receipts are unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "keyword closer ownership budget exceeded": Return 0
        Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
        If OwnerRow > 0 Then Proof(OwnerRow) Or= KEYWORD_CONTINUATION_CLOSER
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("OPT")
    Const OptionPrefix As String = "option-statement-"
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "keyword option ownership budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "language-default" AndAlso Left(KeyText, Len(OptionPrefix)) = OptionPrefix Then
            If KeywordContinuationOptionReceipt(RowIndex, KeyText, Proof(), KeywordNames(), WorkLeft, FailureText) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "keyword call ownership budget exceeded": Return 0
        Dim As String NodeId = Schema27Value(RowIndex, 1)
        If Schema27Value(Schema27Find("K", "node", NodeId, "kind"), 4) = "call" AndAlso _
           Schema27Value(Schema27Find("K", "node", NodeId, "call-kind"), 4) = "runtime" Then
            Dim As LongInt TargetRow = Schema27Find("T", Schema27Value(RowIndex, 9))
            ' The selected runtime ABI and source owner establish ON ERROR.
            ' ERROR as a removed keyword produces a computed branch instead.
            If Schema27Value(TargetRow, 3) = "procedure" AndAlso Schema27Value(TargetRow, 18) = "runtime" AndAlso _
               Schema27Value(TargetRow, 15) = "fb_ErrorSetHandler" Then
                Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeId), 3))
                If OwnerRow > 0 Then Proof(OwnerRow) Or= KEYWORD_CONTINUATION_HANDLER
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Integer MacroCount
    ReDim Macros(0 To Schema27Count("MI")): ReDim Heads(0 To KEYWORD_CONTINUATION_HASH_BUCKETS - 1)
    RowIndex = Schema27First("MI")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "keyword macro index budget exceeded": Return 0
        Dim As LongInt LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(RowIndex, 1), "name")
        If Schema27Value(LocationRow, 11) = "mapped" Then
            With Macros(MacroCount)
                .SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
                .FirstByte = Schema27Number(LocationRow, 9): .MacroRow = RowIndex
                Dim As Integer Bucket = KeywordContinuationBucket(.SourceRow, .FirstByte)
                .NextHash = Heads(Bucket): Heads(Bucket) = MacroCount + 1
            End With
            MacroCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunKeywordContinuationChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-FMT-015", "format") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: compound keyword policy requires complete accepted compiler ownership for " + RootPath: Exit Sub
    End If
    If Schema27Count("ST") > EMPTY_BODY_STATEMENT_LIMIT OrElse Schema27Count("MI") > KEYWORD_CONTINUATION_SITE_LIMIT Then
        RecordAnalysisFailure "fb-linter: compound keyword ownership limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As String KeywordNames(), FailureText
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        RecordAnalysisFailure "fb-linter: compound keyword identities unavailable for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = KEYWORD_CONTINUATION_WORK_LIMIT
    Dim As UByte Proof(Any)
    Dim As KeywordContinuationMacro Macros(Any)
    Dim As Integer Heads(Any)
    KeywordContinuationOwnership Proof(), Macros(), Heads(), KeywordNames(), WorkLeft, FailureText
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then KeywordContinuationSources SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending(Any)
    Dim As Integer PendingCount
    ReDim Pending(0 To 255)
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "keyword statement budget exceeded": Exit Do
        Dim As String FirstWord = EmptyBodyKeyword(RowIndex, KeywordNames())
        If Len(FirstWord) = 0 AndAlso (Schema27Number(RowIndex, 10) = 1 OrElse Schema27Number(RowIndex, 10) = 2) Then
            FailureText = "compiler statement keyword identity is unavailable": Exit Do
        End If
        If FirstWord = "OPTION" AndAlso (Proof(RowIndex) And KEYWORD_CONTINUATION_OPTION) = 0 Then
            FailureText = "keyword OPTION lacks its accepted parser receipt": Exit Do
        End If
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt EndingRow = Schema27Find("STE", IdentityText)
        If Schema27Value(EndingRow, 3) <> "parsed" Then FailureText = "keyword statement is not accepted": Exit Do
        Dim As Integer Wanted = (FirstWord = "EXIT" OrElse FirstWord = "CONTINUE" OrElse FirstWord = "SELECT" OrElse _
            (FirstWord = "END" AndAlso (Proof(RowIndex) And KEYWORD_CONTINUATION_CLOSER)) OrElse _
            (FirstWord = "ON" AndAlso (Proof(RowIndex) And KEYWORD_CONTINUATION_HANDLER)) OrElse _
            (FirstWord = "OPTION" AndAlso (Proof(RowIndex) And KEYWORD_CONTINUATION_OPTION)))
        If Wanted AndAlso Schema27Find("MR", "statement", IdentityText, "start") = 0 Then
            Dim As LongInt LocationRow = ParsedKeywordLocation(RowIndex, FailureText)
            Dim As KeywordContinuationCursor Cursor
            If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) Then
                Dim As String PhysicalWord = KeywordContinuationWord(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText)
                If PhysicalWord <> FirstWord Then FailureText = "keyword spelling disagrees with compiler identity": Exit Do
                Dim As FormalSpanFinding Marker
                Dim As LongInt WordStart
                Dim As String NextWord = KeywordContinuationGap(SourceBytes(Cursor.FileSlot), Cursor, Marker, WordStart, WorkLeft, FailureText)
                If KeywordContinuationPart(FirstWord, NextWord) AndAlso _
                   KeywordContinuationWritten(Cursor.SourceRow, WordStart, RowIndex, EndingRow, Macros(), Heads(), WorkLeft) Then
                    Dim As String PairText = FirstWord + " " + NextWord
                    If FirstWord <> "ON" OrElse NextWord = "ERROR" Then
                        KeywordContinuationRemember Marker, PairText, Pending(), PendingCount, FailureText
                    Else
                        Dim As FormalSpanFinding ErrorMarker
                        Dim As String ErrorWord = KeywordContinuationGap(SourceBytes(Cursor.FileSlot), Cursor, ErrorMarker, WordStart, WorkLeft, FailureText)
                        If ErrorWord = "ERROR" AndAlso KeywordContinuationWritten(Cursor.SourceRow, WordStart, RowIndex, EndingRow, Macros(), Heads(), WorkLeft) Then
                            KeywordContinuationRemember Marker, PairText, Pending(), PendingCount, FailureText
                            PairText = "LOCAL ERROR"
                            KeywordContinuationRemember ErrorMarker, PairText, Pending(), PendingCount, FailureText
                        End If
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "keyword construct budget exceeded": Exit Do
        Dim As String KindText = Schema27Value(RowIndex, 5)
        Dim As LongInt ClosingRow = Schema27Find("BEND", Schema27Value(RowIndex, 1))
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(ClosingRow, 2))
        Dim As String ClosingKeyword = EmptyBodyKeyword(StatementRow, KeywordNames())
        If KindText = "type" OrElse KindText = "union" OrElse KindText = "enum" OrElse _
           (KindText = "if" AndAlso ClosingKeyword = "IF") Then
            Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
            KeywordContinuationSuffix RowIndex, KindText, StatementRow, EndingRow, SourceBytes(), VerifiedFiles(), FileCount, _
                Macros(), Heads(), Pending(), PendingCount, WorkLeft, FailureText
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "keyword continuation work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: keyword publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Index As Integer = 0 To PendingCount - 1
        With Pending(Index)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL-FMT-015", _
                "Keep the compound keyword '" + .NameText + "' on one physical line; this continuation is legal syntax, not a compiler defect.", "format"
        End With
    Next Index
End Sub

#EndIf
' end of fb_linter_keyword_continuations.bi
