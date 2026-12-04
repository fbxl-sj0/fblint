' Project: fb-linter compiler-owned conditional policies
' File: fb_linter_empty_if.bi
' Purpose: Review bare empty IF statements without removing condition effects.
' Responsibilities: Native arm ownership, original comments and atomic advice.
' This file intentionally does NOT infer purity, delete tests or rewrite casts,
' scopes, temporary cleanup or macro definitions.
#Ifndef FB_LINTER_EMPTY_IF_BI
#Define FB_LINTER_EMPTY_IF_BI
#Include Once "fb_linter_empty_body_rules.bi"
#Include Once "fb_linter_default_call_rules.bi"

Const EMPTY_IF_WORK_LIMIT As LongInt = 134217728
Const EMPTY_IF_SITE_LIMIT As Integer = 100000

Type EmptyIfSourceView
    Ready As Integer
    LineCount As Integer
    DeclaredUtf8 As Integer
    Lines(Any) As FixSourceLine
End Type

Private Function EmptyIfPrepareSource(ByRef RawText As String, ByRef SourceView As EmptyIfSourceView, _
    ByRef FailureText As String) As Integer
    If SourceView.Ready Then Return -1
    Dim As String Decoded = RawText
    If Left(RawText, 2) = Chr(255, 254) OrElse Left(RawText, 2) = Chr(254, 255) OrElse _
       Left(RawText, 4) = Chr(0, 0, 254, 255) Then
        If SourceUnicodeDecodeWide(RawText, Decoded, FailureText) = 0 Then Return 0
        SourceView.DeclaredUtf8 = -1
    ElseIf Left(RawText, 3) = Chr(239, 187, 191) Then
        Decoded = Mid(RawText, 4): SourceView.DeclaredUtf8 = -1
    End If
    If FixSplitPhysicalLines(Decoded, SourceView.Lines(), SourceView.LineCount) = 0 Then
        FailureText = "empty IF source lines are unavailable": Return 0
    End If
    If InStr(Decoded, Chr(0)) OrElse SourceView.LineCount > SOURCE_UNICODE_MAX_LINES Then
        FailureText = "empty IF source exceeds its lexical limits": Return 0
    End If
    SourceView.Ready = -1
    Return -1
End Function

Private Function EmptyIfSourceRange(ByVal LocationRow As LongInt, ByVal EndLocationRow As LongInt, _
    ByVal DirectiveMode As Integer, Views() As EmptyIfSourceView, SourceBytes() As String, _
    Files() As LongInt, ByVal FileCount As Integer, ByVal ModernFb As Integer, ByVal RemActive As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse Schema27Value(EndLocationRow, 11) <> "mapped" Then
        FailureText = "empty IF original source range is unavailable": Return 0
    End If
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3))
    Dim As LongInt EndFileRow = Schema27Find("FILE", Schema27Value(Schema27Find("SRC", Schema27Value(EndLocationRow, 4)), 3))
    If FileRow = 0 OrElse FileRow <> EndFileRow Then
        FailureText = "empty IF endpoints belong to different files": Return 0
    End If
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "empty IF source lookup budget exceeded": Return 0
        If Files(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    If FileSlot > FileCount Then FailureText = "empty IF source revision was not verified": Return 0
    If EmptyIfPrepareSource(SourceBytes(FileSlot), Views(FileSlot), FailureText) = 0 Then Return 0
    Dim As LongInt FirstLine = Schema27Number(LocationRow, 5), LastLine = Schema27Number(EndLocationRow, 7)
    Dim As LongInt FirstColumn = Schema27Number(LocationRow, 6) + 1
    With Views(FileSlot)
        If FirstLine < 1 OrElse LastLine < FirstLine OrElse LastLine > .LineCount Then
            FailureText = "empty IF physical lines are invalid": Return 0
        End If
        ' A compiler-owned IF or definition name starts outside a comment.
        ' Begin there instead of lexing unrelated QB DATA or inactive text.
        Dim As Integer BlockDepth, EscapeActive
        For LineNumber As Integer = CInt(FirstLine) To CInt(LastLine)
            Dim As String SourceLine = .Lines(LineNumber - 1).Text, MaskText, Tags
            WorkLeft -= CLngInt(Len(SourceLine)) * 4 + 1
            If WorkLeft < 0 Then FailureText = "empty IF comment work budget exceeded": Return 0
            If LineNumber = FirstLine Then
                Dim As Integer Position = 1, ColumnNumber = 1, ByteLength
                Dim As UInteger CodePoint
                Do While ColumnNumber < FirstColumn AndAlso Position <= Len(SourceLine)
                    If SourceLengthReadScalar(SourceLine, Position, .DeclaredUtf8, CodePoint, ByteLength) = 0 Then
                        FailureText = "empty IF source scalar unavailable": Return 0
                    End If
                    Position += ByteLength: ColumnNumber += IIf(CodePoint > &HFFFF, 2, 1)
                Loop
                If ColumnNumber <> FirstColumn Then FailureText = "empty IF source column is invalid": Return 0
                If Position > 1 Then Mid(SourceLine, 1, Position - 1) = Space(Position - 1)
            End If
            ' 0: invocation comments only; 1: direct body directives count;
            ' 2: macro interior directives count, excluding #Macro/#EndMacro.
            Dim As Integer CheckDirective = (DirectiveMode = 1 OrElse _
                (DirectiveMode = 2 AndAlso LineNumber > FirstLine AndAlso LineNumber < LastLine))
            If CheckDirective AndAlso Left(LTrim(SourceLine, Any Chr(9, 12, 32)), 1) = "#" Then Return 1
            If SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, ModernFb, @Tags, RemActive, -1) = 0 Then
                FailureText = "empty IF comment boundaries are unavailable": Return 0
            End If
            If Tags <> String(Len(Tags), Chr(0)) Then Return 1
        Next LineNumber
        If BlockDepth <> 0 Then FailureText = "empty IF source comment is unclosed": Return 0
    End With
    Return -1
