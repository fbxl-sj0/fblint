' Project: fb-linter numeric presentation checks
' File: fb_linter_numeric_spelling.bi
' Purpose: Check original spelling of compiler-owned integer literals.
' Responsibilities: Exact token ranges, fresh physical bytes and atomic sites.
' This file intentionally does NOT parse macros, evaluate numbers or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_SPELLING_BI
#Define FB_LINTER_NUMERIC_SPELLING_BI

' LiteralSourceDecode owns encoding and UTF-16 coordinates. Scratch below is
' local to the synchronous root pass; shared suppression state is reset before
' publication, as in the other compiler-owned source policies.

' -------------------------------------------------------------------------
' Complete integer tokens and presentation decisions
' -------------------------------------------------------------------------

Function NumericSpellingRule(ByRef Text As String) As String
    Dim As Integer AfterToken, SuffixPosition, DigitEnd, HasUpper, HasLower
    Dim As String TokenText = Text
    Dim As String Ch
    ' Punctuation type suffixes are accepted by the compiler but are not part
    ' of the alphabetic suffix policy's reader. Remove only the final suffix;
    ' the accepted C record still decides whether this token is an integer.
    Ch = Right(TokenText, 1)
    If Len(Ch) AndAlso InStr("%&!#", Ch) Then TokenText = Left(TokenText, Len(TokenText) - 1)
    If NumericSuffixToken(TokenText, 1, AfterToken, SuffixPosition) = 0 OrElse _
       AfterToken <> Len(TokenText) + 1 Then Return ""
    DigitEnd = Len(TokenText) + 1
    If SuffixPosition > 0 Then DigitEnd = SuffixPosition
    If UCase(Left(TokenText, 2)) = "&H" Then
        For Position As Integer = 3 To DigitEnd - 1
            Ch = Mid(TokenText, Position, 1)
            If Ch >= "A" AndAlso Ch <= "F" Then HasUpper = -1
            If Ch >= "a" AndAlso Ch <= "f" Then HasLower = -1
        Next Position
        If HasUpper AndAlso HasLower Then Return "FBL-STYLE-003"
    ElseIf Left(TokenText, 1) = "0" AndAlso DigitEnd > 2 Then
        ' A folded expression or named constant can have the same value.
        ' Only an entire decimal digit token with its actual integer suffix
        ' establishes padding, including a literal whose value is zero.
        For Position As Integer = 1 To DigitEnd - 1
            Ch = Mid(TokenText, Position, 1)
            If Ch < "0" OrElse Ch > "9" Then Return ""
        Next Position
        Return "FBL-STYLE-005"
    End If
    Return ""
End Function

' -------------------------------------------------------------------------
' Native physical literal ownership and bounded publication
' -------------------------------------------------------------------------

Function NumericSpellingAssembly(ByVal ExpressionRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value( _
        Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1)), 3))
    Dim As String BlockText = Schema27Value(StatementRow, 3)
    ' Assembler directives can call the ordinary expression parser. Their
    ' constants are compiler facts, but not BASIC presentation-policy sites.
    ' Follow parser ownership rather than guessing from physical source text.
    Dim As LongInt StepsLeft = Schema27Count("BLK") + 1
    Do While Len(BlockText) AndAlso BlockText <> "0"
        WorkLeft -= 1: StepsLeft -= 1
        If WorkLeft < 0 OrElse StepsLeft < 0 Then
            FailureText = "numeric spelling block ownership budget exceeded": Return 0
        End If
        Dim As LongInt BlockRow = Schema27Find("BLK", BlockText)
        If BlockRow = 0 Then FailureText = "numeric spelling block owner is unavailable": Return 0
        If Schema27Value(BlockRow, 5) = "assembly" Then Return -1
        BlockText = Schema27Value(BlockRow, 2)
    Loop
    Return 0
End Function

Sub RunNumericSpellingChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       Options.SemanticAnalysis = 0 Then Exit Sub
    If RuleIsEnabled("FBL-STYLE-003", "style") = 0 AndAlso _
       RuleIsEnabled("FBL-STYLE-005", "style") = 0 Then Exit Sub
    If CompilerNumericSpellingAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: numeric spelling requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = LITERAL_SOURCE_WORK_LIMIT
    Dim As LongInt ByteCount, RowIndex, ValueRow, LocationRow, SourceRow, FileRow
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "numeric spelling expression budget exceeded": Exit Do
        If Schema27Number(RowIndex, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
           Len(Schema27Value(RowIndex, 10)) > 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        If NumericSpellingAssembly(RowIndex, WorkLeft, FailureText) Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        If Len(FailureText) Then Exit Do
        ValueRow = Schema27Find("C", "expression", Schema27Value(RowIndex, 1))
        Dim As String ValueKind = Schema27Value(ValueRow, 3)
        If ValueKind <> "signed" AndAlso ValueKind <> "unsigned" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        LocationRow = Schema27Find("LOC", "expression", Schema27Value(RowIndex, 1), "range")
        SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 OrElse _
           Schema27Number(LocationRow, 5) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           Schema27Number(LocationRow, 6) >= CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           Schema27Number(LocationRow, 7) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           Schema27Number(LocationRow, 8) > CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "numeric spelling physical origin is unavailable": Exit Do
        End If
        Dim As String SourcePath = Schema27Value(FileRow, 2)
        If ComparablePath(SourcePath) <> ComparablePath(RootPath) AndAlso PathLooksExternalIncludeBinding(SourcePath) Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        Dim As Integer FileSlot = 1
        Do While FileSlot <= FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "numeric spelling file budget exceeded": Exit Do
            If VerifiedFiles(FileSlot) = FileRow Then Exit Do
            FileSlot += 1
        Loop
        If Len(FailureText) Then Exit Do
        If FileSlot > FileCount Then FailureText = "numeric spelling source file is unavailable": Exit Do
        Dim As String SourceText, RuleId
        If LiteralSourceDecode(SourceBytes(FileSlot), FileRow, LocationRow, SourceText, WorkLeft, FailureText) = 0 Then Exit Do
        WorkLeft -= Len(SourceText)
        If WorkLeft < 0 Then FailureText = "numeric spelling token budget exceeded": Exit Do
        RuleId = NumericSpellingRule(SourceText)
        If Len(RuleId) AndAlso RuleIsEnabled(RuleId, "style") Then
            If PendingCount >= LITERAL_SOURCE_SITE_LIMIT Then FailureText = "numeric spelling site limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
            With Pending(PendingCount)
                .Path = SourcePath: .LineNumber = CInt(Schema27Number(LocationRow, 5))
                .ColumnNumber = CInt(Schema27Number(LocationRow, 6)) + 1: .NameText = RuleId
            End With
            PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: numeric spelling publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String Message
        If Pending(Slot).NameText = "FBL-STYLE-003" Then
            Message = "Hexadecimal literal uses mixed-case digits; use one letter case consistently."
        Else
            Message = "Decimal integer literal has leading zeros; remove the padding or use an explicit &O prefix when octal was intended."
        End If
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            Pending(Slot).NameText, Message, "style"
    Next Slot
End Sub

#EndIf
' end of fb_linter_numeric_spelling.bi
