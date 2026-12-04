' Project: fb-linter
' File: fb_linter_control_symbol_rules.bi
' Purpose: Review native label uses, program END and GOSUB return selection.
' Responsibilities: Bound symbols, accepted statement owners and atomic findings.
' This file intentionally does NOT infer labels or transfers from source text,
' prove resource lifetimes, or recommend deleting label bodies.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONTROL_SYMBOL_RULES_BI
#Define FB_LINTER_CONTROL_SYMBOL_RULES_BI

' These queues belong to one accepted root and never alter the shared model.
' The independent symbol and statement caps bound retained scratch as well as
' traversal. Source freshness uses the shared bounded FILE revision verifier.
Const CONTROL_SYMBOL_STATEMENT_LIMIT As LongInt = 1000000
Const CONTROL_SYMBOL_NODE_LIMIT As LongInt = 1000000
Const CONTROL_SYMBOL_WORK_LIMIT As LongInt = 8000000
' FBC 1.20.4 core/fb.bi: dialect support is separate from OPTION GOSUB state.
Const CONTROL_LANGUAGE_OPTION_GOSUB As LongInt = &H00010000

Type ControlSymbolFinding
    StatementRow As LongInt
    RuleKind As Integer
    NameText As String
    LocationRow As LongInt
    SourceSite As FormalSpanFinding
End Type

