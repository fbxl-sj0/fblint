' Project: fb-linter control policies
' File: fb_linter_backward_goto_rules.bi
' Purpose: Review accepted GOTO transfers to an earlier source label.
' Responsibilities: Native branch targets, actual label definitions and parser order.
' This file intentionally does NOT parse label spelling or estimate reachability.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BACKWARD_GOTO_RULES_BI
#Define FB_LINTER_BACKWARD_GOTO_RULES_BI

' core/fb.bi in the required 1.20.4 producer assigns GOTO token identity 395.
' Actual ST tokens survive later OPTION NOKEYWORD changes to the keyword table.
Const BACKWARD_GOTO_TOKEN As LongInt = 395

Sub RunSemanticBackwardGotoChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL101", "control-flow") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If Schema27Count("N") > CONTROL_SYMBOL_NODE_LIMIT OrElse Schema27Count("ST") > CONTROL_SYMBOL_STATEMENT_LIMIT Then
        RecordAnalysisFailure "fb-linter: backward GOTO input limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText
    Dim As Long LabelStatements(), BranchTargets()
    Dim As UByte ReportedStatements()
    ReDim LabelStatements(0 To UBound(ContractSymbols)), ReportedStatements(0 To Schema27RowCount)
    ReDim BranchTargets(0 To UBound(ContractNodes))
    Dim As LongInt RelationRow = Schema27First("H")
    Do While RelationRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RelationRow, 1) = "node" AndAlso Schema27Value(RelationRow, 3) = "symbol" AndAlso _
           Schema27Value(RelationRow, 5) = "branch-target" Then
            Dim As LongInt NodeId = Schema27Number(RelationRow, 2)
            If NodeId > 0 AndAlso NodeId <= UBound(BranchTargets) Then BranchTargets(NodeId) = Schema27Number(RelationRow, 4)
        End If
        RelationRow = Schema27Rows(RelationRow).NextTag
    Loop
    Dim As LongInt RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 9)
        If SymbolId > 0 AndAlso SymbolId <= UBound(LabelStatements) AndAlso _
           ControlSourceLabel(Schema27Find("T", LTrim(Str(SymbolId)))) AndAlso _
           Schema27Property(Schema27Value(RowIndex, 1), "kind") = "label" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", Schema27Value(RowIndex, 1)), 3))
            If StatementRow < 1 OrElse Schema27Value(Schema27Find("STE", Schema27Value(StatementRow, 1)), 3) <> "parsed" Then
                FailureText = "backward GOTO label has no accepted statement": Exit Do
            End If
            LabelStatements(SymbolId) = CLng(StatementRow)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt BranchRow = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
        Dim As String NodeText = Schema27Value(BranchRow, 1)
        If Schema27Property(NodeText, "kind") <> "branch" Then Continue Do
        Dim As String StatementText = Schema27Value(Schema27Find("OWN", "node", NodeText), 3)
        Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
        If Schema27Number(StatementRow, 9) <> BACKWARD_GOTO_TOKEN OrElse _
           Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Continue Do
        Dim As LongInt NodeId = Schema27Number(BranchRow, 1), TargetId = BranchTargets(NodeId)
        If TargetId < 1 OrElse TargetId > UBound(LabelStatements) Then Continue Do
        Dim As LongInt LabelRow = LabelStatements(TargetId)
        ' Parser statement order is the source-order policy. It also orders
        ' include occurrences and expansions without comparing unrelated file
        ' coordinates. Native owner identities separate routines with labels
        ' that share the same spelling.
        If LabelRow < 1 OrElse LabelRow >= StatementRow OrElse ReportedStatements(StatementRow) OrElse _
           Schema27Value(LabelRow, 4) <> Schema27Value(StatementRow, 4) Then Continue Do
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
        If Schema27Value(LocationRow, 11) <> "mapped" Then
            Dim As String MacroText
            Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementText, "start")
            If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) = 0 Then Exit Do
        End If
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit Do
        ReportedStatements(StatementRow) = 1
        PrivateUseAppend Pending(), PendingCount, Site, "FBL101", _
            "Compiler-selected GOTO targets an earlier label in this routine; review a structured loop.", WorkLeft
    Loop
    If WorkLeft < 0 Then FailureText = "backward GOTO work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: backward GOTO publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "control-flow"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_backward_goto_rules.bi
