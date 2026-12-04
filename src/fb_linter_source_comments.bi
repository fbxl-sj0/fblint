' Project: fb-linter physical source comment policies
' File: fb_linter_source_comments.bi
' Purpose: Check independently selected comment markers and inline spacing.
' Responsibilities: Shared native comment boundaries, decoded sites and staged findings.
' This file intentionally does NOT expand macros, change comments or enforce prose style.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SOURCE_COMMENTS_BI
#Define FB_LINTER_SOURCE_COMMENTS_BI

Type SourceCommentSpacingSite
    ColumnNumber As Integer
    BeforeMarker As Integer
    AfterMarker As Integer
    RemMarker As Integer
End Type

Function SourceCommentUtf16Column(ByRef SourceLine As String, ByVal MarkerByte As Integer, _
    ByVal DeclaredUtf8 As Integer) As Integer
    Dim As Integer Position = 1, ByteLength, ColumnNumber = 1
    Dim As UInteger CodePoint
    Do While Position < MarkerByte
        If SourceLengthReadScalar(SourceLine, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then Return 0
        Position += ByteLength
        ColumnNumber += IIf(CodePoint > &HFFFF AndAlso CodePoint <= &H10FFFF, 2, 1)
    Loop
    If Position <> MarkerByte Then Return 0
    Return ColumnNumber
End Function

' A lexical policy cannot follow a changed keyword table. Inspect consecutive
' words outside comments/literals, retaining OPTION only across an actual
' trailing continuation marker. This also catches colon-separated directives
' without mistaking quoted prose for a change to REM's meaning.
Function SourceCommentKeywordTableUnchanged(ByRef MaskText As String, _
    ByRef OptionPending As Integer, ByRef OptionSeen As Integer, ByVal CheckMode As Integer) As Integer
    Dim As Integer Position = 1
    Dim As Integer WordEnd
    Dim As String Ch, WordText
    Do While Position <= Len(MaskText)
        Ch = Mid(MaskText, Position, 1)
        If Ch = " " OrElse Ch = Chr(9) OrElse Ch = Chr(12) Then Position += 1: Continue Do
        If ParserIsIdentStart(Ch) Then
            WordEnd = Position + 1
            Do While WordEnd <= Len(MaskText)
                If ParserIsIdentChar(Mid(MaskText, WordEnd, 1)) = 0 Then Exit Do
                WordEnd += 1
            Loop
            WordText = Mid(MaskText, Position, WordEnd - Position)
            If WordText = "_" AndAlso Position > 1 AndAlso _
               Len(Trim(Mid(MaskText, WordEnd), Any Chr(9, 12, 32))) = 0 Then
                Ch = Mid(MaskText, Position - 1, 1)
                If Ch = " " OrElse Ch = Chr(9) OrElse Ch = Chr(12) Then Return -1
            End If
            If OptionPending AndAlso WordText = "NOKEYWORD" Then Return 0
            If OptionPending AndAlso CheckMode Then
                ' A macro can supply NOKEYWORD in place of a written mode.
                ' Unknown mode spellings do not prove a stable keyword table.
                Select Case WordText
                Case "BYVAL", "DYNAMIC", "STATIC", "GOSUB", "EXPLICIT", "PRIVATE", "ESCAPE", "BASE", "NOGOSUB"
                Case Else: Return 0
                End Select
            End If
            OptionPending = (WordText = "OPTION")
            If OptionPending Then OptionSeen = -1
            Position = WordEnd
        Else
            OptionPending = 0: Position += 1
        End If
    Loop
    OptionPending = 0
    Return -1
End Function

' OPTION's committed receipt says whether the parser took its BASE route.
' Other routes can remove keywords. An expansion evaluated while that parser
' statement was open, or a generated opening token, makes its mode uncertain.
' Do not infer the committed route from replacement text or a missing binding.
Function SourceCommentNativeKeywordState(ByRef WorkLeft As LongInt) As Integer
    Const OptionPrefix As String = "option-statement-"
    Dim As LongInt RowIndex = Schema27First("OPT")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "language-default" AndAlso _
           Left(KeyText, Len(OptionPrefix)) = OptionPrefix AndAlso Schema27Value(RowIndex, 4) = "0" Then
            Dim As String IdentityText = Mid(KeyText, Len(OptionPrefix) + 1)
            Dim As LongInt StatementRow = Schema27Find("ST", IdentityText)
            Dim As LongInt EndingRow = Schema27Find("STE", IdentityText)
            If StatementRow = 0 OrElse EndingRow <= StatementRow OrElse _
               Schema27Find("MR", "statement", IdentityText, "start") > 0 Then Return 0
            Dim As LongInt MacroRow = Schema27First("MI")
            Do While MacroRow > 0 AndAlso MacroRow < EndingRow
                WorkLeft -= 1
                If WorkLeft < 0 OrElse MacroRow > StatementRow Then Return 0
                MacroRow = Schema27Rows(MacroRow).NextTag
            Loop
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunSourceCommentSpacingChecks(ByRef FilePath As String, ByVal CacheIndex As Integer)
    If SelectedRuleCount = 0 Then Exit Sub
    Dim As Integer BeforeEnabled = RuleIsEnabled("FBL-FMT-013", "format")
    Dim As Integer AfterEnabled = RuleIsEnabled("FBL-FMT-014", "format")
    Dim As Integer RemEnabled = RuleIsEnabled("FBL-DOC-REM-001", "documentation")
    If BeforeEnabled = 0 AndAlso AfterEnabled = 0 AndAlso RemEnabled = 0 Then Exit Sub
    Dim As Integer FirstLineIndex, LineCount, WideSource
    If SourceBudgetReadView(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource) = 0 OrElse LineCount = 0 Then Exit Sub
    Dim As Integer DeclaredUtf8 = SourceCacheFiles(CacheIndex).HasUnicodeBom
    Dim As Integer BlockDepth, EscapeActive, KnownNoEscape, OptionPending, OptionSeen, MacroSource
    Dim As LongInt WorkLeft = 134217728 ' Source validation and masking, at most 128 MiB.
    If FblintSemanticAuthoritative Then
        KnownNoEscape = Schema27CompilerUsesModernFb(WorkLeft)
        If Schema27FactsComplete = 0 Then KnownNoEscape = (ConstantExpressionDialect = "fb")
    End If
    If RemEnabled AndAlso Schema27FactsComplete AndAlso SourceCommentNativeKeywordState(WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: expanded OPTION keyword state unavailable for " + FilePath: Exit Sub
    End If
    Dim As SourceCommentSpacingSite Sites(Any)
    ReDim Sites(0 To LineCount - 1)
    For LineIndex As Integer = 0 To LineCount - 1
        Dim As String SourceLine, MaskText, Tags, TrimmedText
        If WideSource Then
            SourceLine = SourceCacheUnicodeLines(FirstLineIndex + LineIndex)
        Else
            SourceLine = SourceCacheLines(FirstLineIndex + LineIndex)
            If LineIndex = 0 AndAlso Left(SourceLine, 3) = Chr(&HEF, &HBB, &HBF) Then SourceLine = Mid(SourceLine, 4)
        End If
        Dim As Integer CharacterCount
        WorkLeft -= CLngInt(Len(SourceLine)) * 3
        ' A physical legacy OPTION ESCAPE may belong to an inactive branch.
        ' For marker preference, ordinary literal boundaries must agree in
        ' both modes unless the compiler proves modern fb. Explicit !/$
        ' literals retain their own known mode; spacing-only behavior stays.
        If RemEnabled Then EscapeActive = 0
        If WorkLeft < 0 OrElse InStr(SourceLine, Chr(0)) OrElse _
           SourceLengthTrim(SourceLine, -1, DeclaredUtf8, TrimmedText, CharacterCount) = 0 OrElse _
           SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, KnownNoEscape, @Tags) = 0 Then
            RecordAnalysisFailure "fb-linter: inline comment boundaries or source budget unavailable for " + FilePath: Exit Sub
        End If
        ' OPTION NOKEYWORD can make REM an ordinary legacy identifier. Do
        ' not retain earlier findings when the shared keyword table changes.
        If SourceCommentKeywordTableUnchanged(MaskText, OptionPending, OptionSeen, RemEnabled) = 0 Then
            RecordAnalysisFailure "fb-linter: comment keyword boundaries unavailable for " + FilePath: Exit Sub
        End If
        If StartsWithText(Trim(MaskText), "#DEFINE") OrElse _
           StartsWithText(Trim(MaskText), "#MACRO") Then MacroSource = -1
        If RemEnabled AndAlso (StartsWithText(Trim(MaskText), "#CMDLINE") OrElse _
           (KnownNoEscape = 0 AndAlso StartsWithText(Trim(MaskText), "#INCLUDE"))) Then
            ' Legacy headers may remove REM before the next source line.
            ' No keyword-table timeline is exported for a lexical-only view.
            RecordAnalysisFailure "fb-linter: indirect REM keyword state unavailable for " + FilePath: Exit Sub
        End If
        ' cAsmCode stops at the same native apostrophe/REM tokens. These are
        ' physical comment presentation policies, so assembly and macro-body
        ' comments use the same boundaries without inventing live ASM scope.
        Dim As Integer MarkerByte = InStr(Tags, Chr(SOURCE_COMMENT_LINE_FIRST))
        If MarkerByte = 0 Then Continue For
        ' The shared lexer has already distinguished a whole REM token
        ' from typed identifiers, strings and nested block-comment prose.
        ' Marker preference applies to standalone comments as well; the
        ' independent spacing conventions still require preceding code.
        With Sites(LineIndex)
            .RemMarker = (UCase(Mid(SourceLine, MarkerByte, 3)) = "REM")
            If RemEnabled AndAlso .RemMarker Then
                .ColumnNumber = SourceCommentUtf16Column(SourceLine, MarkerByte, DeclaredUtf8)
                If .ColumnNumber = 0 Then RecordAnalysisFailure "fb-linter: REM comment coordinate unavailable for " + FilePath: Exit Sub
            End If
        End With
        If Len(Trim(Left(MaskText, MarkerByte - 1), Any Chr(9, 12, 32))) = 0 Then Continue For
        Dim As Integer GapStart = MarkerByte
        Do While GapStart > 1
            Dim As String Ch = Mid(SourceLine, GapStart - 1, 1)
            If Ch <> " " AndAlso Ch <> Chr(9) AndAlso Ch <> Chr(12) Then Exit Do
            GapStart -= 1
        Loop
        With Sites(LineIndex)
            .ColumnNumber = SourceCommentUtf16Column(SourceLine, MarkerByte, DeclaredUtf8)
            If .ColumnNumber = 0 Then RecordAnalysisFailure "fb-linter: inline comment coordinate unavailable for " + FilePath: Exit Sub
            .BeforeMarker = (MarkerByte - GapStart < 2)
            Dim As Integer BodyByte = MarkerByte + 3
            If Mid(SourceLine, MarkerByte, 1) = "'" Then
                BodyByte = MarkerByte + 1
                ' Repeated apostrophes are established native documentation
                ' markers, not Python multiple-hash comments to rewrite.
                Do While Mid(SourceLine, BodyByte, 1) = "'": BodyByte += 1: Loop
            End If
            If BodyByte <= Len(SourceLine) Then
                .AfterMarker = (Mid(SourceLine, BodyByte, 1) <> " ")
                If .AfterMarker = 0 AndAlso BodyByte < Len(SourceLine) Then
                    Dim As UInteger CodePoint
                    Dim As Integer ByteLength
                    If SourceLengthReadScalar(SourceLine, BodyByte + 1, DeclaredUtf8, CodePoint, ByteLength) = 0 Then
                        RecordAnalysisFailure "fb-linter: inline comment text encoding unavailable for " + FilePath: Exit Sub
                    End If
                    .AfterMarker = SourceEndingWhitespaceCodePoint(CodePoint)
                End If
            End If
        End With
    Next LineIndex
    If BlockDepth <> 0 Then
        RecordAnalysisFailure "fb-linter: unterminated source comment in " + FilePath: Exit Sub
    End If
    If RemEnabled AndAlso OptionSeen AndAlso MacroSource AndAlso Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: macro OPTION keyword state unavailable for " + FilePath: Exit Sub
    End If
    ' Every declared source line and comment boundary is checked before any
    ' publication. A late bad encoding cannot leave an early partial result.
    For LineIndex As Integer = 0 To LineCount - 1
        With Sites(LineIndex)
            If RemEnabled AndAlso .RemMarker Then AddFinding FilePath, LineIndex + 1, .ColumnNumber, _
                "FBL-DOC-REM-001", SEVERITY_WARNING, "documentation", "Selected comment-marker convention prefers apostrophe comments; REM remains supported FreeBASIC syntax."
            If BeforeEnabled AndAlso .BeforeMarker Then AddFinding FilePath, LineIndex + 1, .ColumnNumber, _
                "FBL-FMT-013", SEVERITY_WARNING, "format", "Separate an inline line comment from preceding code by at least two whitespace characters."
            If AfterEnabled AndAlso .AfterMarker Then AddFinding FilePath, LineIndex + 1, .ColumnNumber, _
                "FBL-FMT-014", SEVERITY_WARNING, "format", "Start inline comment text with one space after the apostrophe or REM marker."
        End With
    Next LineIndex
End Sub

#EndIf
' end of fb_linter_source_comments.bi
