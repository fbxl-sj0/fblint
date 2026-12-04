' Project: fb-linter physical source formatting
' File: fb_linter_blank_lines.bi
' Purpose: Locate excessive blank runs without treating comments as empty code.
' Responsibilities: Decoded physical lines, lexical boundaries and atomic sites.
' This file intentionally does NOT infer block scope, rewrite source or check EOF.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BLANK_LINES_BI
#Define FB_LINTER_BLANK_LINES_BI

Const BLANK_LINES_WORK_LIMIT As LongInt = 134217728 ' At most 128 MiB of lexical work.
Const BLANK_LINES_SITE_LIMIT As Integer = 250000

Type BlankLineSite
    LineNumber As Integer
    ColumnNumber As Integer
    BlankCount As Integer
    AllowedCount As Integer
End Type

Sub RunSourceBlankLineChecks(ByRef FilePath As String, ByVal CacheIndex As Integer)
    If Options.Profile <> "style" AndAlso SelectedRuleCount = 0 Then Exit Sub
    If RuleIsEnabled("FBL010", "format") = 0 Then Exit Sub
    If SelectedRuleCount = 0 AndAlso PathLooksExternalIncludeBinding(FilePath) Then Exit Sub
    Dim As Integer FirstLineIndex, LineCount, WideSource
    If SourceBudgetReadView(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource) = 0 OrElse LineCount = 0 Then Exit Sub
    Dim As Integer DeclaredUtf8 = SourceCacheFiles(CacheIndex).HasUnicodeBom
    Dim As LongInt WorkLeft = BLANK_LINES_WORK_LIMIT
    Dim As Integer KnownNoEscape, KnownExpressionData
    If FblintSemanticAuthoritative Then
        KnownNoEscape = Schema27CompilerUsesModernFb(WorkLeft)
        KnownExpressionData = Schema27CompilerUsesExpressionData(WorkLeft)
    End If
    If Schema27FactsComplete AndAlso SourceCommentNativeKeywordState(WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: blank-line keyword state unavailable for " + FilePath: Exit Sub
    End If

    Dim As BlankLineSite Sites(Any)
    ReDim Sites(0 To 255)
    Dim As Integer SiteCount, BlankCount, BlockDepth, EscapeActive
    Dim As Integer OptionPending, OptionSeen, MacroSource, InContinuation
    For LineIndex As Integer = 0 To LineCount - 1
        Dim As String SourceLine, MaskText, TrimmedText
        If WideSource Then
            SourceLine = SourceCacheUnicodeLines(FirstLineIndex + LineIndex)
        Else
            SourceLine = SourceCacheLines(FirstLineIndex + LineIndex)
            If LineIndex = 0 AndAlso Left(SourceLine, 3) = Chr(&HEF, &HBB, &HBF) Then SourceLine = Mid(SourceLine, 4)
        End If
        Dim As Integer CharacterCount, ContinuationByte, PreviousDepth = BlockDepth
        WorkLeft -= CLngInt(Len(SourceLine)) * 4 + 1
        ' Inactive OPTIONs and textual headers cannot supply a reliable escape
        ' mode. The shared lexer requires agreement unless native facts prove fb.
        EscapeActive = 0
        If WorkLeft < 0 OrElse InStr(SourceLine, Chr(0)) OrElse _
           SourceLengthTrim(SourceLine, -1, DeclaredUtf8, TrimmedText, CharacterCount) = 0 OrElse _
           SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, KnownNoEscape, 0, -1, -1, @ContinuationByte) = 0 Then
            RecordAnalysisFailure "fb-linter: blank-line source boundaries or work budget unavailable for " + FilePath: Exit Sub
        End If
        Dim As String KeywordMask = MaskText
        If ContinuationByte > 0 Then Mid(KeywordMask, ContinuationByte, 1) = "_"
        If SourceCommentKeywordTableUnchanged(KeywordMask, OptionPending, OptionSeen, -1) = 0 Then
            RecordAnalysisFailure "fb-linter: blank-line keyword boundaries unavailable for " + FilePath: Exit Sub
        End If
        TrimmedText = LTrim(MaskText, Any Chr(9, 12, 32))
        If StartsWithText(TrimmedText, "#DEFINE") OrElse StartsWithText(TrimmedText, "#MACRO") Then MacroSource = -1
        If StartsWithText(TrimmedText, "#CMDLINE") OrElse _
           (KnownNoEscape = 0 AndAlso StartsWithText(TrimmedText, "#INCLUDE")) Then
            RecordAnalysisFailure "fb-linter: indirect blank-line lexical state unavailable for " + FilePath: Exit Sub
        End If
        If KnownExpressionData = 0 Then
            WorkLeft -= Len(MaskText)
            If WorkLeft < 0 OrElse DelimiterSpacingHasKeyword(SourceLine, MaskText, "DATA") Then
                RecordAnalysisFailure "fb-linter: raw DATA blank-line boundaries unavailable for " + FilePath: Exit Sub
            End If
        End If

        TrimmedText = Trim(SourceLine, Any Chr(9, 12, 32))
        If Len(TrimmedText) = 0 Then
            ' Block-comment prose and an explicitly continued logical statement
            ' do not create statement-separation gaps. Do not collect EOF here.
            If PreviousDepth = 0 AndAlso InContinuation = 0 Then BlankCount += 1
            Continue For
        End If
        If PreviousDepth = 0 AndAlso InContinuation = 0 AndAlso BlankCount > 0 Then
            Dim As Integer FirstByte = 1
            Do While FirstByte <= Len(SourceLine)
                Dim As String Ch = Mid(SourceLine, FirstByte, 1)
                If Ch <> " " AndAlso Ch <> Chr(9) AndAlso Ch <> Chr(12) Then Exit Do
                FirstByte += 1
            Loop
            ' Like E303, this is presentation indentation, not a claim about
            ' compiler scopes. Unindented FreeBASIC is valid inside a procedure.
            Dim As Integer AllowedCount = IIf(FirstByte = 1, 2, 1)
            If BlankCount > AllowedCount Then
                If SiteCount >= BLANK_LINES_SITE_LIMIT Then
                    RecordAnalysisFailure "fb-linter: blank-line site budget unavailable for " + FilePath: Exit Sub
                End If
                If SiteCount > UBound(Sites) Then
                    Dim As Integer NewCapacity = (UBound(Sites) + 1) * 2
                    If NewCapacity > BLANK_LINES_SITE_LIMIT Then NewCapacity = BLANK_LINES_SITE_LIMIT
                    ReDim Preserve Sites(0 To NewCapacity - 1)
                End If
                With Sites(SiteCount)
                    .LineNumber = LineIndex + 1: .ColumnNumber = FirstByte
                    .BlankCount = BlankCount: .AllowedCount = AllowedCount
                End With
                SiteCount += 1
            End If
        End If
        BlankCount = 0
        ' A standalone comment does not terminate continuation ownership. It
        ' still breaks a physical blank run, just as a nonempty source line does.
        If Len(Trim(MaskText, Any Chr(9, 12, 32))) > 0 OrElse ContinuationByte > 0 Then
            InContinuation = (ContinuationByte > 0)
        End If
    Next LineIndex
    If BlockDepth <> 0 OrElse (OptionSeen AndAlso MacroSource AndAlso Schema27FactsComplete = 0) OrElse _
       (KnownExpressionData = 0 AndAlso MacroSource) Then
        RecordAnalysisFailure "fb-linter: incomplete blank-line lexical state in " + FilePath: Exit Sub
    End If

    ' Publish only after every source boundary has been validated. The normal
    ' finding consumer owns suppressions at the following nonblank source line.
    For SiteIndex As Integer = 0 To SiteCount - 1
        With Sites(SiteIndex)
            AddFinding FilePath, .LineNumber, .ColumnNumber, "FBL010", SEVERITY_WARNING, "format", _
                "Too many consecutive blank lines (" + LTrim(Str(.BlankCount)) + "); allow at most " + _
                LTrim(Str(.AllowedCount)) + " before this line. Indentation is presentation, not block scope."
        End With
    Next SiteIndex
End Sub

#EndIf
' end of fb_linter_blank_lines.bi
