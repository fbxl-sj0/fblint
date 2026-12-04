' Project: fb-linter native preprocessing policies
' File: fb_linter_redundant_pp.bi
' Purpose: Review repeated guards within a compiler-selected ancestor branch.
' Responsibilities: Guard identities, mutation barriers and physical advice.
' This file intentionally does NOT evaluate conditions, expand macros or delete code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_REDUNDANT_PP_BI
#Define FB_LINTER_REDUNDANT_PP_BI

' The accepted model is read-only. These indexes belong to one synchronous
' analysis, like the other semantic consumers. A skipped source span is a
' barrier too: the inactive scanner does not emit its Define/Undef events.
Const REDUNDANT_PP_WORK_LIMIT As LongInt = 268435456
Const REDUNDANT_PP_ROW_LIMIT As LongInt = 1000000
Const REDUNDANT_PP_BRANCH_LIMIT As Integer = 250000
' Bound both decoded conditions and length-prefixed identity keys to 64 KiB.
Const REDUNDANT_PP_KEY_LIMIT As Integer = 65536

Type RedundantPPGuard
    BranchRow As LongInt
    DecisionRow As LongInt
    Kind As Integer
    Identity As String
End Type

' -------------------------------------------------------------------------
' Original condition spelling and compiler-resolved identity
' -------------------------------------------------------------------------

