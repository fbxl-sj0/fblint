' Project: fb-linter
' File: fb_linter_terminating_continue_rules.bi
' Purpose: Review CONTINUE transfers to a terminating post-tested DO condition.
' Responsibilities: Native target resolution, folded predicates and atomic advice.
' This file intentionally does NOT infer targets from nesting or rewrite jumps.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TERMINATING_CONTINUE_RULES_BI
#Define FB_LINTER_TERMINATING_CONTINUE_RULES_BI

' The native keyword table identifies accepted CONTINUE statements. A label
' edge resolves their actual destination, including CONTINUE DO, DO and jumps
' across FOR, WHILE or SELECT blocks. This needs no source-language parser.
' Scratch belongs to this synchronous pass and is released with the root.
Const TERMINATING_CONTINUE_ROW_LIMIT As LongInt = 1000000

Private Function TerminatingContinuePredicate(ByVal ExpressionId As LongInt, _
    ByRef KindText As String) As Integer
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse Fact.ClassId <> 16 OrElse _
       Fact.ValueRow = 0 Then Return 0
    Dim As Integer TruthValue
    Select Case Fact.ValueKind
    Case "signed", "unsigned"
        TruthValue = (Fact.ValueText <> "0" AndAlso Fact.ValueText <> "-0")
    Case "float64-bits"
        ' The wire stores all floating constants as IEEE binary64 bits.
        ' Compare both signed zeros without rounding through the host type.
        Dim As String BitsText = LCase(Fact.ValueText)
        TruthValue = (BitsText <> "0x0000000000000000" AndAlso BitsText <> "0x8000000000000000")
    Case Else: Return 0
    End Select
    Return ((KindText = "loop-while" AndAlso TruthValue = 0) OrElse _
        (KindText = "loop-until" AndAlso TruthValue <> 0))
End Function

Private Function TerminatingContinueCoverage(Keywords() As String) As String
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "terminating CONTINUE requires complete native ownership"
    ElseIf Schema27RowCount > TERMINATING_CONTINUE_ROW_LIMIT Then
        FailureText = "terminating CONTINUE model row budget exceeded"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Capability As Integer = 1 To 2
                Dim As String FeatureText = IIf(Capability = 1, "loop-condition-inputs", "lowered-ast")
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), FeatureText), 3) <> "available" Then
                    FailureText = "terminating CONTINUE requires original conditions and native transfers"
                    Exit For
                End If
            Next Capability
            If Len(FailureText) Then Exit For
        Next ModuleOrdinal
        If Len(FailureText) = 0 AndAlso Schema27ValidateLoopConditionCoverage() = 0 Then _
            FailureText = "terminating CONTINUE loop receipts are incomplete"
        If Len(FailureText) = 0 AndAlso EmptyBodyKeywordNames(Keywords()) = 0 Then _
            FailureText = "terminating CONTINUE keyword identities are incomplete"
        Dim As Integer HasContinue
        If Len(FailureText) = 0 Then
            For Slot As Integer = 1 To UBound(Keywords)
                If Keywords(Slot) = "CONTINUE" OrElse Keywords(Slot) = "__CONTINUE" Then HasContinue = -1
            Next Slot
            If HasContinue = 0 Then FailureText = "terminating CONTINUE keyword identity is missing"
        End If
    End If
    Return FailureText
End Function

