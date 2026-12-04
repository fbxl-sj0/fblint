' Project: fb-linter
' File: fb_linter_branch_metrics.bi
' Purpose: Count written control-flow arms in compiler-owned routine bodies.
' Responsibilities: Parsed constructs, inline ELSE evidence and bounded counts.
' This file intentionally does NOT measure CFG or cognitive complexity, count
' lowered jumps, or reparse source text to recover a missing compiler fact.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BRANCH_METRICS_BI
#Define FB_LINTER_BRANCH_METRICS_BI

Const BRANCH_METRIC_STATEMENT_LIMIT As LongInt = 250000
Const BRANCH_METRIC_NODE_LIMIT As LongInt = 1000000

Type BranchMetricKeywords
    ElseToken As LongInt
    ElseIfToken As LongInt
    CaseToken As LongInt
    GotoToken As LongInt
End Type

Type RoutineBranchMetric
    RootRow As LongInt
    BranchCount As LongInt
    HasBodyPhase As Integer
End Type

' -------------------------------------------------------------------------
' Selected language keywords and routine ownership
' -------------------------------------------------------------------------

Function BranchMetricKeywordIds(ByRef Keywords As BranchMetricKeywords) As Integer
    Dim As LongInt RowIndex = Schema27First("T")
    Dim As LongInt TokenValue
    Dim As String NameText
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "keyword" AndAlso _
           Schema27Value(RowIndex, 8) = Schema27Value(RowIndex, 9) Then
            NameText = UCase(Schema27Value(RowIndex, 2))
            TokenValue = Schema27Number(Schema27Find("K", "symbol", _
                Schema27Value(RowIndex, 1), "keyword-token"), 4)
            Select Case NameText
            Case "ELSE": Keywords.ElseToken = TokenValue
            Case "ELSEIF": Keywords.ElseIfToken = TokenValue
            Case "CASE": Keywords.CaseToken = TokenValue
            Case "GOTO": Keywords.GotoToken = TokenValue
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (Keywords.ElseToken > 0 AndAlso Keywords.ElseIfToken > 0 AndAlso _
        Keywords.CaseToken > 0 AndAlso Keywords.GotoToken > 0)
End Function

Function BranchMetricSlot(ByVal ProcedureId As LongInt, Slots() As LongInt) As LongInt
    If ProcedureId < 1 OrElse ProcedureId > UBound(Slots) Then Return 0
    Return Slots(ProcedureId)
End Function

