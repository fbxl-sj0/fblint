' Project: fb-linter suppression checks
' File: fb_linter_suppression_checks.bi
' Purpose: Validate owned directives in decoded native line comments.
' Responsibilities: Independent command, selector and syntax proofs; atomic sites.
' This file intentionally does NOT enable file or range suppression behavior.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SUPPRESSION_CHECKS_BI
#Define FB_LINTER_SUPPRESSION_CHECKS_BI

Type SuppressionSyntaxSite
    LineNumber As Integer
    ColumnNumber As Integer
    RuleId As String
    Message As String
End Type

Function SuppressionSyntaxRulesEnabled() As Integer
    If SelectedRuleCount = 0 Then Return 0
    Return RuleIsEnabled("FBL-DOC-SUP-006", "doc-sup") OrElse _
        RuleIsEnabled("FBL-DOC-SUP-007", "doc-sup") OrElse _
        RuleIsEnabled("FBL-DOC-SUP-008", "doc-sup") OrElse _
        RuleIsEnabled("FBL-DOC-SUP-009", "doc-sup")
End Function

' A declared foreign prefix excuses an unknown selector; it does not resolve
' a native identity or suppress a finding. Application still uses the catalog.
Function SuppressionSyntaxExternalCode(ByRef RuleText As String) As Integer
    If SuppressionSyntaxExternalPrefixValid(RuleText) = 0 Then Return 0
    For PrefixIndex As Integer = 0 To ExternalSuppressionPrefixCount - 1
        If StartsWithText(RuleText, ExternalSuppressionPrefixes(PrefixIndex)) Then Return -1
    Next PrefixIndex
    Return 0
End Function

Function SuppressionSyntaxStage(Sites() As SuppressionSyntaxSite, ByRef SiteCount As Integer, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, ByRef RuleId As String, _
    ByRef MessageText As String) As Integer
    If RuleIsEnabled(RuleId, "doc-sup") = 0 Then Return -1
    If SiteCount >= 65536 OrElse ColumnNumber < 1 Then Return 0
    If SiteCount > UBound(Sites) Then ReDim Preserve Sites(0 To (UBound(Sites) + 1) * 2 - 1)
    With Sites(SiteCount)
        .LineNumber = LineNumber: .ColumnNumber = ColumnNumber
        .RuleId = RuleId: .Message = MessageText
    End With
    SiteCount += 1
    Return -1
End Function

Function SuppressionSyntaxFragment(ByRef SourceLine As String, ByVal FirstPosition As Integer, _
    ByVal LastPosition As Integer, ByVal LineNumber As Integer, _
    Sites() As SuppressionSyntaxSite, ByRef SiteCount As Integer) As Integer
    Dim As String CommentText = Mid(SourceLine, FirstPosition, LastPosition - FirstPosition + 1)
    Dim As SuppressionParsedDirective Parsed
    Dim As Integer ParseStatus = SuppressionSyntaxParse(CommentText, Parsed)
    If ParseStatus = SUPPRESSION_PARSE_NONE Then Return -1
    If ParseStatus = SUPPRESSION_PARSE_UNAVAILABLE Then Return 0
    Dim As Integer ColumnBytePosition = 1, PhysicalColumn = 1, ColumnNumber
    Dim As String MessageText
    If Len(Parsed.SyntaxError) > 0 Then
        ColumnNumber = TodoPhysicalColumn(SourceLine, FirstPosition + Parsed.ErrorPosition - 1, ColumnBytePosition, PhysicalColumn)
        MessageText = Parsed.SyntaxError
        Return SuppressionSyntaxStage(Sites(), SiteCount, LineNumber, ColumnNumber, "FBL-DOC-SUP-009", MessageText)
    End If
    If Parsed.KnownCommand = 0 Then
        ColumnNumber = TodoPhysicalColumn(SourceLine, FirstPosition + Parsed.CommandPosition - 1, ColumnBytePosition, PhysicalColumn)
        MessageText = "Unrecognized lint suppression command '" + Parsed.CommandText + "'."
        Return SuppressionSyntaxStage(Sites(), SiteCount, LineNumber, ColumnNumber, "FBL-DOC-SUP-006", MessageText)
    End If
    ' Only accepted, applied scopes can disable native lint findings. File
    ' commands are rejected separately; malformed or foreign text is not a
    ' blanket suppression. Stage this with the other comment checks so a late
    ' uncertain boundary cannot leave an earlier warning already published.
    Select Case Parsed.CommandText
    Case "DISABLE-LINE", "IGNORE-LINE", "ALLOW-LINE", "NOQA", _
         "DISABLE-NEXT-LINE", "IGNORE-NEXT-LINE", "ALLOW-NEXT-LINE"
        Dim As String RulesText = SuppressionSyntaxResolvedRules(Parsed, FBLINT_RULE_CATALOG)
        If InStr(RulesText, "|ALL|") Then
            MessageText = "Line-level lint suppression disables every rule; name only " + _
                "the specific rule IDs it is intended to suppress."
            If SuppressionSyntaxStage(Sites(), SiteCount, LineNumber, 1, "FBL-DOC-SUP-008", MessageText) = 0 Then Return 0
        End If
    End Select
    ' Each explicit value remains available, including non-FBL spellings.
    ' Unknown values do not become wildcards and are not called unused rules.
    For SelectorIndex As Integer = 0 To Parsed.SelectorCount - 1
        With Parsed.Selectors(SelectorIndex)
            If .Text = "ALL" OrElse RuleCatalogContains(.Text) OrElse SuppressionSyntaxExternalCode(.Text) Then Continue For
            ColumnNumber = TodoPhysicalColumn(SourceLine, FirstPosition + .BytePosition - 1, ColumnBytePosition, PhysicalColumn)
            MessageText = "Lint suppression names unknown rule '" + .Text + "'."
            If SuppressionSyntaxStage(Sites(), SiteCount, LineNumber, ColumnNumber, "FBL-DOC-SUP-007", MessageText) = 0 Then Return 0
        End With
    Next SelectorIndex
    Return -1