Sub RunTerminatingContinueChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-LOOP-020", "loop") = 0 Then Exit Sub
    Dim As String Keywords(), FailureText = TerminatingContinueCoverage(Keywords())
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, NativeWork, WorkLeft = FormalSpanWorkBudget()
    If IndexCompilerControlFlow(Blocks(), BlockCount, NativeWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If SemanticFlowChargeWork(WorkLeft, CONTROL_FLOW_WORK_LIMIT - NativeWork) = 0 Then
        RecordAnalysisFailure "fb-linter: terminating CONTINUE indexing budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As UByte Terminating(), Continues(), Transfers()
    Dim As LongInt Pending()
    ReDim Terminating(0 To Schema27RowCount): ReDim Continues(0 To Schema27RowCount)
    ReDim Transfers(0 To Schema27RowCount): ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BEND"), PendingCount
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        If Schema27Value(BlockRow, 5) = "do" Then
            Dim As String ClosingText = Schema27Value(RowIndex, 2), OwnerText = Schema27Value(BlockRow, 4)
            Dim As String KindText = Schema27Value(Schema27Find("K", "symbol", OwnerText, _
                "loop-condition-kind:" + ClosingText), 4)
            If KindText = "loop-while" OrElse KindText = "loop-until" Then
                If Schema27Value(Schema27Find("K", "symbol", OwnerText, _
                    "loop-condition-kind:" + Schema27Value(BlockRow, 3)), 4) <> "do" Then
                    FailureText = "terminating CONTINUE opening and closing receipts disagree": Exit Do
                End If
                Dim As LongInt InputRow = Schema27Find("K", "symbol", OwnerText, "loop-condition-expression:" + ClosingText)
                Terminating(Schema27Find("ST", ClosingText)) = Abs(TerminatingContinuePredicate(Schema27Number(InputRow, 4), KindText))
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KeywordText = EmptyBodyKeyword(RowIndex, Keywords())
        If KeywordText = "CONTINUE" OrElse KeywordText = "__CONTINUE" Then Continues(RowIndex) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To BlockCount
        If Len(FailureText) OrElse SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
        With Blocks(Slot)
            If Continues(.OwnerRow) = 0 OrElse .KindText <> "branch" OrElse .BranchText <> "unconditional" Then Continue For
            If .EdgeCount <> 1 OrElse Schema27Value(.FirstEdge, 4) <> "label" Then
                FailureText = "terminating CONTINUE has an unresolved native transfer": Exit For
            End If
            Transfers(.OwnerRow) += 1
            If Transfers(.OwnerRow) <> 1 Then
                FailureText = "terminating CONTINUE has contradictory native transfers": Exit For
            End If
            Dim As LongInt TargetSlot = Schema27Rows(.FirstEdge).WorkValue
            If TargetSlot < 1 OrElse TargetSlot > BlockCount OrElse _
               Blocks(TargetSlot).KindText <> "label" Then
                FailureText = "terminating CONTINUE destination is not a native label": Exit For
            End If
            If Terminating(Blocks(TargetSlot).OwnerRow) Then
                Pending(.OwnerRow) = Schema27Find("LOC", "statement", Schema27Value(.OwnerRow, 1), "opening-token")
                Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", _
                    Schema27Value(.OwnerRow, 1), "start"), 3)
                If MacroId > 0 Then
                    Dim As String MacroName
                    If DeniedApiMacroSite(MacroId, Pending(.OwnerRow), MacroName, WorkLeft, FailureText, -1) = 0 Then Exit For
                End If
                If Schema27Value(Pending(.OwnerRow), 11) <> "mapped" Then
                    FailureText = "terminating CONTINUE has no physical opening or invocation site": Exit For
                End If
                PendingCount += 1
            End If
        End With
    Next Slot
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Continues(RowIndex) AndAlso Transfers(RowIndex) <> 1 Then
            FailureText = "terminating CONTINUE native transfer receipt is missing": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' Verify every captured source, even when there are no findings. A stale
    ' zero-finding replay must not certify the current program as reviewed.
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Sites()
    ReDim Sites(0 To PendingCount)
    Dim As LongInt SiteCount
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Pending(RowIndex) > 0 Then
            Dim As String AnchorText
            If UnusedRoundingLocation(Pending(RowIndex), Sites(SiteCount), AnchorText, SourceBytes(), _
                VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            SiteCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "terminating CONTINUE work budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ' Advice does not claim that EXIT DO, especially its multi-level form,
    ' preserves predicate effects, destructor order or future body changes.
    Dim As String MessageText = "CONTINUE reaches a compiler-proved terminating post-test condition; it leaves the DO loop instead of starting another iteration. Review intent; no automatic rewrite."
    If SiteCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To SiteCount - 1
            If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, _
                "FBL-LOOP-020", MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: terminating CONTINUE publication budget exceeded for " + RootPath
            Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, _
            "FBL-LOOP-020", MessageText, "loop"
    Next Slot
End Sub

#EndIf
' end of fb_linter_terminating_continue_rules.bi
