' Project: fb-linter comment policies
' File: fb_linter_todo_comments.bi
' Purpose: Check independently selected maintenance-comment conventions.
' Responsibilities: Real boundaries and independent task-comment conventions.
' This file intentionally does NOT infer program semantics or edit comments.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TODO_COMMENTS_BI
#Define FB_LINTER_TODO_COMMENTS_BI

' These are project conventions, not default correctness checks. A rule,
' family or category selection supplies the policy; the style profile does not
' silently require author attribution for otherwise valid source comments.
Function TodoCommentRulesEnabled() As Integer
    If SelectedRuleCount = 0 Then Return 0
    Return RuleIsEnabled("FBL-DOC-TODO-001", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-TODO-002", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-TODO-003", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-TODO-004", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-TODO-005", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-TODO-006", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-TODO-007", "documentation") OrElse _
        RuleIsEnabled("FBL-DOC-TODO-008", "documentation")
End Function

' Unicode White_Space is a stable character property. Matching decoded
' comment whitespace does not change FreeBASIC's code-token whitespace rules.
Function TodoWhitespaceLength(ByRef CommentText As String, ByVal Position As Integer) As Integer
    Dim As UInteger CodePoint
    Dim As Integer ByteLength
    If CompSecReadUtf8Character(CommentText, Position, CodePoint, ByteLength) = 0 Then Return 0
    Select Case CodePoint
    Case 9 To 13, 32, &H85, &HA0, &H1680, &H2000 To &H200A, &H2028, &H2029, &H202F, &H205F, &H3000
        Return ByteLength
    End Select
    Return 0
End Function

Function TodoSourceLine(ByVal CacheIndex As Integer, ByVal LineNumber As Integer) As String
    With SourceCacheFiles(CacheIndex)
        If .FirstUnicodeLineIndex >= 0 Then _
            Return SourceCacheUnicodeLines(.FirstUnicodeLineIndex + LineNumber - 1)
        Dim As String SourceLine = SourceCacheLines(.FirstLineIndex + LineNumber - 1)
        If LineNumber = 1 AndAlso Left(SourceLine, 3) = Chr(&HEF, &HBB, &HBF) Then SourceLine = Mid(SourceLine, 4)
        Return SourceLine
    End With
End Function

Function TodoPhysicalColumn(ByRef SourceLine As String, ByVal Position As Integer, _
    ByRef BytePosition As Integer, ByRef ColumnNumber As Integer) As Integer
    Dim As Integer ByteLength
    Dim As UInteger CodePoint
    Do While BytePosition < Position
        If CompSecReadUtf8Character(SourceLine, BytePosition, CodePoint, ByteLength) = 0 Then
            ' Unmarked legacy byte source retains one physical column per byte.
            ByteLength = 1: CodePoint = 0
        End If
        ColumnNumber += IIf(CodePoint > &HFFFF, 2, 1)
        BytePosition += ByteLength
    Loop
    Return ColumnNumber
End Function

' -------------------------------------------------------------------------
' One directive, independent propositions
' -------------------------------------------------------------------------

Function TodoFindDirective(ByRef CommentText As String, ByRef Position As Integer, _
    ByRef WordEnd As Integer, ByRef TagText As String, ByRef TagUpper As String) As Integer
    Dim As Integer SpaceLength
    Dim As String Ch
    Position = 1: WordEnd = 1: TagText = "": TagUpper = ""
    Do While Position <= Len(CommentText)
        SpaceLength = TodoWhitespaceLength(CommentText, Position)
        If SpaceLength > 0 Then
            Position += SpaceLength: Continue Do
        End If
        If Mid(CommentText, Position, 1) = "#" OrElse Mid(CommentText, Position, 1) = "'" Then
            Position += 1: Continue Do
        End If
        WordEnd = Position
        Do While WordEnd <= Len(CommentText)
            Ch = UCase(Mid(CommentText, WordEnd, 1))
            If (Ch < "A" OrElse Ch > "Z") AndAlso (Ch < "0" OrElse Ch > "9") Then Exit Do
            WordEnd += 1
        Loop
        TagText = Mid(CommentText, Position, WordEnd - Position)
        TagUpper = UCase(TagText)
        ' Do not mistake the beginning of a non-ASCII word for an ASCII tag.
        If WordEnd <= Len(CommentText) AndAlso Asc(CommentText, WordEnd) >= 128 AndAlso _
           TodoWhitespaceLength(CommentText, WordEnd) = 0 Then TagUpper = ""
        If TagUpper = "HACK" OrElse TagUpper = "TODO" OrElse TagUpper = "FIXME" OrElse TagUpper = "XXX" Then Return -1
        Position = InStr(WordEnd + 1, CommentText, "#")
        If Position = 0 Then Return 0
    Loop
    Return 0
