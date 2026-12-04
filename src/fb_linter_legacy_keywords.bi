' Project: fb-linter legacy keyword advice
' File: fb_linter_legacy_keywords.bi
' Purpose: Review parsed legacy LET, CALL and initial-letter type directives.
' Responsibilities: Keyword identities, actual dialects, fresh sites and atomic output.
' This file intentionally does NOT parse assignments, infer types or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LEGACY_KEYWORDS_BI
#Define FB_LINTER_LEGACY_KEYWORDS_BI

' The longest supported keyword is DEFULONGINT (11 ASCII letters).
' Keep prefix decoding bounded independently of the full statement length.
Const LEGACY_KEYWORD_TEXT_LIMIT As Integer = 16

Function LegacyKeywordRulesEnabled() As Integer
    Return (((Options.EnableQbCompat OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-COMP-007", "comp") OrElse RuleIsEnabled("FBL-COMP-008", "comp"))) OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DECL-017", "decl")))
End Function

Function LegacyKeywordRule(ByRef KeywordText As String) As String
    Select Case KeywordText
    Case "LET", "CALL"
        If Options.EnableQbCompat = 0 AndAlso SelectedRuleCount = 0 Then Return ""
        If KeywordText = "LET" Then
            If RuleIsEnabled("FBL-COMP-007", "comp") Then Return "FBL-COMP-007"
        Else
            If RuleIsEnabled("FBL-COMP-008", "comp") Then Return "FBL-COMP-008"
        End If
    Case "DEFBYTE", "DEFUBYTE", "DEFSHORT", "DEFUSHORT", "DEFINT", "DEFUINT", _
         "DEFLNG", "DEFULNG", "DEFLONGINT", "DEFULONGINT", "DEFSNG", "DEFDBL", "DEFSTR"
        If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DECL-017", "decl") Then Return "FBL-DECL-017"
    End Select
    Return ""
End Function

' -------------------------------------------------------------------------
' Physical keyword prefixes, not a second statement parser
' -------------------------------------------------------------------------

Function ParsedKeywordLocation(ByVal StatementRow As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt CapabilityRow = Schema27Find("CAP", _
        LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal)), "statement-opening-tokens")
    If Schema27Value(CapabilityRow, 3) = "available" Then
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
        If LocationRow = 0 Then FailureText = "compiler statement opening token is missing"
        Return LocationRow
    End If
    ' Older schema-27 producers have only the whole range. This fallback is
    ' still physical only when that range is mapped; it never repairs an
    ' unphysical ending using guessed offsets in the original source.
    Return Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "range")
End Function

