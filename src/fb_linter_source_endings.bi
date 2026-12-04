' Project: fb-linter physical source formatting
' File: fb_linter_source_endings.bi
' Purpose: Check EOF, mixed endings and configured physical ending preferences.
' Responsibilities: Native line endings, exact columns and suppression use.
' This file intentionally does NOT normalize or rewrite source encoding.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SOURCE_ENDINGS_BI
#Define FB_LINTER_SOURCE_ENDINGS_BI

Function ParseExpectedLineEnding(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Result = LCase(Trim(ValueText))
    If Result <> "any" AndAlso Result <> "cr" AndAlso Result <> "lf" AndAlso Result <> "crlf" Then
        Print "fb-linter: "; OptionName; " requires any, lf, crlf or cr"
        End 2
    End If
    Return Result
End Function

Function SourceEndingPreferenceEnabled() As Integer
    Return Options.ExpectedLineEnding <> "any" AndAlso RuleIsEnabled("FBL-FMT-008", "format")
End Function

Function SourceEndingStyle(ByRef EndingText As String) As Integer
    ' Compact cache codes describe physical sequences, not source bytes or
    ' platform-native newline defaults. Zero records absent final termination.
    Select Case EndingText
    Case Chr(13): Return 1
    Case Chr(10): Return 2
    Case Chr(13, 10): Return 3
    End Select
    Return 0
End Function

Function SourceEndingRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-FMT-001", "format") OrElse _
        RuleIsEnabled("FBL-FMT-002", "format") OrElse RuleIsEnabled("FBL-FMT-003", "format") OrElse _
        SourceEndingPreferenceEnabled()
End Function

Function SourceEndingWhitespaceCodePoint(ByVal CodePoint As UInteger) As Integer
    ' Presentation White_Space does not redefine native token separators.
    Select Case CodePoint
    Case 9 To 13, 32, &H85, &HA0, &H1680, &H2000 To &H200A, &H2028, &H2029, &H202F, &H205F, &H3000
        Return -1
    End Select
    Return 0
End Function

Function SourceEndingWhitespaceOnly(ByRef SourceLine As String) As Integer
    Dim As UInteger CodePoint
    Dim As Integer Position = 1, ByteLength
    Do While Position <= Len(SourceLine)
        If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) = 0 Then Return 0
        If SourceEndingWhitespaceCodePoint(CodePoint) = 0 Then Return 0
        Position += ByteLength
    Loop
    Return -1
End Function

Function SourceEndingColumn(ByRef SourceLine As String) As Integer
    Dim As UInteger CodePoint
    Dim As Integer Position = 1, ByteLength, ColumnNumber = 1
    Do While Position <= Len(SourceLine)
        If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) = 0 Then
            ' Undeclared legacy bytes retain their original one-byte column.
            ByteLength = 1: CodePoint = 0
        End If
        ColumnNumber += IIf(CodePoint > &HFFFF, 2, 1)
        Position += ByteLength
    Loop
    Return ColumnNumber
End Function