End Function

' Attribution is a written convention, not proof that an account or issue
' exists. This policy requires a closed, nonblank parenthesized owner or a
' colon followed by owner - details. The first whitespace-separated dash
' ends the owner; later dashes belong to the description, not another owner.
Function TodoFormattedAuthor(ByRef CommentText As String, ByVal Position As Integer, _
    ByRef HyphenDescription As Integer) As Integer
    Dim As Integer SpaceLength, OwnerFirst, OwnerLast, Depth, OwnerHasText, PreviousSpace
    Dim As String Ch
    HyphenDescription = 0
    If Position < 1 OrElse Position > Len(CommentText) Then Return 0
    Do While Position <= Len(CommentText)
        SpaceLength = TodoWhitespaceLength(CommentText, Position)
        If SpaceLength = 0 Then Exit Do
        Position += SpaceLength
    Loop
    If Mid(CommentText, Position, 1) = "(" Then
        OwnerFirst = Position + 1: Depth = 1
        Position += 1
        Do While Position <= Len(CommentText)
            Ch = Mid(CommentText, Position, 1)
            If Ch = "(" Then Depth += 1
            If Ch = ")" Then
                Depth -= 1
                If Depth = 0 Then Exit Do
            End If
            Position += 1
        Loop
        If Depth <> 0 Then Return 0
        OwnerLast = Position - 1
        Do While OwnerFirst <= OwnerLast
            SpaceLength = TodoWhitespaceLength(CommentText, OwnerFirst)
            If SpaceLength = 0 Then Return -1
            OwnerFirst += SpaceLength
        Loop
        Return 0
    End If
    If Mid(CommentText, Position, 1) <> ":" Then Return 0
    Position += 1
    Do While Position <= Len(CommentText)
        SpaceLength = TodoWhitespaceLength(CommentText, Position)
        If SpaceLength > 0 Then
            PreviousSpace = -1: Position += SpaceLength: Continue Do
        End If
        If Mid(CommentText, Position, 1) = "-" AndAlso PreviousSpace <> 0 AndAlso OwnerHasText <> 0 Then
            If Position = Len(CommentText) OrElse TodoWhitespaceLength(CommentText, Position + 1) > 0 Then
                HyphenDescription = Position + 1
                Return -1
            End If
        End If
        OwnerHasText = -1: PreviousSpace = 0: Position += 1
    Loop
    Return 0
End Function

