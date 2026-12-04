' Project: fb-linter loop readability policy
' File: fb_linter_leading_loop_guard.bi
' Purpose: Review constant-true loops beginning with an IF/EXIT guard.
' Responsibilities: Original conditions, source body order and exact exit targets.
' This file intentionally does NOT rewrite predicates, scopes or cleanup order.
#Ifndef FB_LINTER_LEADING_LOOP_GUARD_BI
#Define FB_LINTER_LEADING_LOOP_GUARD_BI

' Source ownership and native flow are separate proofs. An EXIT token alone
' does not identify its destination, especially for EXIT DO, DO. All scratch
' belongs to this synchronous context pass; accepted schema rows stay pinned.
Private Function LeadingLoopConditionAlwaysEnters(ByVal StatementRow As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String StatementText = Schema27Value(StatementRow, 1), OwnerText = Schema27Value(StatementRow, 4)
    Dim As LongInt KindRow = Schema27Find("K", "symbol", OwnerText, "loop-condition-kind:" + StatementText)
    Dim As LongInt InputRow = Schema27Find("K", "symbol", OwnerText, "loop-condition-expression:" + StatementText)
    If KindRow = 0 OrElse InputRow = 0 Then
        FailureText = "leading loop guard condition receipt is missing": Return 0
    End If
    Dim As String KindText = Schema27Value(KindRow, 4)
    If KindText = "do" OrElse KindText = "loop" Then Return -1
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(InputRow, 4), Fact) = 0 Then
        FailureText = "leading loop guard condition expression is missing": Return 0
    End If
    If Fact.ClassId <> 16 Then Return 0
    If Fact.ValueRow = 0 Then FailureText = "leading loop guard constant value is missing": Return 0
    Dim As Integer TruthValue
    Select Case Fact.ValueKind
    Case "signed", "unsigned"
        TruthValue = (Fact.ValueText <> "0" AndAlso Fact.ValueText <> "-0")
    Case "float64-bits"
        ' Native constants use binary64 bits even for a Single. Both signed
        ' zeros are false; NaN and every other nonzero bit pattern are true.
        Dim As String BitsText = LCase(Fact.ValueText)
        TruthValue = (BitsText <> "0x0000000000000000" AndAlso BitsText <> "0x8000000000000000")
    Case Else: Return 0
    End Select
    If KindText = "do-until" OrElse KindText = "loop-until" Then Return (TruthValue = 0)
    Return TruthValue
End Function

Private Function LeadingLoopGuardCoverage(Keywords() As String, ByRef FailureText As String) As Integer
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "leading loop guards require complete native statement ownership": Return 0
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Capability As Integer = 1 To 3
            Dim As String FeatureText
            Select Case Capability
            Case 1: FeatureText = "loop-condition-inputs"
            Case 2: FeatureText = "if-condition-inputs"
            Case 3: FeatureText = "lowered-ast"
            End Select
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), FeatureText), 3) <> "available" Then
                FailureText = "leading loop guards require original conditions and native transfers": Return 0
            End If
        Next Capability
    Next ModuleOrdinal
    Dim As IfConditionInput Inputs()
    Dim As LongInt InputCount
    If Schema27ValidateLoopConditionCoverage() = 0 OrElse IndexIfConditionInputs(Inputs(), InputCount) = 0 OrElse _
       EmptyBodyKeywordNames(Keywords()) = 0 Then
        FailureText = "leading loop guard condition or keyword coverage is incomplete": Return 0
    End If
    Dim As Integer HasExit
    For Slot As Integer = 0 To UBound(Keywords)
        If Keywords(Slot) = "EXIT" Then HasExit = -1: Exit For
    Next Slot
    If HasExit = 0 Then FailureText = "leading loop guard EXIT keyword identity is unavailable": Return 0
    Return -1
End Function

Sub RunLeadingLoopGuardChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-LOOP-024", "loop") = 0 Then Exit Sub
    Dim As String Keywords(), FailureText
    If LeadingLoopGuardCoverage(Keywords(), FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), NativeWork, BlockCount
    Dim As CompilerControlBlock Blocks()
    If IndexCompilerControlFlow(Blocks(), BlockCount, NativeWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If SemanticFlowChargeWork(WorkLeft, CONTROL_FLOW_WORK_LIMIT - NativeWork) = 0 Then
        RecordAnalysisFailure "fb-linter: leading loop guard indexing budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As Long FirstStatements(), OpeningBlocks(), ClosingStatements(), ExitTargets(), ExitCounts()
    Dim As UByte IsClosing(), UnacceptedExits()
    ReDim FirstStatements(0 To Schema27RowCount), OpeningBlocks(0 To Schema27RowCount)
    ReDim ClosingStatements(0 To Schema27RowCount), IsClosing(0 To Schema27RowCount)
    ReDim ExitTargets(0 To Schema27RowCount), ExitCounts(0 To Schema27RowCount)
    ReDim UnacceptedExits(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
        Dim As LongInt EndingRow = Schema27Find("BEND", Schema27Value(RowIndex, 1))
        Dim As LongInt ClosingRow = Schema27Find("ST", Schema27Value(EndingRow, 2))
        If HeaderRow = 0 OrElse ClosingRow = 0 Then FailureText = "leading loop guard block boundaries are incomplete": Exit Do
        OpeningBlocks(HeaderRow) = CLng(RowIndex): ClosingStatements(RowIndex) = CLng(ClosingRow)
        ' Inline IF repeats its opening statement as BEND. Do not erase that
        ' real first action when excluding separate closing dispatches.
        If ClosingRow <> HeaderRow Then IsClosing(ClosingRow) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As LongInt ParentBlock = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
        If ParentBlock > 0 AndAlso IsClosing(RowIndex) = 0 AndAlso Schema27Value(EndingRow, 3) = "parsed" Then
            ' Labels, explicit SCOPEs and declarations remain source actions.
            ' They cannot be silently skipped to manufacture a leading guard.
            If FirstStatements(ParentBlock) = 0 Then FirstStatements(ParentBlock) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To BlockCount
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        WorkLeft -= 1
        With Blocks(Slot)
            If .OwnerRow = 0 OrElse EmptyBodyKeyword(.OwnerRow, Keywords()) <> "EXIT" Then Continue For
            If Schema27Number(.PhaseRow, 4) <> 1 Then UnacceptedExits(.OwnerRow) = 1: Continue For
            If .KindText <> "branch" OrElse .BranchText <> "unconditional" Then Continue For
            If .EdgeCount <> 1 OrElse Schema27Value(.FirstEdge, 4) <> "label" Then
                FailureText = "leading loop guard exit target is unavailable": Exit For
            End If
            Dim As LongInt TargetSlot = Schema27Rows(.FirstEdge).WorkValue
            If TargetSlot < 1 OrElse TargetSlot > BlockCount OrElse Blocks(TargetSlot).KindText <> "label" Then
                FailureText = "leading loop guard exit destination is not a native label": Exit For
            End If
            ExitCounts(.OwnerRow) += 1
            ExitTargets(.OwnerRow) = CLng(Blocks(TargetSlot).OwnerRow)
        End With
    Next Slot
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As String KindText = Schema27Value(RowIndex, 5)
        If KindText = "do" OrElse KindText = "while" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3)), ClosingRow = ClosingStatements(RowIndex)
            Dim As Integer AlwaysEnters = LeadingLoopConditionAlwaysEnters(HeaderRow, FailureText)
            If KindText = "do" AndAlso AlwaysEnters Then AlwaysEnters = LeadingLoopConditionAlwaysEnters(ClosingRow, FailureText)
            Dim As LongInt FirstRow = FirstStatements(RowIndex), IfBlock = OpeningBlocks(FirstRow)
            If AlwaysEnters AndAlso Schema27Value(IfBlock, 5) = "if" Then
                Dim As LongInt ExitRow = FirstStatements(IfBlock)
                If ExitRow > 0 AndAlso EmptyBodyKeyword(ExitRow, Keywords()) = "EXIT" AndAlso UnacceptedExits(ExitRow) = 0 Then
                    If ExitCounts(ExitRow) <> 1 Then FailureText = "leading loop guard native EXIT transfer is incomplete or ambiguous": Exit Do
                End If
                If ExitRow > 0 AndAlso EmptyBodyKeyword(ExitRow, Keywords()) = "EXIT" AndAlso _
                   ExitCounts(ExitRow) = 1 AndAlso ExitTargets(ExitRow) = ClosingRow Then
                    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(HeaderRow, 1), "opening-token")
                    Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", Schema27Value(HeaderRow, 1), "start"), 3)
                    Dim As String MacroName
                    If MacroId > 0 Then
                        If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit Do
                    End If
                    If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "leading loop guard has no physical reporting site": Exit Do
                    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
                    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
                    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
                    If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
                       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
                        FailureText = "leading loop guard physical position is invalid": Exit Do
                    End If
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    With Pending(PendingCount)
                        .Path = Schema27Value(FileRow, 2): .LineNumber = CInt(LineValue): .ColumnNumber = CInt(ColumnValue + 1)
                        WorkLeft -= Len(.Path) + SizeOf(FormalSpanFinding)
                    End With
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "leading loop guard traversal budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-LOOP-024"
    Dim As String MessageText = "This constant-true loop starts with an IF that exits this same loop. Consider a loop-entry condition, preserving other branch bodies, scopes, labels and cleanup; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: leading loop guard publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "loop", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_leading_loop_guard.bi
