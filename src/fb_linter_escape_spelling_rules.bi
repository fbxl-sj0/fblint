' Project: fb-linter accepted literal policies
' File: fb_linter_escape_spelling_rules.bi
' Purpose: Diagnose ambiguous numeric and unknown escape spellings.
' Responsibilities: Native token modes, bounded escape traversal and exact sites.
' This file intentionally does NOT decode values, parse programs or rewrite source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ESCAPE_SPELLING_RULES_BI
#Define FB_LINTER_ESCAPE_SPELLING_RULES_BI

' Independent policies share accepted-token validation, not a predicate that
' pretends to prove both claims. Scratch belongs to one synchronous root.
Const ESCAPE_SPELLING_OCTAL As Integer = 1
Const ESCAPE_SPELLING_UNKNOWN As Integer = 2

' -------------------------------------------------------------------------
' Compiler escape grammar over already accepted literal units
' -------------------------------------------------------------------------

Private Function EscapeSpellingFlags(ByRef Spelling As String, ByVal WideUnits As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As Integer Flags, Position = 1
    Do While Position <= Len(Spelling)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "escape spelling traversal budget exceeded": Return 0
        If Mid(Spelling, Position, 1) <> "\" Then Position += 1: Continue Do
        Position += 1
        If Position > Len(Spelling) Then Flags Or= ESCAPE_SPELLING_UNKNOWN: Exit Do
        Dim As String CharacterText = Mid(Spelling, Position, 1), Digits
        Dim As Integer DigitLimit, Consumed
        Position += 1
        Select Case CharacterText
        Case "0" To "9"
            ' FBC consumes decimal digits after a bare slash. A leading zero
            ' followed by an octal digit resembles ported C notation, even
            ' when both interpretations happen to produce zero.
            If CharacterText = "0" AndAlso Position <= Len(Spelling) Then
                Dim As String NextText = Mid(Spelling, Position, 1)
                If NextText >= "0" AndAlso NextText <= "7" Then Flags Or= ESCAPE_SPELLING_OCTAL
            End If
            Digits = "0123456789": DigitLimit = IIf(WideUnits, 5, 3) - 1
        Case "&", "x", "X"
            If CharacterText = "&" Then
                If Position > Len(Spelling) Then Flags Or= ESCAPE_SPELLING_UNKNOWN: Exit Do
                CharacterText = Mid(Spelling, Position, 1): Position += 1
            Else
                CharacterText = "h"
            End If
            Select Case CharacterText
            Case "h", "H": Digits = "0123456789abcdefABCDEF": DigitLimit = IIf(WideUnits, 4, 2)
            Case "o", "O": Digits = "01234567": DigitLimit = IIf(WideUnits, 6, 3)
            Case "b", "B": Digits = "01": DigitLimit = IIf(WideUnits, 16, 8)
            Case Else: Flags Or= ESCAPE_SPELLING_UNKNOWN
            End Select
        Case "u", "U"
            Digits = "0123456789abcdefABCDEF": DigitLimit = IIf(CharacterText = "u", 4, 8)
        Case "r", "l", "n", "t", "b", "a", "f", "v", "\", "'", Chr(ASCII_DOUBLE_QUOTE)
            ' Named escapes are case sensitive. Quotes are supported too;
            ' Q004 separately owns the redundant apostrophe policy.
        Case Else
            Flags Or= ESCAPE_SPELLING_UNKNOWN
        End Select
        Do While Consumed < DigitLimit AndAlso Position <= Len(Spelling)
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "numeric escape traversal budget exceeded": Return 0
            If InStr(Digits, Mid(Spelling, Position, 1)) = 0 Then Exit Do
            Position += 1: Consumed += 1
        Loop
    Loop
    Return Flags
End Function

Private Function EscapeSpellingAsciiView(ByRef Spelling As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String

    Dim As String ResultText = Space(Len(Spelling))
    Dim As Integer Used, PreviousNonAscii
    For Position As Integer = 1 To Len(Spelling)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal ASCII receipt budget exceeded": Return ""
        Dim As Integer NonAscii = Asc(Spelling, Position) > 127
        ' UTF-8 bytes and host wchar surrogate pairs differ in length. A run
        ' of non-ASCII units cannot introduce ASCII escape grammar; collapse
        ' only that run while preserving every written ASCII unit exactly.
        If NonAscii AndAlso PreviousNonAscii Then Continue For
        Used += 1: Mid(ResultText, Used, 1) = IIf(NonAscii, Chr(255), Mid(Spelling, Position, 1))
        PreviousNonAscii = NonAscii
    Next Position
    Return Left(ResultText, Used)
End Function

Private Function EscapeSpellingLexeme(ByVal LexemeRow As LongInt, ByRef Entry As ParsedLiteralInput, _
    ByRef LexicalSpelling As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As String Payload = Schema27Value(LexemeRow, 4), HexText = FblintTsvField(Payload, 2)
    Dim As Integer UnitWidth = IIf(FblintTsvField(Payload, 0) = "bytes", 2, 8)
    Dim As String Spelling = Space(Len(HexText) \ UnitWidth)
    WorkLeft -= Len(HexText)
    If WorkLeft < 0 Then FailureText = "literal spelling conversion budget exceeded": Return 0
    For Position As Integer = 1 To Len(Spelling)
        Dim As ULong UnitValue = ValULng("&H" + Mid(HexText, (Position - 1) * UnitWidth + 1, UnitWidth))
        ' Escape grammar is ASCII. Non-ASCII units remain unknown introducers
        ' without narrowing a wide unit into a false slash or numeric digit.
        Mid(Spelling, Position, 1) = Chr(IIf(UnitValue > 127, 255, UnitValue))
    Next Position
    LexicalSpelling = EscapeSpellingAsciiView(Spelling, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If Entry.FormText <> "escaped" Then Return 0
    Return EscapeSpellingFlags(Spelling, UnitWidth = 8, WorkLeft, FailureText)
End Function

Private Function EscapeSpellingPhysical(ByRef SourceText As String, ByRef LexicalSpelling As String, ByVal WideUnits As Integer, _
    ByVal Flags As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If Len(SourceText) > QUOTE_LEXEME_UNIT_LIMIT * 4 + 3 Then
        FailureText = "physical literal spelling exceeds its bound": Return 0
    End If
    Dim As Integer OpenPosition = IIf(Left(SourceText, 1) = "!", 2, 1)
    Dim As Integer Position = OpenPosition + 1, Used
    Dim As String Spelling = Space(Len(SourceText))
    Do While Position < Len(SourceText)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "physical escape spelling budget exceeded": Return 0
        Dim As String CharacterText = Mid(SourceText, Position, 1)
        Used += 1: Mid(Spelling, Used, 1) = CharacterText
        If CharacterText = "\" Then
            Position += 1
            If Position < Len(SourceText) Then
                Used += 1: Mid(Spelling, Used, 1) = Mid(SourceText, Position, 1)
            End If
        ElseIf CharacterText = Chr(ASCII_DOUBLE_QUOTE) Then
            ' QuoteEscapeSite verifies delimiters. The real lexer collapses
            ' doubled quotes before it applies the escape conversion.
            Position += 1
        End If
        Position += 1
    Loop
    Spelling = Left(Spelling, Used)
    Dim As String PhysicalSpelling = EscapeSpellingAsciiView(Spelling, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If PhysicalSpelling <> LexicalSpelling Then
        FailureText = "accepted ASCII lexeme disagrees with physical spelling": Return 0
    End If
    Dim As Integer PhysicalFlags = EscapeSpellingFlags(Spelling, WideUnits, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If PhysicalFlags <> Flags Then FailureText = "accepted escape policy disagrees with physical spelling": Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Full input closure before publishing either independent policy
' -------------------------------------------------------------------------

Sub RunEscapeSpellingChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    Dim As Integer OctalEnabled = RuleIsEnabled("FBL-STR-021", "str")
    Dim As Integer UnknownEnabled = RuleIsEnabled("FBL-STR-022", "str")
    If OctalEnabled = 0 AndAlso UnknownEnabled = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: escape spelling policies require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "string-literal-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "string-literal-lexemes"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: escape spelling policies require accepted literal lexemes for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount, WorkLeft = FormalSpanWorkBudget(), ByteCount
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: escape spelling literal ownership is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Integer Seen(), Flags()
    Dim As FormalSpanFinding Sites()
    ReDim Seen(0 To Schema27RowCount), Flags(0 To InputCount), Sites(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "escape literal input traversal budget exceeded": Exit For
        If Inputs(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt LexemeRow
        Dim As Integer Unnecessary
        If QuoteEscapeLexeme(Inputs(Slot), LexemeRow, Unnecessary, WorkLeft, FailureText) = 0 Then Exit For
        If Seen(LexemeRow) Then FailureText = "escape literal lexeme has duplicate inputs": Exit For
        Seen(LexemeRow) = -1
        If QuoteEscapeSite(Inputs(Slot), Unnecessary, Sites(Slot), SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String LexicalSpelling
        Flags(Slot) = EscapeSpellingLexeme(LexemeRow, Inputs(Slot), LexicalSpelling, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        ' Direct spelling corroborates even clean flags. MR ancestry, not
        ' the logical E flag cleared by #Line, identifies generated tokens.
        Dim As String ExpressionText = LTrim(Str(Inputs(Slot).ExpressionId))
        If Inputs(Slot).FormText = "escaped" AndAlso Schema27Find("MR", "expression", ExpressionText, "start") = 0 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "expression", ExpressionText, "range")
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
            Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
            Dim As Integer FileSlot = 1
            Do While FileSlot <= FileCount
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "escape source lookup budget exceeded": Exit Do
                If VerifiedFiles(FileSlot) = FileRow Then Exit Do
                FileSlot += 1
            Loop
            If Len(FailureText) Then Exit For
            If FileSlot > FileCount Then FailureText = "escape source lookup is incomplete": Exit For
            Dim As String SourceText, Payload = Schema27Value(LexemeRow, 4)
            If LiteralSourceDecode(SourceBytes(FileSlot), FileRow, LocationRow, SourceText, WorkLeft, FailureText) = 0 Then Exit For
            If EscapeSpellingPhysical(SourceText, LexicalSpelling, FblintTsvField(Payload, 0) = "wide-units", _
                Flags(Slot), WorkLeft, FailureText) = 0 Then Exit For
        End If
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "escape lexeme closure budget exceeded": Exit Do
        If Schema27Value(RowIndex, 3) = "string-literal-lexeme" AndAlso Seen(RowIndex) = 0 Then
            FailureText = "escape literal lexeme has no input owner": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String OctalMessage = "Octal-looking escape in an accepted escaped string literal; bare numeric escapes are decimal in FreeBASIC. Use explicit \&o notation for octal intent, or an unambiguous equivalent for decimal intent; no automatic rewrite."
    Dim As String UnknownMessage = "Unknown escape in an accepted escaped string literal; FreeBASIC removes its backslash. Check path or pattern intent and use a raw literal or escaped backslash where needed; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To InputCount
        If OctalEnabled AndAlso (Flags(Slot) And ESCAPE_SPELLING_OCTAL) Then
            If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, "FBL-STR-021", OctalMessage) = 0 Then Exit For
        End If
        If UnknownEnabled AndAlso (Flags(Slot) And ESCAPE_SPELLING_UNKNOWN) Then
            If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, "FBL-STR-022", UnknownMessage) = 0 Then Exit For
        End If
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: escape spelling publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 1 To InputCount
        If OctalEnabled AndAlso (Flags(Slot) And ESCAPE_SPELLING_OCTAL) Then
            ConstantReportAt Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, "FBL-STR-021", OctalMessage, "str"
        End If
        If UnknownEnabled AndAlso (Flags(Slot) And ESCAPE_SPELLING_UNKNOWN) Then
            ConstantReportAt Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, "FBL-STR-022", UnknownMessage, "str"
        End If
    Next Slot
End Sub

#EndIf
' end of fb_linter_escape_spelling_rules.bi