End Function

Private Function EmptyIfMacroRange(ByVal Expansion As LongInt, DefinitionLocations() As Long, DefinitionStatuses() As Byte, _
    Views() As EmptyIfSourceView, SourceBytes() As String, Files() As LongInt, ByVal FileCount As Integer, _
    ByVal ModernFb As Integer, ByVal RemActive As Integer, ByRef LocationRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer HasComment
    For Depth As LongInt = 0 To Schema27Count("MI")
        If Expansion = 0 Then Return IIf(HasComment, 1, -1)
        WorkLeft -= 1
        Dim As LongInt InvocationRow = Schema27Find("MI", LTrim(Str(Expansion)))
        If WorkLeft < 0 OrElse InvocationRow = 0 Then
            FailureText = "empty IF macro ancestry is unavailable": Return 0
        End If
        Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(InvocationRow, 3))
        Dim As LongInt DefinitionLocation = DefinitionLocations(DefinitionRow)
        If DefinitionLocation > 0 Then
            ' The verified definition is immutable for this root. Cache its
            ' comment decision rather than rescan a large body per invocation.
            If DefinitionStatuses(DefinitionRow) = 0 Then
                Dim As Integer Result = EmptyIfSourceRange(DefinitionLocation, DefinitionLocation, 2, _
                    Views(), SourceBytes(), Files(), FileCount, ModernFb, RemActive, WorkLeft, FailureText)
                If Result = 0 Then Return 0
                DefinitionStatuses(DefinitionRow) = IIf(Result = 1, 1, 2)
            End If
            If DefinitionStatuses(DefinitionRow) = 1 Then HasComment = -1
        ElseIf Schema27Value(Schema27Find("T", Schema27Value(DefinitionRow, 2)), 18) <> "compiler" Then
            FailureText = "empty IF macro definition comments are unavailable": Return 0
        End If
        Dim As LongInt InvocationLocation = Schema27Find("LOC", "macro-attempt", LTrim(Str(Expansion)), "invocation")
        If Schema27Value(InvocationLocation, 11) = "mapped" Then
            Dim As Integer Result = EmptyIfSourceRange(InvocationLocation, InvocationLocation, 0, _
                Views(), SourceBytes(), Files(), FileCount, ModernFb, RemActive, WorkLeft, FailureText)
            If Result = 0 Then Return 0
            If Result = 1 Then HasComment = -1
            LocationRow = Schema27Find("LOC", "macro-attempt", LTrim(Str(Expansion)), "name")
        End If
        Expansion = Schema27Number(InvocationRow, 2)
    Next Depth
    FailureText = "empty IF macro ancestry is cyclic"
    Return 0
End Function

