' Project: fb-linter
' File: fb_linter_control_rules.bi
' Purpose: Diagnose unnecessary alternatives and terminal source transfers.
' Responsibilities: Source arm ownership, CFG proofs and existing opt-in rules.
' This file intentionally does NOT delete source or change scopes and cleanup.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONTROL_RULES_BI
#Define FB_LINTER_CONTROL_RULES_BI
#Include Once "fb_linter_control_flow.bi"

Type ControlTransferFinding
    HeaderRow As LongInt
    RuleKind As Integer
End Type

' -------------------------------------------------------------------------
' Source arms and their observed entry/closing blocks
' -------------------------------------------------------------------------

Function IndexControlTransferArms(Bodies() As EmptyControlBody, ByVal BodyCount As LongInt, _
    Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Starts() As LongInt, Ends() As LongInt, Alternatives() As LongInt) As Integer
    ReDim Starts(0 To BodyCount)
    ReDim Ends(0 To BodyCount)
    ReDim Alternatives(0 To BodyCount)
    Dim As LongInt BodyNext(), ScopeBodies()
    ReDim BodyNext(0 To BodyCount)
    ReDim ScopeBodies(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkValue = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = BodyCount To 1 Step -1
        If Bodies(Slot).Kind <> EMPTY_BODY_IF AndAlso Bodies(Slot).Kind <> EMPTY_BODY_ELSE Then Continue For
        RowIndex = Bodies(Slot).HeaderRow
        BodyNext(Slot) = Schema27Rows(RowIndex).WorkValue
        Schema27Rows(RowIndex).WorkValue = Slot
        If BodyNext(Slot) > 0 Then Alternatives(Slot) = Bodies(BodyNext(Slot)).HeaderRow
    Next Slot
    Dim As LongInt Slot, OwnerRow, ScopeId, HeaderRow, EndingRow
    Dim As String KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then Return 0
    For BlockSlot As LongInt = 1 To BlockCount
        With Blocks(BlockSlot)
            If .KindText <> "scope-begin" AndAlso .KindText <> "scope-end" Then Continue For
            ScopeId = Schema27Number(.NodeRow, 9)
            If ScopeId < 1 OrElse ScopeId > UBound(ScopeBodies) Then Return 0
            OwnerRow = .OwnerRow
            If .KindText = "scope-begin" Then
                Slot = Schema27Rows(OwnerRow).WorkValue
                ' Numeric THEN/ELSE and IF GOTO can be actual source transfers
                ' without a lexical scope. They are not routine-return tails.
                Do While Slot > 0
                    If Schema27Rows(Bodies(Slot).BlockRow).WorkValue <> 1 OrElse _
                       Bodies(Slot).ScopeCount <> 0 OrElse Bodies(Slot).HasTransfer = 0 Then Exit Do
                    Slot = BodyNext(Slot)
                Loop
                If Slot > 0 Then
                    If Starts(Slot) > 0 OrElse ScopeBodies(ScopeId) > 0 Then Return 0
                    Starts(Slot) = BlockSlot
                    ScopeBodies(ScopeId) = Slot
                    Schema27Rows(OwnerRow).WorkValue = BodyNext(Slot)
                End If
            Else
                Slot = ScopeBodies(ScopeId)
                If Slot > 0 Then
                    If Ends(Slot) > 0 OrElse OwnerRow = 0 Then Return 0
                    Ends(Slot) = BlockSlot
                    Select Case EmptyBodyKeyword(OwnerRow, KeywordNames())
                    Case "ELSE", "ELSEIF"
                        Alternatives(Slot) = OwnerRow
                    End Select
                End If
            End If
        End With
    Next BlockSlot
    For Slot = 1 To BodyCount
        If Bodies(Slot).Kind <> EMPTY_BODY_IF AndAlso Bodies(Slot).Kind <> EMPTY_BODY_ELSE Then Continue For
        If Starts(Slot) = 0 OrElse Ends(Slot) = 0 Then
            If Schema27Rows(Bodies(Slot).BlockRow).WorkValue = 1 AndAlso _
               Bodies(Slot).ScopeCount = 0 AndAlso Bodies(Slot).HasTransfer <> 0 Then Continue For
            Return 0
        End If
    Next Slot
    Return -1
End Function

Function CollectUnnecessaryAlternatives(Bodies() As EmptyControlBody, ByVal BodyCount As LongInt, _
    Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Findings() As ControlTransferFinding, ByRef FindingCount As LongInt, _
    Queue() As LongInt, Marks() As LongInt, ByRef Stamp As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Starts(), Ends(), Alternatives(), EndingBodies(), PrefixPossible()
    If IndexControlTransferArms(Bodies(), BodyCount, Blocks(), BlockCount, Starts(), Ends(), Alternatives()) = 0 Then Return 0
    ReDim EndingBodies(0 To BlockCount)
    ReDim PrefixPossible(0 To Schema27RowCount)
    For Slot As LongInt = 1 To BodyCount
        If Ends(Slot) > 0 Then EndingBodies(Ends(Slot)) = Slot
    Next Slot
    Dim As LongInt Slot, BlockRow
    Dim As Integer ReachesEnd
    For BlockSlot As LongInt = 1 To BlockCount
        Slot = EndingBodies(BlockSlot)
        If Slot = 0 OrElse Bodies(Slot).Kind <> EMPTY_BODY_IF Then Continue For
        BlockRow = Bodies(Slot).BlockRow
        Stamp += 1
        ReachesEnd = CompilerControlReaches(Blocks(), Starts(Slot), Ends(Slot), Queue(), Marks(), Stamp, WorkLeft)
        If ReachesEnd < 0 Then
            If WorkLeft < 0 Then Return 0
            ' Assembly and indirect or GOSUB transfers are legitimate graph
            ' facts, not transport failures. Do not simplify an unknown arm.
            PrefixPossible(BlockRow) = 1
            Continue For
        End If
        If ReachesEnd <> 0 Then PrefixPossible(BlockRow) = 1
        ' FreeBASIC ELSEIF is a flat chain. Flattening its final ELSE is valid
        ' only when every preceding arm transfers, not just the last ELSEIF.
        If Alternatives(Slot) > 0 AndAlso PrefixPossible(BlockRow) = 0 Then
            If FindingCount >= UBound(Findings) Then Return 0
            FindingCount += 1
            Findings(FindingCount).HeaderRow = Alternatives(Slot)
            Findings(FindingCount).RuleKind = 10
        End If
    Next BlockSlot
    Return -1
End Function

' -------------------------------------------------------------------------
' Transfer tails: only compiler cleanup and structural flow may remain
' -------------------------------------------------------------------------

Function ControlTailHarmless(ByVal Slot As LongInt, Blocks() As CompilerControlBlock, _
    KeywordNames() As String) As Integer
    If Blocks(Slot).HasOpaqueFlow <> 0 OrElse Blocks(Slot).EmbeddedTable > 0 Then Return 0
    Dim As LongInt OwnerRow = Blocks(Slot).OwnerRow
    Dim As String KeywordText = EmptyBodyKeyword(OwnerRow, KeywordNames())
    Select Case Blocks(Slot).KindText
    Case "label", "scope-begin", "scope-end", "scope-exit", "debug", "nop"
        Return -1
    End Select
    If OwnerRow = 0 Then Return 0
    If Schema27Rows(OwnerRow).WorkCount < 0 Then Return -1
    If Blocks(Slot).KindText = "branch" AndAlso Blocks(Slot).BranchText = "unconditional" AndAlso _
       Schema20Choice(KeywordText, "|IF|ELSE|ELSEIF|CASE|") <> 0 Then Return -1
    ' CONST and TYPE aliases can lie after a transfer without adding runtime
    ' work. Storage definitions remain meaningful, even if their values fold.
    If Blocks(Slot).KindText = "declaration" AndAlso _
       Schema20Choice(KeywordText, "|CONST|TYPE|") <> 0 Then Return -1
    Return 0
End Function

Function ControlTailEquivalent(Blocks() As CompilerControlBlock, ByVal StartSlot As LongInt, _
    ByVal TargetSlot As LongInt, KeywordNames() As String, Queue() As LongInt, Marks() As LongInt, _
    ByVal Stamp As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Count, ReadIndex, Slot, EdgeRow, TargetCount
    If StartSlot < 1 OrElse TargetSlot < 1 Then Return 0
    ControlFlowQueue StartSlot, Queue(), Marks(), Stamp, Count, WorkLeft
    Do While ReadIndex < Count AndAlso WorkLeft >= 0
        Slot = Queue(ReadIndex): ReadIndex += 1
        If Slot = TargetSlot Then
            TargetCount += 1
            Continue Do
        End If
        If Blocks(Slot).PhaseRow <> Blocks(TargetSlot).PhaseRow OrElse _
           ControlTailHarmless(Slot, Blocks(), KeywordNames()) = 0 Then Return 0
        EdgeRow = Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return -1
            Select Case Schema27Value(EdgeRow, 4)
            Case "fallthrough", "label"
                ControlFlowQueue Schema27Rows(EdgeRow).WorkValue, Queue(), Marks(), Stamp, Count, WorkLeft
            Case Else
                Return 0
            End Select
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then Return -1
    Return Abs(TargetCount > 0)
End Function

Function CollectRedundantControlTails(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Findings() As ControlTransferFinding, ByRef FindingCount As LongInt, _
    Queue() As LongInt, Marks() As LongInt, ByRef Stamp As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As String KeywordNames(), KeywordText
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then Return 0
    Dim As LongInt OwnerRow, OptionRow, ProcedureRow, EdgeRow, TargetSlot
    Dim As Integer IsEquivalent
    For Slot As LongInt = 1 To BlockCount
        With Blocks(Slot)
            If .KindText <> "branch" OrElse .BranchText <> "unconditional" Then Continue For
            OwnerRow = .OwnerRow
            KeywordText = EmptyBodyKeyword(OwnerRow, KeywordNames())
            If Schema20Choice(KeywordText, "|RETURN|EXIT|CONTINUE|") = 0 Then Continue For
            If KeywordText = "RETURN" Then
                OptionRow = Schema27Find("OPT", Schema27Value(OwnerRow, 6), "language-default", "gosub")
                If OptionRow = 0 Then Return 0
                If Schema27Number(OptionRow, 4) <> 0 Then Continue For
                ProcedureRow = Schema27Find("T", Schema27Value(OwnerRow, 4))
                ' Value-returning procedures cannot use Rust's implicit tail
                ' expression syntax. Do not suggest deleting their results.
                If (Schema27Number(ProcedureRow, 6) And &H1FF) <> 0 Then Continue For
            End If
            EdgeRow = .FirstEdge
            If EdgeRow = 0 OrElse Schema27Value(EdgeRow, 4) <> "label" Then Return 0
            TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot = 0 Then Return 0
            Stamp += 1
            IsEquivalent = ControlTailEquivalent(Blocks(), .NextBlock, TargetSlot, KeywordNames(), _
                Queue(), Marks(), Stamp, WorkLeft)
            If IsEquivalent < 0 Then Return 0
            If IsEquivalent <> 0 Then
                If FindingCount >= UBound(Findings) Then Return 0
                FindingCount += 1
                Findings(FindingCount).HeaderRow = OwnerRow
                Findings(FindingCount).RuleKind = 11
            End If
        End With
    Next Slot
    Return -1
End Function

#Include Once "fb_linter_continue_else_rules.bi"

Sub RunControlTransferChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    Dim As Integer CheckElse = RuleIsEnabled("FBL-CF-010", "cf")
    Dim As Integer CheckTail = RuleIsEnabled("FBL-CF-011", "cf")
    If CheckElse = 0 AndAlso CheckTail = 0 Then Exit Sub
    Dim As CompilerControlBlock Blocks()
    Dim As EmptyControlBody Bodies()
    Dim As ControlTransferFinding Findings()
    Dim As LongInt BlockCount, BodyCount, FindingCount, WorkLeft, Stamp
    Dim As LongInt Queue(), Marks()
    Dim As String FailureText
    If CollectEmptyControlBodies(Bodies(), BodyCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ReDim Findings(0 To BodyCount + Schema27Count("ST") + 1)
    ReDim Queue(0 To BlockCount)
    ReDim Marks(0 To BlockCount)
    If CheckElse <> 0 AndAlso CollectUnnecessaryAlternatives(Bodies(), BodyCount, Blocks(), BlockCount, _
        Findings(), FindingCount, Queue(), Marks(), Stamp, WorkLeft) = 0 Then
        FailureText = "compiler control-transfer proof is incomplete"
    End If
    If Len(FailureText) = 0 AndAlso CheckTail <> 0 AndAlso _
       CollectRedundantControlTails(Blocks(), BlockCount, Findings(), FindingCount, _
        Queue(), Marks(), Stamp, WorkLeft) = 0 Then
        FailureText = "compiler control-transfer proof is incomplete"
    End If
    If Len(FailureText) = 0 AndAlso CheckTail <> 0 AndAlso _
       CollectContinueElseRestructuring(Bodies(), BodyCount, Blocks(), BlockCount, Findings(), FindingCount, _
        Queue(), Marks(), Stamp, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "ELSE CONTINUE control-transfer proof is incomplete"
    End If
    If Len(FailureText) > 0 Then
        If WorkLeft < 0 Then FailureText = "compiler control-transfer budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As String SitePath, RuleId, MessageText
    Dim As Integer SiteLine, SiteColumn
    For Slot As LongInt = 1 To FindingCount
        If Findings(Slot).RuleKind = 10 Then
            RuleId = "FBL-CF-010"
            MessageText = "Alternative follows arms with no normal fallthrough; consider flattening the branch while preserving scopes and cleanup."
        ElseIf Findings(Slot).RuleKind = 12 Then
            RuleId = "FBL-CF-011"
            MessageText = "ELSE continues this same loop before work that follows the IF; consider moving that work into the THEN arm while preserving scopes and cleanup. No automatic rewrite."
        Else
            RuleId = "FBL-CF-011"
            MessageText = "Terminal transfer reaches the same target as natural fallthrough, with only structural flow or cleanup in between."
        End If
        EmptyBodyReportSite RootPath, Findings(Slot).HeaderRow, SitePath, SiteLine, SiteColumn
        If SiteLine = 0 Then MessageText += " Expanded transfer has no physical reporting range."
        AddFinding SitePath, SiteLine, SiteColumn, RuleId, SEVERITY_WARNING, "cf", MessageText
    Next Slot
End Sub

#EndIf
' end of fb_linter_control_rules.bi
