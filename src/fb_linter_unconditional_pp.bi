' Project: fb-linter native preprocessing policies
' File: fb_linter_unconditional_pp.bi
' Purpose: Review evaluated #If guards written entirely with immutable tokens.
' Responsibilities: Native decisions, original token ranges and atomic advice.
' This file intentionally does NOT evaluate conditions, expand macros or delete code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNCONDITIONAL_PP_BI
#Define FB_LINTER_UNCONDITIONAL_PP_BI

Const UNCONDITIONAL_PP_WORK_LIMIT As LongInt = 268435456
Const UNCONDITIONAL_PP_ROW_LIMIT As LongInt = 1000000

' -------------------------------------------------------------------------
' Original token policy within the compiler's accepted condition range
' -------------------------------------------------------------------------

Function UnconditionalPPImmutable(ByRef SourceText As String, ByVal EscapesActive As Integer, _
    ByVal BooleanBindings As Integer, ByRef Immutable As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer First = 1, AfterLine, Position, AfterToken, SuffixPosition, BlockDepth
    Dim As Integer SawToken, SawBoolean
    Dim As String SourceLine, MaskedLine, Ch, WordText
    Immutable = -1
    Do While First <= Len(SourceText)
        AfterLine = First
        Do While AfterLine <= Len(SourceText)
            If Asc(SourceText, AfterLine) = 10 OrElse Asc(SourceText, AfterLine) = 13 Then Exit Do
            AfterLine += 1
        Loop
        SourceLine = Mid(SourceText, First, AfterLine - First)
        WorkLeft -= Len(SourceLine)
        ' The same reader used by other native-source policies owns nested
        ' comments, explicit !/$ literals and discarded continuation tails.
        If WorkLeft < 0 OrElse SourceMaskLine(SourceLine, BlockDepth, EscapesActive, _
            MaskedLine, 0, EscapesActive = 0, 0, -1, -1) = 0 Then
            FailureText = "preprocessor original token boundaries are unavailable": Return 0
        End If
        Position = 1
        Do While Position <= Len(MaskedLine)
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "preprocessor token budget exceeded": Return 0
            Ch = Mid(MaskedLine, Position, 1)
            If Ch = " " OrElse Ch = Chr(9) Then
                Position += 1: Continue Do
            End If
            SawToken = -1
            If Ch = "?" Then
                Position += 1: Continue Do
            End If
            If NumericSuffixToken(MaskedLine, Position, AfterToken, SuffixPosition) Then
                Position = AfterToken: Continue Do
            End If
            If ParserIsIdentStart(Ch) Then
                AfterToken = Position + 1
                Do While AfterToken <= Len(MaskedLine)
                    If ParserIsIdentChar(Mid(MaskedLine, AfterToken, 1)) = 0 Then Exit Do
                    AfterToken += 1
                Loop
                WordText = Mid(MaskedLine, Position, AfterToken - Position)
                Select Case WordText
                Case "AND", "ANDALSO", "OR", "ORELSE", "XOR", "EQV", "IMP", "NOT", "MOD", "SHL", "SHR", "__SHL", "__SHR"
                Case "TRUE", "FALSE", "__TRUE", "__FALSE": SawBoolean = -1
                Case Else: Immutable = 0
                End Select
                Position = AfterToken: Continue Do
            End If
            ' Syntax was already accepted by FBC. These are only immutable
            ' operator/literal-suffix characters, not a replacement parser.
            If InStr("()+-*/\^&=<>%!#", Ch) = 0 Then Immutable = 0
            Position += 1
        Loop
        First = AfterLine + 1
        If Mid(SourceText, AfterLine, 2) = Chr(13, 10) Then First += 1
    Loop
    If BlockDepth <> 0 OrElse SawToken = 0 Then
        FailureText = "preprocessor original condition is incomplete": Return 0
    End If
    ' QB's bare TRUE can be implicit string text. A name alone never proves
    ' the built-in Boolean constant, and users may redefine that constant.
    If SawBoolean AndAlso BooleanBindings = 0 Then Immutable = 0
    Return -1
End Function

Function UnconditionalPPStage(ByVal BranchRow As LongInt, ByVal DecisionRow As LongInt, _
    ByVal PendingIndex As Integer, Pending() As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef Immutable As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ExpressionRow, BooleanBindings, LocationRow
    Immutable = -1
    ' PPB precedes cExpression(), and PPD follows its consumption. The last E
    ' in that native interval is the final parser expression, including folded
    ' operators and parentheses. PPD by itself records only the last token.
    ' Check the interval and endpoint rather than treating its truth as proof.
    For RowIndex As LongInt = BranchRow + 1 To DecisionRow - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "preprocessor observation budget exceeded": Return 0
        Select Case Schema27Value(RowIndex, 0)
        Case "PPB", "PPD", "PPE"
            FailureText = "preprocessor expression observation interval is ambiguous": Return 0
        Case "E": ExpressionRow = RowIndex
        Case "B"
            If Schema27Value(RowIndex, 2) = "reference" Then
                Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(RowIndex, 1))
                Dim As String NameText = Schema27Value(SymbolRow, 2)
                ' CONST and LITERAL are the producer's &H400/&H800 flags.
                ' Origin and resolved type prevent a same-spelled user name
                ' from acquiring the built-in Boolean-literal exemption.
                If Schema27Value(SymbolRow, 3) = "constant" AndAlso _
                   Schema27Value(SymbolRow, 5) = "boolean" AndAlso Schema27Value(SymbolRow, 18) = "compiler" AndAlso _
                   (Schema27Number(SymbolRow, 10) And &H00000C00) = &H00000C00 AndAlso _
                   (NameText = "TRUE" OrElse NameText = "FALSE" OrElse NameText = "__TRUE" OrElse NameText = "__FALSE") Then
                    BooleanBindings += 1
                Else
                    Immutable = 0
                End If
            End If
        End Select
    Next RowIndex
    If Immutable = 0 Then Return -1
    LocationRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
    Dim As LongInt DirectiveRow = Schema27Find("LOC", "conditional", Schema27Value(BranchRow, 1), "directive")
    If ExpressionRow = 0 OrElse LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" OrElse _
       Schema27Value(LocationRow, 4) <> Schema27Value(BranchRow, 4) OrElse _
       Schema27Value(ExpressionRow, 3) <> Schema27Value(DecisionRow, 6) OrElse _
       Schema27Value(ExpressionRow, 6) <> Schema27Value(DecisionRow, 9) OrElse _
       Schema27Value(ExpressionRow, 7) <> Schema27Value(DecisionRow, 10) Then
        FailureText = "preprocessor final expression coverage is unavailable": Return 0
    End If
    If Schema27Value(DirectiveRow, 11) <> "mapped" OrElse Schema27Number(DirectiveRow, 5) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Schema27Number(DirectiveRow, 7) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Schema27Number(DirectiveRow, 6) >= CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Schema27Number(DirectiveRow, 8) >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "preprocessor opening coordinates are unavailable": Return 0
    End If
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(DirectiveRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Pending(PendingIndex).NameText = "IF"
    If DeniedNameAtLocation(DirectiveRow, PendingIndex, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Cursor.Offset = Schema27Number(DirectiveRow, 10)
    Cursor.LineNumber = Schema27Number(DirectiveRow, 7): Cursor.ColumnNumber = Schema27Number(DirectiveRow, 8)
    Cursor.Limit = Schema27Number(LocationRow, 10)
    Dim As LongInt SpanBytes = Cursor.Limit - Cursor.Offset
    If SpanBytes < 1 OrElse SpanBytes > LITERAL_SOURCE_RANGE_LIMIT OrElse Cursor.Limit > Len(SourceBytes(Cursor.FileSlot)) OrElse _
       Schema27Number(LocationRow, 9) < Cursor.Offset Then
        FailureText = "preprocessor original condition byte range is unavailable": Return 0
    End If
    Dim As String SourceText = Space(CInt(SpanBytes * 3))
    If Len(SourceText) <> SpanBytes * 3 Then FailureText = "preprocessor source allocation failed": Return 0
    Dim As Integer WrittenBytes, WrittenLength, ByteLength
    Dim As UInteger CodePoint
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If CodePoint > &H10FFFF Then
            SourceText[WrittenBytes] = CUByte(Asc(SourceBytes(Cursor.FileSlot), CInt(Cursor.Offset + 1)))
            WrittenLength = 1
        Else
            WrittenLength = SourceUnicodeWriteScalar(SourceText, WrittenBytes, CodePoint)
            If WrittenLength = 0 Then FailureText = "preprocessor decoded range exceeds its bound": Return 0
        End If
        WrittenBytes += WrittenLength
        If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If Cursor.LineNumber <> Schema27Number(LocationRow, 7) OrElse Cursor.ColumnNumber <> Schema27Number(LocationRow, 8) Then
        FailureText = "preprocessor bytes disagree with physical coordinates": Return 0
    End If
    SourceText = Left(SourceText, WrittenBytes)
    Dim As LongInt ContextRow = Schema27Find("OPT", Schema27Value(BranchRow, 5), "language-default", "escapestr")
    Dim As String EscapeText = Schema27Value(ContextRow, 4)
    If EscapeText <> "0" AndAlso EscapeText <> "-1" Then
        FailureText = "preprocessor literal escape state is unavailable": Return 0
    End If
    Return UnconditionalPPImmutable(SourceText, EscapeText = "-1", CInt(BooleanBindings), Immutable, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Accepted branch eligibility and bounded publication
' -------------------------------------------------------------------------

Sub RunUnconditionalPPChecks(ByRef RootPath As String)
    If SemanticUnconditionalPPEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: unconditional preprocessor policy requires complete compiler observations for " + RootPath: Exit Sub
    End If
    If Schema27RowCount > UNCONDITIONAL_PP_ROW_LIMIT Then
        RecordAnalysisFailure "fb-linter: unconditional preprocessor row limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As UByte MacroBranches(Any)
    ReDim MacroBranches(0 To Schema27RowCount)
    Dim As FormalSpanFinding Pending(Any)
    ReDim Pending(0 To Schema27Count("PPB"))
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount, Immutable
    Dim As LongInt WorkLeft = UNCONDITIONAL_PP_WORK_LIMIT, RowIndex = Schema27First("MI")
    ' Expansion belongs to the branch through native MI, even when folding
    ' discards that operand or the final expression has no physical range.
    Do While RowIndex > 0
        Dim As LongInt BranchRow = Schema27Find("PPB", Schema27Value(RowIndex, 6))
        Dim As LongInt DecisionRow = Schema27Find("PPD", Schema27Value(RowIndex, 6))
        ' MI retains the current branch while its body is parsed too. A body
        ' expansion does not make a literal condition configurable.
        If BranchRow > 0 AndAlso RowIndex > BranchRow AndAlso RowIndex < DecisionRow Then MacroBranches(BranchRow) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("PPB")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "preprocessor branch budget exceeded": Exit Do
        Dim As String BranchId = Schema27Value(RowIndex, 1)
        Dim As LongInt DecisionRow = Schema27Find("PPD", BranchId)
        If Schema27Value(RowIndex, 7) = "if" AndAlso Schema27Value(DecisionRow, 2) = "evaluated" AndAlso _
           MacroBranches(RowIndex) = 0 AndAlso Schema27Find("MR", "conditional", BranchId, "directive") = 0 Then
            If UnconditionalPPStage(RowIndex, DecisionRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                FileCount, Immutable, WorkLeft, FailureText) = 0 Then Exit Do
            If Immutable Then
                Pending(PendingCount).NameText = Schema27Value(DecisionRow, 3)
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: preprocessor publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String TruthText = IIf(Pending(Slot).NameText = "1", "true", "false")
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-PP-005", "This compiler-evaluated #If is always " + TruthText + " and uses only literal values and operators. Review the guard and its contents; no automatic deletion is safe.", "preprocessor"
    Next Slot
End Sub

#EndIf
' end of fb_linter_unconditional_pp.bi