Sub RunBareEmptyIfChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-CF-014"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "cf") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: empty IF policy requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "statement-opening-tokens") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: empty IF policy requires statement and macro origins for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = EMPTY_IF_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    If SourceCommentNativeKeywordState(WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: empty IF keyword state is unavailable for " + RootPath: Exit Sub
    End If
    Dim As Integer ModernFb = Schema27CompilerUsesModernFb(WorkLeft), RemActive = -1
    Dim As LongInt RowIndex = Schema27First("OPT")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "language-policy" AndAlso Schema27Value(RowIndex, 3) = "remkeyword-active" Then
            If Schema27Value(RowIndex, 4) <> "1" Then
                FailureText = "empty IF requires a stable REM keyword state": Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As EmptyControlBody Bodies()
    Dim As LongInt BodyCount
    ' The established collector owns its documented serialized row scratch.
    ' Copy all query results into root-local indexes before source inspection.
    If Len(FailureText) = 0 Then CollectEmptyControlBodies Bodies(), BodyCount, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As Long BodyCounts(), DefinitionLocations()
    Dim As Byte DefinitionStatuses()
    Dim As UByte ExtraStatements()
    ReDim BodyCounts(0 To Schema27RowCount), ExtraStatements(0 To Schema27RowCount)
    ReDim DefinitionLocations(0 To Schema27RowCount)
    ReDim DefinitionStatuses(0 To Schema27RowCount)
    For Slot As LongInt = 1 To BodyCount
        BodyCounts(Bodies(Slot).BlockRow) += 1
    Next Slot
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        Dim As LongInt EndingRow = Schema27Find("BEND", Schema27Value(BlockRow, 1))
        If BlockRow > 0 AndAlso Schema27Value(RowIndex, 1) <> Schema27Value(BlockRow, 3) AndAlso _
           Schema27Value(RowIndex, 1) <> Schema27Value(EndingRow, 2) Then ExtraStatements(BlockRow) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ML")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 3) = "define" Then
            Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(RowIndex, 2))
            DefinitionLocations(DefinitionRow) = Schema27Find("LOC", "macro-lifetime", Schema27Value(RowIndex, 1), "range")
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: empty IF index budget exceeded for " + RootPath: Exit Sub
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As EmptyIfSourceView Views(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As LongInt = 1 To BodyCount
        With Bodies(Slot)
            If .Kind <> EMPTY_BODY_IF OrElse .HasBody OrElse BodyCounts(.BlockRow) <> 1 OrElse ExtraStatements(.BlockRow) Then Continue For
            If Schema27Value(.HeaderRow, 1) <> Schema27Value(.BlockRow, 3) Then Continue For
            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(.HeaderRow, 1), "opening-token")
            Dim As LongInt EndingRow = Schema27Find("BEND", Schema27Value(.BlockRow, 1))
            Dim As LongInt EndLocation = Schema27Find("LOC", "statement", Schema27Value(EndingRow, 2), "range")
            Dim As LongInt Expansion = Schema27Number(Schema27Find("MR", "statement", Schema27Value(.HeaderRow, 1), "start"), 3)
            Dim As Integer Result
            If Expansion > 0 Then
                Result = EmptyIfMacroRange(Expansion, DefinitionLocations(), DefinitionStatuses(), Views(), SourceBytes(), Files(), FileCount, _
                    ModernFb, RemActive, LocationRow, WorkLeft, FailureText)
            Else
                Result = EmptyIfSourceRange(LocationRow, EndLocation, 1, Views(), SourceBytes(), Files(), FileCount, _
                    ModernFb, RemActive, WorkLeft, FailureText)
            End If
            If Result = 0 Then Exit For
            If Result = 1 Then Continue For
            If PendingCount >= EMPTY_IF_SITE_LIMIT Then FailureText = "empty IF finding limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Dim As String Coordinates = ""
            For FieldIndex As Integer = 4 To 11
                If FieldIndex > 4 Then Coordinates += Chr(9)
                Coordinates += Schema27Value(LocationRow, FieldIndex)
            Next FieldIndex
            If DeniedApiConstructionSite(Coordinates, Pending(PendingCount), Files(), SourceBytes(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            PendingCount += 1
        End With
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Bare IF has no body statements. Review whether it is an unfinished stub; preserve condition evaluation, conversions and temporary cleanup if simplifying. No automatic deletion."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: empty IF publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "cf", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_empty_if.bi