Declare Function StageExternalTermination(Pending() As ControlSymbolFinding, ByRef Count As LongInt, _
    Seen() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

' -------------------------------------------------------------------------
' Compiler keyword identities and source-label references
' -------------------------------------------------------------------------

Function ControlSymbolKeywords(ByRef EndToken As LongInt, ByRef ReturnToken As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    EndToken = 0: ReturnToken = 0
    Dim As LongInt RowIndex = Schema27First("T"), TokenValue
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "keyword" AndAlso _
           Schema27Value(RowIndex, 8) = Schema27Value(RowIndex, 9) Then
            Select Case Schema27Value(RowIndex, 2)
            Case "END", "RETURN"
                TokenValue = Schema27Number(Schema27Find("K", "symbol", _
                    Schema27Value(RowIndex, 1), "keyword-token"), 4)
                If TokenValue < 1 OrElse TokenValue > EMPTY_BODY_KEYWORD_LIMIT Then Return 0
                If Schema27Value(RowIndex, 2) = "END" Then
                    If EndToken <> 0 AndAlso EndToken <> TokenValue Then Return 0
                    EndToken = TokenValue
                Else
                    If ReturnToken <> 0 AndAlso ReturnToken <> TokenValue Then Return 0
                    ReturnToken = TokenValue
                End If
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' OPTION NOKEYWORD can remove a keyword. Its identifier occurrences must
    ' then stay ordinary bindings, not become transfers because of spelling.
    If EndToken <> 0 AndAlso EndToken = ReturnToken Then Return 0
    Return -1
End Function

Function ControlSourceLabel(ByVal SymbolRow As LongInt) As Integer
    Return (Schema27Value(SymbolRow, 3) = "label" AndAlso Schema27Value(SymbolRow, 18) = "source")
End Function

Function IndexControlLabelReferences(Referenced() As UByte, ByRef WorkLeft As LongInt) As Integer
    ReDim Referenced(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    Dim As LongInt RowIndex = Schema27First("B"), SymbolId, TargetRow
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "reference" Then
            SymbolId = Schema27Number(RowIndex, 1)
            TargetRow = Schema27Find("T", Schema27Value(RowIndex, 1))
            If ControlSourceLabel(TargetRow) Then
                If SymbolId < 1 OrElse SymbolId > UBound(Referenced) Then Return 0
                Referenced(SymbolId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' An expansion can have no binding extent. FBC still retains the selected
    ' symbol with a reference-* origin; declaration-* origins do not count.
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            SymbolId = Schema27Number(RowIndex, 2)
            TargetRow = Schema27Find("T", Schema27Value(RowIndex, 2))
            If ControlSourceLabel(TargetRow) Then
                If SymbolId < 1 OrElse SymbolId > UBound(Referenced) Then Return 0
                Referenced(SymbolId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Native branch targets remain uses after parser bindings are lowered.
    ' Generated control labels have compiler origin and are excluded here.
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "symbol" AndAlso Schema27Value(RowIndex, 5) = "branch-target" Then
            SymbolId = Schema27Number(RowIndex, 4)
            TargetRow = Schema27Find("T", Schema27Value(RowIndex, 4))
            If ControlSourceLabel(TargetRow) Then
                If SymbolId < 1 OrElse SymbolId > UBound(Referenced) Then Return 0
                Referenced(SymbolId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function AddControlSymbolFinding(Pending() As ControlSymbolFinding, ByRef Count As LongInt, _
    ByVal StatementRow As LongInt, ByVal RuleKind As Integer, ByVal NameText As String = "") As Integer
    If Count >= UBound(Pending) OrElse StatementRow < 1 Then Return 0
    Count += 1
    Pending(Count).StatementRow = StatementRow
    Pending(Count).RuleKind = RuleKind
    Pending(Count).NameText = NameText
    Return -1
End Function

' -------------------------------------------------------------------------
' Accepted native label nodes, runtime calls and RETURN dispatches
' -------------------------------------------------------------------------

Sub RunControlSymbolChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer CheckLabels = RuleIsEnabled("FBL-CF-002", "cf")
    Dim As Integer CheckEnd = RuleIsEnabled("FBL-CF-005", "cf")
    Dim As Integer CheckReturn = RuleIsEnabled("FBL-CF-007", "cf")
    If CheckLabels = 0 AndAlso CheckEnd = 0 AndAlso CheckReturn = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: control-symbol policy requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = CONTROL_SYMBOL_WORK_LIMIT, EndToken, ReturnToken
    Dim As LongInt RowIndex, TargetRow, StatementRow, EndingRow, OwnerRow, SymbolId, Count, LanguageRow
    Dim As String FailureText, KindText
    If Schema27Count("ST") > CONTROL_SYMBOL_STATEMENT_LIMIT OrElse _
       Schema27Count("N") > CONTROL_SYMBOL_NODE_LIMIT OrElse _
       Schema27Count("B") > CONTROL_SYMBOL_NODE_LIMIT Then
        RecordAnalysisFailure "fb-linter: control-symbol input budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As UByte Referenced(), EndSeen(), LabelSeen()
    Dim As ControlSymbolFinding Pending()
    ReDim Pending(0 To Schema27Count("ST") + 1)
    ReDim EndSeen(0 To Schema27RowCount)
    ReDim LabelSeen(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    If (CheckEnd OrElse CheckReturn) AndAlso ControlSymbolKeywords(EndToken, ReturnToken, WorkLeft) = 0 Then _
        FailureText = "compiler control keyword identities are incomplete"
    If CheckLabels AndAlso IndexControlLabelReferences(Referenced(), WorkLeft) = 0 Then _
        FailureText = "compiler label reference facts are incomplete"
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "control-symbol work budget exceeded": Exit Do
        Dim As String NodeId = Schema27Value(RowIndex, 1)
        KindText = Schema27Value(Schema27Find("K", "node", NodeId, "kind"), 4)
        TargetRow = Schema27Find("T", Schema27Value(RowIndex, 9))
        If CheckLabels AndAlso KindText = "label" AndAlso ControlSourceLabel(TargetRow) Then
            SymbolId = Schema27Number(TargetRow, 1)
            If SymbolId < 1 OrElse SymbolId > UBound(LabelSeen) Then
                FailureText = "compiler label identity exceeds the symbol budget": Exit Do
            End If
            StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeId), 3))
            EndingRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
            If StatementRow = 0 OrElse Schema27Value(EndingRow, 2) <> "label" OrElse _
               Schema27Value(EndingRow, 3) <> "parsed" Then
                FailureText = "compiler source label lacks an accepted declaration owner": Exit Do
            End If
            If Referenced(SymbolId) = 0 AndAlso LabelSeen(SymbolId) = 0 Then
                If AddControlSymbolFinding(Pending(), Count, StatementRow, 2, Schema27Value(TargetRow, 2)) = 0 Then
                    FailureText = "control-symbol finding budget exceeded": Exit Do
                End If
                LabelSeen(SymbolId) = 1
            End If
        ElseIf CheckEnd AndAlso KindText = "call" AndAlso _
            Schema27Value(Schema27Find("K", "node", NodeId, "call-kind"), 4) = "runtime" AndAlso _
            Schema27Value(TargetRow, 18) = "runtime" AndAlso Schema27Value(TargetRow, 2) = "FB_END" AndAlso _
            Schema27Value(TargetRow, 15) = "fb_End" Then
            StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeId), 3))
            If StatementRow = 0 AndAlso Schema27Value(RowIndex, 3) = "root" Then
                OwnerRow = Schema27Find("T", Schema27Value(RowIndex, 2))
                If Schema27Value(OwnerRow, 18) = "source" Then
                    FailureText = "compiler END call lacks an accepted statement owner": Exit Do
                End If
            End If
            OwnerRow = Schema27Find("T", Schema27Value(StatementRow, 4))
            If Schema27Value(OwnerRow, 3) = "procedure" AndAlso Schema27Value(OwnerRow, 18) = "source" Then
                EndingRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
                If Schema27Value(EndingRow, 3) <> "parsed" OrElse EndToken = 0 OrElse _
                   Schema27Number(StatementRow, 9) <> EndToken Then
                    FailureText = "compiler END call lacks its accepted statement": Exit Do
                End If
                If EndSeen(StatementRow) = 0 Then
                    If AddControlSymbolFinding(Pending(), Count, StatementRow, 5) = 0 Then
                        FailureText = "control-symbol finding budget exceeded": Exit Do
                    End If
                    EndSeen(StatementRow) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If CheckReturn Then
        RowIndex = Schema27First("ST")
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "control-symbol work budget exceeded": Exit Do
            If ReturnToken > 0 AndAlso Schema27Number(RowIndex, 9) = ReturnToken Then
                EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
                If Schema27Value(EndingRow, 2) = "intrinsic" AndAlso Schema27Value(EndingRow, 3) = "parsed" Then
                    TargetRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "language-default", "gosub")
                    LanguageRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "language-policy", "opt")
                    If TargetRow = 0 OrElse LanguageRow = 0 Then FailureText = "compiler RETURN language context is incomplete": Exit Do
                    If Schema27Number(TargetRow, 4) <> 0 AndAlso _
                       (Schema27Number(LanguageRow, 4) And CONTROL_LANGUAGE_OPTION_GOSUB) <> 0 Then
                        If AddControlSymbolFinding(Pending(), Count, RowIndex, 7) = 0 Then
                            FailureText = "control-symbol finding budget exceeded": Exit Do
                        End If
                    End If
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If CheckEnd AndAlso Len(FailureText) = 0 Then
        If StageExternalTermination(Pending(), Count, EndSeen(), WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
            FailureText = "process termination inputs are incomplete"
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 AndAlso Count > 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 1 To Count
        If Len(FailureText) Then Exit For
        If Pending(Slot).LocationRow = 0 Then Continue For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).SourceSite, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If Count > 0 AndAlso Count > WorkLeft \ (CLngInt(FindingCount) + Count) Then
        RecordAnalysisFailure "fb-linter: control-symbol publication budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As String SitePath, RuleId, MessageText
    Dim As Integer SiteLine, SiteColumn
    For Slot As LongInt = 1 To Count
        Select Case Pending(Slot).RuleKind
        Case 2
            RuleId = "FBL-CF-002"
            MessageText = "Compiler-resolved label `" + Pending(Slot).NameText + "` has no bound reference in this translation unit."
        Case 5
            RuleId = "FBL-CF-005"
            If Len(Pending(Slot).NameText) Then
                MessageText = "Compiler-selected C " + Pending(Slot).NameText + " inside a procedure terminates the process without unwinding its local scope; local destructors are skipped. No automatic rewrite."
            Else
                MessageText = "Compiler-selected END inside a procedure terminates the program without unwinding its local scope; local destructors are skipped."
            End If
        Case 7
            RuleId = "FBL-CF-007"
            MessageText = "RETURN is parsed as a GOSUB return under the selected language options; confirm that this is the intended return target."
        End Select
        If Pending(Slot).LocationRow Then
            SitePath = Pending(Slot).SourceSite.Path
            SiteLine = Pending(Slot).SourceSite.LineNumber
            SiteColumn = Pending(Slot).SourceSite.ColumnNumber
        Else
            EmptyBodyReportSite RootPath, Pending(Slot).StatementRow, SitePath, SiteLine, SiteColumn
        End If
        If SiteLine = 0 Then MessageText += " Expanded statement has no physical reporting range."
        ConstantReportAt SitePath, SiteLine, SiteColumn, RuleId, MessageText, "cf"
    Next Slot
End Sub

#EndIf
' end of fb_linter_control_symbol_rules.bi