Sub RunSourceEndingChecks(ByRef FilePath As String, ByVal CacheIndex As Integer)
    If SourceEndingRulesEnabled() = 0 Then Exit Sub
    If CacheIndex < 0 OrElse CacheIndex >= SourceCacheFileCount Then
        RecordAnalysisFailure "fb-linter: source-ending view unavailable for " + FilePath: Exit Sub
    End If
    Dim As Integer LineCount, FirstLineIndex, HasFinalNewline, MixedLineEndings, MixedLine
    Dim As String LastLine
    With SourceCacheFiles(CacheIndex)
        If Len(.UnicodeError) > 0 OrElse .RawByteLength > SOURCE_UNICODE_MAX_BYTES Then
            RecordAnalysisFailure "fb-linter: invalid or oversized source-ending view for " + FilePath: Exit Sub
        End If
        If .HasWideEncoding <> 0 Then
            If .FirstUnicodeLineIndex < 0 Then
                RecordAnalysisFailure "fb-linter: decoded source-ending view unavailable for " + FilePath: Exit Sub
            End If
            LineCount = .UnicodeLineCount
            FirstLineIndex = .FirstUnicodeLineIndex
            HasFinalNewline = .UnicodeHasFinalNewline
            MixedLineEndings = .UnicodeMixedLineEndings
            MixedLine = .UnicodeMixedLineEndingLine
            If LineCount < 0 OrElse FirstLineIndex < 0 OrElse FirstLineIndex > SourceCacheUnicodeLineCount OrElse _
               LineCount > SourceCacheUnicodeLineCount - FirstLineIndex Then
                RecordAnalysisFailure "fb-linter: invalid decoded source-ending range for " + FilePath: Exit Sub
            End If
            If LineCount > 0 Then LastLine = SourceCacheUnicodeLines(FirstLineIndex + LineCount - 1)
        Else
            ' Empty and BOM-only byte sources have no physical content to end.
            If .EndingStyleFactsValid = 0 Then Exit Sub
            LineCount = .LineCount
            FirstLineIndex = .FirstLineIndex
            HasFinalNewline = .HasFinalNewline
            MixedLineEndings = .MixedLineEndings
            MixedLine = .MixedLineEndingLine
            If LineCount < 0 OrElse FirstLineIndex < 0 OrElse FirstLineIndex > SourceCacheLineCount OrElse _
               LineCount > SourceCacheLineCount - FirstLineIndex Then
                RecordAnalysisFailure "fb-linter: invalid byte source-ending range for " + FilePath: Exit Sub
            End If
            If LineCount > 0 Then LastLine = SourceCacheLines(FirstLineIndex + LineCount - 1)
            If LineCount = 1 AndAlso Left(LastLine, 3) = Chr(&HEF, &HBB, &HBF) Then LastLine = Mid(LastLine, 4)
        End If
    End With
    If LineCount > SOURCE_UNICODE_MAX_LINES Then
        RecordAnalysisFailure "fb-linter: source-ending view exceeds the line limit for " + FilePath: Exit Sub
    End If
    If LineCount = 0 Then Exit Sub

    ' Each proposition uses the complete physical source unit, not normalized
    ' lexer text. AddFinding owns suppression consumption at the actual site.
    If HasFinalNewline = 0 Then
        AddFinding FilePath, LineCount, SourceEndingColumn(LastLine), "FBL-FMT-001", _
            SEVERITY_WARNING, "format", "File does not end with a line terminator."
    End If
    If LineCount > 1 AndAlso SourceEndingWhitespaceOnly(LastLine) <> 0 Then
        AddFinding FilePath, LineCount, 1, "FBL-FMT-002", SEVERITY_WARNING, _
            "format", "File has blank line(s) after its final source line."
    End If
    If MixedLineEndings <> 0 AndAlso MixedLine > 0 Then
        AddFinding FilePath, MixedLine, 1, "FBL-FMT-003", SEVERITY_WARNING, _
            "format", "File uses more than one physical line-ending sequence."
    End If
    If SourceEndingPreferenceEnabled() Then
        If Len(SourceCacheFiles(CacheIndex).PhysicalEndingStyles) <> LineCount Then
            RecordAnalysisFailure "fb-linter: preferred-ending view unavailable for " + FilePath: Exit Sub
        End If
        Dim As Integer ExpectedStyle, ActualStyle
        Dim As String ActualText
        Select Case Options.ExpectedLineEnding
        Case "cr": ExpectedStyle = 1
        Case "lf": ExpectedStyle = 2
        Case "crlf": ExpectedStyle = 3
        End Select
        For LineIndex As Integer = 1 To LineCount
            ActualStyle = Asc(SourceCacheFiles(CacheIndex).PhysicalEndingStyles, LineIndex)
            Select Case ActualStyle
            Case 0
                If LineIndex <> LineCount OrElse HasFinalNewline <> 0 Then
                    RecordAnalysisFailure "fb-linter: invalid preferred-ending fact for " + FilePath: Exit Sub
                End If
            Case 1: ActualText = "CR"
            Case 2: ActualText = "LF"
            Case 3: ActualText = "CRLF"
            Case Else
                RecordAnalysisFailure "fb-linter: unknown preferred-ending fact for " + FilePath: Exit Sub
            End Select
            If ActualStyle <> 0 AndAlso ActualStyle <> ExpectedStyle Then
                AddFinding FilePath, LineIndex, 1, "FBL-FMT-008", SEVERITY_WARNING, _
                    "format", "Physical line ends with " + ActualText + "; expected " + UCase(Options.ExpectedLineEnding) + "."
            End If
        Next LineIndex
    End If
End Sub

#EndIf
' end of fb_linter_source_endings.bi
