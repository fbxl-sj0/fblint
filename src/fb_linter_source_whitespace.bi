' Project: fb-linter physical source formatting
' File: fb_linter_source_whitespace.bi
' Purpose: Report actual trailing presentation whitespace across source encodings.
' Responsibilities: Bounded source views, first trailing columns and suppressions.
' This file intentionally does NOT parse runtime values or rewrite source bytes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SOURCE_WHITESPACE_BI
#Define FB_LINTER_SOURCE_WHITESPACE_BI

Function SourceWhitespaceRulesEnabled() As Integer
    Return RuleIsEnabled("FBL001", "format")
End Function

Function SourceWhitespaceStartColumn(ByRef SourceLine As String, ByVal DeclaredUtf8 As Integer) As Integer
    Dim As UInteger CodePoint
    Dim As Integer Position = 1, ByteLength, ColumnNumber = 1, TrailingColumn
    Do While Position <= Len(SourceLine)
        If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) = 0 Then
            If DeclaredUtf8 Then Return -1
            ' Unmarked legacy bytes occupy one column and are not Unicode
            ' whitespace merely because their numeric value matches a scalar.
            ByteLength = 1: CodePoint = 0
        End If
        If SourceEndingWhitespaceCodePoint(CodePoint) Then
            If TrailingColumn = 0 Then TrailingColumn = ColumnNumber
        Else
            TrailingColumn = 0
        End If
        ColumnNumber += IIf(CodePoint > &HFFFF, 2, 1)
        Position += ByteLength
    Loop
    Return TrailingColumn
End Function

Sub RunSourceWhitespaceChecks(ByRef FilePath As String, ByVal CacheIndex As Integer)
    If SourceWhitespaceRulesEnabled() = 0 Then Exit Sub
    If CacheIndex < 0 OrElse CacheIndex >= SourceCacheFileCount Then
        RecordAnalysisFailure "fb-linter: trailing-whitespace view unavailable for " + FilePath: Exit Sub
    End If
    Dim As Integer LineCount, FirstLineIndex, WideSource, DeclaredUtf8
    With SourceCacheFiles(CacheIndex)
        If Len(.UnicodeError) > 0 OrElse .RawByteLength > SOURCE_UNICODE_MAX_BYTES Then
            RecordAnalysisFailure "fb-linter: invalid or oversized trailing-whitespace view for " + FilePath: Exit Sub
        End If
        WideSource = .HasWideEncoding
        DeclaredUtf8 = .HasUnicodeBom
        If WideSource Then
            LineCount = .UnicodeLineCount: FirstLineIndex = .FirstUnicodeLineIndex
            If LineCount < 0 OrElse FirstLineIndex < 0 OrElse FirstLineIndex > SourceCacheUnicodeLineCount OrElse _
               LineCount > SourceCacheUnicodeLineCount - FirstLineIndex Then
                RecordAnalysisFailure "fb-linter: invalid decoded trailing-whitespace range for " + FilePath: Exit Sub
            End If
        Else
            LineCount = .LineCount: FirstLineIndex = .FirstLineIndex
            If LineCount < 0 OrElse FirstLineIndex < 0 OrElse FirstLineIndex > SourceCacheLineCount OrElse _
               LineCount > SourceCacheLineCount - FirstLineIndex Then
                RecordAnalysisFailure "fb-linter: invalid byte trailing-whitespace range for " + FilePath: Exit Sub
            End If
        End If
    End With
    If LineCount > SOURCE_UNICODE_MAX_LINES Then
        RecordAnalysisFailure "fb-linter: trailing-whitespace view exceeds the line limit for " + FilePath: Exit Sub
    End If
    If LineCount = 0 Then Exit Sub
    ' Validate every declared-encoding line before publishing any sites. A
    ' malformed late line must not leave apparently successful early findings.
    Dim As Integer TrailingColumns(Any)
    ReDim TrailingColumns(0 To LineCount - 1)
    For LineIndex As Integer = 0 To LineCount - 1
        Dim As String SourceLine
        If WideSource Then
            SourceLine = SourceCacheUnicodeLines(FirstLineIndex + LineIndex)
        Else
            SourceLine = SourceCacheLines(FirstLineIndex + LineIndex)
            If LineIndex = 0 AndAlso Left(SourceLine, 3) = Chr(&HEF, &HBB, &HBF) Then SourceLine = Mid(SourceLine, 4)
        End If
        Dim As Integer TrailingColumn = SourceWhitespaceStartColumn(SourceLine, DeclaredUtf8)
        If TrailingColumn < 0 Then
            RecordAnalysisFailure "fb-linter: invalid declared UTF-8 whitespace view for " + FilePath: Exit Sub
        End If
        TrailingColumns(LineIndex) = TrailingColumn
    Next LineIndex
    For LineIndex As Integer = 0 To LineCount - 1
        If TrailingColumns(LineIndex) > 0 Then
            AddFinding FilePath, LineIndex + 1, TrailingColumns(LineIndex), "FBL001", _
                SEVERITY_WARNING, "format", "Line ends with presentation whitespace."
        End If
    Next LineIndex
End Sub

#EndIf
' end of fb_linter_source_whitespace.bi