Function LegacyKeywordAtLocation(ByVal LocationRow As LongInt, ByRef KeywordText As String, _
    ByRef Site As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "legacy keyword coordinates are unavailable": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer FileSlot = 1
    Dim As Integer UnitBytes = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "legacy keyword source work budget exceeded": Return 0
        If VerifiedFiles(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    If FileSlot > FileCount Then FailureText = "legacy keyword source identity is unavailable": Return 0
    Dim As String Marker, DecodedText
    Select Case Schema27Value(FileRow, 5)
    Case "utf-16le": UnitBytes = 2: Marker = Chr(255, 254)
    Case "utf-16be": UnitBytes = 2: Marker = Chr(254, 255)
    Case "utf-32le": UnitBytes = 4: Marker = Chr(255, 254, 0, 0)
    Case "utf-32be": UnitBytes = 4: Marker = Chr(0, 0, 254, 255)
    End Select
    Dim As LongInt StartByte = Schema27Number(LocationRow, 9)
    Dim As LongInt EndByte = Schema27Number(LocationRow, 10)
    Dim As LongInt KeywordBytes = CLngInt(Len(KeywordText)) * UnitBytes
    If Len(KeywordText) = 0 OrElse Len(KeywordText) > LEGACY_KEYWORD_TEXT_LIMIT OrElse StartByte < 0 OrElse _
       EndByte < StartByte OrElse EndByte > Len(SourceBytes(FileSlot)) OrElse KeywordBytes > EndByte - StartByte Then
        FailureText = "legacy keyword byte range is invalid": Return 0
    End If
    WorkLeft -= KeywordBytes
    If WorkLeft < 0 Then FailureText = "legacy keyword decoding work budget exceeded": Return 0
    ' Only the parser-owned opening keyword is compared. Older producers
    ' supply a whole range; new producers keep the token independent of any
    ' expanded operand. Neither route reparses the following operands.
    Dim As String PhysicalText = Mid(SourceBytes(FileSlot), CInt(StartByte + 1), CInt(KeywordBytes))
    If Len(Marker) Then
        PhysicalText = Marker + PhysicalText
        If SourceUnicodeDecodeWide(PhysicalText, DecodedText, FailureText) = 0 Then Return 0
        PhysicalText = DecodedText
    End If
    If UCase(PhysicalText) <> KeywordText Then FailureText = "legacy keyword spelling disagrees with compiler identity": Return 0
    Dim As LongInt LineNumber = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnNumber = Schema27Number(LocationRow, 6)
    If LineNumber < 1 OrElse ColumnNumber < 0 OrElse LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "legacy keyword reporting coordinates exceed the supported range": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(LineNumber): Site.ColumnNumber = CInt(ColumnNumber + 1)
    Return -1
End Function

' -------------------------------------------------------------------------
' Accepted statements and per-statement dialect contexts
' -------------------------------------------------------------------------

Sub RunLegacyKeywordChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse LegacyKeywordRulesEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: legacy keyword policy requires complete compiler statements for " + RootPath
        Exit Sub
    End If
    Dim As String KeywordNames(), FailureText
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        RecordAnalysisFailure "fb-linter: compiler keyword identities are unavailable for " + RootPath: Exit Sub
    End If
    If Schema27Count("ST") > EMPTY_BODY_STATEMENT_LIMIT Then
        RecordAnalysisFailure "fb-linter: legacy keyword statement limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String RuleIds()
    ReDim Pending(0 To Schema27Count("ST"))
    ReDim RuleIds(0 To Schema27Count("ST"))
    Dim As Integer PendingCount
    Dim As LongInt RowIndex = Schema27First("ST")
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount, SourcesReady
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "legacy keyword statement work budget exceeded": Exit Do
        Dim As String KeywordText = EmptyBodyKeyword(RowIndex, KeywordNames())
        ' Classes 1 and 2 are compiler keyword and quirk-keyword tokens.
        ' An unknown identity cannot silently erase an otherwise wanted site.
        If Len(KeywordText) = 0 AndAlso (Schema27Number(RowIndex, 10) = 1 OrElse _
            Schema27Number(RowIndex, 10) = 2) Then
            FailureText = "compiler statement keyword identity is unavailable": Exit Do
        End If
        Dim As String RuleId = LegacyKeywordRule(KeywordText)
        If Len(RuleId) Then
            Dim As LongInt LanguageRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "compiler", "lang")
            Dim As LongInt LanguageValue = Schema27Number(LanguageRow, 4)
            If LanguageRow = 0 OrElse LanguageValue < 0 OrElse LanguageValue > 3 Then
                FailureText = "legacy keyword has no known compiler dialect": Exit Do
            End If
            ' FB_LANG is fb=0, deprecated=1, fblite=2, qb=3. Modern LET
            ' destructures an aggregate. Preserve QB CALL compatibility:
            ' it permits undeclared forward calls, unlike a bare identifier.
            If LanguageValue > 0 AndAlso (KeywordText <> "CALL" OrElse LanguageValue <> 3) Then
                If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) <> "parsed" Then
                    FailureText = "legacy keyword has no accepted statement ending": Exit Do
                End If
                If SourcesReady = 0 Then
                    DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
                    If Len(FailureText) Then Exit Do
                    SourcesReady = -1
                End If
                Dim As LongInt LocationRow = 0
                Dim As LongInt ExpansionId = Schema27Number(Schema27Find("MR", "statement", _
                    Schema27Value(RowIndex, 1), "start"), 3)
                Pending(PendingCount).NameText = KeywordText
                If ExpansionId > 0 Then
                    Dim As LongInt CapabilityRow = Schema27Find("CAP", _
                        LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "macro-reference-origins")
                    If Schema27Value(CapabilityRow, 3) <> "available" Then
                        FailureText = "legacy keyword expansion origins are unavailable": Exit Do
                    End If
                    If DeniedApiMacroSite(ExpansionId, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                    If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                        FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Else
                    LocationRow = ParsedKeywordLocation(RowIndex, FailureText)
                    If Len(FailureText) Then Exit Do
                    If LegacyKeywordAtLocation(LocationRow, KeywordText, Pending(PendingCount), SourceBytes(), _
                        VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                RuleIds(PendingCount) = RuleId
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: legacy keyword publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String MessageText, Category
        Dim As Integer Severity = SEVERITY_INFO
        Select Case RuleIds(Slot)
        Case "FBL-COMP-007"
            Category = "compatibility"
            MessageText = "Compiler-parsed legacy LET is an optional assignment prefix; preserve compatibility examples and review without an automatic rewrite."
        Case "FBL-COMP-008"
            Category = "compatibility"
            MessageText = "Compiler-parsed CALL is an optional prefix in deprecated/fblite; QB compatibility and undeclared forward calls are excluded. No automatic rewrite."
        Case Else
            Category = "decl": Severity = SEVERITY_WARNING
            MessageText = "A compiler-parsed initial-letter type directive assigns implicit types by identifier initials; review explicit declarations where compatibility permits."
        End Select
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            RuleIds(Slot), MessageText, Category, Severity
    Next Slot
End Sub

#EndIf
' end of fb_linter_legacy_keywords.bi
