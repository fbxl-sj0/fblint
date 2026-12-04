' Project: fb-linter native declaration spacing
' File: fb_linter_declaration_spacing.bi
' Purpose: Review blank-line separation at compiler-owned declaration boundaries.
' Responsibilities: Native sibling scopes, physical gaps and atomic publication.
' This file intentionally does NOT infer scope from indentation or rewrite source.
#Ifndef FB_LINTER_DECLARATION_SPACING_BI
#Define FB_LINTER_DECLARATION_SPACING_BI

' Two lines at module/namespace level and one at method boundaries mirror the
' upstream presentation policy. Explicit selection keeps this convention out
' of existing profiles. All scratch belongs to one accepted semantic context.
Const DECLARATION_SPACING_WORK_LIMIT As LongInt = 268435456
Const DECLARATION_SPACING_UNIT_LIMIT As Integer = 250000

' Keep pending publications local to this provider. Naming policies use a
' similar record, but declaration spacing has no dependency on those checks.
Type DeclarationSpacingFinding
    Site As FormalSpanFinding
    RuleId As String
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Native units and their physical ordering
' -------------------------------------------------------------------------

Type DeclarationSpacingUnit
    SourceRow As LongInt
    ScopeRow As LongInt
    OpeningRow As LongInt
    EndingRow As LongInt
    FirstLine As Integer
    FirstColumn As Integer
    LastLine As Integer
    Kind As Integer ' 0 ordinary unit,1 module definition,2 member definition.
    WrittenOneLine As Integer
End Type

Type DeclarationSpacingLine
    BlankCount As Integer
    PreviousCode As Integer
End Type

