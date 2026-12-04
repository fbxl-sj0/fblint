' Project: fb-linter
' File: fb_linter_statement_metrics.bi
' Purpose: Count written routine statements and explicit procedure returns.
' Responsibilities: Compiler dispatch boundaries, ownership and exit targets.
' This file intentionally does NOT count lowered AST nodes as statements or
' infer execution, reachability, cognitive complexity or GOSUB return policy.
'
' The accepted root owns this index. Derived aliases and ST/BLK work fields
' are rebuilt for this single-threaded pass; raw compiler records stay intact.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STATEMENT_METRICS_BI
#Define FB_LINTER_STATEMENT_METRICS_BI

Const STATEMENT_METRIC_STATEMENT_LIMIT As LongInt = 250000
Const STATEMENT_METRIC_NODE_LIMIT As LongInt = 1000000

Type StatementMetricKeywords
    ReturnToken As LongInt
    ExitToken As LongInt
    ElseToken As LongInt
End Type

Type RoutineStatementMetric
    RootRow As LongInt
    StatementCount As LongInt
    ReturnCount As LongInt
End Type

' -------------------------------------------------------------------------
' Compiler-selected keyword identities and derived ownership indexes
' -------------------------------------------------------------------------

Function StatementMetricAlias(ByVal RowIndex As LongInt, ByVal KeyText As String, _
    ByVal Refresh As Integer = 0) As Integer
    If Schema27Alias(KeyText) = RowIndex Then Return -1
    Return Schema27AddAlias(RowIndex, KeyText, Refresh)
End Function

Function StatementMetricKeywordIds(ByRef Keywords As StatementMetricKeywords, _
    ByVal CountStatements As Integer, ByVal CountReturns As Integer) As Integer
    Dim As LongInt RowIndex = Schema27First("T")
    Dim As LongInt PropertyRow, TokenValue
    Dim As String NameText
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "keyword" AndAlso _
           Schema27Value(RowIndex, 8) = Schema27Value(RowIndex, 9) Then
            ' Preprocessor keywords live in their own namespace and reuse
            ' lexer token numbers. They must not replace language keywords.
            NameText = UCase(Schema27Value(RowIndex, 2))
            If NameText = "RETURN" OrElse NameText = "EXIT" OrElse NameText = "ELSE" Then
                PropertyRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 1), "keyword-token")
                TokenValue = Schema27Number(PropertyRow, 4)
                Select Case NameText
                Case "RETURN": Keywords.ReturnToken = TokenValue
                Case "EXIT": Keywords.ExitToken = TokenValue
                Case "ELSE": Keywords.ElseToken = TokenValue
                End Select
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return ((CountReturns = 0 OrElse (Keywords.ReturnToken > 0 AndAlso Keywords.ExitToken > 0)) AndAlso _
        (CountStatements = 0 OrElse Keywords.ElseToken > 0))
End Function

Function StatementMetricProcedure(ByVal IdentityText As String) As LongInt
    Return Schema27Alias(Schema27Key("statement-metric-procedure", IdentityText))
End Function

