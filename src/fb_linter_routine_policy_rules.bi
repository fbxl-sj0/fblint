' Project: fb-linter routine policies
' File: fb_linter_routine_policy_rules.bi
' Purpose: Measure routine size, structured decisions and complex CASE fanout.
' Responsibilities: Compiler-owned ranges, block ancestry and accepted CASE groups.
' This file intentionally does NOT estimate CFG paths or parse routine boundaries.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ROUTINE_POLICY_RULES_BI
#Define FB_LINTER_ROUTINE_POLICY_RULES_BI

' At most about six MiB of source-line identities are retained per module.
Const ROUTINE_POLICY_LINE_LIMIT As Long = 262144

Type RoutinePolicyMetric
    RootRow As LongInt
    CodeLines As LongInt
    Complexity As LongInt
    CaseFanout As LongInt
End Type

Type RoutinePolicyLine
    SourceId As LongInt
    RoutineSlot As Long
    LineNumber As Long
    NextHash As Long
End Type

' -------------------------------------------------------------------------
' Written line units inside accepted compiler statement ranges
' -------------------------------------------------------------------------

Private Function RoutinePolicyMarkLine(ByVal SourceId As LongInt, ByVal RoutineSlot As Long, ByVal LineNumber As Long, _
    Lines() As RoutinePolicyLine, ByRef LineCount As Long, Heads() As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As String KeyText = Schema27Key("routine-code-line", LTrim(Str(SourceId)), LTrim(Str(RoutineSlot)), LTrim(Str(LineNumber)))
    Dim As Long Bucket = Schema27Bucket(KeyText), Slot = Heads(Bucket)
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Lines(Slot)
            If .SourceId = SourceId AndAlso .RoutineSlot = RoutineSlot AndAlso .LineNumber = LineNumber Then Return 0
            Slot = .NextHash
        End With
    Loop
    If LineCount >= ROUTINE_POLICY_LINE_LIMIT Then WorkLeft = -1: Return 0
    LineCount += 1
    If LineCount > UBound(Lines) Then
        Dim As Long Capacity = (UBound(Lines) + 1) * 2
        If Capacity > ROUTINE_POLICY_LINE_LIMIT + 1 Then Capacity = ROUTINE_POLICY_LINE_LIMIT + 1
        ReDim Preserve Lines(0 To Capacity - 1)
    End If
    With Lines(LineCount)
        .SourceId = SourceId: .RoutineSlot = RoutineSlot: .LineNumber = LineNumber: .NextHash = Heads(Bucket)
    End With
    Heads(Bucket) = LineCount
    Return -1
End Function

Private Function RoutinePolicySourceRange(ByVal StatementRow As LongInt, ByRef SourceId As LongInt, _
    ByRef StartByte As LongInt, ByRef EndByte As LongInt, ByRef LineValue As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "range")
    If Schema27Value(LocationRow, 11) <> "mapped" Then
        Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementText, "start")
        Dim As LongInt OpeningRow
        If OriginRow = 0 Then
            ' An ordinary written assignment can finish inside a replacement
            ' buffer. Its physical opening and the final macro's invocation
            ' bound the source metric, without inventing an editable statement.
            OpeningRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
            OriginRow = Schema27Find("MR", "statement", StatementText, "end")
            If Schema27Value(OpeningRow, 11) <> "mapped" OrElse OriginRow = 0 Then
                ' A few inline compound statements have only the parser's
                ' physical opening token. Routine size counts source lines,
                ' so that token is enough to mark its written line without
                ' inventing a range for the rest of the statement.
                If Schema27Value(OpeningRow, 11) = "mapped" AndAlso OriginRow = 0 Then
                    SourceId = Schema27Number(OpeningRow, 4)
                    StartByte = Schema27Number(OpeningRow, 9)
                    EndByte = Schema27Number(OpeningRow, 10)
                    LineValue = Schema27Number(OpeningRow, 5)
                    Return -1
                End If
                FailureText = "routine statement has no physical source extent " + StatementText: Return 0
            End If
        End If
        Dim As String MacroText
        If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) = 0 Then Return 0
        Dim As LongInt InvocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(LocationRow, 2), "invocation")
        If Schema27Value(InvocationRow, 11) = "mapped" Then
            LocationRow = InvocationRow
        Else
            FailureText = "routine macro invocation range is unavailable": Return 0
        End If
        If OpeningRow > 0 Then
            If Schema27Value(OpeningRow, 4) <> Schema27Value(LocationRow, 4) OrElse _
               Schema27Number(OpeningRow, 9) > Schema27Number(LocationRow, 9) Then
                FailureText = "routine macro extent has a different source owner": Return 0
            End If
            SourceId = Schema27Number(OpeningRow, 4)
            StartByte = Schema27Number(OpeningRow, 9): EndByte = Schema27Number(LocationRow, 10)
            LineValue = Schema27Number(OpeningRow, 5)
            Return -1
        End If
    End If
    SourceId = Schema27Number(LocationRow, 4)
    StartByte = Schema27Number(LocationRow, 9): EndByte = Schema27Number(LocationRow, 10)
    LineValue = Schema27Number(LocationRow, 5)
    Return -1