Function IndexBranchMetricProcedures(Metrics() As RoutineBranchMetric, Slots() As LongInt, _
    ByRef RoutineCount As LongInt) As Integer
    ReDim Metrics(0 To Schema27Count("BLK"))
    ReDim Slots(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    RoutineCount = 0
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        ' Scratch belongs to one single-threaded consumer at a time. No raw
        ' record or alias is changed, so earlier metric reports remain valid.
        Schema27Rows(RowIndex).WorkCount = 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "procedure" Then
            Dim As LongInt ProcedureId = Schema27Number(RowIndex, 4)
            If ProcedureId < 1 OrElse ProcedureId > UBound(Slots) Then Return 0
            If Slots(ProcedureId) <> 0 Then Return 0
            RoutineCount += 1
            Metrics(RoutineCount).RootRow = RowIndex
            Slots(ProcedureId) = RoutineCount
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkOrdinal = BranchMetricSlot(Schema27Number(RowIndex, 4), Slots())
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("PH")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "pre-load" Then
            Dim As LongInt Slot = BranchMetricSlot(Schema27Number(RowIndex, 2), Slots())
            If Slot > 0 Then Metrics(Slot).HasBodyPhase = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To RoutineCount
        If Metrics(Slot).HasBodyPhase = 0 Then Return 0
    Next Slot
    Return -1
End Function

Function CountBranchMetricConstructs(Metrics() As RoutineBranchMetric, _
    ByRef Keywords As BranchMetricKeywords) As Integer
    Dim As LongInt RowIndex = Schema27First("BLK")
    Dim As LongInt StatementRow, Slot, EndingRow, ParentRow, BlockRow, TokenValue
    Dim As String KindText
    Do While RowIndex > 0
        StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        Slot = Schema27Rows(StatementRow).WorkOrdinal
        KindText = Schema27Value(RowIndex, 5)
        If Slot > 0 AndAlso Schema20Choice(KindText, "|if|for|do|while|") <> 0 Then
            Metrics(Slot).BranchCount += 1
            If KindText = "if" Then
                EndingRow = Schema27Find("BEND", Schema27Value(RowIndex, 1))
                If EndingRow = 0 Then Return 0
                If Schema27Value(EndingRow, 2) = Schema27Value(RowIndex, 3) Then _
                    Schema27Rows(StatementRow).WorkCount = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Slot = Schema27Rows(RowIndex).WorkOrdinal
        EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        If Slot > 0 AndAlso Schema27Value(EndingRow, 3) = "parsed" Then
            TokenValue = Schema27Number(RowIndex, 9)
            If Schema27Value(EndingRow, 2) = "compound" Then
                BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
                KindText = Schema27Value(BlockRow, 5)
                If (KindText = "if" AndAlso (TokenValue = Keywords.ElseToken OrElse _
                    TokenValue = Keywords.ElseIfToken)) OrElse _
                   (KindText = "select" AndAlso TokenValue = Keywords.CaseToken) Then _
                    Metrics(Slot).BranchCount += 1
            End If
            ParentRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
            If TokenValue = Keywords.GotoToken AndAlso ParentRow > 0 AndAlso _
               Schema27Rows(ParentRow).WorkCount = 1 Then Schema27Rows(RowIndex).WorkValue = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Inline ELSE, which has no independent parser-dispatch record
' -------------------------------------------------------------------------

Function CountBranchMetricInlineArms(Metrics() As RoutineBranchMetric, Slots() As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("N")
    Dim As LongInt PhaseRow, Slot, OwnerRow, ParentRow, PendingRow, PreviousPhase
    Dim As String NodeId, KindText
    Do While RowIndex > 0
        ' Root nodes follow the procedure's statement list in export order.
        ' Tree children do not. Counting all AST nodes would also count
        ' short-circuit tests, constant folding and destructor helper loops.
        If Schema27Value(RowIndex, 3) = "root" Then
            NodeId = Schema27Value(RowIndex, 1)
            PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", NodeId), 2))
            If PhaseRow <> PreviousPhase Then PendingRow = 0
            PreviousPhase = PhaseRow
            Slot = BranchMetricSlot(Schema27Number(PhaseRow, 2), Slots())
            If Slot > 0 AndAlso Schema27Value(PhaseRow, 3) = "pre-load" Then
                OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeId), 3))
                KindText = Schema27Value(Schema27Find("K", "node", NodeId, "kind"), 4)
                If KindText = "scope-begin" OrElse KindText = "scope-end" Then
                    ' Parser-created scope markers are necessary evidence.
                    ' Missing OWN is an analysis failure, not a zero count.
                    If OwnerRow = 0 Then Return 0
                End If
                If KindText <> "debug" AndAlso KindText <> "nop" Then
                    If PendingRow > 0 AndAlso OwnerRow = 0 AndAlso KindText = "branch" AndAlso _
                       Schema27Value(Schema27Find("K", "node", NodeId, "branch-kind"), 4) = "unconditional" Then Return 0
                    PendingRow = 0
                End If
                If OwnerRow > 0 Then
                    If Schema27Rows(OwnerRow).WorkCount = 1 Then
                        If Schema27Rows(OwnerRow).WorkOrdinal <> Slot Then Return 0
                        Select Case KindText
                        Case "scope-begin"
                            If Schema27Rows(OwnerRow).WorkValue = 0 Then Schema27Rows(OwnerRow).WorkValue = 1
                        Case "scope-end"
                            If Schema27Rows(OwnerRow).WorkValue = 1 Then
                                Schema27Rows(OwnerRow).WorkValue = 2
                                PendingRow = OwnerRow
                            End If
                        Case "branch"
                            If (Schema27Rows(OwnerRow).WorkValue = 2 OrElse Schema27Rows(OwnerRow).WorkValue = 4) AndAlso _
                               Schema27Value(Schema27Find("K", "node", NodeId, "branch-kind"), 4) = "unconditional" Then
                                ' The parser ends THEN before emitting its
                                ' skip-ELSE jump. Array destruction is emitted
                                ' before scope-end, so it cannot mimic ELSE.
                                Metrics(Slot).BranchCount += 1
                                Schema27Rows(OwnerRow).WorkCount = 2
                                Schema27Rows(OwnerRow).WorkValue = 3
                            End If
                        End Select
                    ElseIf Schema27Rows(OwnerRow).WorkValue = -1 AndAlso KindText = "branch" Then
                        If Schema27Rows(OwnerRow).WorkOrdinal <> Slot Then Return 0
                        Schema27Rows(OwnerRow).WorkValue = -2
                        ParentRow = Schema27Find("ST", Schema27Value(OwnerRow, 2))
                        If ParentRow > 0 AndAlso Schema27Rows(ParentRow).WorkCount = 1 AndAlso _
                           Schema27Rows(ParentRow).WorkValue = 0 Then
                            Schema27Rows(ParentRow).WorkValue = 4
                            PendingRow = ParentRow
                        End If
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        ' Every direct inline GOTO must have its source-owned transfer. This
        ' also prevents a missing IF GOTO owner from making ELSE's scope look
        ' like THEN, even when this is the only IF in the input.
        If Schema27Rows(RowIndex).WorkValue = -1 Then Return 0
        If Schema27Rows(RowIndex).WorkCount = 1 AndAlso _
           Schema27Rows(RowIndex).WorkValue <> 2 AndAlso Schema27Rows(RowIndex).WorkValue <> 4 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function CollectRoutineBranchMetrics(Metrics() As RoutineBranchMetric, _
    ByRef RoutineCount As LongInt, ByRef FailureText As String) As Integer
    FailureText = ""
    RoutineCount = 0
    If Schema27FactsComplete = 0 Then
        FailureText = "compiler branch metric facts are unavailable"
        Return 0
    End If
    If Schema27Count("ST") > BRANCH_METRIC_STATEMENT_LIMIT OrElse _
       Schema27Count("BLK") > BRANCH_METRIC_STATEMENT_LIMIT OrElse _
       Schema27Count("N") > BRANCH_METRIC_NODE_LIMIT Then
        FailureText = "compiler branch metric budget exceeded"
        Return 0
    End If
    Dim As BranchMetricKeywords Keywords
    Dim As LongInt Slots()
    If BranchMetricKeywordIds(Keywords) = 0 Then
        FailureText = "compiler branch metric keyword reflections are incomplete"
        Return 0
    End If
    If IndexBranchMetricProcedures(Metrics(), Slots(), RoutineCount) = 0 Then
        FailureText = "compiler branch metric procedure phases are incomplete"
        Return 0
    End If
    If CountBranchMetricConstructs(Metrics(), Keywords) = 0 Then
        FailureText = "compiler branch metric construct reflections are incomplete"
        Return 0
    End If
    If CountBranchMetricInlineArms(Metrics(), Slots()) = 0 Then
        FailureText = "compiler branch metric inline-arm reflections are incomplete"
        Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_branch_metrics.bi
