' Project: fb-linter
' File: fb_linter_resource_jump_rules.bi
' Purpose: Review accepted GOTO paths that leave a manual resource unreleased.
' Responsibilities: Native jump roles, file/raw ownership and atomic reporting.
' This file intentionally does NOT guess lifetimes from source spelling or
' treat compiler-inserted automatic destructor cleanup as a manual leak.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RESOURCE_JUMP_RULES_BI
#Define FB_LINTER_RESOURCE_JUMP_RULES_BI

#Include Once "fb_linter_resource_jump_effects.bi"
#Include Once "fb_linter_resource_jump_flow.bi"

' SOP is the parser's accepted dispatch. Its key is a wire record ordinal;
' build a separate statement index instead of equating it to the ST identity.
Private Function IndexResourceJumps(Blocks() As CompilerControlBlock, Jumps() As UByte, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As UByte Operations(), Statements(), Observed()
    If Schema27Count("ST") > CONTROL_SYMBOL_STATEMENT_LIMIT OrElse _
       Schema27Count("SOP") > CONTROL_SYMBOL_STATEMENT_LIMIT OrElse _
       IndexHandlerOperations(Operations(), WorkLeft) = 0 Then Return 0
    ReDim Statements(0 To Schema27RowCount): ReDim Observed(0 To Schema27RowCount)
    ReDim Jumps(0 To UBound(Blocks))
    Dim As LongInt RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "goto" Then Statements(Schema27Find("ST", Schema27Value(RowIndex, 1))) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To UBound(Blocks)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Blocks(Slot)
            If Statements(.OwnerRow) = 0 OrElse .KindText <> "branch" OrElse .BranchText <> "unconditional" Then Continue For
            If Schema27Value(.FirstEdge, 4) <> "label" Then Return 0
            Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(.FirstEdge, 5))
            If ControlSourceLabel(SymbolRow) = 0 Then Return 0
            Observed(.OwnerRow) = 1: Jumps(Slot) = 1
        End With
    Next Slot
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Statements(RowIndex) AndAlso Observed(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunResourceJumpChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-CF-003", "cf") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: resource jumps require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "statement-control-operations"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "lowered-ast"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: resource jumps require accepted control operations for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As FileOwnershipContext Context
    Dim As LongInt WorkLeft
    Dim As UByte Jumps(), Pending()
    Dim As LongInt PendingRows(Any)
    If CollectFileOwnership(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    If IndexResourceJumps(Context.Mode.Flow.Blocks(), Jumps(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: resource jump receipts or work budget are incomplete for " + RootPath
        Exit Sub
    End If
    CollectRawAllocationJumps Context, WorkLeft
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: resource jump traversal budget exhausted for " + RootPath: Exit Sub
    ReDim Pending(0 To Schema27RowCount)
    ReDim PendingRows(0 To UBound(Context.Mode.Flow.Blocks))
    Dim As LongInt Count
    For Slot As LongInt = 1 To UBound(Context.Mode.Flow.Blocks)
        WorkLeft -= 1
        If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: resource jump findings exceed work budget for " + RootPath: Exit Sub
        If Jumps(Slot) AndAlso Context.LeakingBlocks(Slot) Then
            Dim As LongInt StatementRow = Context.Mode.Flow.Blocks(Slot).OwnerRow
            If Pending(StatementRow) = 0 Then
                Count += 1: Pending(StatementRow) = 1: PendingRows(Count) = StatementRow
            End If
        End If
    Next Slot
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Count > 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' The membership array is keyed by ST row identity; retain a compact list
    ' as rows are marked so publication does not rescan every model row.
    If Count > 0 AndAlso Count > WorkLeft \ (CLngInt(FindingCount) + Count) Then
        RecordAnalysisFailure "fb-linter: resource jump publication budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As String SitePath, MessageText, RuleId = "FBL-CF-003"
    Dim As Integer SiteLine, SiteColumn
    For PendingSlot As LongInt = 1 To Count
        Dim As LongInt StatementRow = PendingRows(PendingSlot)
        MessageText = "GOTO lies on a compiler-observed path that leaves a successfully acquired local file or raw allocation unreleased at routine exit."
        EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
        If SiteLine = 0 Then MessageText += " Expanded jump has no physical reporting range."
        ConstantReportAt SitePath, SiteLine, SiteColumn, RuleId, MessageText, "cf"
    Next PendingSlot
End Sub

#EndIf
' end of fb_linter_resource_jump_rules.bi
