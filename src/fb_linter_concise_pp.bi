' Project: fb-linter native preprocessing policies
' File: fb_linter_concise_pp.bi
' Purpose: Prefer concise directives for original single Defined conditions.
' Responsibilities: Native branch ownership, complete written tokens and atomic advice.
' This file intentionally does NOT evaluate conditions, expand macros or rewrite source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONCISE_PP_BI
#Define FB_LINTER_CONCISE_PP_BI

Const CONCISE_PP_WORK_LIMIT As LongInt = 268435456
Const CONCISE_PP_BRANCH_LIMIT As LongInt = 250000
Const CONCISE_PP_ROW_LIMIT As LongInt = 1000000
Const CONCISE_PP_TEXT_LIMIT As Integer = 65536

Declare Function ConcisePPShape(ByRef Written As String, ByRef NameText As String, _
    ByRef Inverted As Integer, ByVal RemActive As Integer = 0, ByVal FoundRem As Integer Ptr = 0) As Integer

' -------------------------------------------------------------------------
' Complete original logical line, anchored at a native directive token
' -------------------------------------------------------------------------

Function ConcisePPOriginal(ByVal BranchRow As LongInt, ByVal PendingIndex As Integer, _
    Pending() As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef Written As String, ByRef EndByte As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt DirectiveRow = Schema27Find("LOC", "conditional", Schema27Value(BranchRow, 1), "directive")
    If Schema27Value(DirectiveRow, 11) <> "mapped" OrElse _
       Schema27Value(DirectiveRow, 4) <> Schema27Value(BranchRow, 4) Then
        FailureText = "concise preprocessor directive source is unavailable": Return 0
    End If
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(DirectiveRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Pending(PendingIndex).NameText = UCase(Schema27Value(BranchRow, 7))
    If DeniedNameAtLocation(DirectiveRow, PendingIndex, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Cursor.Offset = Schema27Number(DirectiveRow, 10)
    Cursor.LineNumber = Schema27Number(DirectiveRow, 7): Cursor.ColumnNumber = Schema27Number(DirectiveRow, 8)
    Dim As LongInt EscapeRow = Schema27Find("OPT", Schema27Value(BranchRow, 5), "language-default", "escapestr")
    Dim As LongInt RemRow = Schema27Find("OPT", Schema27Value(BranchRow, 5), "language-policy", "remkeyword-active")
    Dim As String EscapeText = Schema27Value(EscapeRow, 4), RemText = Schema27Value(RemRow, 4)
    If Schema20Choice(EscapeText, "|0|1|-1|") = 0 OrElse Schema20Choice(RemText, "|0|1|") = 0 Then
        FailureText = "concise preprocessor lexical configuration is unavailable": Return 0
    End If
    Dim As Integer EscapesActive = EscapeText <> "0", RemActive = RemText = "1"
    Dim As Integer BlockDepth, ContinuationByte, WrittenBytes, ByteLength, ScalarBytes
    Dim As UInteger CodePoint
    Dim As String SourceLine, MaskedLine
    Written = ""
    Do
        ' The shared source masker follows the actual lexer's discarded
        ' continuation tail and nested block comments. Reading only PPD's last
        ' token would lose inactive conditions and prefixes folded by FBC.
        SourceLine = Space(CONCISE_PP_TEXT_LIMIT): WrittenBytes = 0
        If Len(SourceLine) <> CONCISE_PP_TEXT_LIMIT Then
            FailureText = "concise preprocessor source allocation failed": Return 0
        End If
        Do While Cursor.Offset < Cursor.Limit
            If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
            If CodePoint = 10 OrElse CodePoint = 13 Then Exit Do
            If WrittenBytes > CONCISE_PP_TEXT_LIMIT - 4 Then
                FailureText = "concise preprocessor physical line limit exceeded": Return 0
            End If
            If CodePoint > &H10FFFF Then
                SourceLine[WrittenBytes] = CUByte(Asc(SourceBytes(Cursor.FileSlot), CInt(Cursor.Offset + 1)))
                ScalarBytes = 1
            Else
                ScalarBytes = SourceUnicodeWriteScalar(SourceLine, WrittenBytes, CodePoint)
                If ScalarBytes < 1 Then FailureText = "concise preprocessor source scalar is unavailable": Return 0
            End If
            WrittenBytes += ScalarBytes
            If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
        Loop
        SourceLine = Left(SourceLine, WrittenBytes)
        ContinuationByte = 0
        ' REM may be a queried keyword or a field in a method-free record.
        ' Only the complete single-query grammar can establish a trailing REM
        ' comment here. A generic statement masker would lose Record.Rem.
        Dim As Integer MaskAccepted = SourceMaskLine(SourceLine, BlockDepth, EscapesActive, MaskedLine, _
            0, EscapesActive = 0, 0, 0, -1, @ContinuationByte)
        If Len(Written) > CONCISE_PP_TEXT_LIMIT - Len(MaskedLine) - 1 Then
            FailureText = "concise preprocessor condition limit exceeded": Return 0
        End If
        Written += MaskedLine + " "
        EndByte = Cursor.Offset
        Dim As String CheckName
        Dim As Integer CheckInverted, FoundRem
        If ConcisePPShape(Written, CheckName, CheckInverted, RemActive, @FoundRem) AndAlso FoundRem Then Exit Do
        If MaskAccepted = 0 Then
            ' An invalid inactive literal is not a candidate. An unmatched
            ' quote inside an actual trailing REM comment was handled above.
            Written = "": Return -1
        End If
        If BlockDepth = 0 AndAlso ContinuationByte = 0 Then Exit Do
        If Cursor.Offset >= Cursor.Limit Then Written = "": Exit Do
        If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' A narrow grammar, not an evaluator or a second conditional parser
' -------------------------------------------------------------------------

Sub ConcisePPSpace(ByRef Written As String, ByRef Position As Integer)
    Do While Position <= Len(Written)
        If Mid(Written, Position, 1) <> " " AndAlso Mid(Written, Position, 1) <> Chr(9) Then Exit Do
        Position += 1
    Loop
End Sub

Function ConcisePPWord(ByRef Written As String, ByRef Position As Integer) As String
    Dim As Integer First = Position
    If ParserIsIdentStart(Mid(Written, Position, 1)) = 0 Then Return ""
    Position += 1
    Do While Position <= Len(Written)
        If ParserIsIdentChar(Mid(Written, Position, 1)) = 0 Then Exit Do
        Position += 1
    Loop
    If Position - First > 128 Then Return ""
    Return Mid(Written, First, Position - First)
End Function

Function ConcisePPShape(ByRef Written As String, ByRef NameText As String, ByRef Inverted As Integer, _
    ByVal RemActive As Integer, ByVal FoundRem As Integer Ptr) As Integer
    Dim As Integer Position = 1, Depth, HadPart
    Inverted = 0: NameText = ""
    If FoundRem <> 0 Then *FoundRem = 0
    Do
        ConcisePPSpace Written, Position
        If Mid(Written, Position, 1) = "(" Then
            Depth += 1: Position += 1
        Else
            Dim As String WordText = ConcisePPWord(Written, Position)
            If WordText = "NOT" Then
                Inverted = Not Inverted
            ElseIf WordText = "DEFINED" Then
                Exit Do
            Else
                Return 0
            End If
        End If
    Loop
    ConcisePPSpace Written, Position
    ' FreeBASIC requires parentheses around Defined's operand, unlike C.
    If Mid(Written, Position, 1) <> "(" Then Return 0
    Position += 1: Depth += 1
    ConcisePPSpace Written, Position
    If Mid(Written, Position, 1) = "." Then
        NameText = ".": Position += 1
        If Mid(Written, Position, 1) = "." Then NameText += ".": Position += 1
    End If
    Do
        ConcisePPSpace Written, Position
        Dim As String PartText = ConcisePPWord(Written, Position)
        If Len(PartText) = 0 Then Return 0
        NameText += PartText: HadPart = -1
        Select Case Mid(Written, Position, 1)
        Case "%", "&", "!", "#", "$"
            NameText += Mid(Written, Position, 1): Position += 1
        End Select
        ConcisePPSpace Written, Position
        If Mid(Written, Position, 1) <> "." Then Exit Do
        NameText += ".": Position += 1
    Loop
    Do
        ConcisePPSpace Written, Position
        If Mid(Written, Position, 1) <> ")" Then Exit Do
        Depth -= 1: Position += 1
        If Depth < 0 Then Return 0
    Loop
    If HadPart = 0 OrElse Depth <> 0 Then Return 0
    If Position > Len(Written) Then Return -1
    If RemActive = 0 Then Return 0
    ' The directive parser handles a trailing REM after cExpression(). Inside
    ' Defined's parentheses the same spelling belongs to its name lookup.
    If ConcisePPWord(Written, Position) <> "REM" Then Return 0
    Select Case Mid(Written, Position, 1)
    Case "%", "&", "!", "#", "$", ".": Return 0
    End Select
    If FoundRem <> 0 Then *FoundRem = -1
    Return -1
End Function

' -------------------------------------------------------------------------
' Native ownership and staged publication
' -------------------------------------------------------------------------

Type ConcisePPNativeInput
    LastExpression As LongInt
    ProbeRow As LongInt
    ProbeCount As Integer
    HadExpansion As Integer
End Type

Function ConcisePPInputs(Inputs() As ConcisePPNativeInput, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Inputs(0 To Schema27RowCount)
    Dim As LongInt CurrentBranch
    For RowIndex As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "concise preprocessor input budget exceeded": Return 0
        Select Case Schema27Value(RowIndex, 0)
        Case "PPB"
            If CurrentBranch > 0 Then FailureText = "concise preprocessor condition interval is ambiguous": Return 0
            CurrentBranch = RowIndex
        Case "PPD"
            If Schema27Value(CurrentBranch, 1) <> Schema27Value(RowIndex, 1) Then
                FailureText = "concise preprocessor condition decision is unavailable": Return 0
            End If
            CurrentBranch = 0
        Case "E"
            If CurrentBranch > 0 Then Inputs(CurrentBranch).LastExpression = RowIndex
        Case "MI"
            If CurrentBranch > 0 Then Inputs(CurrentBranch).HadExpansion = -1
        Case "PPT"
            Dim As LongInt BranchRow = Schema27Find("PPB", Schema27Value(RowIndex, 2))
            If BranchRow > 0 Then
                Inputs(BranchRow).ProbeRow = RowIndex
                Inputs(BranchRow).ProbeCount += 1
            End If
        End Select
    Next RowIndex
    If CurrentBranch > 0 Then FailureText = "concise preprocessor condition is unfinished": Return 0
    Return -1
End Function

Function ConcisePPNormalize(ByRef SourceText As String, ByVal RemActive As Integer, _
    ByRef Written As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer First = 1, AfterLine, BlockDepth, EscapesActive
    Written = ""
    Do While First <= Len(SourceText)
        AfterLine = First
        Do While AfterLine <= Len(SourceText)
            If Asc(SourceText, AfterLine) = 10 OrElse Asc(SourceText, AfterLine) = 13 Then Exit Do
            AfterLine += 1
        Loop
        Dim As String SourceLine = Mid(SourceText, First, AfterLine - First), MaskedLine
        WorkLeft -= Len(SourceLine)
        If WorkLeft < 0 OrElse SourceMaskLine(SourceLine, BlockDepth, EscapesActive, MaskedLine, _
            0, -1, 0, RemActive, -1) = 0 Then
            FailureText = "concise preprocessor native token range is unavailable": Return 0
        End If
        If Len(Written) > CONCISE_PP_TEXT_LIMIT - Len(MaskedLine) - 1 Then
            FailureText = "concise preprocessor native condition limit exceeded": Return 0
        End If
        Written += MaskedLine + " "
        First = AfterLine + 1
        If Mid(SourceText, AfterLine, 2) = Chr(13, 10) Then First += 1
    Loop
    If BlockDepth <> 0 Then FailureText = "concise preprocessor native comment range is incomplete": Return 0
    Return -1
End Function

Function ConcisePPProof(ByVal BranchRow As LongInt, ByVal DecisionRow As LongInt, _
    ByVal EndByte As LongInt, ByRef InputRow As ConcisePPNativeInput, ByRef NameText As String, _
    ByVal Inverted As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String StatusText = Schema27Value(DecisionRow, 2)
    If StatusText = "parent-inactive" Then
        If InputRow.LastExpression OrElse InputRow.ProbeCount OrElse InputRow.HadExpansion Then
            FailureText = "concise preprocessor inactive condition has evaluated inputs": Return 0
        End If
        Return -1
    End If
    If StatusText <> "evaluated" OrElse InputRow.ProbeCount <> 1 OrElse InputRow.LastExpression = 0 Then
        FailureText = "concise preprocessor selected Defined input is unavailable": Return 0
    End If
    Dim As LongInt DirectiveRow = Schema27Find("LOC", "conditional", Schema27Value(BranchRow, 1), "directive")
    Dim As LongInt ExpressionRow = Schema27Find("LOC", "expression", Schema27Value(InputRow.LastExpression, 1), "range")
    Dim As LongInt ProbeRow = Schema27Find("LOC", "defined-probe", Schema27Value(InputRow.ProbeRow, 1), "range")
    If Schema27Value(ExpressionRow, 11) <> "mapped" OrElse Schema27Value(ProbeRow, 11) <> "mapped" OrElse _
       Schema27Value(ExpressionRow, 4) <> Schema27Value(BranchRow, 4) OrElse _
       Schema27Value(ProbeRow, 4) <> Schema27Value(BranchRow, 4) OrElse _
       Schema27Number(ExpressionRow, 9) < Schema27Number(DirectiveRow, 10) OrElse _
       Schema27Number(ExpressionRow, 10) > EndByte OrElse _
       Schema27Number(ProbeRow, 9) < Schema27Number(ExpressionRow, 9) OrElse _
       Schema27Number(ProbeRow, 10) > Schema27Number(ExpressionRow, 10) OrElse _
       Schema27Find("MR", "defined-probe", Schema27Value(InputRow.ProbeRow, 1), "name") > 0 OrElse _
       Schema27Value(InputRow.LastExpression, 3) <> Schema27Value(DecisionRow, 6) OrElse _
       Schema27Value(InputRow.LastExpression, 6) <> Schema27Value(DecisionRow, 9) OrElse _
       Schema27Value(InputRow.LastExpression, 7) <> Schema27Value(DecisionRow, 10) Then
        FailureText = "concise preprocessor original Defined coverage is unavailable": Return 0
    End If
    ' An evaluated query has two independent native receipts: the final
    ' expression range and the name probed without expansion. Decode both
    ' against verified bytes, rather than trusting their presence or bounds.
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(ProbeRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String SourceText, Written, NativeName
    Dim As Integer NativeInverted
    If Schema27Number(ProbeRow, 10) - Schema27Number(ProbeRow, 9) > 4 * CONCISE_PP_TEXT_LIMIT OrElse _
       Schema27Number(ExpressionRow, 10) - Schema27Number(ExpressionRow, 9) > 4 * CONCISE_PP_TEXT_LIMIT Then
        FailureText = "concise preprocessor native byte range limit exceeded": Return 0
    End If
    If LiteralSourceDecode(SourceBytes(Cursor.FileSlot), Cursor.FileRow, ProbeRow, SourceText, WorkLeft, FailureText) = 0 Then Return 0
    If ConcisePPNormalize(SourceText, 0, Written, WorkLeft, FailureText) = 0 Then Return 0
    Written = "DEFINED(" + Written + ")"
    If ConcisePPShape(Written, NativeName, NativeInverted) = 0 OrElse NativeName <> NameText OrElse NativeInverted Then
        FailureText = "concise preprocessor probed spelling disagrees with original condition": Return 0
    End If
    If LiteralSourceDecode(SourceBytes(Cursor.FileSlot), Cursor.FileRow, ExpressionRow, SourceText, WorkLeft, FailureText) = 0 Then Return 0
    If ConcisePPNormalize(SourceText, 0, Written, WorkLeft, FailureText) = 0 Then Return 0
    If ConcisePPShape(Written, NativeName, NativeInverted) = 0 OrElse NativeName <> NameText OrElse NativeInverted <> Inverted Then
        FailureText = "concise preprocessor selected expression disagrees with original condition": Return 0
    End If
    Return -1
End Function

Sub RunConcisePPChecks(ByRef RootPath As String)
    If SemanticConcisePPEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: concise preprocessor policy requires complete compiler observations for " + RootPath: Exit Sub
    End If
    Dim As LongInt BranchCount = Schema27Count("PPB")
    If BranchCount > CONCISE_PP_BRANCH_LIMIT OrElse Schema27RowCount > CONCISE_PP_ROW_LIMIT Then
        RecordAnalysisFailure "fb-linter: concise preprocessor branch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending(Any)
    ReDim Pending(0 To CInt(BranchCount))
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount, Inverted
    Dim As LongInt WorkLeft = CONCISE_PP_WORK_LIMIT
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ConcisePPNativeInput Inputs(Any)
    If ConcisePPInputs(Inputs(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("PPB")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "concise preprocessor observation budget exceeded": Exit Do
        Dim As String BranchId = Schema27Value(RowIndex, 1), KindText = Schema27Value(RowIndex, 7)
        Dim As LongInt DecisionRow = Schema27Find("PPD", BranchId)
        If (KindText = "if" OrElse KindText = "elseif") AndAlso _
           Schema27Find("MR", "conditional", BranchId, "directive") = 0 Then
            Dim As String Written, NameText
            Dim As LongInt EndByte
            If ConcisePPOriginal(RowIndex, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                FileCount, Written, EndByte, WorkLeft, FailureText) = 0 Then Exit Do
            Dim As Integer RemActive = Schema27Value(Schema27Find("OPT", Schema27Value(RowIndex, 5), "language-policy", "remkeyword-active"), 4) = "1"
            If Inputs(RowIndex).HadExpansion = 0 AndAlso ConcisePPShape(Written, NameText, Inverted, RemActive) Then
                If ConcisePPProof(RowIndex, DecisionRow, EndByte, Inputs(RowIndex), NameText, Inverted, _
                    SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Dim As String DirectiveText = IIf(KindText = "if", "#If", "#ElseIf")
                DirectiveText += IIf(Inverted, "NDef", "Def")
                Pending(PendingCount).NameText = DirectiveText + " " + NameText
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: concise preprocessor publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-PP-007", "Prefer " + Pending(Slot).NameText + " for this single original Defined condition. " + _
            "Retain comments and continuations when editing; no automatic rewrite is offered.", "preprocessor"
    Next Slot
End Sub

#EndIf
' end of fb_linter_concise_pp.bi
