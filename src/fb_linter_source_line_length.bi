' Project: fb-linter physical source line budgets
' File: fb_linter_source_line_length.bi
' Purpose: Keep character, display and documentation budgets independent.
' Responsibilities: Native comments, Unicode widths, exemptions and real sites.
' This file intentionally does NOT count expanded statements or rewrite text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SOURCE_LINE_LENGTH_BI
#Define FB_LINTER_SOURCE_LINE_LENGTH_BI
#Include Once "fb_linter_source_width_table.bi"

Const SOURCE_LENGTH_DEFAULT_IGNORE As String = "^[[:space:]]*('|REM[[:space:]]+)?<?https?://[^[:space:]]+>?$"
Const SOURCE_LENGTH_REGEX_MAX As Integer = 1024
Const SOURCE_LENGTH_REGEX_WORK As LongInt = 128000000

Type SourceLengthSite
    Characters As Integer
    DisplayWidth As LongInt
    DisplayColumn As Integer
    DocWidth As LongInt
    DocColumn As Integer
End Type

Function SourceLineLengthRulesEnabled() As Integer
    Return RuleIsEnabled("FBL002", "readability") OrElse _
        (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-FMT-011", "format") OrElse _
        (Options.MaxDocLineLength > 0 AndAlso RuleIsEnabled("FBL-FMT-012", "format"))))
End Function

Function SourceScalarDisplayWidth(ByVal CodePoint As UInteger) As Integer
    Dim As Integer LowIndex = LBound(SourceWidthRanges), HighIndex = UBound(SourceWidthRanges)
    Do While LowIndex <= HighIndex
        Dim As Integer MiddleIndex = LowIndex + (HighIndex - LowIndex) \ 2
        With SourceWidthRanges(MiddleIndex)
            If CodePoint < .FirstScalar Then
                HighIndex = MiddleIndex - 1
            ElseIf CodePoint > .LastScalar Then
                LowIndex = MiddleIndex + 1
            Else
                Return .Width
            End If
        End With
    Loop
    Return 1
End Function

Function SourceLengthReadScalar(ByRef SourceLine As String, ByVal Position As Integer, _
    ByVal DeclaredUtf8 As Integer, ByRef CodePoint As UInteger, ByRef ByteLength As Integer) As Integer
    If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) Then Return -1
    If DeclaredUtf8 Then Return 0
    ' Undeclared legacy bytes are opaque single-column source data. They do
    ' not inherit Unicode whitespace or width properties from their value.
    CodePoint = &H110000: ByteLength = 1
    Return -1
End Function