Function RedundantPPAppend(ByRef Identity As String, ByRef Part As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Prefix = LTrim(Str(Len(Part))) + ":"
    WorkLeft -= Len(Identity) + Len(Prefix) + Len(Part)
    If WorkLeft < 0 OrElse Len(Part) > REDUNDANT_PP_KEY_LIMIT - Len(Identity) - Len(Prefix) Then
        FailureText = "redundant preprocessor identity budget exceeded": Return 0
    End If
    Identity += Prefix + Part
    Return -1
End Function

Function RedundantPPSourceKey(ByVal DirectiveRow As LongInt, ByVal EndRow As LongInt, _
    ByVal ContextRow As LongInt, ByVal PendingIndex As Integer, Pending() As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef Identity As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Value(DirectiveRow, 11) <> "mapped" OrElse Schema27Value(EndRow, 11) <> "mapped" OrElse _
       Schema27Value(DirectiveRow, 4) <> Schema27Value(EndRow, 4) Then
        FailureText = "redundant preprocessor physical condition coverage is unavailable": Return 0
    End If
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(DirectiveRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    If DeniedNameAtLocation(DirectiveRow, PendingIndex, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Cursor.Offset = Schema27Number(DirectiveRow, 10)
    Cursor.LineNumber = Schema27Number(DirectiveRow, 7): Cursor.ColumnNumber = Schema27Number(DirectiveRow, 8)
    Cursor.Limit = Schema27Number(EndRow, 10)
    Dim As LongInt SpanBytes = Cursor.Limit - Cursor.Offset
    If SpanBytes < 1 OrElse SpanBytes > REDUNDANT_PP_KEY_LIMIT OrElse Cursor.Limit > Len(SourceBytes(Cursor.FileSlot)) OrElse _
       Schema27Number(EndRow, 9) < Cursor.Offset Then
        FailureText = "redundant preprocessor original byte range is unavailable": Return 0
    End If
    Dim As String SourceText = Space(CInt(SpanBytes * 3))
    If Len(SourceText) <> SpanBytes * 3 Then FailureText = "redundant preprocessor source allocation failed": Return 0
    Dim As Integer WrittenBytes, WrittenLength, ByteLength
    Dim As UInteger CodePoint
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If CodePoint > &H10FFFF Then
            SourceText[WrittenBytes] = CUByte(Asc(SourceBytes(Cursor.FileSlot), CInt(Cursor.Offset + 1)))
            WrittenLength = 1
        Else
            WrittenLength = SourceUnicodeWriteScalar(SourceText, WrittenBytes, CodePoint)
            If WrittenLength = 0 Then FailureText = "redundant preprocessor decoded range exceeds its bound": Return 0
        End If
        WrittenBytes += WrittenLength
        If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If Cursor.LineNumber <> Schema27Number(EndRow, 7) OrElse Cursor.ColumnNumber <> Schema27Number(EndRow, 8) Then
        FailureText = "redundant preprocessor bytes disagree with physical coordinates": Return 0
    End If
    SourceText = Left(SourceText, WrittenBytes)
    Dim As LongInt EscapeRow = Schema27Find("OPT", Schema27Value(ContextRow, 1), "language-default", "escapestr")
    Dim As String EscapeText = Schema27Value(EscapeRow, 4)
    If EscapeText <> "0" AndAlso EscapeText <> "-1" Then
        FailureText = "redundant preprocessor literal escape state is unavailable": Return 0
    End If
    Dim As Integer EscapesActive = (EscapeText = "-1")
    Dim As Integer BlockDepth, First = 1, AfterLine
    Dim As String SourceLine, MaskedLine, WrittenCondition
    Do While First <= Len(SourceText)
        AfterLine = First
        Do While AfterLine <= Len(SourceText)
            If Asc(SourceText, AfterLine) = 10 OrElse Asc(SourceText, AfterLine) = 13 Then Exit Do
            AfterLine += 1
        Loop
        SourceLine = Mid(SourceText, First, AfterLine - First)
        WorkLeft -= Len(SourceLine)
        ' Literal spelling is retained. Masking both strings as "?" would
        ' incorrectly equate conditions comparing different string values.
        If WorkLeft < 0 OrElse SourceMaskLine(SourceLine, BlockDepth, EscapesActive, _
            MaskedLine, -1, EscapesActive = 0, 0, -1, -1) = 0 Then
            FailureText = "redundant preprocessor original tokens are unavailable": Return 0
        End If
        MaskedLine = Trim(MaskedLine, Any " " + Chr(9))
        If Len(MaskedLine) Then
            If Len(WrittenCondition) Then WrittenCondition += " "
            WrittenCondition += MaskedLine
        End If
        First = AfterLine + 1
        If Mid(SourceText, AfterLine, 2) = Chr(13, 10) Then First += 1
    Loop
    If BlockDepth <> 0 OrElse Len(WrittenCondition) = 0 Then
        FailureText = "redundant preprocessor original condition is incomplete": Return 0
    End If
    Return RedundantPPAppend(Identity, WrittenCondition, WorkLeft, FailureText)
End Function

Function RedundantPPStage(ByRef Guard As RedundantPPGuard, ByVal PendingIndex As Integer, _
    Pending() As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BranchRow = Guard.BranchRow
    Dim As LongInt DecisionRow = Guard.DecisionRow
    Dim As LongInt ExpressionRow, ProbeRow, ProbeCount, MacroCount, EndRow, PhysicalEndRow
    Dim As String KindText = Schema27Value(BranchRow, 7)
    Dim As String Part
    If Schema27Value(DecisionRow, 2) <> "evaluated" OrElse _
       Schema27Find("MR", "conditional", Schema27Value(BranchRow, 1), "directive") > 0 Then Return -1
    Select Case KindText
    Case "if", "elseif": Guard.Kind = 1
    Case "ifdef", "elseifdef": Guard.Kind = 2
    Case "ifndef", "elseifndef": Guard.Kind = 3
    Case Else: Return -1
    End Select
    For RowIndex As LongInt = BranchRow + 1 To DecisionRow - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "redundant preprocessor observation budget exceeded": Return 0
        Select Case Schema27Value(RowIndex, 0)
        Case "PPB", "PPD", "PPE"
            FailureText = "redundant preprocessor condition interval is ambiguous": Return 0
        Case "E"
            ExpressionRow = RowIndex
            Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(RowIndex, 1), "range")
            If Schema27Value(LocationRow, 11) = "mapped" AndAlso _
               Schema27Value(LocationRow, 4) = Schema27Value(BranchRow, 4) AndAlso _
               Schema27Value(RowIndex, 3) = Schema27Value(DecisionRow, 6) AndAlso _
               Schema27Value(RowIndex, 6) = Schema27Value(DecisionRow, 9) AndAlso _
               Schema27Value(RowIndex, 7) = Schema27Value(DecisionRow, 10) Then PhysicalEndRow = LocationRow
        Case "B"
            If Schema27Value(RowIndex, 2) = "reference" Then
                Part = "B:" + Schema27Value(RowIndex, 1)
                If RedundantPPAppend(Guard.Identity, Part, WorkLeft, FailureText) = 0 Then Return 0
            End If
        Case "PPT"
            ProbeRow = RowIndex: ProbeCount += 1
            Part = Schema27Key("P", UCase(Schema27Value(RowIndex, 5)), Schema27Value(RowIndex, 4), Schema27Value(RowIndex, 6))
            If RedundantPPAppend(Guard.Identity, Part, WorkLeft, FailureText) = 0 Then Return 0
        Case "MI"
            MacroCount += 1
            Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(RowIndex, 3))
            Dim As String DefinitionKind = Schema27Value(DefinitionRow, 6)
            ' Callback definitions can read position, counters or compiler
            ' state. Even equal expanded text is not an immutability proof.
            If Schema27Value(RowIndex, 7) <> "normal" OrElse _
               (DefinitionKind <> "text" AndAlso DefinitionKind <> "tokens") Then
                Guard.Kind = 0: Guard.Identity = "": Return -1
            End If
            Dim As LongInt ResultRow = Schema27Find("ME", Schema27Value(RowIndex, 1))
            If Schema27Value(ResultRow, 2) <> "expanded" Then
                Guard.Kind = 0: Guard.Identity = "": Return -1
            End If
            Part = Schema27Key("M", Schema27Value(RowIndex, 3), Schema27Value(ResultRow, 3), Schema27Value(ResultRow, 5))
            If RedundantPPAppend(Guard.Identity, Part, WorkLeft, FailureText) = 0 Then Return 0
        End Select
    Next RowIndex
    If Guard.Kind = 1 Then
        EndRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
        ' A folded macro-leading expression can lose its whole range while
        ' its last physical operand still ends at the native decision token.
        ' That operand proves the original endpoint, not the replacement.
        If MacroCount > 0 AndAlso PhysicalEndRow > 0 AndAlso _
           (Schema27Value(EndRow, 11) <> "mapped" OrElse _
            Schema27Value(EndRow, 7) <> Schema27Value(DecisionRow, 9) OrElse _
            Schema27Value(EndRow, 8) <> Schema27Value(DecisionRow, 10)) Then EndRow = PhysicalEndRow
        ' A bare macro with no physical terminal operand remains unproved.
        If MacroCount > 0 AndAlso Schema27Value(EndRow, 11) <> "mapped" Then
            Guard.Kind = 0: Guard.Identity = "": Return -1
        End If
        If ExpressionRow = 0 OrElse EndRow = 0 OrElse _
           Schema27Value(EndRow, 4) <> Schema27Value(BranchRow, 4) OrElse _
           Schema27Value(EndRow, 7) <> Schema27Value(DecisionRow, 9) OrElse _
           Schema27Value(EndRow, 8) <> Schema27Value(DecisionRow, 10) Then
            FailureText = "redundant preprocessor final expression coverage is unavailable": Return 0
        End If
    Else
        If ProbeCount <> 1 OrElse Schema27Value(ProbeRow, 2) <> Schema27Value(BranchRow, 1) OrElse _
           Schema27Value(ProbeRow, 8) <> Schema27Value(DecisionRow, 6) OrElse _
           Schema27Value(ProbeRow, 11) <> Schema27Value(DecisionRow, 9) OrElse _
           Schema27Value(ProbeRow, 12) <> Schema27Value(DecisionRow, 10) Then
            FailureText = "redundant preprocessor defined-name coverage is unavailable": Return 0
        End If
        EndRow = Schema27Find("LOC", "defined-probe", Schema27Value(ProbeRow, 1), "range")
    End If
    Dim As LongInt DirectiveRow = Schema27Find("LOC", "conditional", Schema27Value(BranchRow, 1), "directive")
    If Schema27Value(DirectiveRow, 4) <> Schema27Value(BranchRow, 4) Then
        FailureText = "redundant preprocessor directive ownership is unavailable": Return 0
    End If
    Pending(PendingIndex).NameText = UCase(KindText)
    Dim As LongInt ContextRow = Schema27Find("CTX", Schema27Value(BranchRow, 5))
    Return RedundantPPSourceKey(DirectiveRow, EndRow, ContextRow, PendingIndex, Pending(), _
        SourceBytes(), VerifiedFiles(), FileCount, Guard.Identity, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Native ancestor proof and bounded, atomic publication
' -------------------------------------------------------------------------

Sub RunRedundantPPChecks(ByRef RootPath As String)
    If SemanticRedundantPPEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: redundant preprocessor policy requires complete compiler observations for " + RootPath: Exit Sub
    End If
    Dim As LongInt BranchCount = Schema27Count("PPB")
    If Schema27RowCount > REDUNDANT_PP_ROW_LIMIT OrElse BranchCount > REDUNDANT_PP_BRANCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: redundant preprocessor ownership limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As RedundantPPGuard Guards(Any)
    ReDim Guards(0 To CInt(BranchCount))
    Dim As Integer GuardByRow(Any), Barriers(Any), AncestorLines(Any)
    ReDim GuardByRow(0 To Schema27RowCount): ReDim Barriers(0 To Schema27RowCount)
    ReDim AncestorLines(0 To CInt(BranchCount))
    Dim As FormalSpanFinding Sites(Any), Pending(Any)
    ReDim Sites(0 To CInt(BranchCount)): ReDim Pending(0 To CInt(BranchCount))
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, GuardCount, PendingCount
    Dim As LongInt WorkLeft = REDUNDANT_PP_WORK_LIMIT
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For RowIndex As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "redundant preprocessor indexing budget exceeded": Exit For
        Barriers(RowIndex) = Barriers(RowIndex - 1)
        Select Case Schema27Value(RowIndex, 0)
        Case "ML", "MI", "PPS", "SRC": Barriers(RowIndex) += 1
        Case "B"
            If Schema27Value(RowIndex, 2) = "declaration" Then Barriers(RowIndex) += 1
        Case "PPB"
            GuardCount += 1: GuardByRow(RowIndex) = GuardCount
            Guards(GuardCount).BranchRow = RowIndex
            Guards(GuardCount).DecisionRow = Schema27Find("PPD", Schema27Value(RowIndex, 1))
            If RedundantPPStage(Guards(GuardCount), GuardCount, Sites(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
        End Select
    Next RowIndex
    For Slot As Integer = 1 To GuardCount
        If Len(FailureText) Then Exit For
        If Guards(Slot).Kind = 0 Then Continue For
        Dim As LongInt ChildRow = Guards(Slot).BranchRow
        Dim As LongInt ParentRow = Schema27Find("PPB", Schema27Value(ChildRow, 2))
        Dim As LongInt StepsLeft = BranchCount
        Do While ParentRow > 0
            WorkLeft -= 1: StepsLeft -= 1
            If WorkLeft < 0 OrElse StepsLeft < 0 OrElse ParentRow >= ChildRow Then
                FailureText = "redundant preprocessor ancestry budget exceeded": Exit Do
            End If
            Dim As Integer ParentSlot = GuardByRow(ParentRow)
            If ParentSlot < 1 Then FailureText = "redundant preprocessor ancestor identity is unavailable": Exit Do
            Dim As LongInt DecisionRow = Guards(ParentSlot).DecisionRow
            If Guards(ParentSlot).Kind > 0 AndAlso Schema27Value(DecisionRow, 4) = "1" AndAlso _
               Schema27Value(DecisionRow, 3) = "1" AndAlso DecisionRow < ChildRow AndAlso _
               Schema27Value(ParentRow, 4) = Schema27Value(ChildRow, 4) AndAlso _
               Schema27Value(ParentRow, 5) = Schema27Value(ChildRow, 5) AndAlso _
               Barriers(ChildRow - 1) = Barriers(DecisionRow) Then
                Dim As Integer SameFamily = ((Guards(Slot).Kind = 1) = (Guards(ParentSlot).Kind = 1))
                WorkLeft -= Len(Guards(Slot).Identity) + Len(Guards(ParentSlot).Identity)
                If WorkLeft < 0 Then FailureText = "redundant preprocessor comparison budget exceeded": Exit Do
                If SameFamily AndAlso Guards(Slot).Identity = Guards(ParentSlot).Identity Then
                    Dim As String TruthText = IIf(Guards(Slot).Kind = Guards(ParentSlot).Kind, "1", "0")
                    If Schema27Value(Guards(Slot).DecisionRow, 3) <> TruthText Then
                        FailureText = "redundant preprocessor matching guards disagree with native truth": Exit Do
                    End If
                    Pending(PendingCount) = Sites(Slot): Pending(PendingCount).NameText = TruthText
                    AncestorLines(PendingCount) = Sites(ParentSlot).LineNumber
                    PendingCount += 1: Exit Do
                End If
            End If
            ParentRow = Schema27Find("PPB", Schema27Value(ParentRow, 2))
        Loop
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: redundant preprocessor publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String TruthText = IIf(Pending(Slot).NameText = "1", "true", "false")
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-PP-006", "This guard is always " + TruthText + " within the selected ancestor guard on physical line " + _
            LTrim(Str(AncestorLines(Slot))) + ". Original spelling and compiler identities match without an intervening mutation barrier; review it without automatically deleting code.", "preprocessor"
    Next Slot
End Sub

#EndIf
' end of fb_linter_redundant_pp.bi
