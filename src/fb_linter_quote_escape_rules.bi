' Project: fb-linter accepted literal policies
' File: fb_linter_quote_escape_rules.bi
' Purpose: Find redundant apostrophe escapes in compiler-accepted string tokens.
' Responsibilities: Original lexer content, effective mode and fresh reporting sites.
' This file intentionally does NOT parse programs, expand macros or rewrite source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_QUOTE_ESCAPE_RULES_BI
#Define FB_LINTER_QUOTE_ESCAPE_RULES_BI

' Scratch belongs to one synchronous root analysis. The compiler's individual
' literal inputs survive adjacency folding; decoded constants cannot tell an
' apostrophe escape from a doubled backslash followed by an apostrophe.
Const QUOTE_LEXEME_UNIT_LIMIT As LongInt = 1024 ' Qualified FBC FB_MAXLITLEN.

' -------------------------------------------------------------------------
' Accepted lexer content and independent physical token checks
' -------------------------------------------------------------------------

Private Function QuoteEscapeLexeme(ByRef Entry As ParsedLiteralInput, ByRef LexemeRow As LongInt, _
    ByRef Unnecessary As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    LexemeRow = Schema27Find("K", "expression", LTrim(Str(Entry.ExpressionId)), "string-literal-lexeme")
    Dim As String Payload = Schema27Value(LexemeRow, 4)
    WorkLeft -= Len(Payload)
    If LexemeRow = 0 OrElse WorkLeft < 0 OrElse FblintTsvFieldCount(Payload) <> 4 Then
        FailureText = "accepted literal lexeme is unavailable": Return 0
    End If
    Dim As String KindText = FblintTsvField(Payload, 0), UnitText = FblintTsvField(Payload, 1)
    Dim As String HexText = FblintTsvField(Payload, 2)
    If FblintTsvField(Payload, 3) <> "complete" Then
        FailureText = "accepted literal lexeme is truncated or has an invalid completeness state": Return 0
    End If
    Dim As LongInt Units
    If AssignmentInputDecimal(UnitText, 0, Units) = 0 OrElse Units > QUOTE_LEXEME_UNIT_LIMIT OrElse _
       (KindText <> "bytes" AndAlso KindText <> "wide-units") Then
        FailureText = "accepted literal lexeme has invalid units": Return 0
    End If
    Dim As Integer UnitWidth = IIf(KindText = "bytes", 2, 8)
    If Len(HexText) <> Units * UnitWidth Then FailureText = "accepted literal lexeme length disagrees": Return 0
    For Position As Integer = 1 To Len(HexText)
        If InStr("0123456789ABCDEF", Mid(HexText, Position, 1)) = 0 Then
            FailureText = "accepted literal lexeme has invalid hexadecimal units": Return 0
        End If
    Next Position
    Dim As String SlashText = IIf(UnitWidth = 2, "5C", "0000005C")
    Dim As String QuoteText = IIf(UnitWidth = 2, "27", "00000027")
    Dim As Integer HasSlash, EscapedNext
    Unnecessary = 0
    For Position As Integer = 1 To Len(HexText) Step UnitWidth
        Dim As String CharacterText = Mid(HexText, Position, UnitWidth)
        If CharacterText = SlashText Then HasSlash = -1
        If EscapedNext Then
            If CharacterText = QuoteText Then Unnecessary = -1
            EscapedNext = 0
        ElseIf Entry.FormText = "escaped" AndAlso CharacterText = SlashText Then
            EscapedNext = -1
        End If
    Next Position
    If Abs(HasSlash) <> Entry.HasSlash Then FailureText = "accepted literal lexeme disagrees with slash receipt": Return 0
    Return -1
End Function

Private Function QuoteEscapePhysical(ByRef SourceText As String, ByRef Entry As ParsedLiteralInput, _
    ByVal Unnecessary As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As Integer OpenPosition = 1, Escapes = Entry.EscapesActive, HasSlash, PhysicalUnnecessary
    Dim As String FormText
    Select Case Left(SourceText, 1)
    Case "!": OpenPosition = 2: Escapes = -1
    Case "$": OpenPosition = 2: Escapes = 0
    End Select
    FormText = IIf(Left(SourceText, 1) = "$", "noescape", IIf(Escapes, "escaped", "plain"))
    If Entry.FormText <> FormText OrElse StringLiteralQuotedEnd(SourceText, OpenPosition, Escapes) <> Len(SourceText) Then
        FailureText = "accepted literal form disagrees with physical token": Return 0
    End If
    Dim As Integer Position = OpenPosition + 1
    Do While Position < Len(SourceText)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal token verification budget exceeded": Return 0
        Dim As String CharacterText = Mid(SourceText, Position, 1)
        If CharacterText = "\" Then
            HasSlash = -1
            If Escapes Then
                If Mid(SourceText, Position + 1, 1) = "'" Then PhysicalUnnecessary = -1
                Position += 2: Continue Do
            End If
        ElseIf CharacterText = Chr(ASCII_DOUBLE_QUOTE) Then
            ' Doubled quotes are one lexer unit in all three forms. Their
            ' normalization cannot turn an even backslash run into an escape.
            Position += 2: Continue Do
        End If
        Position += 1
    Loop
    If Abs(HasSlash) <> Entry.HasSlash OrElse PhysicalUnnecessary <> Unnecessary Then
        FailureText = "accepted literal escape spelling disagrees with physical token": Return 0
    End If
    Return -1
End Function

Private Function QuoteEscapeSite(ByRef Entry As ParsedLiteralInput, ByVal Unnecessary As Integer, _
    ByRef Site As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As String ExpressionText = LTrim(Str(Entry.ExpressionId))
    Dim As LongInt ExpressionRow = Schema27Find("E", ExpressionText)
    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", ExpressionText, "range")
    Dim As LongInt MacroRow = Schema27Find("MR", "expression", ExpressionText, "start")
    Dim As String MacroName
    If MacroRow > 0 Then
        If Schema27Number(ExpressionRow, 2) <> 0 Then
            FailureText = "accepted literal has contradictory physical and macro origins": Return 0
        End If
        If DeniedApiMacroSite(Schema27Number(MacroRow, 3), LocationRow, _
            MacroName, WorkLeft, FailureText, -1) = 0 Then Return 0
    End If
    ' E's logical physical flag is also cleared by #Line. A mapped LOC with
    ' no MR still names original bytes; verify that actual token below.
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 Then
        FailureText = "accepted literal physical range is unavailable": Return 0
    End If
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal source lookup budget exceeded": Return 0
        If VerifiedFiles(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    If FileSlot > FileCount Then FailureText = "accepted literal physical file is unavailable": Return 0
    Dim As String SourceText
    If LiteralSourceDecode(SourceBytes(FileSlot), FileRow, LocationRow, SourceText, WorkLeft, FailureText) = 0 Then Return 0
    If MacroRow = 0 Then
        If QuoteEscapePhysical(SourceText, Entry, Unnecessary, WorkLeft, FailureText) = 0 Then Return 0
    End If
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "accepted literal position exceeds its bound": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2): Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete input preflight and atomic publication
' -------------------------------------------------------------------------

Sub RunQuoteEscapeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-STR-020", "str") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: quote escape policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "string-literal-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "string-literal-lexemes"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: quote escape policy requires accepted literal lexemes for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount, WorkLeft = FormalSpanWorkBudget(), ByteCount
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: quote escape literal ownership is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Integer Seen()
    Dim As FormalSpanFinding Sites()
    Dim As LongInt SiteCount
    ReDim Seen(0 To Schema27RowCount), Sites(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal input traversal budget exceeded": Exit For
        If Inputs(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt LexemeRow
        Dim As Integer Unnecessary
        If QuoteEscapeLexeme(Inputs(Slot), LexemeRow, Unnecessary, WorkLeft, FailureText) = 0 Then Exit For
        If Seen(LexemeRow) Then FailureText = "accepted literal lexeme has duplicate inputs": Exit For
        Seen(LexemeRow) = -1
        ' Verify clean literals too. A zero-finding result is not permission
        ' to accept stale sources or contradictory token-form observations.
        If QuoteEscapeSite(Inputs(Slot), Unnecessary, Sites(SiteCount), SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If Unnecessary Then SiteCount += 1
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "literal lexeme closure budget exceeded": Exit Do
        If Schema27Value(RowIndex, 3) = "string-literal-lexeme" AndAlso Seen(RowIndex) = 0 Then
            FailureText = "accepted literal lexeme has no input owner": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Unnecessary apostrophe escape in an accepted escaped string literal; the apostrophe does not delimit FreeBASIC strings. Remove only the redundant backslash after checking the literal; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, _
            "FBL-STR-020", MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: quote escape publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, _
            "FBL-STR-020", MessageText, "str"
    Next Slot
End Sub

#EndIf
' end of fb_linter_quote_escape_rules.bi