End Function

Private Function RoutinePolicyCountRange(ByVal StatementRow As LongInt, ByVal RoutineSlot As Long, _
    ByRef Metric As RoutinePolicyMetric, Lines() As RoutinePolicyLine, ByRef LineCount As Long, Heads() As Long, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt SourceId, StartByte, EndByte, LineValue
    If RoutinePolicySourceRange(StatementRow, SourceId, StartByte, EndByte, LineValue, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If VerifiedFiles(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    If FileSlot > FileCount Then FailureText = "routine source identity is unavailable": Return 0
    If StartByte < 0 OrElse EndByte <= StartByte OrElse EndByte > Len(SourceBytes(FileSlot)) Then
        FailureText = "routine statement range is invalid": Return 0
    End If
    WorkLeft -= EndByte - StartByte: If WorkLeft < 0 Then Return 0
    Dim As String TextValue = Mid(SourceBytes(FileSlot), CInt(StartByte + 1), CInt(EndByte - StartByte)), Marker, DecodedText
    Select Case Schema27Value(FileRow, 5)
    Case "utf-16le": Marker = Chr(255, 254)
    Case "utf-16be": Marker = Chr(254, 255)
    Case "utf-32le": Marker = Chr(255, 254, 0, 0)
    Case "utf-32be": Marker = Chr(0, 0, 254, 255)
    End Select
    If Len(Marker) Then
        TextValue = Marker + TextValue
        If SourceUnicodeDecodeWide(TextValue, DecodedText, FailureText) = 0 Then Return 0
        TextValue = DecodedText
    End If
    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT Then FailureText = "routine line number is invalid": Return 0
    Dim As String ContextText = Schema27Value(StatementRow, 6)
    Dim As Integer EscapeActive = Schema27Number(Schema27Find("OPT", ContextText, "language-default", "escapestr"), 4) <> 0
    Dim As Integer RemActive = Schema27Number(Schema27Find("OPT", ContextText, "language-policy", "remkeyword-active"), 4) <> 0
    Dim As Integer KnownNoEscape = Schema27Number(Schema27Find("OPT", ContextText, "compiler", "lang"), 4) = 0
    Dim As Integer BlockDepth, Position = 1, LineStart = 1
    ' Membership comes entirely from compiler ranges. Masking only implements
    ' the existing physical code-line unit: comments and literal-only continued
    ' fragments do not increase size. It never decides which branch is active.
    Do While Position <= Len(TextValue) + 1
        If Position = Len(TextValue) + 1 OrElse Mid(TextValue, Position, 1) = Chr(10) OrElse Mid(TextValue, Position, 1) = Chr(13) Then
            Dim As String SourceLine = Mid(TextValue, LineStart, Position - LineStart), MaskText
            WorkLeft -= Len(SourceLine): If WorkLeft < 0 Then Return 0
            If SourceMaskLine(SourceLine, BlockDepth, EscapeActive, MaskText, 0, KnownNoEscape, 0, RemActive) = 0 Then
                FailureText = "routine code-line spelling is unavailable": Return 0
            End If
            ' The common lexer marks each literal with '?'. This metric's
            ' historical unit excludes literal-only fragments. Keep actual
            ' question-mark PRINT tokens, which have identical spelling.
            For MaskPosition As Integer = 1 To Len(MaskText)
                If Mid(MaskText, MaskPosition, 1) = "?" AndAlso Mid(SourceLine, MaskPosition, 1) <> "?" Then _
                    Mid(MaskText, MaskPosition, 1) = " "
            Next MaskPosition
            If Len(Trim(MaskText)) > 0 Then
                If RoutinePolicyMarkLine(SourceId, RoutineSlot, CLng(LineValue), Lines(), LineCount, Heads(), WorkLeft) Then Metric.CodeLines += 1
            End If
            If Position <= Len(TextValue) AndAlso Mid(TextValue, Position, 2) = Chr(13, 10) Then Position += 1
            LineValue += 1: LineStart = Position + 1
        End If
        Position += 1
    Loop
    Return WorkLeft >= 0
End Function

' -------------------------------------------------------------------------
' Compiler block trees and actual CASE groups
' -------------------------------------------------------------------------

Declare Function RoutinePolicyCountMcCabe(Metrics() As RoutinePolicyMetric, ProcedureSlots() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

Sub RoutinePolicyRunCore(ByRef RootPath As String, ByVal McCabeMetric As Integer, ByRef ComplexityRuleId As Const String)
    If Options.SemanticAnalysis = 0 OrElse SemanticRoutinePolicyRulesEnabled() = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    Dim As Integer CheckLength = RuleIsEnabled("FBL110", "design"), CheckComplexity = RuleIsEnabled("FBL111", "design")
    Dim As Integer CheckFanout = RuleIsEnabled("FBL113", "design")
    If McCabeMetric Then CheckLength = 0: CheckComplexity = -1: CheckFanout = 0
    If CheckLength = 0 AndAlso CheckComplexity = 0 AndAlso CheckFanout = 0 Then Exit Sub
    Dim As Integer NeedStructured = (McCabeMetric = 0 AndAlso (CheckComplexity OrElse CheckFanout))
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If CheckFanout AndAlso (ExpressionReceiptCapability(ModuleOrdinal, "select-case-inputs") = 0 OrElse _
            ExpressionReceiptCapability(ModuleOrdinal, "select-case-lowering-inputs") = 0) Then
            RecordAnalysisFailure "fb-linter: routine fanout requires compiler CASE groups for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount, RoutineCount, BlockCount = Schema27Count("BLK")
    If BlockCount > CONSTRUCT_METRIC_BLOCK_LIMIT Then RecordAnalysisFailure "fb-linter: routine block limit exceeded for " + RootPath: Exit Sub
    Dim As RoutinePolicyMetric Metrics()
    Dim As Long ProcedureSlots(), HeaderSlots(), Blocks()
    Dim As LongInt Weights()
    ReDim Metrics(0 To BlockCount), ProcedureSlots(0 To UBound(ContractSymbols))
    If CheckLength Then ReDim HeaderSlots(0 To Schema27RowCount)
    If NeedStructured Then ReDim Weights(0 To Schema27RowCount), Blocks(0 To BlockCount)
    Dim As LongInt RowIndex = Schema27First("BLK"), BlockSlot
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If NeedStructured Then BlockSlot += 1: Blocks(BlockSlot) = RowIndex
        Dim As String KindText = Schema27Value(RowIndex, 5)
        If KindText = "procedure" Then
            Dim As LongInt ProcedureId = Schema27Number(RowIndex, 4), HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If ProcedureId < 1 OrElse ProcedureId > UBound(ProcedureSlots) OrElse HeaderRow = 0 Then
                RecordAnalysisFailure "fb-linter: routine owner is unavailable for " + RootPath: Exit Sub
            End If
            RoutineCount += 1: Metrics(RoutineCount).RootRow = RowIndex: Metrics(RoutineCount).Complexity = 1
            ProcedureSlots(ProcedureId) = RoutineCount
            If CheckLength Then HeaderSlots(HeaderRow) = RoutineCount
        ElseIf NeedStructured AndAlso Schema20Choice(KindText, "|if|for|do|while|select|") Then
            Weights(RowIndex) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' The historical structured metric retains its own weights. The
    ' McCabe path needs neither row-sized weights nor reverse block scratch.
    If NeedStructured Then
        For Slot As LongInt = BlockCount To 1 Step -1
            RowIndex = Blocks(Slot)
            Dim As LongInt ParentRow = Schema27Find("BLK", Schema27Value(RowIndex, 2))
            If ParentRow > 0 AndAlso Schema27Value(RowIndex, 5) <> "procedure" Then Weights(ParentRow) += Weights(RowIndex)
        Next Slot
        For Slot As LongInt = 1 To RoutineCount
            Metrics(Slot).Complexity += Weights(Metrics(Slot).RootRow)
        Next Slot
    End If
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If McCabeMetric Then
        If RoutinePolicyCountMcCabe(Metrics(), ProcedureSlots(), WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "McCabe decision work budget exceeded"
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If CheckLength Then
        Dim As RoutinePolicyLine Lines()
        Dim As Long LineCount, Heads(0 To SCHEMA27_HASH_SIZE - 1)
        ReDim Lines(0 To 63)
        RowIndex = Schema27First("ST")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            Dim As Long Slot = HeaderSlots(RowIndex)
            Dim As LongInt OwnerId = Schema27Number(RowIndex, 4)
            If Slot = 0 AndAlso OwnerId > 0 AndAlso OwnerId <= UBound(ProcedureSlots) Then Slot = ProcedureSlots(OwnerId)
            If Slot > 0 AndAlso Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) = "parsed" Then
                If RoutinePolicyCountRange(RowIndex, Slot, Metrics(Slot), Lines(), LineCount, Heads(), SourceBytes(), _
                    VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If CheckFanout AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
        Dim As SelectInputGroup Groups()
        Dim As SelectInputClause Clauses()
        Dim As SelectInputAlternative Alternatives()
        Dim As LongInt GroupCount, ClauseCount, AlternativeCount
        If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
            FailureText = "routine CASE group index is incomplete"
        Else
            For GroupSlot As LongInt = 1 To GroupCount
                Dim As LongInt OwnerId = Schema27Number(Groups(GroupSlot).ConstructRow, 4)
                If OwnerId < 1 OrElse OwnerId > UBound(ProcedureSlots) Then Continue For
                Dim As Long Slot = ProcedureSlots(OwnerId)
                If Slot > 0 AndAlso Weights(Groups(GroupSlot).ConstructRow) - 1 >= MIN_COMPLEX_CASE_FANOUT_SCORE Then
                    If Groups(GroupSlot).ClauseCount > Metrics(Slot).CaseFanout Then Metrics(Slot).CaseFanout = Groups(GroupSlot).ClauseCount
                End If
            Next GroupSlot
        End If
    End If
    If WorkLeft < 0 Then FailureText = "routine policy work or source-line limit exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    ' The pending-finding API accepts mutable strings. Give it owned report
    ' text while retaining the read-only rule identity supplied to this core.
    Dim As String ReportRuleId = ComplexityRuleId
    Dim As String ComplexityName = IIf(McCabeMetric, "McCabe source decision complexity ", "structured branch complexity ")
    For Slot As LongInt = 1 To RoutineCount
        With Metrics(Slot)
            If (CheckLength = 0 OrElse .CodeLines <= Options.MaxRoutineLength) AndAlso _
               (CheckComplexity = 0 OrElse .Complexity <= Options.MaxRoutineComplexity) AndAlso _
               (CheckFanout = 0 OrElse .CaseFanout <= Options.MaxCaseFanout) Then Continue For
        End With
        Dim As String SitePath, NameText = ConstructMetricRoutineName(Metrics(Slot).RootRow)
        Dim As Integer SiteLine, SiteColumn
        ConstructMetricSite RootPath, Metrics(Slot).RootRow, SitePath, SiteLine, SiteColumn
        Dim As FormalSpanFinding Site
        Site.Path = SitePath: Site.LineNumber = SiteLine: Site.ColumnNumber = SiteColumn
        If Site.LineNumber < 1 Then
            ' BLK retains logical #Line coordinates. The statement opening
            ' token has the independently verified physical destination.
            Dim As String HeaderId = Schema27Value(Metrics(Slot).RootRow, 3)
            Dim As AssignmentStorage Origin
            Origin.LocationRow = Schema27Find("LOC", "statement", HeaderId, "opening-token")
            Origin.MacroOriginRow = Schema27Find("MR", "statement", HeaderId, "start")
            If Origin.MacroOriginRow = 0 Then Origin.MacroOriginRow = Schema27Find("MR", "construct", _
                Schema27Value(Metrics(Slot).RootRow, 1), "start")
            If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then
                RecordAnalysisFailure "fb-linter: routine metric header origin is unavailable for " + RootPath: Exit Sub
            End If
        End If
        With Metrics(Slot)
            If CheckLength AndAlso .CodeLines > Options.MaxRoutineLength Then PrivateUseAppend Pending(), PendingCount, Site, _
                "FBL110", "Routine '" + NameText + "' has " + LTrim(Str(.CodeLines)) + " accepted code line(s); configured limit is " + LTrim(Str(Options.MaxRoutineLength)) + ".", WorkLeft
            If CheckComplexity AndAlso .Complexity > Options.MaxRoutineComplexity Then PrivateUseAppend Pending(), PendingCount, Site, _
                ReportRuleId, "Routine '" + NameText + "' has " + ComplexityName + LTrim(Str(.Complexity)) + "; configured limit is " + LTrim(Str(Options.MaxRoutineComplexity)) + ".", WorkLeft
            If CheckFanout AndAlso .CaseFanout > Options.MaxCaseFanout Then PrivateUseAppend Pending(), PendingCount, Site, _
                "FBL113", "Routine '" + NameText + "' has complex Select Case fanout " + LTrim(Str(.CaseFanout)) + "; configured limit is " + LTrim(Str(Options.MaxCaseFanout)) + ".", WorkLeft
        End With
    Next Slot
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: routine policy publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "design"
        End With
    Next Slot
End Sub

Sub RunSemanticRoutinePolicyChecks(ByRef RootPath As String)
    RoutinePolicyRunCore RootPath, 0, "FBL111"
End Sub

#EndIf
' end of fb_linter_routine_policy_rules.bi