Sub TodoCheckComment(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByRef SourceLine As String, ByVal FirstPosition As Integer, ByVal LastPosition As Integer, _
    ByRef ColumnBytePosition As Integer, ByRef PhysicalColumn As Integer)
    Dim As String CommentText = Mid(SourceLine, FirstPosition, LastPosition - FirstPosition + 1)
    Dim As Integer Position, SpaceLength, WordEnd, AuthorEnd, HasAuthor, ColumnNumber
    Dim As Integer FormattedAuthor, HyphenDescription
    Dim As String TagText, TagUpper, Ch
    If TodoFindDirective(CommentText, Position, WordEnd, TagText, TagUpper) = 0 OrElse TagUpper = "HACK" Then Exit Sub
    ColumnNumber = TodoPhysicalColumn(SourceLine, FirstPosition + Position - 1, ColumnBytePosition, PhysicalColumn)
    If TagUpper <> "TODO" Then
        AddFinding FilePath, LineNumber, ColumnNumber, "FBL-DOC-TODO-005", SEVERITY_WARNING, _
            "documentation", "Selected comment convention prefers TODO instead of FIXME or XXX."
    End If
    If TagUpper = "TODO" AndAlso TagText <> "TODO" Then
        AddFinding FilePath, LineNumber, ColumnNumber, "FBL-DOC-TODO-003", SEVERITY_WARNING, _
            "documentation", "Selected comment convention requires uppercase TODO."
    End If
    FormattedAuthor = TodoFormattedAuthor(CommentText, WordEnd, HyphenDescription)
    If TagUpper = "TODO" AndAlso FormattedAuthor = 0 Then
        AddFinding FilePath, LineNumber, ColumnNumber, "FBL-DOC-TODO-008", SEVERITY_WARNING, _
            "documentation", "Selected TODO attribution convention requires a nonblank closed (owner) or owner - details after a colon."
    End If
    Position = WordEnd
    Do While Position <= Len(CommentText)
        SpaceLength = TodoWhitespaceLength(CommentText, Position)
        If SpaceLength = 0 Then Exit Do
        Position += SpaceLength
    Loop
    AuthorEnd = Position
    Ch = Mid(CommentText, Position, 1)
    If Ch = "(" Then
        ' Like the upstream convention, this checks attribution syntax, not
        ' whether a named person exists. Colon/description checks are separate.
        HasAuthor = -1
        AuthorEnd = InStr(Position + 1, CommentText, ")")
        If AuthorEnd = 0 Then AuthorEnd = Len(CommentText)
        AuthorEnd += 1
    ElseIf Ch = "@" Then
        AuthorEnd += 1
        Do While AuthorEnd <= Len(CommentText)
            If Mid(CommentText, AuthorEnd, 1) = ":" OrElse _
               TodoWhitespaceLength(CommentText, AuthorEnd) > 0 Then
                HasAuthor = -1: Exit Do
            End If
            AuthorEnd += 1
        Loop
        If HasAuthor = 0 Then AuthorEnd = Position
    End If
    If HasAuthor = 0 Then
        AddFinding FilePath, LineNumber, ColumnNumber, "FBL-DOC-TODO-001", SEVERITY_WARNING, _
            "documentation", "Selected comment convention requires (author) or @author attribution."
    End If
    If Mid(CommentText, AuthorEnd, 1) <> ":" Then
        AddFinding FilePath, LineNumber, ColumnNumber, "FBL-DOC-TODO-002", SEVERITY_WARNING, _
            "documentation", "Selected comment convention requires a colon immediately after the tag or author."
    ElseIf AuthorEnd < Len(CommentText) AndAlso TodoWhitespaceLength(CommentText, AuthorEnd + 1) = 0 Then
        AddFinding FilePath, LineNumber, ColumnNumber, "FBL-DOC-TODO-004", SEVERITY_WARNING, _
            "documentation", "Selected comment convention requires whitespace after the colon."
    End If
    Position = AuthorEnd
    If Mid(CommentText, Position, 1) = ":" Then Position += 1
    ' Attribution and actionable details are independent propositions. A
    ' recognized hyphen owner is not itself an issue description. Keep the
    ' older author/colon conventions above unchanged for their own selections.
    If HyphenDescription > 0 Then Position = HyphenDescription
    Do While Position <= Len(CommentText)
        SpaceLength = TodoWhitespaceLength(CommentText, Position)
        If SpaceLength = 0 Then Exit Do
        Position += SpaceLength
    Loop
    If Position > Len(CommentText) Then
        AddFinding FilePath, LineNumber, ColumnNumber, "FBL-DOC-TODO-006", SEVERITY_WARNING, _
            "documentation", "Selected comment convention requires a non-whitespace issue description."
    End If
End Sub

' -------------------------------------------------------------------------
' Issue references and forward comment association
' -------------------------------------------------------------------------