Function IndexStatementMetricProcedures(Metrics() As RoutineStatementMetric, _
    ByRef RoutineCount As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("ST")
    Dim As LongInt StatementRow, RootRow
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkCount = 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        Schema27Rows(StatementRow).WorkOrdinal = -1
        If Schema27Value(RowIndex, 5) = "procedure" Then
            RoutineCount += 1
            Metrics(RoutineCount).RootRow = RowIndex
            Schema27Rows(RowIndex).WorkOrdinal = RoutineCount
            If StatementMetricAlias(RowIndex, Schema27Key("statement-metric-procedure", _
                Schema27Value(RowIndex, 4))) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
        Schema27Rows(StatementRow).WorkCount += 1
        RootRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        If Schema27Value(RootRow, 5) = "procedure" Then
            If StatementMetricAlias(RowIndex, Schema27Key("statement-metric-procedure-end", _
                Schema27Value(RowIndex, 2))) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Explicit exits, distinct from loop exits and legacy GOSUB returns
' -------------------------------------------------------------------------

Function IndexStatementMetricLabels() As Integer
    Dim As LongInt RowIndex = Schema27First("N")
    Dim As LongInt PhaseRow
    Dim As String NodeIdentity, ProcedureIdentity
    Do While RowIndex > 0
        NodeIdentity = Schema27Value(RowIndex, 1)
        If Schema27Value(Schema27Find("K", "node", NodeIdentity, "kind"), 4) = "label" Then
            PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", NodeIdentity), 2))
            ProcedureIdentity = Schema27Value(PhaseRow, 2)
            If StatementMetricProcedure(ProcedureIdentity) > 0 Then
                If StatementMetricAlias(RowIndex, Schema27Key("statement-metric-label", _
                    ProcedureIdentity, Schema27Value(RowIndex, 9)), -1) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub ClassifyStatementMetricExits()
    Dim As LongInt RowIndex = Schema27First("H")
    Dim As LongInt StatementRow, LabelRow, LabelStatementRow
    Dim As String NodeIdentity, ProcedureIdentity
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso _
           Schema27Value(RowIndex, 5) = "branch-target" Then
            NodeIdentity = Schema27Value(RowIndex, 2)
            StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeIdentity), 3))
            If StatementRow > 0 AndAlso Schema27Rows(StatementRow).WorkValue = 2 AndAlso _
               Schema27Value(Schema27Find("K", "node", NodeIdentity, "kind"), 4) = "branch" AndAlso _
               Schema27Value(Schema27Find("K", "node", NodeIdentity, "branch-kind"), 4) = "unconditional" Then
                ProcedureIdentity = Schema27Value(StatementRow, 4)
                LabelRow = Schema27Alias(Schema27Key("statement-metric-label", _
                    ProcedureIdentity, Schema27Value(RowIndex, 4)))
                LabelStatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", _
                    "node", Schema27Value(LabelRow, 1)), 3))
                ' A missing label owner is unknown, not evidence of a loop
                ' exit. Require the target's own parser statement identity.
                If LabelStatementRow > 0 AndAlso Schema27Value(LabelStatementRow, 4) = ProcedureIdentity Then
                    If Schema27Alias(Schema27Key("statement-metric-procedure-end", _
                        Schema27Value(LabelStatementRow, 1))) > 0 Then
                        Schema27Rows(StatementRow).WorkValue = 1
                    Else
                        Schema27Rows(StatementRow).WorkValue = -1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' -------------------------------------------------------------------------
' Accepted dispatch counting and routine-header reports
' -------------------------------------------------------------------------

Function CountStatementMetricBodies(Metrics() As RoutineStatementMetric, _
    ByRef Keywords As StatementMetricKeywords, ByVal CountStatements As Integer, _
    ByVal CountReturns As Integer) As Integer
    Dim As LongInt RowIndex = Schema27First("ST")
    Dim As LongInt RootRow, Slot, EndingRow, OptionRow, TokenValue
    Dim As String RouteText
    Do While RowIndex > 0
        RootRow = StatementMetricProcedure(Schema27Value(RowIndex, 4))
        EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        If RootRow > 0 AndAlso Schema27Value(EndingRow, 3) = "parsed" Then
            Slot = Schema27Rows(RootRow).WorkOrdinal
            RouteText = Schema27Value(EndingRow, 2)
            TokenValue = Schema27Number(RowIndex, 9)
            If CountStatements <> 0 AndAlso _
               Schema20Choice(RouteText, "|label|aggregate-member|enumerator|assembly-line|") = 0 AndAlso _
               TokenValue <> Keywords.ElseToken AndAlso _
               (Schema27Rows(RowIndex).WorkCount = 0 OrElse Schema27Rows(RowIndex).WorkOrdinal <> 0) Then
                Metrics(Slot).StatementCount += 1
            End If
            If CountReturns <> 0 Then
                ' Legacy call parsing also dispatches quirk keywords such
                ' as RETURN. The keyword identity, not that route, decides.
                If TokenValue = Keywords.ReturnToken AndAlso _
                   Schema20Choice(RouteText, "|intrinsic|call-or-assignment|") <> 0 Then
                    OptionRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "language-default", "gosub")
                    If OptionRow = 0 Then Return 0
                    If Schema27Number(OptionRow, 4) = 0 Then Schema27Rows(RowIndex).WorkValue = 1
                ElseIf TokenValue = Keywords.ExitToken AndAlso RouteText = "compound" Then
                    ' 2 is unresolved, 1 exits this routine, -1 exits a block.
                    ' Actual branch targets classify EXIT without reading its
                    ' second word from physical or replacement source text.
                    Schema27Rows(RowIndex).WorkValue = 2
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub ReportStatementMetric(ByRef RootPath As String, ByVal RootRow As LongInt, _
    ByVal RuleId As String, ByVal CountValue As LongInt, ByVal LimitValue As Integer, _
    ByVal UnitText As String)
    Dim As String SitePath, MessageText
    Dim As Integer SiteLine, SiteColumn
    ConstructMetricSite RootPath, RootRow, SitePath, SiteLine, SiteColumn
    MessageText = "Routine '" + ConstructMetricRoutineName(RootRow) + "' has " + _
        LTrim(Str(CountValue)) + " " + UnitText + "; configured limit is " + LTrim(Str(LimitValue)) + "."
    If SiteLine = 0 Then MessageText += " Expanded routine has no physical reporting range."
    AddFinding SitePath, SiteLine, SiteColumn, RuleId, SEVERITY_WARNING, "design", MessageText