End Function

Sub RunSuppressionSyntaxChecks(ByRef FilePath As String)
    If SuppressionSyntaxRulesEnabled() = 0 Then Exit Sub
    Dim As Integer CacheIndex = SourceCacheLoad(FilePath) - 1
    Dim As Integer FirstLineIndex, LineCount, WideSource
    If CacheIndex < 0 Then RecordAnalysisFailure "fb-linter: suppression source unavailable for " + FilePath: Exit Sub
    If SourceBudgetReadView(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource) = 0 Then Exit Sub
    Dim As SuppressionSyntaxSite Sites(Any)
    ReDim Sites(0 To 15)
    Dim As Integer SiteCount, BlockDepth, EscapeActive, KnownNoEscape, OptionPending, OptionSeen, MacroSource
    Dim As LongInt WorkLeft = 134217728 ' At most 128 MiB of decoded source and mask work.
    Dim As String FailureText
    If FblintSemanticAuthoritative Then KnownNoEscape = Schema27CompilerUsesModernFb(WorkLeft)
    If Schema27FactsComplete AndAlso SourceCommentNativeKeywordState(WorkLeft) = 0 Then _
        FailureText = "expanded suppression keyword state unavailable"
    For LineNumber As Integer = 1 To LineCount
        If Len(FailureText) > 0 Then Exit For
        Dim As String SourceLine = TodoSourceLine(CacheIndex, LineNumber), MaskText, Tags
        Dim As Integer ContinuationByte
        WorkLeft -= CLngInt(Len(SourceLine)) * 4
        EscapeActive = 0
        If WorkLeft < 0 OrElse InStr(SourceLine, Chr(0)) OrElse _
           SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, KnownNoEscape, @Tags, -1, -1, @ContinuationByte) = 0 Then
            FailureText = "suppression comment boundaries or source budget unavailable": Exit For
        End If
        If ContinuationByte > 0 Then Mid(MaskText, ContinuationByte, 1) = "_"
        If SourceCommentKeywordTableUnchanged(MaskText, OptionPending, OptionSeen, -1) = 0 Then
            FailureText = "suppression keyword state unavailable": Exit For
        End If
        If StartsWithText(Trim(MaskText), "#DEFINE") OrElse StartsWithText(Trim(MaskText), "#MACRO") Then MacroSource = -1
        If StartsWithText(Trim(MaskText), "#CMDLINE") OrElse _
           (KnownNoEscape = 0 AndAlso StartsWithText(Trim(MaskText), "#INCLUDE")) Then
            FailureText = "indirect suppression keyword state unavailable": Exit For
        End If
        ' Block-comment examples are not executable lint directives. The
        ' shared lexer still tracks their nesting before any later line comment.
        For Position As Integer = 1 To Len(Tags)
            If Asc(Tags, Position) <> SOURCE_COMMENT_LINE_FIRST Then Continue For
            Dim As Integer FirstPosition = Position, LastPosition = Len(Tags)
            If Mid(SourceLine, FirstPosition, 1) = "'" Then
                FirstPosition += 1
            Else
                FirstPosition += 3
                If Mid(SourceLine, FirstPosition, 1) = ":" Then FirstPosition += 1
            End If
            If SuppressionSyntaxFragment(SourceLine, FirstPosition, LastPosition, _
                LineNumber, Sites(), SiteCount) = 0 Then
                FailureText = "suppression parser, characters or finding budget unavailable"
            End If
            Exit For
        Next Position
    Next LineNumber
    If BlockDepth <> 0 Then FailureText = "unterminated suppression block comment"
    If MacroSource AndAlso OptionSeen AndAlso Schema27FactsComplete = 0 Then FailureText = "expanded suppression keyword state unavailable"
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + FilePath: Exit Sub
    End If
    ' Validation diagnostics cannot be silenced by the invalid directive they
    ' explain. Nothing is published until the complete source view succeeds.
    For SiteIndex As Integer = 0 To SiteCount - 1
        With Sites(SiteIndex)
            AppendFindingUnchecked FilePath, .LineNumber, .ColumnNumber, .RuleId, _
                SEVERITY_WARNING, "doc-sup", .Message
        End With
    Next SiteIndex
End Sub

#EndIf
' end of fb_linter_suppression_checks.bi
