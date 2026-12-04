' Project: fb-linter comment policies
' File: fb_linter_note_markers.bi
' Purpose: Check independently selected release markers and configurable notes.
' Responsibilities: Native comment boundaries, bounded regexes and atomic findings.
' This file intentionally does NOT infer issue resolution or rewrite source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NOTE_MARKERS_BI
#Define FB_LINTER_NOTE_MARKERS_BI

#Define PCRE2_CODE_UNIT_WIDTH 8
#Include Once "pcre2.bi"
#Include Once "fb_linter_confusable_data.bi"

Type NoteCommentSite
    LineNumber As Integer
    ColumnNumber As Integer
    RuleId As String
    Message As String
End Type

' Each source scan owns these handles. No global regex state or locale change
' is needed: PCRE2's UTF/UCP flags supply Unicode characters and case folding.
Type NoteRegexState
    Compiled As pcre2_code Ptr
    Matches As pcre2_match_data Ptr
    Context As pcre2_match_context Ptr
End Type

Function NoteCommentRulesEnabled() As Integer
    If SelectedRuleCount = 0 Then Return 0
    Return RuleIsEnabled("FBL-DOC-FIX-001", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-FIX-002", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-FIX-003", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-FIX-004", "documentation") OrElse _
        (Len(Options.NoteTags) > 0 AndAlso RuleIsEnabled("FBL-DOC-NOTE-001", "documentation"))
End Function

' -------------------------------------------------------------------------
' Configured prefix notes
' -------------------------------------------------------------------------

' Python note-prefix whitespace additionally includes the ASCII information
' separators. Ruff's directive whitespace remains the Unicode White_Space
' helper; these are deliberately different comment policies.
Function NotePrefixWhitespaceLength(ByRef CommentText As String, ByVal Position As Integer) As Integer
    If Position > 0 AndAlso Position <= Len(CommentText) Then
        If Asc(CommentText, Position) >= 28 AndAlso Asc(CommentText, Position) <= 31 Then Return 1
    End If
    Return TodoWhitespaceLength(CommentText, Position)
End Function

Sub NoteRegexClose(ByRef State As NoteRegexState)
    If State.Matches <> 0 Then pcre2_match_data_free State.Matches
    If State.Context <> 0 Then pcre2_match_context_free State.Context
    If State.Compiled <> 0 Then pcre2_code_free State.Compiled
    State.Matches = 0: State.Context = 0: State.Compiled = 0
End Sub

Function NoteRegexCompile(ByRef PatternText As String, ByRef FailureText As String) As pcre2_code Ptr
    Dim As Long ErrorCode
    Dim As UInteger ErrorOffset
    Dim As pcre2_compile_context Ptr Context = pcre2_compile_context_create(0)
    If Context = 0 Then FailureText = "regex allocation failed": Return 0
    ' Limit parser nesting before compiling untrusted project configuration.
    pcre2_set_parens_nest_limit Context, 64
    Dim As pcre2_code Ptr Compiled = pcre2_compile(StrPtr(PatternText), Len(PatternText), _
        PCRE2_UTF Or PCRE2_UCP Or PCRE2_CASELESS Or PCRE2_NEVER_BACKSLASH_C, @ErrorCode, @ErrorOffset, Context)
    pcre2_compile_context_free Context
    If Compiled = 0 Then FailureText = "invalid notes-rgx at byte " + LTrim(Str(ErrorOffset + 1))
    Return Compiled
End Function

Function NoteValidateTags(ByRef OriginText As String, ByRef ValueText As String) As String
    If Len(ValueText) > 2048 OrElse InStr(ValueText, Chr(0)) OrElse _
       InStr(ValueText, Chr(10)) OrElse InStr(ValueText, Chr(13)) Then
        ' FB-LINTER: DISABLE-NEXT-LINE FBL012 REASON: this is user-facing option validation, not debug output
        Print "fb-linter: "; OriginText; " requires at most 2048 bytes of comma-separated note tags."
        End 2
    End If
    If Len(Trim(ValueText)) = 0 Then Return ""
    Dim As Integer Position = 1, NextComma, TagCount
    Dim As String ResultText, TagText
    Do
        NextComma = InStr(Position, ValueText, ",")
        If NextComma = 0 Then NextComma = Len(ValueText) + 1
        TagText = Trim(Mid(ValueText, Position, NextComma - Position))
        TagCount += 1
        If Len(TagText) = 0 OrElse Len(TagText) > 128 OrElse TagCount > 64 Then
            ' FB-LINTER: DISABLE-NEXT-LINE FBL012 REASON: this is user-facing option validation, not debug output
            Print "fb-linter: "; OriginText; " requires 1 to 64 nonempty tags of at most 128 bytes."
            End 2
        End If
        Dim As Integer ScalarPosition = 1, ByteLength
        Dim As UInteger CodePoint
        Do While ScalarPosition <= Len(TagText)
            If CompSecReadUtf8Character(TagText, ScalarPosition, CodePoint, ByteLength) = 0 Then
                ' FB-LINTER: DISABLE-NEXT-LINE FBL012 REASON: this is user-facing option validation, not debug output
                Print "fb-linter: "; OriginText; " requires UTF-8 note tags."
                End 2
            End If
            ScalarPosition += ByteLength
        Loop
        If TagCount > 1 Then ResultText += ","
        ResultText += TagText
        Position = NextComma + 1
    Loop While NextComma <= Len(ValueText)
    Return ResultText
End Function

Function NoteValidateRegex(ByRef OriginText As String, ByRef ValueText As String) As String
    If Len(ValueText) > 2048 OrElse InStr(ValueText, Chr(0)) Then
        ' FB-LINTER: DISABLE-NEXT-LINE FBL012 REASON: this is user-facing option validation, not debug output
        Print "fb-linter: "; OriginText; " requires a regex of at most 2048 bytes."
        End 2
    End If
    If Len(ValueText) = 0 Then Return ""
    Dim As String FailureText, PatternText = "\A(?:" + ValueText + ")(?=:|[\s\x{1c}-\x{1f}]|\z)"
    Dim As pcre2_code Ptr Compiled = NoteRegexCompile(PatternText, FailureText)
    If Compiled = 0 Then Print "fb-linter: "; OriginText; ": "; FailureText: End 2
    pcre2_code_free Compiled
    Return ValueText
End Function

Function NoteRegexOpen(ByRef State As NoteRegexState, ByRef FailureText As String) As Integer
    Dim As String PatternText, TagText, Ch
    Dim As Integer Position = 1, NextComma
    Do
        NextComma = InStr(Position, Options.NoteTags, ",")
        If NextComma = 0 Then NextComma = Len(Options.NoteTags) + 1
        TagText = Mid(Options.NoteTags, Position, NextComma - Position)
        If Len(PatternText) > 0 Then PatternText += "|"
        For ByteIndex As Integer = 1 To Len(TagText)
            Ch = Mid(TagText, ByteIndex, 1)
            ' Literal tag configuration is not a second regex language.
            If InStr("\.^$|()[]{}*+?", Ch) > 0 Then PatternText += "\"
            PatternText += Ch
        Next ByteIndex
        Position = NextComma + 1
    Loop While NextComma <= Len(Options.NoteTags)
    If Len(Options.NotesRegex) > 0 Then PatternText += "|(?:" + Options.NotesRegex + ")"
    PatternText = "\A(?:" + PatternText + ")(?=:|[\s\x{1c}-\x{1f}]|\z)"
    State.Compiled = NoteRegexCompile(PatternText, FailureText)
    If State.Compiled = 0 Then Return 0
    State.Matches = pcre2_match_data_create_from_pattern(State.Compiled, 0)
    State.Context = pcre2_match_context_create(0)
    If State.Matches = 0 OrElse State.Context = 0 Then
        FailureText = "regex allocation failed": NoteRegexClose State: Return 0
    End If
    ' A project regex must not monopolize the quality gate. These limits are
    ' per match; the caller separately bounds total source work and findings.
    pcre2_set_match_limit State.Context, 100000
    pcre2_set_recursion_limit State.Context, 256
    Return -1
End Function

Function NotePrefixMatch(ByRef State As NoteRegexState, ByRef CommentText As String, _
    ByRef Position As Integer) As Integer
    Position = 1
    Dim As Integer SpaceLength
    Do While Position <= Len(CommentText)
        SpaceLength = NotePrefixWhitespaceLength(CommentText, Position)
        If SpaceLength = 0 Then Exit Do
        Position += SpaceLength
    Loop
    Dim As String SubjectText = Mid(CommentText, Position)
    Dim As Integer SubjectLength = Len(SubjectText)
    If SubjectLength = 0 Then SubjectText = Chr(0)
    Dim As Long MatchResult = pcre2_match(State.Compiled, StrPtr(SubjectText), SubjectLength, _
        0, PCRE2_ANCHORED, State.Matches, State.Context)
    If MatchResult = PCRE2_ERROR_NOMATCH Then Return 0
    If MatchResult <= 0 Then Return -1
    Dim As UInteger Ptr Offsets = pcre2_get_ovector_pointer(State.Matches)
    If Offsets = 0 OrElse Offsets[0] <> 0 OrElse Offsets[1] > CUInt(SubjectLength) Then Return -1
    Return 1
End Function

' -------------------------------------------------------------------------
' Unconditional release-marker policies
' -------------------------------------------------------------------------

Function NoteFindDirective(ByRef CommentText As String, ByRef Position As Integer, _
    ByRef TagText As String) As Integer
    Position = 1
    Dim As Integer SpaceLength, TagLength, ByteLength
    Dim As UInteger CodePoint
    Do While Position <= Len(CommentText)
        Do While Mid(CommentText, Position, 1) = "#"
            Position += 1
        Loop
        Do While Position <= Len(CommentText)
            SpaceLength = TodoWhitespaceLength(CommentText, Position)
            If SpaceLength = 0 Then Exit Do
            Position += SpaceLength
        Loop
        TagText = UCase(Mid(CommentText, Position, 5))
        If TagText <> "FIXME" Then TagText = UCase(Mid(CommentText, Position, 4))
        If TagText <> "FIXME" AndAlso TagText <> "TODO" AndAlso TagText <> "HACK" Then _
            TagText = UCase(Mid(CommentText, Position, 3))
        Select Case TagText
        Case "FIXME", "TODO", "HACK", "XXX"
            TagLength = Len(TagText)
            If Position + TagLength <= Len(CommentText) Then
                If CompSecReadUtf8Character(CommentText, Position + TagLength, CodePoint, ByteLength) = 0 Then Return -1
                ' Ruff's first word uses Alphabetic or numeric characters, not
                ' ASCII identifiers. The existing Unicode tables also include
                ' combining Alphabetic characters and non-decimal numbers.
                If ConfusableWordCharacter(CodePoint) Then
                    TagText = ""
                Else
                    Return 1
                End If
            Else
                Return 1
            End If
        End Select
        Position = InStr(Position, CommentText, "#")
        If Position = 0 Then Return 0
    Loop
    Return 0
End Function

Function NoteStageSite(Sites() As NoteCommentSite, ByRef SiteCount As Integer, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByRef MessageText As String) As Integer
    If RuleIsEnabled(RuleId, "documentation") = 0 Then Return -1
    ' At most 65536 selected findings, approximately 8 MiB of site storage.
    If SiteCount >= 65536 OrElse ColumnNumber < 1 Then Return 0
    If SiteCount > UBound(Sites) Then ReDim Preserve Sites(0 To (UBound(Sites) + 1) * 2 - 1)
    With Sites(SiteCount)
        .LineNumber = LineNumber: .ColumnNumber = ColumnNumber
        .RuleId = RuleId: .Message = MessageText
    End With
    SiteCount += 1
    Return -1
End Function

Function NoteCheckFragment(ByRef State As NoteRegexState, ByVal CheckNotes As Integer, _
    ByRef SourceLine As String, ByVal FirstPosition As Integer, ByVal LastPosition As Integer, _
    ByVal LineNumber As Integer, Sites() As NoteCommentSite, ByRef SiteCount As Integer, _
    ByRef ColumnBytePosition As Integer, ByRef PhysicalColumn As Integer) As Integer
    Dim As String CommentText = Mid(SourceLine, FirstPosition, LastPosition - FirstPosition + 1)
    Dim As Integer Position, MatchResult, ColumnNumber
    Dim As String TagText, RuleId, MessageText
    If CheckNotes Then
        MatchResult = NotePrefixMatch(State, CommentText, Position)
        If MatchResult < 0 Then Return 0
        If MatchResult > 0 Then
            ColumnNumber = TodoPhysicalColumn(SourceLine, FirstPosition + Position - 1, ColumnBytePosition, PhysicalColumn)
            MessageText = Mid(CommentText, Position)
            If NoteStageSite(Sites(), SiteCount, LineNumber, ColumnNumber, "FBL-DOC-NOTE-001", MessageText) = 0 Then Return 0
        End If
    End If
    MatchResult = NoteFindDirective(CommentText, Position, TagText)
    If MatchResult < 0 Then Return 0
    If MatchResult = 0 Then Return -1
    Select Case TagText
    Case "FIXME": RuleId = "FBL-DOC-FIX-001"
    Case "TODO": RuleId = "FBL-DOC-FIX-002"
    Case "XXX": RuleId = "FBL-DOC-FIX-003"
    Case "HACK": RuleId = "FBL-DOC-FIX-004"
    End Select
    ColumnNumber = TodoPhysicalColumn(SourceLine, FirstPosition + Position - 1, ColumnBytePosition, PhysicalColumn)
    MessageText = "Comment contains " + TagText + "; review or remove it before release."
    Return NoteStageSite(Sites(), SiteCount, LineNumber, ColumnNumber, RuleId, MessageText)
End Function

' -------------------------------------------------------------------------
' Shared physical lexer and atomic publication
' -------------------------------------------------------------------------

Sub RunNoteCommentChecks(ByRef FilePath As String)
    If NoteCommentRulesEnabled() = 0 Then Exit Sub
    Dim As Integer CacheIndex = SourceCacheLoad(FilePath) - 1
    Dim As Integer FirstLineIndex, LineCount, WideSource
    If CacheIndex < 0 Then RecordAnalysisFailure "fb-linter: note source unavailable for " + FilePath: Exit Sub
    If SourceBudgetReadView(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource) = 0 Then Exit Sub
    Dim As NoteRegexState State
    Dim As Integer CheckNotes = (Len(Options.NoteTags) > 0 AndAlso RuleIsEnabled("FBL-DOC-NOTE-001", "documentation"))
    Dim As String FailureText
    If CheckNotes AndAlso NoteRegexOpen(State, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + FilePath: Exit Sub
    End If
    Dim As NoteCommentSite Sites(Any)
    ReDim Sites(0 To 15)
    Dim As Integer SiteCount, BlockDepth, EscapeActive, KnownNoEscape, OptionPending, OptionSeen, MacroSource
    Dim As LongInt WorkLeft = 134217728 ' Shared mask, Unicode and regex input work, at most 128 MiB.
    If FblintSemanticAuthoritative Then KnownNoEscape = Schema27CompilerUsesModernFb(WorkLeft)
    If Schema27FactsComplete AndAlso SourceCommentNativeKeywordState(WorkLeft) = 0 Then _
        FailureText = "expanded OPTION keyword state unavailable"
    For LineNumber As Integer = 1 To LineCount
        If Len(FailureText) > 0 Then Exit For
        Dim As String SourceLine = TodoSourceLine(CacheIndex, LineNumber), MaskText, Tags
        Dim As Integer ContinuationByte
        WorkLeft -= CLngInt(Len(SourceLine)) * 3
        ' Physical OPTION ESCAPE can occur in an inactive branch. Without
        ' compiler-confirmed modern fb, plain literal boundaries must agree
        ' in both escape modes; explicit !/$ literals retain their own mode.
        EscapeActive = 0
        If WorkLeft < 0 OrElse InStr(SourceLine, Chr(0)) OrElse _
           SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, KnownNoEscape, @Tags, -1, -1, @ContinuationByte) = 0 Then
            FailureText = "comment boundaries or source budget unavailable": Exit For
        End If
        ' Retain the continuation token for the OPTION timeline, while tags
        ' and every other discarded character after it remain masked.
        If ContinuationByte > 0 Then Mid(MaskText, ContinuationByte, 1) = "_"
        If SourceCommentKeywordTableUnchanged(MaskText, OptionPending, OptionSeen, -1) = 0 Then
            FailureText = "comment keyword state unavailable": Exit For
        End If
        If StartsWithText(Trim(MaskText), "#DEFINE") OrElse StartsWithText(Trim(MaskText), "#MACRO") Then MacroSource = -1
        If StartsWithText(Trim(MaskText), "#CMDLINE") OrElse _
           (KnownNoEscape = 0 AndAlso StartsWithText(Trim(MaskText), "#INCLUDE")) Then
            FailureText = "indirect comment keyword state unavailable": Exit For
        End If
        Dim As Integer Position = 1, ColumnBytePosition = 1, PhysicalColumn = 1
        Do While Position <= Len(Tags)
            Dim As Integer FirstTag = Asc(Tags, Position)
            If FirstTag = 0 Then Position += 1: Continue Do
            Dim As Integer FirstPosition = Position, LastPosition = Position
            Do While LastPosition < Len(Tags)
                If Asc(Tags, LastPosition) = SOURCE_COMMENT_BLOCK_LAST OrElse Asc(Tags, LastPosition + 1) = 0 Then Exit Do
                LastPosition += 1
            Loop
            Dim As Integer RawLastPosition = LastPosition
            If FirstTag = SOURCE_COMMENT_BLOCK_FIRST Then FirstPosition += 2
            If FirstTag = SOURCE_COMMENT_LINE_FIRST Then
                If Mid(SourceLine, FirstPosition, 1) = "'" Then
                    FirstPosition += 1
                Else
                    FirstPosition += 3
                    If Mid(SourceLine, FirstPosition, 1) = ":" Then FirstPosition += 1
                End If
            End If
            If Asc(Tags, LastPosition) = SOURCE_COMMENT_BLOCK_LAST Then LastPosition -= 2
            WorkLeft -= CLngInt(LastPosition - FirstPosition + 2) * (Len(Options.NotesRegex) + 1)
            If WorkLeft < 0 OrElse NoteCheckFragment(State, CheckNotes, SourceLine, FirstPosition, _
                LastPosition, LineNumber, Sites(), SiteCount, ColumnBytePosition, PhysicalColumn) = 0 Then
                FailureText = "note regex, source characters or finding budget unavailable": Exit Do
            End If
            Position = RawLastPosition + 1
        Loop
    Next LineNumber
    If BlockDepth <> 0 Then FailureText = "unterminated note block comment"
    If MacroSource AndAlso OptionSeen AndAlso Schema27FactsComplete = 0 Then FailureText = "expanded OPTION keyword state unavailable"
    NoteRegexClose State
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + FilePath: Exit Sub
    End If
    For SiteIndex As Integer = 0 To SiteCount - 1
        With Sites(SiteIndex)
            AddFinding FilePath, .LineNumber, .ColumnNumber, .RuleId, SEVERITY_WARNING, "documentation", .Message
        End With
    Next SiteIndex
End Sub

#EndIf
' end of fb_linter_note_markers.bi