End Sub

Sub RunStatementMetricChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    Dim As Integer CountReturns = RuleIsEnabled("FBL-DESIGN-005", "design")
    Dim As Integer CountStatements = RuleIsEnabled("FBL-DESIGN-008", "design") AndAlso Options.MaxStatements > 0
    If CountReturns = 0 AndAlso CountStatements = 0 Then Exit Sub
    If Schema27Count("ST") > STATEMENT_METRIC_STATEMENT_LIMIT OrElse _
       Schema27Count("BLK") > STATEMENT_METRIC_STATEMENT_LIMIT OrElse _
       (CountReturns <> 0 AndAlso (Schema27Count("N") > STATEMENT_METRIC_NODE_LIMIT OrElse _
        Schema27Count("H") > STATEMENT_METRIC_NODE_LIMIT)) Then
        RecordAnalysisFailure "fb-linter: compiler statement metric budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As StatementMetricKeywords Keywords
    ReDim As RoutineStatementMetric Metrics(0 To Schema27Count("BLK"))
    Dim As LongInt RoutineCount, RowIndex, RootRow, Slot
    If StatementMetricKeywordIds(Keywords, CountStatements, CountReturns) = 0 OrElse _
       IndexStatementMetricProcedures(Metrics(), RoutineCount) = 0 OrElse _
       CountStatementMetricBodies(Metrics(), Keywords, CountStatements, CountReturns) = 0 Then
        RecordAnalysisFailure "fb-linter: compiler statement metric reflections are incomplete for " + RootPath
        Exit Sub
    End If
    If CountReturns <> 0 Then
        If IndexStatementMetricLabels() = 0 Then
            RecordAnalysisFailure "fb-linter: compiler procedure-exit identity index failed for " + RootPath
            Exit Sub
        End If
        ClassifyStatementMetricExits
        RowIndex = Schema27First("ST")
        Do While RowIndex > 0
            If Schema27Rows(RowIndex).WorkValue = 2 Then
                RecordAnalysisFailure "fb-linter: compiler procedure-exit target is unavailable for " + RootPath
                Exit Sub
            End If
            If Schema27Rows(RowIndex).WorkValue = 1 Then
                RootRow = StatementMetricProcedure(Schema27Value(RowIndex, 4))
                Slot = Schema27Rows(RootRow).WorkOrdinal
                Metrics(Slot).ReturnCount += 1
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    For I As LongInt = 1 To RoutineCount
        If CountReturns <> 0 AndAlso Metrics(I).ReturnCount > Options.MaxReturns Then _
            ReportStatementMetric RootPath, Metrics(I).RootRow, "FBL-DESIGN-005", _
                Metrics(I).ReturnCount, Options.MaxReturns, "explicit return or procedure-exit statements"
        If CountStatements <> 0 AndAlso Metrics(I).StatementCount > Options.MaxStatements Then _
            ReportStatementMetric RootPath, Metrics(I).RootRow, "FBL-DESIGN-008", _
                Metrics(I).StatementCount, Options.MaxStatements, "compiler-owned body statements"
    Next I
End Sub

#EndIf
' end of fb_linter_statement_metrics.bi