Function TodoDigitLength(ByRef CommentText As String, ByVal Position As Integer) As Integer
    Dim As UInteger CodePoint
    Dim As Integer ByteLength
    If CompSecReadUtf8Character(CommentText, Position, CodePoint, ByteLength) = 0 Then Return 0
    ' Unicode 17.0 General_Category=Nd ranges. The upstream regex uses Unicode
    ' decimal digits, not every numeric character (superscripts are not Nd).
    ' Versioned data: unicode.org/Public/17.0.0/ucd/extracted/DerivedGeneralCategory.txt
    Select Case CodePoint
    Case &H30 To &H39, &H660 To &H669, &H6F0 To &H6F9, &H7C0 To &H7C9, &H966 To &H96F, &H9E6 To &H9EF
        Return ByteLength
    Case &HA66 To &HA6F, &HAE6 To &HAEF, &HB66 To &HB6F, &HBE6 To &HBEF, &HC66 To &HC6F, &HCE6 To &HCEF
        Return ByteLength
    Case &HD66 To &HD6F, &HDE6 To &HDEF, &HE50 To &HE59, &HED0 To &HED9, &HF20 To &HF29, &H1040 To &H1049
        Return ByteLength
    Case &H1090 To &H1099, &H17E0 To &H17E9, &H1810 To &H1819, &H1946 To &H194F, &H19D0 To &H19D9
        Return ByteLength
    Case &H1A80 To &H1A89, &H1A90 To &H1A99, &H1B50 To &H1B59, &H1BB0 To &H1BB9, &H1C40 To &H1C49
        Return ByteLength
    Case &H1C50 To &H1C59, &HA620 To &HA629, &HA8D0 To &HA8D9, &HA900 To &HA909, &HA9D0 To &HA9D9
        Return ByteLength
    Case &HA9F0 To &HA9F9, &HAA50 To &HAA59, &HABF0 To &HABF9, &HFF10 To &HFF19, &H104A0 To &H104A9
        Return ByteLength
    Case &H10D30 To &H10D39, &H10D40 To &H10D49, &H11066 To &H1106F, &H110F0 To &H110F9, &H11136 To &H1113F
        Return ByteLength
    Case &H111D0 To &H111D9, &H112F0 To &H112F9, &H11450 To &H11459, &H114D0 To &H114D9, &H11650 To &H11659
        Return ByteLength
    Case &H116C0 To &H116C9, &H116D0 To &H116E3, &H11730 To &H11739, &H118E0 To &H118E9, &H11950 To &H11959
        Return ByteLength
    Case &H11BF0 To &H11BF9, &H11C50 To &H11C59, &H11D50 To &H11D59, &H11DA0 To &H11DA9, &H11DE0 To &H11DE9
        Return ByteLength
    Case &H11F50 To &H11F59, &H16130 To &H16139, &H16A60 To &H16A69, &H16AC0 To &H16AC9, &H16B50 To &H16B59
        Return ByteLength
    Case &H16D70 To &H16D79, &H1CCF0 To &H1CCF9, &H1D7CE To &H1D7FF, &H1E140 To &H1E149, &H1E2F0 To &H1E2F9
        Return ByteLength
    Case &H1E4F0 To &H1E4F9, &H1E5F1 To &H1E5FA, &H1E950 To &H1E959, &H1FBF0 To &H1FBF9
        Return ByteLength
    End Select
    Return 0
End Function

Function TodoSameLineIssue(ByRef CommentText As String, ByVal Position As Integer) As Integer
    ' These are syntax receipts, not HTTP requests or issue tracker lookups.
    ' As upstream, a lowercase URL prefix or # followed by a decimal digit
    ' anywhere after the tag is sufficient; author syntax is a separate rule.
    If InStr(Position, CommentText, "http://") > 0 OrElse InStr(Position, CommentText, "https://") > 0 Then Return -1
    Position = InStr(Position, CommentText, "#")
    Do While Position > 0
        If TodoDigitLength(CommentText, Position + 1) > 0 Then Return -1
        Position = InStr(Position + 1, CommentText, "#")
    Loop
    Return 0
End Function

Function TodoOwnLineIssue(ByRef CommentText As String) As Integer
    Dim As Integer Position = 1, ByteLength, FirstDigit, FirstLetter
    Dim As String Ch
    Do While Position <= Len(CommentText)
        ByteLength = TodoWhitespaceLength(CommentText, Position)
        If ByteLength = 0 Then Exit Do
        Position += ByteLength
    Loop
    If Mid(CommentText, Position, 7) = "http://" OrElse Mid(CommentText, Position, 8) = "https://" Then Return -1
    ' Own-comment numeric or uppercase tracker codes occupy the whole body.
    ' In particular, prose mentioning ABC-12 and a bare inline 003 are not links.
    FirstLetter = Position
    Do While Position <= Len(CommentText)
        Ch = Mid(CommentText, Position, 1)
        If Ch < "A" OrElse Ch > "Z" Then Exit Do
        Position += 1
    Loop
    If Position > FirstLetter AndAlso Mid(CommentText, Position, 1) = "-" Then Position += 1
    FirstDigit = Position
    Do While Position <= Len(CommentText)
        ByteLength = TodoDigitLength(CommentText, Position)
        If ByteLength = 0 Then Exit Do
        Position += ByteLength
    Loop
    Return Position > FirstDigit AndAlso Position > Len(CommentText)