Function SourceLengthTrim(ByRef SourceLine As String, ByVal PythonWhitespace As Integer, _
    ByVal DeclaredUtf8 As Integer, ByRef TrimmedLine As String, ByRef CharacterCount As Integer) As Integer
    Dim As Integer Position = 1, ByteLength, LastByte, LastCount
    Dim As UInteger CodePoint
    CharacterCount = 0
    Do While Position <= Len(SourceLine)
        If SourceLengthReadScalar(SourceLine, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then Return 0
        CharacterCount += 1
        If SourceEndingWhitespaceCodePoint(CodePoint) = 0 AndAlso _
           (PythonWhitespace = 0 OrElse CodePoint < 28 OrElse CodePoint > 31) Then
            LastByte = Position + ByteLength - 1: LastCount = CharacterCount
        End If
        Position += ByteLength
    Loop
    TrimmedLine = Left(SourceLine, LastByte): CharacterCount = LastCount
    Return -1
End Function

Function SourceLengthMeasure(ByRef SourceLine As String, ByVal DeclaredUtf8 As Integer, _
    ByVal Limit As Integer, ByRef DisplayWidth As LongInt, ByRef StartColumn As Integer) As Integer
    Dim As Integer Position = 1, ByteLength, Utf16Column = 1
    Dim As LongInt ScalarColumn
    Dim As UInteger CodePoint
    DisplayWidth = 0: StartColumn = 0
    Do While Position <= Len(SourceLine)
        If SourceLengthReadScalar(SourceLine, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then Return 0
        If DisplayWidth >= Limit AndAlso StartColumn = 0 Then StartColumn = Utf16Column
        If CodePoint = ASCII_HORIZONTAL_TAB Then
            ' Ruff advances tab stops by scalar columns, not accumulated
            ' display width. A wide or combining scalar still advances one.
            Dim As Integer TabAdvance = Options.LineTabWidth - (ScalarColumn Mod Options.LineTabWidth)
            DisplayWidth += TabAdvance: ScalarColumn += TabAdvance
        Else
            DisplayWidth += SourceScalarDisplayWidth(CodePoint): ScalarColumn += 1
        End If
        Utf16Column += IIf(CodePoint <= &H10FFFF AndAlso CodePoint > &HFFFF, 2, 1)
        Position += ByteLength
    Loop
    If StartColumn = 0 Then StartColumn = Utf16Column
    Return -1
End Function

Function SourceLengthRegexFlags(ByRef PatternText As String, ByRef CompiledPattern As String) As Integer
    CompiledPattern = PatternText
    If Left(CompiledPattern, 4) = "(?i)" Then
        CompiledPattern = Mid(CompiledPattern, 5): Return REG_EXTENDED Or REG_ICASE
    End If
    Return REG_EXTENDED
End Function

Function SourceLengthCheckedPattern(ByRef OptionName As String, ByRef PatternText As String) As String
    If Len(PatternText) > SOURCE_LENGTH_REGEX_MAX OrElse InStr(PatternText, Chr(0)) > 0 Then
        Print "fb-linter: "; OptionName; " requires a NUL-free regex of at most "; SOURCE_LENGTH_REGEX_MAX; " bytes": End 2
    End If
    If Len(PatternText) = 0 Then Return ""
    Dim As String CompiledPattern
    Dim As Integer RegexFlags = SourceLengthRegexFlags(PatternText, CompiledPattern)
    Dim As regex_t TestRegex
    If Len(CompiledPattern) = 0 OrElse tre_regncomp(@TestRegex, StrPtr(CompiledPattern), Len(CompiledPattern), RegexFlags) <> REG_OK Then
        Print "fb-linter: "; OptionName; " requires a valid POSIX extended regex": End 2
    End If
    tre_regfree @TestRegex
    Return PatternText
End Function

Function SourceLengthRegexMatch(ByRef TestRegex As regex_t, ByRef SourceLine As String, _
    ByVal PatternLength As Integer, ByRef WorkLeft As LongInt, ByRef MatchOut As regmatch_t, _
    ByVal Flags As Integer = 0) As Integer
    Dim As LongInt Cost = (CLngInt(Len(SourceLine)) + 1) * (PatternLength + 1)
    If Cost > WorkLeft Then Return -1
    WorkLeft -= Cost
    Dim As ZString * 1 EmptyText
    Dim As Const ZString Ptr TextPointer = @EmptyText
    If Len(SourceLine) > 0 Then TextPointer = StrPtr(SourceLine)
    Dim As Integer ResultCode = tre_regnexec(@TestRegex, TextPointer, Len(SourceLine), 1, @MatchOut, Flags)
    If ResultCode = REG_OK Then Return 1
    If ResultCode = REG_NOMATCH Then Return 0
    Return -1
End Function

Function SourceLengthScalarBoundary(ByRef SourceLine As String, ByVal ByteOffset As Integer) As Integer
    If ByteOffset < 0 OrElse ByteOffset > Len(SourceLine) Then Return 0
    If ByteOffset = Len(SourceLine) Then Return -1
    Dim As UInteger ByteValue = Asc(SourceLine, ByteOffset + 1)
    Return (ByteValue < &H80 OrElse ByteValue >= &HC0)
End Function

Function SourceLengthUtf8View(ByRef SourceLine As String) As Integer
    Dim As Integer Position = 1, ByteLength
    Dim As UInteger CodePoint
    Do While Position <= Len(SourceLine)
        If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) = 0 Then Return 0
        Position += ByteLength
    Loop
    Return -1
End Function

Function SourceLengthRemoveMatches(ByRef TestRegex As regex_t, ByRef SourceLine As String, _
    ByVal PatternLength As Integer, ByVal DeclaredUtf8 As Integer, ByRef WorkLeft As LongInt, _
    ByRef FilteredLine As String) As Integer
    Dim As Integer Cursor = 0, ByteLength, ResultCode
    Dim As UInteger CodePoint
    FilteredLine = ""
    Do While Cursor <= Len(SourceLine)
        Dim As String TailText = Mid(SourceLine, Cursor + 1)
        Dim As regmatch_t MatchSite
        ResultCode = SourceLengthRegexMatch(TestRegex, TailText, PatternLength, WorkLeft, MatchSite, IIf(Cursor > 0, REG_NOTBOL, 0))
        If ResultCode < 0 Then Return 0
        If ResultCode = 0 Then FilteredLine += TailText: Return -1
        If MatchSite.rm_so < 0 OrElse MatchSite.rm_eo < MatchSite.rm_so OrElse MatchSite.rm_eo > Len(TailText) Then Return 0
        If DeclaredUtf8 AndAlso (SourceLengthScalarBoundary(TailText, MatchSite.rm_so) = 0 OrElse _
           SourceLengthScalarBoundary(TailText, MatchSite.rm_eo) = 0) Then Return 0
        FilteredLine += Left(TailText, MatchSite.rm_so)
        Cursor += MatchSite.rm_eo
        If MatchSite.rm_eo = MatchSite.rm_so Then
            ' Empty matches advance one complete scalar, preserving it. This
            ' guarantees progress and never manufactures invalid UTF-8.
            If Cursor = Len(SourceLine) Then Return -1
            If SourceLengthReadScalar(SourceLine, Cursor + 1, DeclaredUtf8, CodePoint, ByteLength) = 0 Then Return 0
            FilteredLine += Mid(SourceLine, Cursor + 1, ByteLength): Cursor += ByteLength
        End If
    Loop
    Return -1
End Function

Function SourceLengthDefaultUrl(ByRef SourceLine As String, ByVal DeclaredUtf8 As Integer) As Integer
    Dim As Integer Position = 1, ByteLength
    Dim As UInteger CodePoint
    Do While Position <= Len(SourceLine)
        If SourceLengthReadScalar(SourceLine, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then Return 0
        If SourceEndingWhitespaceCodePoint(CodePoint) = 0 AndAlso (CodePoint < 28 OrElse CodePoint > 31) Then Exit Do
        Position += ByteLength
    Loop
    Dim As String WorkText = Mid(SourceLine, Position)
    If Left(WorkText, 2) = "' " Then WorkText = Mid(WorkText, 3)
    If Left(UCase(WorkText), 4) = "REM " Then WorkText = LTrim(Mid(WorkText, 5))
    If Left(WorkText, 1) = "<" Then WorkText = Mid(WorkText, 2)
    If Left(WorkText, 7) <> "http://" AndAlso Left(WorkText, 8) <> "https://" Then Return 0
    If WorkText = "http://" OrElse WorkText = "https://" Then Return 0
    Position = 1
    Do While Position <= Len(WorkText)
        If SourceLengthReadScalar(WorkText, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then Return 0
        If SourceEndingWhitespaceCodePoint(CodePoint) OrElse (CodePoint >= 28 AndAlso CodePoint <= 31) Then Return 0
        Position += ByteLength
    Loop
    Return -1
End Function

Function SourceLengthNativeBlank(ByRef SourceLine As String) As Integer
    For Position As Integer = 1 To Len(SourceLine)
        Select Case Asc(SourceLine, Position)
        Case 9, 12, 32
        Case Else: Return 0
        End Select
    Next Position
    Return -1
End Function

Function SourceLengthTaskComment(ByRef CommentText As String) As Integer
    If Options.IgnoreOverlongTaskComments = 0 Then Return 0
    Dim As Integer Position = 1, SeparatorPosition
    Do While Position <= Len(Options.LineLengthTaskTags)
        SeparatorPosition = InStr(Position, Options.LineLengthTaskTags, ",")
        If SeparatorPosition = 0 Then SeparatorPosition = Len(Options.LineLengthTaskTags) + 1
        Dim As String TagText = Trim(Mid(Options.LineLengthTaskTags, Position, SeparatorPosition - Position))
        If Len(TagText) > 0 AndAlso Left(CommentText, Len(TagText)) = TagText Then Return -1
        Position = SeparatorPosition + 1
    Loop
    Return 0
End Function

Function SourceLengthCommentFacts(ByRef SourceLine As String, ByRef CommentTags As String, _
    ByRef MaskText As String, ByRef PragmaByte As Integer, ByRef TaskByte As Integer, _
    ByRef DocLine As Integer, ByRef SpdxLine As Integer) As Integer
    PragmaByte = 0: TaskByte = 0: DocLine = 0: SpdxLine = 0
    Dim As Integer HasComment
    For Position As Integer = 1 To Len(CommentTags)
        Dim As Integer TagValue = Asc(CommentTags, Position)
        If TagValue > 0 Then HasComment = -1
        If TagValue <> SOURCE_COMMENT_LINE_FIRST Then Continue For
        Dim As Integer MarkerLength = IIf(Mid(SourceLine, Position, 1) = "'", 1, 3)
        Dim As String CommentText = LTrim(Mid(SourceLine, Position + MarkerLength))
        If SourceLengthTaskComment(CommentText) Then TaskByte = Position
        Dim As Integer WordEnd = 1, ByteLength
        Dim As UInteger CodePoint
        Do While WordEnd <= Len(CommentText)
            If SourceLengthReadScalar(CommentText, WordEnd, 0, CodePoint, ByteLength) = 0 Then Return 0
            If SourceEndingWhitespaceCodePoint(CodePoint) Then Exit Do
            WordEnd += ByteLength
        Loop
        Dim As String FirstWord = Left(CommentText, WordEnd - 1)
        Dim As String PrefixText = Left(SourceLine, Position - 1)
        If SourceLengthNativeBlank(PrefixText) AndAlso _
           (FirstWord = "SPDX-License-Identifier:" OrElse FirstWord = "SPDX-FileCopyrightText:") Then SpdxLine = -1
        Dim As String CommandText, RulesText
        Dim As Integer HasReason
        If ExtractLintSuppression(CommentText, CommandText, RulesText, HasReason) = 0 Then Continue For
        Select Case CommandText
        Case "DISABLE-LINE", "IGNORE-LINE", "ALLOW-LINE", "NOQA", _
             "DISABLE-NEXT-LINE", "IGNORE-NEXT-LINE", "ALLOW-NEXT-LINE", _
             "DISABLE-FILE", "IGNORE-FILE"
            Dim As String UpperComment = UCase(CommentText)
            Dim As Integer RelativeByte = InStr(UpperComment, "FB-LINTER:")
            If RelativeByte = 0 Then RelativeByte = InStr(UpperComment, "FBLINT:")
            If RelativeByte = 0 AndAlso Left(UpperComment, 6) = "NOLINT" Then RelativeByte = 1
            If RelativeByte = 1 Then
                PragmaByte = Position
            ElseIf RelativeByte > 1 Then
                PragmaByte = Position + MarkerLength + (Len(Mid(SourceLine, Position + MarkerLength)) - Len(CommentText)) + RelativeByte - 1
            End If
        End Select
    Next Position
    DocLine = (HasComment <> 0 AndAlso SourceLengthNativeBlank(MaskText))
    Return -1
End Function

Function SourceLengthOverlong(ByRef SourceLine As String, ByVal DeclaredUtf8 As Integer, _
    ByVal Limit As Integer, ByVal PragmaByte As Integer, ByVal TaskByte As Integer, ByVal SpdxLine As Integer, _
    ByRef DisplayWidth As LongInt, ByRef StartColumn As Integer) As Integer
    If SourceLengthMeasure(SourceLine, DeclaredUtf8, Limit, DisplayWidth, StartColumn) = 0 Then Return -1
    If DisplayWidth <= Limit Then Return 0
    Dim As String WorkText = SourceLine
    Dim As Integer StripByte = PragmaByte, CharacterCount
    If StripByte = 0 Then StripByte = TaskByte
    If StripByte > 0 Then
        Dim As String PrefixText = Left(WorkText, StripByte - 1)
        If SourceLengthTrim(PrefixText, 0, DeclaredUtf8, WorkText, CharacterCount) = 0 Then Return -1
        If SourceLengthMeasure(WorkText, DeclaredUtf8, Limit, DisplayWidth, StartColumn) = 0 Then Return -1
        If DisplayWidth <= Limit Then Return 0
    End If
    If SpdxLine Then Return 0
    Dim As Integer Position = 1, ByteLength, ChunkCount, InChunk, LastChunkStart, LastChunkEnd
    Dim As UInteger CodePoint
    Do While Position <= Len(WorkText)
        If SourceLengthReadScalar(WorkText, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then Return -1
        If SourceEndingWhitespaceCodePoint(CodePoint) Then
            InChunk = 0
        Else
            If InChunk = 0 Then ChunkCount += 1: LastChunkStart = Position: InChunk = -1
            LastChunkEnd = Position + ByteLength - 1
        End If
        Position += ByteLength
    Loop
    If ChunkCount < 2 Then Return 0
    Dim As String LastChunk = Mid(WorkText, LastChunkStart, LastChunkEnd - LastChunkStart + 1)
    If InStr(LastChunk, "://") > 0 Then
        Dim As LongInt ChunkWidth
        Dim As Integer ChunkColumn
        If SourceLengthMeasure(LastChunk, DeclaredUtf8, Limit, ChunkWidth, ChunkColumn) = 0 Then Return -1
        If DisplayWidth - ChunkWidth <= Limit Then Return 0
    End If
    Return 1
End Function

Sub RunSourceLineLengthChecks(ByRef FilePath As String, ByVal CacheIndex As Integer)
    If SourceLineLengthRulesEnabled() = 0 Then Exit Sub
    If SelectedRuleCount = 0 AndAlso PathLooksExternalIncludeBinding(FilePath) Then Exit Sub
    Dim As Integer FirstLineIndex, LineCount, WideSource
    If SourceBudgetReadView(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource) = 0 OrElse LineCount = 0 Then Exit Sub
    Dim As Integer CharacterEnabled = RuleIsEnabled("FBL002", "readability")
    Dim As Integer DisplayEnabled = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-FMT-011", "format"))
    Dim As Integer DocEnabled = (SelectedRuleCount > 0 AndAlso Options.MaxDocLineLength > 0 AndAlso RuleIsEnabled("FBL-FMT-012", "format"))
    Dim As Integer DeclaredUtf8 = SourceCacheFiles(CacheIndex).HasUnicodeBom
    Dim As Integer BlockDepth, OptionEscapeActive, KnownNoEscape, AnalysisValid = -1, LexicalValid = -1
    KnownNoEscape = (FblintSemanticAuthoritative <> 0 AndAlso ConstantExpressionDialect = "fb")
    Dim As regex_t IgnoreRegex, PartRegex
    Dim As Integer IgnoreCompiled, PartCompiled, RegexFlags
    Dim As String PatternText
    Dim As LongInt RegexWorkLeft = SOURCE_LENGTH_REGEX_WORK
    If CharacterEnabled AndAlso Len(Options.IgnoreLongLines) > 0 AndAlso Options.IgnoreLongLines <> SOURCE_LENGTH_DEFAULT_IGNORE Then
        RegexFlags = SourceLengthRegexFlags(Options.IgnoreLongLines, PatternText)
        IgnoreCompiled = (tre_regncomp(@IgnoreRegex, StrPtr(PatternText), Len(PatternText), RegexFlags) = REG_OK)
        If IgnoreCompiled = 0 Then AnalysisValid = 0
    End If
    If CharacterEnabled AndAlso Len(Options.IgnorePatternInLongLines) > 0 Then
        RegexFlags = SourceLengthRegexFlags(Options.IgnorePatternInLongLines, PatternText)
        PartCompiled = (tre_regncomp(@PartRegex, StrPtr(PatternText), Len(PatternText), RegexFlags) = REG_OK)
        If PartCompiled = 0 Then AnalysisValid = 0
    End If
    Dim As SourceLengthSite Sites(Any)
    ReDim Sites(0 To LineCount - 1)
    For LineIndex As Integer = 0 To LineCount - 1
        If AnalysisValid = 0 Then Exit For
        Dim As String SourceLine, MaskText, CommentTags, CharacterText, TrimmedText
        If WideSource Then
            SourceLine = SourceCacheUnicodeLines(FirstLineIndex + LineIndex)
        Else
            SourceLine = SourceCacheLines(FirstLineIndex + LineIndex)
            If LineIndex = 0 AndAlso Left(SourceLine, 3) = Chr(&HEF, &HBB, &HBF) Then SourceLine = Mid(SourceLine, 4)
        End If
        Dim As Integer OriginalCount, PragmaByte, TaskByte, DocLine, SpdxLine, ResultCode
        ' Decode even below-budget lines before publishing any candidate.
        If SourceLengthTrim(SourceLine, -1, DeclaredUtf8, TrimmedText, OriginalCount) = 0 Then AnalysisValid = 0: Exit For
        If LexicalValid Then
            LexicalValid = SourceMaskLine(SourceLine, BlockDepth, OptionEscapeActive, MaskText, 0, KnownNoEscape, @CommentTags)
        End If
        If LexicalValid Then
            SourceLengthCommentFacts SourceLine, CommentTags, MaskText, PragmaByte, TaskByte, DocLine, SpdxLine
        Else
            ' A character/display budget does not require parsing ordinary
            ' code. Unknown legacy escape state must not invalidate a short
            ' line or unrelated raw measurement. Only comment-dependent
            ' decisions need those boundaries; never guess an exemption.
            Dim As String UpperLine = UCase(SourceLine)
            Dim As Integer NeedsCommentFacts = DocEnabled OrElse _
                InStr(UpperLine, "FB-LINTER:") > 0 OrElse InStr(UpperLine, "FBLINT:") > 0 OrElse _
                InStr(UpperLine, "NOLINT") > 0 OrElse InStr(SourceLine, "SPDX-") > 0 OrElse _
                Options.IgnoreOverlongTaskComments
            If NeedsCommentFacts Then
                Dim As LongInt RawWidth
                Dim As Integer RawColumn
                If SourceLengthMeasure(SourceLine, DeclaredUtf8, 1, RawWidth, RawColumn) = 0 Then AnalysisValid = 0: Exit For
                If (CharacterEnabled AndAlso OriginalCount > Options.MaxLineLength) OrElse _
                   (DisplayEnabled AndAlso RawWidth > Options.MaxDisplayLineLength) OrElse _
                   (DocEnabled AndAlso RawWidth > Options.MaxDocLineLength) Then
                    AnalysisValid = 0: Exit For
                End If
            End If
        End If
        If CharacterEnabled Then
            CharacterText = SourceLine
            If PragmaByte > 0 Then CharacterText = Left(CharacterText, PragmaByte - 1)
            If PartCompiled Then
                Dim As Integer Utf8View = (DeclaredUtf8 OrElse SourceLengthUtf8View(CharacterText))
                If SourceLengthRemoveMatches(PartRegex, CharacterText, Len(Options.IgnorePatternInLongLines), Utf8View, RegexWorkLeft, TrimmedText) = 0 Then
                    AnalysisValid = 0: Exit For
                End If
                CharacterText = TrimmedText
            End If
            If SourceLengthTrim(CharacterText, -1, DeclaredUtf8, TrimmedText, Sites(LineIndex).Characters) = 0 Then AnalysisValid = 0: Exit For
            If Sites(LineIndex).Characters > Options.MaxLineLength Then
                If Options.IgnoreLongLines = SOURCE_LENGTH_DEFAULT_IGNORE Then
                    If SourceLengthDefaultUrl(TrimmedText, DeclaredUtf8) Then Sites(LineIndex).Characters = 0
                ElseIf IgnoreCompiled Then
                    Dim As regmatch_t MatchSite
                    ResultCode = SourceLengthRegexMatch(IgnoreRegex, TrimmedText, Len(Options.IgnoreLongLines), RegexWorkLeft, MatchSite)
                    If ResultCode < 0 Then AnalysisValid = 0: Exit For
                    If ResultCode = 1 Then Sites(LineIndex).Characters = 0
                End If
            End If
        End If
        If DisplayEnabled Then
            ResultCode = SourceLengthOverlong(SourceLine, DeclaredUtf8, Options.MaxDisplayLineLength, PragmaByte, TaskByte, SpdxLine, _
                Sites(LineIndex).DisplayWidth, Sites(LineIndex).DisplayColumn)
            If ResultCode < 0 Then AnalysisValid = 0: Exit For
            If ResultCode = 0 Then Sites(LineIndex).DisplayColumn = 0
        End If
        If DocEnabled AndAlso DocLine Then
            ResultCode = SourceLengthOverlong(SourceLine, DeclaredUtf8, Options.MaxDocLineLength, PragmaByte, TaskByte, SpdxLine, _
                Sites(LineIndex).DocWidth, Sites(LineIndex).DocColumn)
            If ResultCode < 0 Then AnalysisValid = 0: Exit For
            If ResultCode = 0 Then Sites(LineIndex).DocColumn = 0
        End If
    Next LineIndex
    If IgnoreCompiled Then tre_regfree @IgnoreRegex
    If PartCompiled Then tre_regfree @PartRegex
    If AnalysisValid = 0 Then
        RecordAnalysisFailure "fb-linter: invalid, ambiguous or regex-budget-exhausted physical line-length view for " + FilePath: Exit Sub
    End If
    For LineIndex As Integer = 0 To LineCount - 1
        With Sites(LineIndex)
            If CharacterEnabled AndAlso .Characters > Options.MaxLineLength Then
                AddFinding FilePath, LineIndex + 1, 1, "FBL002", SEVERITY_WARNING, "readability", _
                    "Physical line contains " + LTrim(Str(.Characters)) + " characters; configured limit " + LTrim(Str(Options.MaxLineLength)) + "."
            End If
            If .DisplayColumn > 0 Then
                AddFinding FilePath, LineIndex + 1, .DisplayColumn, "FBL-FMT-011", SEVERITY_WARNING, "format", _
                    "Physical line display width " + LTrim(Str(.DisplayWidth)) + " exceeds configured limit " + LTrim(Str(Options.MaxDisplayLineLength)) + "."
            End If
            If .DocColumn > 0 Then
                AddFinding FilePath, LineIndex + 1, .DocColumn, "FBL-FMT-012", SEVERITY_WARNING, "format", _
                    "Documentation-only line display width " + LTrim(Str(.DocWidth)) + " exceeds configured limit " + LTrim(Str(Options.MaxDocLineLength)) + "."
            End If
        End With
    Next LineIndex
End Sub

#EndIf
' end of fb_linter_source_line_length.bi