Private Function DeclarationSpacingLocation(ByVal StatementRow As LongInt, ByVal IsEnd As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As String IdentityText = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", IdentityText, IIf(IsEnd, "range", "opening-token"))
    If Schema27Value(LocationRow, 11) = "mapped" Then Return LocationRow
    Dim As LongInt MacroLocation
    StatementLayoutMacro Schema27Find("MR", "statement", IdentityText, IIf(IsEnd, "end", "start")), _
        MacroLocation, WorkLeft, FailureText
    If Len(FailureText) = 0 AndAlso MacroLocation = 0 Then FailureText = "declaration spacing endpoint has no physical origin"
    Return MacroLocation
End Function

Private Function DeclarationSpacingBefore(ByRef LeftUnit As DeclarationSpacingUnit, _
    ByRef RightUnit As DeclarationSpacingUnit) As Integer
    If LeftUnit.SourceRow <> RightUnit.SourceRow Then Return LeftUnit.SourceRow < RightUnit.SourceRow
    If LeftUnit.ScopeRow <> RightUnit.ScopeRow Then Return LeftUnit.ScopeRow < RightUnit.ScopeRow
    If LeftUnit.FirstLine <> RightUnit.FirstLine Then Return LeftUnit.FirstLine < RightUnit.FirstLine
    If LeftUnit.FirstColumn <> RightUnit.FirstColumn Then Return LeftUnit.FirstColumn < RightUnit.FirstColumn
    Return LeftUnit.LastLine > RightUnit.LastLine
End Function

Private Function DeclarationSpacingSort(Units() As DeclarationSpacingUnit, ByVal UnitCount As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If UnitCount < 2 Then Return -1
    Dim As DeclarationSpacingUnit Scratch(Any)
    ReDim Scratch(0 To UnitCount - 1)
    Dim As Integer MergeWidth = 1
    Do While MergeWidth < UnitCount
        Dim As Integer First = 0
        Do While First < UnitCount
            Dim As Integer Middle = First + MergeWidth, After = First + MergeWidth * 2
            If Middle > UnitCount Then Middle = UnitCount
            If After > UnitCount Then After = UnitCount
            Dim As Integer LeftIndex = First, RightIndex = Middle
            For TargetIndex As Integer = First To After - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                If LeftIndex < Middle AndAlso (RightIndex >= After OrElse _
                   DeclarationSpacingBefore(Units(LeftIndex), Units(RightIndex))) Then
                    Scratch(TargetIndex) = Units(LeftIndex): LeftIndex += 1
                Else
                    Scratch(TargetIndex) = Units(RightIndex): RightIndex += 1
                End If
            Next TargetIndex
            First = After
        Loop
        For Slot As Integer = 0 To UnitCount - 1: Units(Slot) = Scratch(Slot): Next Slot
        MergeWidth *= 2
    Loop
    Return -1
End Function

' The shared native-range sweep checks endpoints against exact source bytes.
' Its private co-location sites are validation scratch, never published here.
Private Function DeclarationSpacingValidate(SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As StatementLayoutInterval Intervals(Any)
    Dim As Integer PointHeads(Any), Events(Any), IntervalCount, EventCount
    ReDim Intervals(0 To 255): ReDim PointHeads(0 To 65535)
    If StatementLayoutIntervals(Intervals(), PointHeads(), IntervalCount, WorkLeft, FailureText) = 0 Then Return 0
    If IntervalCount = 0 Then Return -1
    ReDim Events(0 To IntervalCount * 2 - 1)
    For Slot As Integer = 0 To IntervalCount - 1
        Events(EventCount) = Slot + 1: EventCount += 1
        If Intervals(Slot).EndingPoint = 0 Then Events(EventCount) = -Slot - 1: EventCount += 1
    Next Slot
    If StatementLayoutSort(Events(), EventCount, Intervals(), WorkLeft) = 0 Then Return 0
    Dim As StatementLayoutSite Sites(Any)
    Dim As Integer Heads(Any), SiteCount, EventIndex
    ReDim Sites(0 To 255): ReDim Heads(0 To 65535)
    Do While EventIndex < EventCount
        Dim As LongInt SourceRow = Intervals(Abs(Events(EventIndex)) - 1).SourceRow
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As Integer FileSlot = 1
        Do While FileSlot <= FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If VerifiedFiles(FileSlot) = FileRow Then Exit Do
            FileSlot += 1
        Loop
        If FileSlot > FileCount Then FailureText = "declaration spacing source revision unavailable": Return 0
        If StatementLayoutSweep(SourceRow, FileRow, SourceBytes(FileSlot), EventIndex, Events(), EventCount, _
           Intervals(), PointHeads(), Sites(), Heads(), SiteCount, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Physical source views and compiler-observed inactive regions
' -------------------------------------------------------------------------

Private Function DeclarationSpacingLines(ByRef RawText As String, ByVal FileRow As LongInt, _
    ByVal SourceRow As LongInt, Lines() As DeclarationSpacingLine, ByRef LineCount As Integer, ByVal KnownNoEscape As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Text = RawText
    Select Case Schema27Value(FileRow, 5)
    Case "utf-8-bom": Text = Mid(Text, 4)
    Case "utf-16le", "utf-16be", "utf-32le", "utf-32be"
        If SourceUnicodeDecodeWide(RawText, Text, FailureText) = 0 Then Return 0
    Case "unmarked-bytes"
    Case Else: FailureText = "declaration spacing source encoding unavailable": Return 0
    End Select
    If InStr(Text, Chr(0)) Then FailureText = "declaration spacing source contains NUL": Return 0
    Dim As Integer SkipDifference(Any)
    ' PPS ranges refer to the current logical coordinate domain. MAP's native
    ' physical directive receipt supplies its exact line delta, including the
    ' compiler's #LINE convention. Observation order matters when names/line
    ' numbers are restored or repeated. Skipped contents are code barriers,
    ' never a second attempt to evaluate their condition or parse their text.
    ReDim SkipDifference(0 To SOURCE_UNICODE_MAX_LINES + 1)
    Dim As LongInt ProvenanceRow = SourceRow, MappingDelta
    Dim As String LogicalFile = Schema27Value(FileRow, 2)
    Do While ProvenanceRow > 0 AndAlso ProvenanceRow <= Schema27RowCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "declaration spacing inactive-range budget exceeded": Return 0
        Dim As String TagText = Schema27Value(ProvenanceRow, 0)
        If TagText = "SRE" AndAlso Schema27Value(ProvenanceRow, 1) = Schema27Value(SourceRow, 1) Then Exit Do
        If TagText = "MAP" AndAlso Schema27Value(ProvenanceRow, 1) = Schema27Value(SourceRow, 1) Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "remap", Schema27Value(ProvenanceRow, 10), "directive")
            If Schema27Value(LocationRow, 11) <> "mapped" OrElse Schema27Value(LocationRow, 4) <> Schema27Value(SourceRow, 1) Then
                FailureText = "declaration spacing remap origin unavailable": Return 0
            End If
            MappingDelta = Schema27Number(LocationRow, 7) - Schema27Number(ProvenanceRow, 2)
            LogicalFile = Schema27Value(ProvenanceRow, 3)
        ElseIf TagText = "PPS" AndAlso Schema27Value(ProvenanceRow, 3) = Schema27Value(SourceRow, 1) Then
            Dim As LongInt DecisionRow = Schema27Find("PPD", Schema27Value(ProvenanceRow, 2))
            Dim As LongInt FirstLine = Schema27Number(ProvenanceRow, 6) + MappingDelta
            Dim As LongInt AfterLine = Schema27Number(ProvenanceRow, 8) + MappingDelta
            If DecisionRow = 0 OrElse Schema27Value(DecisionRow, 4) <> "0" OrElse _
               Schema27Value(ProvenanceRow, 5) <> LogicalFile OrElse FirstLine < 1 OrElse AfterLine < FirstLine OrElse _
               AfterLine > SOURCE_UNICODE_MAX_LINES OrElse Schema27Number(ProvenanceRow, 7) <> 0 OrElse Schema27Number(ProvenanceRow, 9) <> 0 Then
                FailureText = "declaration spacing skipped range is inconsistent": Return 0
            End If
            SkipDifference(FirstLine) += 1: SkipDifference(AfterLine) -= 1
        End If
        ProvenanceRow += 1
    Loop
    ReDim Lines(0 To 255)
    Dim As Integer Position = 1, BlockDepth, EscapeActive, BlankRun, MaximumBlank, PreviousCode, InContinuation
    Dim As Integer OptionPending, OptionSeen, SkipDepth
    LineCount = 0
    Do While Position <= Len(Text)
        If LineCount >= SOURCE_UNICODE_MAX_LINES Then FailureText = "declaration spacing line limit exceeded": Return 0
        LineCount += 1
        If LineCount > UBound(Lines) Then ReDim Preserve Lines(0 To (UBound(Lines) + 1) * 2 - 1)
        Dim As Integer AfterLine = Position
        Do While AfterLine <= Len(Text)
            If Asc(Text, AfterLine) = 10 OrElse Asc(Text, AfterLine) = 13 Then Exit Do
            AfterLine += 1
        Loop
        Dim As String SourceLine = Mid(Text, Position, AfterLine - Position), MaskText
        Dim As Integer PreviousDepth = BlockDepth, ContinuationByte
        WorkLeft -= CLngInt(Len(SourceLine)) * 4 + 1
        SkipDepth += SkipDifference(LineCount)
        If SkipDepth > 0 Then
            If BlockDepth <> 0 Then FailureText = "declaration spacing inactive range overlaps an active comment": Return 0
            MaskText = "?"
        ElseIf WorkLeft < 0 OrElse SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, _
               KnownNoEscape, 0, -1, -1, @ContinuationByte) = 0 Then
            FailureText = "declaration spacing lexical boundaries unavailable": Return 0
        End If
        Dim As String KeywordMask = MaskText
        If ContinuationByte > 0 Then Mid(KeywordMask, ContinuationByte, 1) = "_"
        If SourceCommentKeywordTableUnchanged(KeywordMask, OptionPending, OptionSeen, -1) = 0 Then
            FailureText = "declaration spacing keyword table unavailable": Return 0
        End If
        If Len(Trim(SourceLine, Any Chr(9, 12, 32))) = 0 AndAlso PreviousDepth = 0 AndAlso InContinuation = 0 Then
            BlankRun += 1
            If BlankRun > MaximumBlank Then MaximumBlank = BlankRun
        Else
            BlankRun = 0
        End If
        Lines(LineCount).BlankCount = MaximumBlank
        Lines(LineCount).PreviousCode = PreviousCode
        If Len(Trim(MaskText, Any Chr(9, 12, 32))) > 0 OrElse ContinuationByte > 0 Then
            ' Maximum, not sum: comments can attach to either neighbor but
            ' two isolated one-line gaps do not become a two-line separator.
            MaximumBlank = 0: PreviousCode = LineCount
            InContinuation = (ContinuationByte > 0)
        End If
        Position = AfterLine
        If Position <= Len(Text) Then
            If Mid(Text, Position, 2) = Chr(13, 10) Then Position += 2 Else Position += 1
        End If
    Loop
    If BlockDepth <> 0 Then FailureText = "declaration spacing block comment is incomplete": Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete indexing, sibling policy and atomic publication
' -------------------------------------------------------------------------

Sub RunDeclarationSpacingChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer MemberEnabled = RuleIsEnabled("FBL-FMT-037", "format")
    Dim As Integer BeforeEnabled = RuleIsEnabled("FBL-FMT-038", "format")
    Dim As Integer AfterEnabled = RuleIsEnabled("FBL-FMT-039", "format")
    If MemberEnabled = 0 AndAlso BeforeEnabled = 0 AndAlso AfterEnabled = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: declaration spacing requires complete native compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-typing-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "type-declaration-spellings"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: declaration spacing inputs unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ProcedureTypeInput Headers()
    Dim As TypeDeclarationSpelling Types()
    Dim As LongInt HeaderCount, TypeCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 OrElse IndexTypeDeclarationSpellings(Types(), TypeCount) = 0 Then
        RecordAnalysisFailure "fb-linter: declaration spacing closure incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = DECLARATION_SPACING_WORK_LIMIT, ByteCount
    Dim As Long HeaderKinds(), HeaderBlocks(), ClosingStatements()
    ReDim HeaderKinds(0 To Schema27RowCount): ReDim HeaderBlocks(0 To Schema27RowCount): ReDim ClosingStatements(0 To Schema27RowCount)
    For Slot As LongInt = 1 To HeaderCount
        With Headers(Slot)
            If .RoleText <> "definition" Then Continue For
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(.SymbolRow, 11))
            HeaderKinds(.StatementRow) = IIf(Schema27Number(OwnerRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, 2, 1)
        End With
    Next Slot
    For Slot As LongInt = 1 To TypeCount
        With Types(Slot)
            If .KindText = "type" OrElse .KindText = "union" Then HeaderKinds(.StatementRow) = 1
        End With
    Next Slot
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        If HeaderRow = 0 Then FailureText = "declaration spacing block header inconsistent": Exit Do
        ' NAMESPACE A.B opens several native blocks from one header. The
        ' outer block belongs to that statement's original sibling scope.
        If HeaderBlocks(HeaderRow) = 0 OrElse Schema27Value(RowIndex, 2) = Schema27Value(HeaderRow, 3) Then _
            HeaderBlocks(HeaderRow) = CLng(RowIndex)
        Dim As LongInt EndRow = Schema27Find("BEND", Schema27Value(RowIndex, 1))
        Dim As LongInt EndStatement = Schema27Find("ST", Schema27Value(EndRow, 2))
        If EndRow = 0 OrElse EndStatement = 0 Then FailureText = "declaration spacing block end unavailable": Exit Do
        If EndStatement <> HeaderRow Then ClosingStatements(EndStatement) = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) = 0 Then DeclarationSpacingValidate SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
    If Len(FailureText) = 0 AndAlso SourceCommentNativeKeywordState(WorkLeft) = 0 Then FailureText = "declaration spacing native keyword state unavailable"
    Dim As DeclarationSpacingUnit Units(Any)
    ReDim Units(0 To 255)
    Dim As Integer UnitCount
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt EndingRow = Schema27Find("STE", IdentityText)
        Dim As LongInt ScopeRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        Dim As String ScopeKind = Schema27Value(ScopeRow, 5)
        If Schema27Value(EndingRow, 3) = "parsed" AndAlso ClosingStatements(RowIndex) = 0 AndAlso _
           (ScopeRow = 0 OrElse ScopeKind = "namespace" OrElse ScopeKind = "extern") Then
            Dim As LongInt OpeningRow = DeclarationSpacingLocation(RowIndex, 0, WorkLeft, FailureText)
            Dim As LongInt EndStatement = RowIndex, BlockRow = HeaderBlocks(RowIndex)
            If BlockRow > 0 Then
                Dim As LongInt EndRow = Schema27Find("BEND", Schema27Value(BlockRow, 1))
                EndStatement = Schema27Find("ST", Schema27Value(EndRow, 2))
            End If
            Dim As LongInt EndLocation = DeclarationSpacingLocation(EndStatement, -1, WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            If Schema27Value(OpeningRow, 4) <> Schema27Value(EndLocation, 4) Then
                FailureText = "declaration spacing unit crosses physical source contexts": Exit Do
            End If
            If UnitCount >= DECLARATION_SPACING_UNIT_LIMIT Then FailureText = "declaration spacing unit limit exceeded": Exit Do
            If UnitCount > UBound(Units) Then ReDim Preserve Units(0 To (UBound(Units) + 1) * 2 - 1)
            With Units(UnitCount)
                .SourceRow = Schema27Find("SRC", Schema27Value(OpeningRow, 4)): .ScopeRow = ScopeRow
                .OpeningRow = OpeningRow: .EndingRow = EndLocation
                .FirstLine = CInt(Schema27Number(OpeningRow, 5)): .FirstColumn = CInt(Schema27Number(OpeningRow, 6)) + 1
                .LastLine = CInt(Schema27Number(EndLocation, 7)): .Kind = HeaderKinds(RowIndex)
                .WrittenOneLine = (.FirstLine = .LastLine AndAlso _
                    Schema27Find("MR", "statement", IdentityText, "start") = 0 AndAlso _
                    Schema27Find("MR", "statement", Schema27Value(EndStatement, 1), "end") = 0)
            End With
            UnitCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 AndAlso DeclarationSpacingSort(Units(), UnitCount, WorkLeft) = 0 Then FailureText = "declaration spacing sort budget exceeded"
    Dim As DeclarationSpacingFinding Pending(Any)
    ReDim Pending(0 To UnitCount)
    Dim As Integer PendingCount, KnownNoEscape = Schema27CompilerUsesModernFb(WorkLeft)
    Dim As Integer UnitSlot
    Do While UnitSlot < UnitCount AndAlso Len(FailureText) = 0
        Dim As LongInt SourceRow = Units(UnitSlot).SourceRow
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As Integer FileSlot = 1, AfterUnit = UnitSlot + 1
        Do While FileSlot <= FileCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If VerifiedFiles(FileSlot) = FileRow Then Exit Do
            FileSlot += 1
        Loop
        If FileSlot > FileCount OrElse WorkLeft < 0 Then FailureText = "declaration spacing source lookup unavailable": Exit Do
        Do While AfterUnit < UnitCount
            WorkLeft -= 1
            If WorkLeft < 0 OrElse Units(AfterUnit).SourceRow <> SourceRow Then Exit Do
            AfterUnit += 1
        Loop
        Dim As DeclarationSpacingLine Lines(Any)
        Dim As Integer LineCount
        If DeclarationSpacingLines(SourceBytes(FileSlot), VerifiedFiles(FileSlot), SourceRow, Lines(), LineCount, _
           KnownNoEscape, WorkLeft, FailureText) = 0 Then Exit Do
        Dim As Integer Previous = -1
        For Slot As Integer = UnitSlot To AfterUnit - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            With Units(Slot)
                If .FirstLine < 1 OrElse .LastLine < .FirstLine OrElse .LastLine > LineCount Then
                    FailureText = "declaration spacing unit exceeds physical lines": Exit For
                End If
                If Previous >= 0 AndAlso Units(Previous).SourceRow = .SourceRow AndAlso Units(Previous).ScopeRow = .ScopeRow AndAlso _
                   Units(Previous).LastLine < .FirstLine Then
                    Dim As String RuleId, MessageText
                    Dim As Integer RequiredCount, ActualCount = Lines(.FirstLine).BlankCount
                    If .Kind = 2 AndAlso MemberEnabled Then
                        RuleId = "FBL-FMT-037": RequiredCount = 1
                    ElseIf .Kind = 1 AndAlso BeforeEnabled Then
                        RuleId = "FBL-FMT-038": RequiredCount = 2
                    ElseIf .Kind = 0 AndAlso Units(Previous).Kind > 0 AndAlso AfterEnabled AndAlso _
                           Lines(.FirstLine).PreviousCode = Units(Previous).LastLine Then
                        RuleId = "FBL-FMT-039": RequiredCount = 2
                    End If
                    Dim As Integer OneLineGroup = (.Kind > 0 AndAlso Units(Previous).Kind > 0 AndAlso _
                        .WrittenOneLine AndAlso Units(Previous).WrittenOneLine)
                    If RequiredCount > ActualCount AndAlso OneLineGroup = 0 Then
                        MessageText = "Native declaration boundary has " + LTrim(Str(ActualCount)) + _
                            " consecutive blank lines; this explicit policy expects " + LTrim(Str(RequiredCount)) + "."
                        With Pending(PendingCount)
                            .Site.Path = Schema27Value(VerifiedFiles(FileSlot), 2)
                            .Site.LineNumber = Units(Slot).FirstLine: .Site.ColumnNumber = Units(Slot).FirstColumn
                            .RuleId = RuleId: .MessageText = MessageText
                        End With
                        PendingCount += 1
                    End If
                End If
            End With
            Previous = Slot
        Next Slot
        UnitSlot = AfterUnit
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "declaration spacing work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: declaration spacing publication budget exceeded": Exit Sub
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "format"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_declaration_spacing.bi
