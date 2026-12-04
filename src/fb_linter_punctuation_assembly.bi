' Project: fb-linter native source formatting
' File: fb_linter_punctuation_assembly.bi
' Purpose: Exclude accepted assembly bodies from BASIC separator preferences.
' Responsibilities: Native construct ownership, fresh bytes and decoded masks.
' This file intentionally does NOT parse ASM, expand macros or change source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PUNCTUATION_ASSEMBLY_BI
#Define FB_LINTER_PUNCTUATION_ASSEMBLY_BI

' Masks belong to one synchronous formatting invocation. LOC byte ranges are
' authoritative; native decoder columns are not subtracted or used as UTF-16
' columns. Reopened includes can revisit an earlier offset, so only that source
' walk is restarted. The shared work budget bounds repeated visits as well.
Function PunctuationAssemblyView(ByRef RawText As String, ByVal FirstLineIndex As Integer, _
    ByVal LineCount As Integer, ByVal WideSource As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String DecodedText = RawText
    WorkLeft -= CLngInt(Len(RawText)) * 3
    If WorkLeft < 0 Then FailureText = "source work budget exceeded": Return 0
    If WideSource Then
        If SourceUnicodeDecodeWide(RawText, DecodedText, FailureText) = 0 Then Return 0
    ElseIf Left(DecodedText, 3) = Chr(&HEF, &HBB, &HBF) Then
        DecodedText = Mid(DecodedText, 4)
    End If
    Dim As FixSourceLine Lines(Any)
    Dim As Integer DecodedCount
    If FixSplitPhysicalLines(DecodedText, Lines(), DecodedCount) = 0 OrElse DecodedCount <> LineCount Then
        FailureText = "cached source line count changed": Return 0
    End If
    For LineIndex As Integer = 0 To LineCount - 1
        Dim As String CachedLine
        If WideSource Then CachedLine = SourceCacheUnicodeLines(FirstLineIndex + LineIndex) Else _
            CachedLine = SourceCacheLines(FirstLineIndex + LineIndex)
        If LineIndex = 0 AndAlso WideSource = 0 AndAlso Left(CachedLine, 3) = Chr(&HEF, &HBB, &HBF) Then CachedLine = Mid(CachedLine, 4)
        WorkLeft -= Len(CachedLine)
        If WorkLeft < 0 OrElse Lines(LineIndex).Text <> CachedLine Then
            FailureText = "cached source revision changed": Return 0
        End If
    Next LineIndex
    Return -1
End Function

Function PunctuationAssemblyAdvance(ByRef RawText As String, ByRef Cursor As KeywordContinuationCursor, _
    ByRef LineByte As Integer, ByVal WideSource As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As UInteger CodePoint
    Dim As Integer RawLength, DecodedLength, PreviousLine = Cursor.LineNumber
    If KeywordContinuationScalar(RawText, Cursor, CodePoint, RawLength, WorkLeft, FailureText) = 0 Then Return 0
    DecodedLength = RawLength
    If WideSource Then
        Select Case CodePoint
        Case 0 To &H7F: DecodedLength = 1
        Case &H80 To &H7FF: DecodedLength = 2
        Case &H800 To &HFFFF: DecodedLength = 3
        Case Else: DecodedLength = 4
        End Select
    End If
    If KeywordContinuationAdvance(RawText, Cursor, WorkLeft, FailureText) = 0 Then Return 0
    If Cursor.LineNumber <> PreviousLine Then LineByte = 1 Else LineByte += DecodedLength
    Return -1
End Function

Function PunctuationAssemblyMasks(ByRef FilePath As String, ByVal CacheIndex As Integer, _
    ByVal FirstLineIndex As Integer, ByVal LineCount As Integer, ByVal WideSource As Integer, _
    Masks() As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If FblintSemanticAuthoritative = 0 OrElse Schema27FactsComplete = 0 Then Return -1
    Dim As String PathKey = ComparablePath(SourceReadPath(FilePath)), RawText
    Dim As LongInt FileRow, RowIndex = Schema27First("BLK")
    Dim As KeywordContinuationCursor Cursor
    Dim As Integer LineByte = 1
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ownership work budget exceeded": Return 0
        If Schema27Value(RowIndex, 5) = "assembly" Then
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 6))
            Dim As LongInt CurrentFile = Schema27Find("FILE", Schema27Value(SourceRow, 3))
            Dim As String NativePath = Schema27Value(CurrentFile, 2)
            If ComparablePath(NativePath) = PathKey Then
                Dim As String IdentityText = Schema27Value(RowIndex, 1)
                Dim As LongInt LocationRow = Schema27Find("LOC", "construct", IdentityText, "range")
                Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 3))
                If Schema27Value(EndingRow, 2) <> "assembly" OrElse Schema27Value(EndingRow, 3) <> "parsed" OrElse _
                   Schema27Value(LocationRow, 11) <> "mapped" OrElse Schema27Value(LocationRow, 4) <> Schema27Value(RowIndex, 6) Then
                    FailureText = "physical native range unavailable": Return 0
                End If
                If FileRow = 0 Then
                    FileRow = CurrentFile
                    If Schema27Number(FileRow, 3) > SOURCE_UNICODE_MAX_BYTES OrElse FixReadBytes(FilePath, RawText) = 0 OrElse _
                       Len(RawText) <> Schema27Number(FileRow, 3) OrElse _
                       SourceRevisionDigest(RawText) <> Schema27Value(FileRow, 4) Then
                        FailureText = "native source revision changed": Return 0
                    End If
                    If Len(RawText) <> SourceCacheFiles(CacheIndex).RawByteLength Then
                        FailureText = "cached byte length changed": Return 0
                    End If
                    If PunctuationAssemblyView(RawText, FirstLineIndex, LineCount, WideSource, WorkLeft, FailureText) = 0 Then Return 0
                    Cursor.FileRow = FileRow: Cursor.LineNumber = 1: Cursor.Limit = Len(RawText)
                    KeywordContinuationEncoding FileRow, Cursor
                ElseIf CurrentFile <> FileRow Then
                    FailureText = "conflicting physical file identities": Return 0
                End If
                Dim As LongInt FirstByte = Schema27Number(LocationRow, 9), AfterByte = Schema27Number(LocationRow, 10)
                If FirstByte < 0 OrElse AfterByte <= FirstByte OrElse AfterByte > Len(RawText) Then
                    FailureText = "native range exceeds source": Return 0
                End If
                If FirstByte < Cursor.Offset Then
                    Cursor.Offset = 0: Cursor.LineNumber = 1: Cursor.ColumnNumber = 0: LineByte = 1
                    KeywordContinuationEncoding FileRow, Cursor
                End If
                Do While Cursor.Offset < AfterByte
                    If Cursor.Offset = FirstByte Then Exit Do
                    If Cursor.Offset > FirstByte OrElse _
                       PunctuationAssemblyAdvance(RawText, Cursor, LineByte, WideSource, WorkLeft, FailureText) = 0 Then
                        FailureText = "opening byte is not a source scalar boundary": Return 0
                    End If
                Loop
                If Cursor.Offset <> FirstByte Then FailureText = "opening byte is not a source scalar boundary": Return 0
                Do While Cursor.Offset < AfterByte
                    Dim As Integer PreviousLine = Cursor.LineNumber, PreviousByte = LineByte
                    If PunctuationAssemblyAdvance(RawText, Cursor, LineByte, WideSource, WorkLeft, FailureText) = 0 Then Return 0
                    If Cursor.Offset > AfterByte Then FailureText = "ending byte is not a source scalar boundary": Return 0
                    If PreviousLine < 1 OrElse PreviousLine > LineCount Then FailureText = "native range exceeds cached lines": Return 0
                    If Cursor.LineNumber = PreviousLine Then
                        Dim As Integer LineIndex = PreviousLine - 1
                        If Len(Masks(LineIndex)) = 0 Then
                            Dim As String CachedLine
                            If WideSource Then CachedLine = SourceCacheUnicodeLines(FirstLineIndex + LineIndex) Else _
                                CachedLine = SourceCacheLines(FirstLineIndex + LineIndex)
                            If LineIndex = 0 AndAlso WideSource = 0 AndAlso Left(CachedLine, 3) = Chr(&HEF, &HBB, &HBF) Then CachedLine = Mid(CachedLine, 4)
                            Masks(LineIndex) = Space(Len(CachedLine))
                        End If
                        If PreviousByte < 1 OrElse LineByte - 1 > Len(Masks(LineIndex)) Then
                            FailureText = "native range exceeds decoded line": Return 0
                        End If
                        Mid(Masks(LineIndex), PreviousByte, LineByte - PreviousByte) = String(LineByte - PreviousByte, "X")
                    End If
                Loop
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_punctuation_assembly.bi
