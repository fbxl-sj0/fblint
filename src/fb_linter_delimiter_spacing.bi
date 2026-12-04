' Project: fb-linter physical source formatting
' File: fb_linter_delimiter_spacing.bi
' Purpose: Check independently selected native delimiter and punctuation spacing.
' Responsibilities: Shared lexical boundaries, bounded sites and decoded columns.
' This file intentionally does NOT distinguish calls from arrays or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DELIMITER_SPACING_BI
#Define FB_LINTER_DELIMITER_SPACING_BI

Const DELIMITER_SPACING_SITE_LIMIT As Integer = 524288 ' Bound retained advice to about 12 MiB.

Enum DelimiterSpacingKind
    DELIMITER_SPACING_AFTER_OPEN
    DELIMITER_SPACING_BEFORE_CLOSE
    DELIMITER_SPACING_BEFORE_PUNCTUATION
    DELIMITER_SPACING_MULTIPLE_AFTER_COMMA
    DELIMITER_SPACING_TAB_AFTER_COMMA
    DELIMITER_SPACING_MISSING_AFTER_PUNCTUATION
End Enum

' Native ASM ranges use the shared verified byte reader defined later in the
' containing application. Keeping that owner separate avoids an ASM parser here.
Declare Function PunctuationAssemblyMasks(ByRef FilePath As String, ByVal CacheIndex As Integer, _
    ByVal FirstLineIndex As Integer, ByVal LineCount As Integer, ByVal WideSource As Integer, _
    Masks() As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

Type DelimiterSpacingSite
    LineNumber As Integer
    ColumnNumber As Integer
    Kind As DelimiterSpacingKind
End Type

Function DelimiterSpacingRemember(ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByVal Kind As DelimiterSpacingKind, Sites() As DelimiterSpacingSite, ByRef SiteCount As Integer) As Integer
    Dim As Integer Capacity = 0
    If LineNumber <= 0 OrElse ColumnNumber <= 0 OrElse SiteCount < 0 OrElse _
       SiteCount >= DELIMITER_SPACING_SITE_LIMIT Then Return 0
    If SiteCount > UBound(Sites) Then
        Capacity = (UBound(Sites) + 1) * 2
        If Capacity > DELIMITER_SPACING_SITE_LIMIT Then Capacity = DELIMITER_SPACING_SITE_LIMIT
        ReDim Preserve Sites(0 To Capacity - 1)
    End If
    With Sites(SiteCount)
        .LineNumber = LineNumber: .ColumnNumber = ColumnNumber: .Kind = Kind
    End With
    SiteCount += 1
    Return -1
End Function

Function DelimiterSpacingLine(ByRef SourceLine As String, ByRef MaskText As String, _
    ByVal LineNumber As Integer, ByVal DeclaredUtf8 As Integer, ByVal OpeningEnabled As Integer, _
    ByVal ClosingEnabled As Integer, ByVal PunctuationEnabled As Integer, _
    ByVal MultipleEnabled As Integer, ByVal TabEnabled As Integer, _
    ByVal MissingEnabled As Integer, ByRef AssemblyMask As String, _
    Sites() As DelimiterSpacingSite, ByRef SiteCount As Integer, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As Integer Position = 1
    Dim As Integer ColumnNumber = 1
    Dim As Integer GapColumn
    Dim As String PreviousToken
    Do While Position <= Len(SourceLine)
        Dim As UInteger CodePoint
        Dim As Integer ByteLength
        WorkLeft -= 1
        If WorkLeft < 0 OrElse SourceLengthReadScalar(SourceLine, Position, DeclaredUtf8, CodePoint, ByteLength) = 0 Then Return 0
        Dim As String TokenText = Mid(MaskText, Position, 1)
        If MissingEnabled AndAlso (TokenText = "," OrElse TokenText = ";" OrElse TokenText = ":") AndAlso _
           Position < Len(SourceLine) AndAlso Mid(AssemblyMask, Position, 1) <> "X" Then
            Dim As String FollowingToken = Mid(MaskText, Position + 1, 1)
            ' Native omitted arguments, empty PRINT items and consecutive
            ' statement separators do not introduce another operand. A literal
            ' start remains '?' in the shared mask, not comment padding.
            If FollowingToken <> " " AndAlso FollowingToken <> Chr(9) AndAlso _
               FollowingToken <> "," AndAlso FollowingToken <> ";" AndAlso FollowingToken <> ":" AndAlso _
               (TokenText <> "," OrElse (FollowingToken <> ")" AndAlso FollowingToken <> "]")) Then
                If DelimiterSpacingRemember(LineNumber, ColumnNumber, DELIMITER_SPACING_MISSING_AFTER_PUNCTUATION, Sites(), SiteCount) = 0 Then Return 0
            End If
        End If
        If CodePoint = 32 OrElse CodePoint = 9 Then
            If GapColumn = 0 Then GapColumn = ColumnNumber
        Else
            If ClosingEnabled AndAlso (TokenText = ")" OrElse TokenText = "]" OrElse TokenText = "}") AndAlso _
               GapColumn > 0 AndAlso Len(PreviousToken) > 0 AndAlso PreviousToken <> "," Then
                If DelimiterSpacingRemember(LineNumber, GapColumn, DELIMITER_SPACING_BEFORE_CLOSE, Sites(), SiteCount) = 0 Then Return 0
            End If
            If PunctuationEnabled AndAlso (TokenText = "," OrElse TokenText = ";" OrElse TokenText = ":") AndAlso _
               GapColumn > 0 AndAlso Len(PreviousToken) > 0 AndAlso PreviousToken <> "," Then
                If DelimiterSpacingRemember(LineNumber, GapColumn, DELIMITER_SPACING_BEFORE_PUNCTUATION, Sites(), SiteCount) = 0 Then Return 0
            End If
            GapColumn = 0
        End If
        Dim As Integer OpeningToken = (TokenText = "(" OrElse TokenText = "[" OrElse TokenText = "{")
        If (OpeningEnabled AndAlso OpeningToken) OrElse _
           ((MultipleEnabled OrElse TabEnabled) AndAlso TokenText = ",") Then
            Dim As Integer NextByte = Position + 1
            Dim As Integer HasTab = 0
            Do While NextByte <= Len(SourceLine)
                Dim As String Ch = Mid(SourceLine, NextByte, 1)
                If Ch <> " " AndAlso Ch <> Chr(9) Then Exit Do
                If Ch = Chr(9) Then HasTab = -1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                NextByte += 1
            Loop
            ' Padding before a native comment or discarded continuation tail
            ' belongs to that boundary, not the comma's code-token gap. Mixed
            ' space/tab gaps have the tab classification only, like Ruff.
            If OpeningToken Then
                If NextByte > Position + 1 AndAlso NextByte <= Len(SourceLine) AndAlso _
                   Mid(MaskText, NextByte, 1) <> " " Then
                    If DelimiterSpacingRemember(LineNumber, ColumnNumber + 1, DELIMITER_SPACING_AFTER_OPEN, Sites(), SiteCount) = 0 Then Return 0
                End If
            ElseIf NextByte > Len(SourceLine) OrElse Mid(MaskText, NextByte, 1) <> " " Then
                If HasTab AndAlso TabEnabled Then
                    If DelimiterSpacingRemember(LineNumber, ColumnNumber + 1, DELIMITER_SPACING_TAB_AFTER_COMMA, Sites(), SiteCount) = 0 Then Return 0
                ElseIf HasTab = 0 AndAlso MultipleEnabled AndAlso NextByte - Position > 2 Then
                    If DelimiterSpacingRemember(LineNumber, ColumnNumber + 1, DELIMITER_SPACING_MULTIPLE_AFTER_COMMA, Sites(), SiteCount) = 0 Then Return 0
                End If
            End If
        End If
        If TokenText <> " " AndAlso TokenText <> Chr(9) Then PreviousToken = TokenText
        ColumnNumber += IIf(CodePoint > &HFFFF AndAlso CodePoint <= &H10FFFF, 2, 1)
        Position += ByteLength
    Loop
    Return -1
End Function

' This is an uncertainty barrier, not a claim that a word is a DATA/ASM statement.
' The shared mask has removed comments/literals; native suffixes distinguish
' typed identifiers. Unknown QB/raw DATA roles need owned literal ranges.
Function DelimiterSpacingHasKeyword(ByRef SourceLine As String, ByRef MaskText As String, ByRef KeywordText As String) As Integer
    Dim As Integer Position = 1
    Do While Position <= Len(MaskText)
        If ParserIsIdentStart(Mid(MaskText, Position, 1)) = 0 Then Position += 1: Continue Do
        Dim As Integer WordEnd = Position + 1
        Do While WordEnd <= Len(MaskText)
            If ParserIsIdentChar(Mid(MaskText, WordEnd, 1)) = 0 Then Exit Do
            WordEnd += 1
        Loop
        If Mid(MaskText, Position, WordEnd - Position) = KeywordText Then
            Select Case Mid(SourceLine, WordEnd, 1)
            Case "%", "&", "!", "$"
            Case "#"
                If Mid(SourceLine, WordEnd + 1, 1) = "#" Then Return -1
            Case Else: Return -1
            End Select
        End If
        Position = WordEnd
    Loop
    Return 0
End Function

Sub RunDelimiterSpacingChecks(ByRef FilePath As String, ByVal CacheIndex As Integer)
    If SelectedRuleCount = 0 Then Exit Sub
    Dim As Integer OpeningEnabled = RuleIsEnabled("FBL-FMT-016", "format")
    Dim As Integer ClosingEnabled = RuleIsEnabled("FBL-FMT-017", "format")
    Dim As Integer PunctuationEnabled = RuleIsEnabled("FBL-FMT-018", "format")
    Dim As Integer MultipleEnabled = RuleIsEnabled("FBL-FMT-019", "format")
    Dim As Integer TabEnabled = RuleIsEnabled("FBL-FMT-020", "format")
    Dim As Integer MissingEnabled = RuleIsEnabled("FBL-FMT-021", "format")
    If OpeningEnabled = 0 AndAlso ClosingEnabled = 0 AndAlso PunctuationEnabled = 0 AndAlso _
       MultipleEnabled = 0 AndAlso TabEnabled = 0 AndAlso MissingEnabled = 0 Then Exit Sub
    Dim As Integer FirstLineIndex, LineCount, WideSource
    If SourceBudgetReadView(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource) = 0 OrElse LineCount = 0 Then Exit Sub
    Dim As Integer DeclaredUtf8 = SourceCacheFiles(CacheIndex).HasUnicodeBom
    Dim As LongInt WorkLeft = 134217728 ' At most 128 MiB of validation and lexical work.
    Dim As Integer KnownNoEscape, KnownExpressionData
    Dim As Integer RawDataSensitive = (OpeningEnabled OrElse ClosingEnabled OrElse PunctuationEnabled OrElse MissingEnabled)
    If FblintSemanticAuthoritative Then
        KnownNoEscape = Schema27CompilerUsesModernFb(WorkLeft)
        If RawDataSensitive Then KnownExpressionData = Schema27CompilerUsesExpressionData(WorkLeft)
    End If
    If Schema27FactsComplete AndAlso SourceCommentNativeKeywordState(WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: delimiter keyword state unavailable for " + FilePath: Exit Sub
    End If
    Dim As Integer BlockDepth, EscapeActive, OptionPending, OptionSeen, MacroSource, PreprocessorContinuation
    Dim As String AssemblyMasks(Any), AssemblyFailure
    ReDim AssemblyMasks(0 To LineCount - 1)
    If MissingEnabled Then
        If PunctuationAssemblyMasks(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource, _
           AssemblyMasks(), WorkLeft, AssemblyFailure) = 0 Then
            RecordAnalysisFailure "fb-linter: punctuation assembly " + AssemblyFailure + " for " + FilePath: Exit Sub
        End If
    End If
    Dim As DelimiterSpacingSite Sites(Any)
    ReDim Sites(0 To 255)
    Dim As Integer SiteCount
    For LineIndex As Integer = 0 To LineCount - 1
        Dim As String SourceLine, MaskText, TrimmedText
        If WideSource Then
            SourceLine = SourceCacheUnicodeLines(FirstLineIndex + LineIndex)
        Else
            SourceLine = SourceCacheLines(FirstLineIndex + LineIndex)
            If LineIndex = 0 AndAlso Left(SourceLine, 3) = Chr(&HEF, &HBB, &HBF) Then SourceLine = Mid(SourceLine, 4)
        End If
        Dim As Integer CharacterCount, ContinuationByte
        WorkLeft -= CLngInt(Len(SourceLine)) * 3
        ' Written legacy OPTION state may be inactive or changed by a header.
        ' Ordinary boundaries must agree in both modes unless native facts
        ' prove modern fb. Explicit !/$ literals always retain their mode.
        EscapeActive = 0
        If WorkLeft < 0 OrElse InStr(SourceLine, Chr(0)) OrElse _
           SourceLengthTrim(SourceLine, -1, DeclaredUtf8, TrimmedText, CharacterCount) = 0 OrElse _
           SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, KnownNoEscape, 0, -1, -1, @ContinuationByte) = 0 Then
            RecordAnalysisFailure "fb-linter: delimiter source boundaries unavailable for " + FilePath: Exit Sub
        End If
        Dim As String KeywordMask = MaskText
        If ContinuationByte > 0 Then Mid(KeywordMask, ContinuationByte, 1) = "_"
        If SourceCommentKeywordTableUnchanged(KeywordMask, OptionPending, OptionSeen, -1) = 0 Then
            RecordAnalysisFailure "fb-linter: delimiter keyword boundaries unavailable for " + FilePath: Exit Sub
        End If
        TrimmedText = LTrim(MaskText, Any Chr(9, 32))
        If StartsWithText(TrimmedText, "#DEFINE") OrElse StartsWithText(TrimmedText, "#MACRO") Then MacroSource = -1
        If StartsWithText(TrimmedText, "#CMDLINE") OrElse (KnownNoEscape = 0 AndAlso StartsWithText(TrimmedText, "#INCLUDE")) Then
            RecordAnalysisFailure "fb-linter: indirect delimiter keyword state unavailable for " + FilePath: Exit Sub
        End If
        ' Directive argument grammar has its own no-continuation identifier
        ' modes. It is not ordinary FreeBASIC delimiter presentation. Written
        ' multiline macro bodies are code; directive headers and continued
        ' directive arguments are excluded rather than partially reparsed.
        If PreprocessorContinuation OrElse Left(TrimmedText, 1) = "#" Then
            PreprocessorContinuation = (ContinuationByte > 0)
            Continue For
        End If
        If RawDataSensitive AndAlso KnownExpressionData = 0 Then
            WorkLeft -= Len(MaskText)
            If WorkLeft < 0 OrElse DelimiterSpacingHasKeyword(SourceLine, MaskText, "DATA") Then
                RecordAnalysisFailure "fb-linter: raw DATA literal boundaries unavailable for " + FilePath: Exit Sub
            End If
        End If
        If MissingEnabled Then
            ' Inactive or compilerless ASM has no accepted block range. A bare
            ' keyword outside an owned range is an uncertainty barrier only.
            Dim As String NonAssemblyMask = MaskText
            For ByteIndex As Integer = 1 To Len(AssemblyMasks(LineIndex))
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                If Mid(AssemblyMasks(LineIndex), ByteIndex, 1) = "X" Then Mid(NonAssemblyMask, ByteIndex, 1) = " "
            Next ByteIndex
            If WorkLeft < 0 OrElse DelimiterSpacingHasKeyword(SourceLine, NonAssemblyMask, "ASM") Then
                RecordAnalysisFailure "fb-linter: unowned punctuation assembly boundaries for " + FilePath: Exit Sub
            End If
        End If
        If DelimiterSpacingLine(SourceLine, MaskText, LineIndex + 1, DeclaredUtf8, _
           OpeningEnabled, ClosingEnabled, PunctuationEnabled, MultipleEnabled, TabEnabled, MissingEnabled, AssemblyMasks(LineIndex), _
           Sites(), SiteCount, WorkLeft) = 0 Then
            RecordAnalysisFailure "fb-linter: delimiter source or site budget unavailable for " + FilePath: Exit Sub
        End If
    Next LineIndex
    If BlockDepth <> 0 OrElse (OptionSeen AndAlso MacroSource AndAlso Schema27FactsComplete = 0) Then
        RecordAnalysisFailure "fb-linter: incomplete delimiter lexical state in " + FilePath: Exit Sub
    End If
    ' A QB/unknown dialect macro can manufacture the opening DATA keyword.
    ' Do not infer that parser mode from replacement text or missing bindings.
    If RawDataSensitive AndAlso KnownExpressionData = 0 AndAlso MacroSource Then
        RecordAnalysisFailure "fb-linter: indirect raw DATA literal boundaries unavailable for " + FilePath: Exit Sub
    End If
    ' Retain no early advice after a malformed late line. These policies are
    ' advisory and share the normal physical-site suppression consumer.
    For SiteIndex As Integer = 0 To SiteCount - 1
        With Sites(SiteIndex)
            Select Case .Kind
            Case DELIMITER_SPACING_AFTER_OPEN
                AddFinding FilePath, .LineNumber, .ColumnNumber, "FBL-FMT-016", SEVERITY_WARNING, "format", _
                    "Omit horizontal whitespace immediately after an opening parenthesis, index bracket or initializer brace."
            Case DELIMITER_SPACING_BEFORE_CLOSE
                AddFinding FilePath, .LineNumber, .ColumnNumber, "FBL-FMT-017", SEVERITY_WARNING, "format", _
                    "Omit horizontal whitespace immediately before a closing parenthesis, index bracket or initializer brace."
            Case DELIMITER_SPACING_BEFORE_PUNCTUATION
                AddFinding FilePath, .LineNumber, .ColumnNumber, "FBL-FMT-018", SEVERITY_WARNING, "format", _
                    "Omit horizontal whitespace immediately before a comma, semicolon or colon, except after a preceding comma."
            Case DELIMITER_SPACING_MULTIPLE_AFTER_COMMA
                AddFinding FilePath, .LineNumber, .ColumnNumber, "FBL-FMT-019", SEVERITY_WARNING, "format", _
                    "Use no more than one ASCII space immediately after a comma."
            Case DELIMITER_SPACING_TAB_AFTER_COMMA
                AddFinding FilePath, .LineNumber, .ColumnNumber, "FBL-FMT-020", SEVERITY_WARNING, "format", _
                    "Use spaces instead of tabs immediately after a comma."
            Case DELIMITER_SPACING_MISSING_AFTER_PUNCTUATION
                AddFinding FilePath, .LineNumber, .ColumnNumber, "FBL-FMT-021", SEVERITY_WARNING, "format", _
                    "Separate a comma, semicolon or colon from its following code with whitespace."
            End Select
        End With
    Next SiteIndex
End Sub

#EndIf
' end of fb_linter_delimiter_spacing.bi