End Function

Sub TodoReportMissingLink(ByRef FilePath As String, ByRef PendingLine As Integer, ByVal PendingColumn As Integer)
    If PendingLine = 0 Then Exit Sub
    AddFinding FilePath, PendingLine, PendingColumn, "FBL-DOC-TODO-007", SEVERITY_WARNING, _
        "documentation", "Selected comment convention requires an issue link on the task or in following whitespace-adjacent comments."
    PendingLine = 0
End Sub

Sub TodoAssociateComment(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByRef SourceLine As String, ByVal FirstPosition As Integer, ByVal LastPosition As Integer, _
    ByRef ColumnBytePosition As Integer, ByRef PhysicalColumn As Integer, _
    ByRef PendingLine As Integer, ByRef PendingColumn As Integer)
    Dim As String CommentText = Mid(SourceLine, FirstPosition, LastPosition - FirstPosition + 1)
    Dim As Integer Position, WordEnd
    Dim As String TagText, TagUpper
    If TodoFindDirective(CommentText, Position, WordEnd, TagText, TagUpper) <> 0 Then
        ' A later directive owns its own issue reference. A marker from another
        ' category still closes this association, even when it is not reported.
        TodoReportMissingLink FilePath, PendingLine, PendingColumn
        If TagUpper = "HACK" OrElse TodoSameLineIssue(CommentText, WordEnd) <> 0 Then Exit Sub
        PendingLine = LineNumber
        PendingColumn = TodoPhysicalColumn(SourceLine, FirstPosition + Position - 1, ColumnBytePosition, PhysicalColumn)
    ElseIf PendingLine > 0 AndAlso TodoOwnLineIssue(CommentText) <> 0 Then
        PendingLine = 0
    End If
End Sub

Function TodoWhitespaceOnly(ByRef SourceLine As String, ByVal FirstPosition As Integer, ByVal LastPosition As Integer) As Integer
    Dim As Integer ByteLength
    Do While FirstPosition <= LastPosition
        ByteLength = TodoWhitespaceLength(SourceLine, FirstPosition)
        If ByteLength = 0 Then Return 0
        FirstPosition += ByteLength
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded source view and shared comment lexer
' -------------------------------------------------------------------------

