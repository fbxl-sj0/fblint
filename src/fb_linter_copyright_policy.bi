' Project: fb-linter source notice policy
' File: fb_linter_copyright_policy.bi
' Purpose: Check the configured notice and author in a bounded decoded source window.
' Responsibilities: Unicode window boundaries, exact default grammar and native TRE policy.
' This file intentionally does NOT infer licensing, parse code or rewrite notices.
#Ifndef FB_LINTER_COPYRIGHT_POLICY_BI
#Define FB_LINTER_COPYRIGHT_POLICY_BI

Const COPYRIGHT_PATTERN_MAX_BYTES As Integer = 65536

' This is a text policy. The shared decoder and Unicode property helpers do
' not change the compiler's code-token whitespace or semantic coordinates.
Function CopyrightWindow(ByRef RawText As String, ByVal WideEncoding As Integer, _
    ByRef WindowText As String, ByRef SourceBytes As LongInt, ByRef FailureText As String) As Integer
    Dim As String TextView
    Dim As Integer DeclaredUtf8 = WideEncoding
    WindowText = "": SourceBytes = 0: FailureText = ""
    If WideEncoding Then
        If SourceUnicodeDecodeWide(RawText, TextView, FailureText) = 0 Then Return 0
    Else
        TextView = RawText
        If Left(TextView, 3) = Chr(&HEF, &HBB, &HBF) Then
            TextView = Mid(TextView, 4): DeclaredUtf8 = -1
        End If
    End If
    SourceBytes = Len(TextView)
    Dim As Integer Limit = CInt(IIf(SourceBytes < MAX_COPYRIGHT_SCAN_BYTES, SourceBytes, MAX_COPYRIGHT_SCAN_BYTES))
    Dim As Integer Position = 1, ByteLength, LastByte
    Dim As UInteger CodePoint
    Do While Position <= Limit
        If SourceLengthReadScalar(TextView, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then
            FailureText = "invalid declared Unicode in the copyright source window": Return 0
        End If
        If ByteLength > Limit - Position + 1 Then Exit Do
        LastByte = Position + ByteLength - 1
        Position += ByteLength
    Loop
    WindowText = Left(TextView, LastByte)
    Return -1
End Function

Private Function CopyrightSkipSpace(ByRef TextView As String, ByVal Position As Integer) As Integer
    Do While Position <= Len(TextView)
        Dim As Integer ByteLength = TodoWhitespaceLength(TextView, Position)
        If ByteLength = 0 Then Exit Do
        Position += ByteLength
    Loop
    Return Position
End Function

Private Function CopyrightYearEnd(ByRef TextView As String, ByVal Position As Integer) As Integer
    ' The original default uses four Unicode Nd scalars, not a numeric value
    ' test and not arbitrary numeric characters such as superscript digits.
    For DigitIndex As Integer = 1 To 4
        Dim As Integer ByteLength = TodoDigitLength(TextView, Position)
        If ByteLength = 0 Then Return 0
        Position += ByteLength
    Next DigitIndex
    Return Position
End Function

Function CopyrightDefaultMatchEnd(ByRef TextView As String) As Integer
    ' Exact default grammar from Ruff's pinned flake8-copyright settings:
    ' (?i)Copyright\s+((?:\(C\)|copyright-symbol)\s+)?\d{4}((-|,\s)\d{4})*
    ' Return a zero-based end offset, as regmatch_t does; -1 means no match.
    ' Unicode property helpers avoid a locale-dependent POSIX \s/\d surrogate.
    For StartByte As Integer = 1 To Len(TextView) - 8
        If UCase(Mid(TextView, StartByte, 9)) <> "COPYRIGHT" Then Continue For
        Dim As Integer Position = StartByte + 9
        If TodoWhitespaceLength(TextView, Position) = 0 Then Continue For
        Position = CopyrightSkipSpace(TextView, Position)
        Dim As Integer MarkerEnd
        If UCase(Mid(TextView, Position, 3)) = "(C)" Then
            MarkerEnd = Position + 3
        ElseIf Mid(TextView, Position, 2) = Chr(&HC2, &HA9) Then
            MarkerEnd = Position + 2
        End If
        If MarkerEnd > 0 AndAlso TodoWhitespaceLength(TextView, MarkerEnd) > 0 Then _
            Position = CopyrightSkipSpace(TextView, MarkerEnd)
        Position = CopyrightYearEnd(TextView, Position)
        If Position = 0 Then Continue For
        Do While Position <= Len(TextView)
            Dim As Integer NextYear
            Select Case Mid(TextView, Position, 1)
            Case "-"
                NextYear = CopyrightYearEnd(TextView, Position + 1)
            Case ","
                Dim As Integer SpaceBytes = TodoWhitespaceLength(TextView, Position + 1)
                If SpaceBytes > 0 Then NextYear = CopyrightYearEnd(TextView, Position + 1 + SpaceBytes)
            End Select
            If NextYear = 0 Then Exit Do
            Position = NextYear
        Loop
        Return Position - 1
    Next StartByte
    Return -1
End Function

Function CopyrightCustomMatchEnd(ByRef TextView As String, ByRef RequestedPattern As String, _
    ByRef MatchEnd As Integer, ByRef FailureText As String) As Integer
    Dim As String CompiledPattern
    Dim As Integer Flags = CopyrightRegexSettings(RequestedPattern, CompiledPattern)
    MatchEnd = -1
    ' An explicitly configured empty regex is not the unconfigured default.
    ' Avoid passing a null empty-string pointer into the C regex compiler.
    If Len(RequestedPattern) = 0 OrElse Len(CompiledPattern) = 0 Then MatchEnd = 0: Return -1
    Dim As regex_t NoticeRegex
    If tre_regcomp(@NoticeRegex, StrPtr(CompiledPattern), Flags) <> REG_OK Then
        FailureText = "configured copyright regex could not be compiled": Return 0
    End If
    Dim As regmatch_t MatchSite
    Dim As LongInt WorkLeft = 32000000
    Dim As Integer ResultCode = SourceLengthRegexMatch(NoticeRegex, TextView, Len(CompiledPattern), WorkLeft, MatchSite, 0)
    tre_regfree @NoticeRegex
    If ResultCode = 0 Then Return -1
    If ResultCode < 0 OrElse MatchSite.rm_eo < 0 OrElse MatchSite.rm_eo > Len(TextView) Then
        FailureText = "configured copyright regex failed or exceeded its matching budget": Return 0
    End If
    MatchEnd = MatchSite.rm_eo
    Return -1
End Function

Sub CheckCopyrightNotice(ByRef FilePath As String, ByVal CacheIndex As Integer)
    Dim As String RuleId = "FBL-DOC-COPY-001", Category = "documentation"
    If SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, Category) = 0 Then Exit Sub
    If CacheIndex < 0 OrElse CacheIndex >= SourceCacheFileCount Then
        RecordAnalysisFailure "fb-linter: copyright source cache is unavailable for " + FilePath: Exit Sub
    End If
    If Len(SourceCacheFiles(CacheIndex).CopyrightError) Then
        RecordAnalysisFailure "fb-linter: " + SourceCacheFiles(CacheIndex).CopyrightError + " for " + FilePath: Exit Sub
    End If
    If SourceCacheFiles(CacheIndex).CopyrightSourceBytes < Options.CopyrightMinFileSize Then Exit Sub
    Dim As String WindowText = SourceCacheFiles(CacheIndex).CopyrightWindow, FailureText
    Dim As Integer MatchEnd
    If Options.CopyrightPatternConfigured Then
        If CopyrightCustomMatchEnd(WindowText, Options.CopyrightNoticeRegex, MatchEnd, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + FilePath: Exit Sub
        End If
    Else
        MatchEnd = CopyrightDefaultMatchEnd(WindowText)
    End If
    Dim As Integer NoticeFound = (MatchEnd >= 0)
    If NoticeFound AndAlso Len(Options.CopyrightAuthor) > 0 Then
        Dim As Integer AuthorPosition = CopyrightSkipSpace(WindowText, MatchEnd + 1)
        NoticeFound = (Mid(WindowText, AuthorPosition, Len(Options.CopyrightAuthor)) = Options.CopyrightAuthor)
    End If
    If NoticeFound Then Exit Sub
    Dim As String MessageText = "Missing copyright notice at the top of the decoded source window."
    If MatchEnd >= 0 AndAlso Len(Options.CopyrightAuthor) > 0 Then _
        MessageText = "Copyright notice was found, but the configured author does not immediately follow it."
    AddFinding FilePath, 1, 1, RuleId, SEVERITY_WARNING, Category, MessageText
End Sub

#EndIf
' end of fb_linter_copyright_policy.bi
