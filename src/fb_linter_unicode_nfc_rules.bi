' Project: fb-linter literal source policies
' File: fb_linter_unicode_nfc_rules.bi
' Purpose: Review non-NFC source spelling in compiler-owned string literals.
' Responsibilities: Native literal closure, fresh physical spans and atomic findings.
' This file intentionally does NOT normalize runtime values, expand escapes or edit source.
#Ifndef FB_LINTER_UNICODE_NFC_RULES_BI
#Define FB_LINTER_UNICODE_NFC_RULES_BI
#Include Once "fb_linter_unicode_nfc.bi"

Const NFC_LITERAL_WORK_LIMIT As LongInt = 32000000

Private Function NfcLiteralSource(ByRef Entry As ParsedLiteralInput, ByVal Unnecessary As Integer, _
    ByRef Site As FormalSpanFinding, ByRef SourceText As String, SourceBytes() As String, _
    VerifiedFiles() As LongInt, ByVal FileCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ' The same complete lexer receipt and physical-token proof used by the
    ' accepted quote policy apply here. Normalization uses the physical source
    ' snippet, not its cooked C value or the lexer's escape representation.
    If QuoteEscapeSite(Entry, Unnecessary, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String ExpressionText = LTrim(Str(Entry.ExpressionId)), MacroName
    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", ExpressionText, "range")
    Dim As LongInt MacroRow = Schema27Find("MR", "expression", ExpressionText, "start")
    If MacroRow > 0 Then
        If DeniedApiMacroSite(Schema27Number(MacroRow, 3), LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Return 0
        ' The reporting anchor is the macro name, but upstream normalizes the
        ' actual source invocation snippet. The native invocation range owns
        ' its argument bytes, including continuations; never scan outward from
        ' the name or normalize hidden replacement text instead.
        Dim As LongInt InvocationLocation = Schema27Find("LOC", "macro-attempt", Schema27Value(LocationRow, 2), "invocation")
        If Schema27Value(InvocationLocation, 11) <> "mapped" OrElse _
           Schema27Value(InvocationLocation, 4) <> Schema27Value(LocationRow, 4) OrElse _
           Schema27Number(InvocationLocation, 9) <> Schema27Number(LocationRow, 9) OrElse _
           Schema27Number(InvocationLocation, 10) < Schema27Number(LocationRow, 10) Then
            FailureText = "NFC macro invocation source is unavailable": Return 0
        End If
        LocationRow = InvocationLocation
    End If
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3))
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "NFC source lookup budget exceeded": Return 0
        If VerifiedFiles(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    If FileSlot > FileCount Then FailureText = "NFC physical source is unavailable": Return 0
    Return LiteralSourceDecode(SourceBytes(FileSlot), FileRow, LocationRow, SourceText, WorkLeft, FailureText)
End Function

Private Function NfcLiteralChanged(ByRef SourceText As String, ByRef Changed As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Changed = 0
    If Len(SourceText) > UNICODE_NFC_SCALAR_LIMIT Then FailureText = "NFC literal source exceeds its bound": Return 0
    Dim As ULong Scalars(), Normalized()
    ReDim Scalars(0 To Len(SourceText))
    Dim As Integer ScalarCount, Position = 1, ByteLength, OutputCount
    Do While Position <= Len(SourceText)
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "NFC source decoding budget exceeded": Return 0
        Dim As UInteger Scalar
        If SourceLengthReadScalar(SourceText, Position, 0, Scalar, ByteLength) = 0 Then
            FailureText = "NFC source decoding is unavailable": Return 0
        End If
        ' Legacy byte sources may contain opaque bytes with no declared Unicode
        ' interpretation. Do not invent a codepage or partially normalize them.
        If Scalar > &H10FFFF Then Return -1
        Scalars(ScalarCount) = CULng(Scalar): ScalarCount += 1: Position += ByteLength
    Loop
    If UnicodeNfcNormalize(Scalars(), ScalarCount, Normalized(), OutputCount, WorkLeft) = 0 Then
        FailureText = "NFC normalization input, allocation or work bound failed": Return 0
    End If
    If OutputCount <> ScalarCount Then Changed = -1: Return -1
    For Slot As Integer = 0 To ScalarCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "NFC comparison budget exceeded": Return 0
        If Scalars(Slot) <> Normalized(Slot) Then Changed = -1: Exit For
    Next Slot
    Return -1
End Function

Sub RunUnicodeNfcChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-STR-032"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "string") = 0 Then Exit Sub
    ' Non-ASCII advice has precedence only where it is actually enabled.
    ' A local allowance must not hide a separate normalization problem.
    Dim As Integer PreferAsciiPolicy = RuleIsEnabled("FBL-STR-019", "str")
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: NFC literal policy needs complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 2) = {"string-literal-inputs", "string-literal-lexemes", "parsed-macro-expressions"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: NFC literal policy needs " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount, WorkLeft = NFC_LITERAL_WORK_LIMIT, ByteCount
    ConstantInitializeReporting
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: NFC literal ownership is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Seen()
    Dim As FormalSpanFinding Sites()
    Dim As LongInt SiteCount
    ReDim Seen(0 To Schema27RowCount), Sites(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "NFC literal traversal budget exceeded": Exit For
        If Inputs(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt LexemeRow
        Dim As Integer Unnecessary, Changed
        If QuoteEscapeLexeme(Inputs(Slot), LexemeRow, Unnecessary, WorkLeft, FailureText) = 0 Then Exit For
        If Seen(LexemeRow) Then FailureText = "NFC literal lexeme has duplicate inputs": Exit For
        Seen(LexemeRow) = 1
        Dim As String SourceText
        If NfcLiteralSource(Inputs(Slot), Unnecessary, Sites(SiteCount), SourceText, SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If NfcLiteralChanged(SourceText, Changed, WorkLeft, FailureText) = 0 Then Exit For
        If Changed Then
            Dim As Integer Allowed = 0, QueryComplete
            If PreferAsciiPolicy Then
                Dim As String AsciiRule = "FBL-STR-019"
                Allowed = ConstantIncludedSuppressed(Sites(SiteCount).Path, _
                    Sites(SiteCount).LineNumber, AsciiRule, @QueryComplete)
                If QueryComplete = 0 Then FailureText = "NFC local allowance query is unavailable": Exit For
            End If
            If PreferAsciiPolicy = 0 OrElse Allowed Then SiteCount += 1
        End If
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "NFC literal closure budget exceeded": Exit Do
        If Schema27Value(RowIndex, 3) = "string-literal-lexeme" AndAlso Seen(RowIndex) = 0 Then
            FailureText = "NFC literal lexeme has no input owner": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Non-NFC Unicode sequence in literal source spelling. Visually equivalent text can have different binary values. Review intentional normalization-sensitive data; ASCII escapes and native String/WString/UString conversions are not rewritten."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: NFC publication budget exceeded for " + RootPath: Exit Sub
    For Slot As LongInt = 0 To SiteCount - 1
        With Sites(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "string", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_unicode_nfc_rules.bi