Sub RunTodoCommentChecks(ByRef FilePath As String)
    If TodoCommentRulesEnabled() = 0 Then Exit Sub
    Dim As Integer CacheIndex = SourceCacheLoad(FilePath) - 1
    Dim As Integer LineCount, BlockDepth, OptionEscapeActive, KnownNoEscape
    Dim As Integer Position, LastPosition, FirstPosition, FirstTag, ColumnBytePosition, PhysicalColumn
    Dim As Integer RawLastPosition, GapFirstPosition, CheckLinks, PendingLine, PendingColumn
    Dim As String SourceLine, MaskedLine, CommentTags
    If CacheIndex < 0 Then
        RecordAnalysisFailure "fb-linter: TODO source view unavailable for " + FilePath: Exit Sub
    End If
    With SourceCacheFiles(CacheIndex)
        LineCount = .LineCount
        If .FirstUnicodeLineIndex >= 0 Then LineCount = .UnicodeLineCount
        If Len(.UnicodeError) > 0 OrElse (.HasWideEncoding <> 0 AndAlso .FirstUnicodeLineIndex < 0) OrElse _
           .RawByteLength > SOURCE_UNICODE_MAX_BYTES OrElse LineCount > SOURCE_UNICODE_MAX_LINES OrElse _
           (.HasWideEncoding = 0 AndAlso .HasNulBytes <> 0) Then
            RecordAnalysisFailure "fb-linter: invalid or oversized TODO source view for " + FilePath: Exit Sub
        End If
    End With
    KnownNoEscape = (FblintSemanticAuthoritative <> 0 AndAlso ConstantExpressionDialect = "fb")
    ' Validate every boundary before publication. An ambiguous literal or a
    ' legacy keyword-table change must not leave a partly trusted result.
    For LineNumber As Integer = 1 To LineCount
        SourceLine = TodoSourceLine(CacheIndex, LineNumber)
        If InStr(SourceLine, Chr(0)) > 0 OrElse _
           SourceMaskLine(SourceLine, BlockDepth, OptionEscapeActive, MaskedLine, 0, KnownNoEscape) = 0 OrElse _
           StartsWithText(Trim(MaskedLine), "OPTION NOKEYWORD") Then
            RecordAnalysisFailure "fb-linter: TODO comment boundaries unavailable for " + FilePath: Exit Sub
        End If
    Next LineNumber
    If BlockDepth <> 0 Then
        RecordAnalysisFailure "fb-linter: unterminated TODO block comment in " + FilePath: Exit Sub
    End If
    BlockDepth = 0: OptionEscapeActive = 0
    CheckLinks = RuleIsEnabled("FBL-DOC-TODO-007", "documentation")
    For LineNumber As Integer = 1 To LineCount
        SourceLine = TodoSourceLine(CacheIndex, LineNumber)
        If SourceMaskLine(SourceLine, BlockDepth, OptionEscapeActive, MaskedLine, 0, KnownNoEscape, @CommentTags) = 0 Then Exit Sub
        ' Fragments are visited in physical order. Carry the UTF-16 cursor so
        ' many inline blocks still require only one column scan per line.
        ColumnBytePosition = 1: PhysicalColumn = 1
        Position = 1: GapFirstPosition = 1
        Do While Position <= Len(CommentTags)
            FirstTag = Asc(CommentTags, Position)
            If FirstTag = 0 Then Position += 1: Continue Do
            FirstPosition = Position
            LastPosition = Position
            Do While LastPosition < Len(CommentTags)
                If Asc(CommentTags, LastPosition) = SOURCE_COMMENT_BLOCK_LAST OrElse _
                   Asc(CommentTags, LastPosition + 1) = 0 Then Exit Do
                LastPosition += 1
            Loop
            RawLastPosition = LastPosition
            If CheckLinks <> 0 AndAlso PendingLine > 0 AndAlso _
               TodoWhitespaceOnly(SourceLine, GapFirstPosition, Position - 1) = 0 Then _
                TodoReportMissingLink FilePath, PendingLine, PendingColumn
            If FirstTag = SOURCE_COMMENT_BLOCK_FIRST Then FirstPosition += 2
            If FirstTag = SOURCE_COMMENT_LINE_FIRST Then
                If Mid(SourceLine, FirstPosition, 1) = "'" Then
                    FirstPosition += 1
                Else
                    FirstPosition += 3
                    ' Native REM: is the colon-separated comment spelling.
                    If Mid(SourceLine, FirstPosition, 1) = ":" Then FirstPosition += 1
                End If
            End If
            If Asc(CommentTags, LastPosition) = SOURCE_COMMENT_BLOCK_LAST Then LastPosition -= 2
            If FirstPosition <= LastPosition Then
                TodoCheckComment FilePath, LineNumber, SourceLine, FirstPosition, LastPosition, ColumnBytePosition, PhysicalColumn
                If CheckLinks <> 0 Then TodoAssociateComment FilePath, LineNumber, SourceLine, _
                    FirstPosition, LastPosition, ColumnBytePosition, PhysicalColumn, PendingLine, PendingColumn
            End If
            ' Raw bounds include closing delimiters. Only intervening physical
            ' whitespace preserves association; masked strings/code do not.
            Position = RawLastPosition + 1: GapFirstPosition = Position
        Loop
        If CheckLinks <> 0 AndAlso PendingLine > 0 AndAlso _
           TodoWhitespaceOnly(SourceLine, GapFirstPosition, Len(SourceLine)) = 0 Then _
            TodoReportMissingLink FilePath, PendingLine, PendingColumn
    Next LineNumber
    If CheckLinks <> 0 Then TodoReportMissingLink FilePath, PendingLine, PendingColumn
End Sub

#EndIf
' end of fb_linter_todo_comments.bi
