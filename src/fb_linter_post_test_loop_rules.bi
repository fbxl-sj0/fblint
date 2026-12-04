' Project: fb-linter
' File: fb_linter_post_test_loop_rules.bi
' Purpose: Review compiler-confirmed post-tested DO loops as a style policy.
' Responsibilities: Accepted block pairs, physical sites and atomic reporting.
' This file intentionally does NOT infer termination or rewrite loop bodies.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POST_TEST_LOOP_RULES_BI
#Define FB_LINTER_POST_TEST_LOOP_RULES_BI

' The shared decoded-range validator is defined by the later literal policy
' include. A declaration avoids moving rule includes or weakening validation.
Declare Function UnusedRoundingLocation(ByVal LocationRow As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef Text As String, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

' Bound retained findings independently of the producer's model row limit.
Const POST_TEST_LOOP_FINDING_LIMIT As LongInt = 100000

Type PostTestLoopFinding
    Site As FormalSpanFinding
    LocationRow As LongInt
End Type

Sub RunPostTestLoopChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-LOOP-019", "loop") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub

    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then
        FailureText = "post-tested loop policy requires complete compiler block ownership"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "loop-condition-inputs"), 3) <> "available" Then
                FailureText = "post-tested loop conditions are unavailable in this compiler export"
                Exit For
            End If
        Next ModuleOrdinal
        If Len(FailureText) = 0 AndAlso Schema27ValidateLoopConditionCoverage() = 0 Then _
            FailureText = "post-tested loop block and condition receipts are incomplete"
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As PostTestLoopFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, WorkLeft = FormalSpanWorkBudget()
    Dim As LongInt ClosingRow = Schema27First("BEND")
    Do While ClosingRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(ClosingRow, 1))
        If Schema27Value(BlockRow, 5) = "do" Then
            Dim As String ClosingStatement = Schema27Value(ClosingRow, 2)
            Dim As String OwnerText = Schema27Value(BlockRow, 4)
            Dim As String KindText = Schema27Value(Schema27Find("K", "symbol", OwnerText, _
                "loop-condition-kind:" + ClosingStatement), 4)
            If KindText = "loop-while" OrElse KindText = "loop-until" Then
                Dim As String OpeningStatement = Schema27Value(BlockRow, 3)
                If Schema27Value(Schema27Find("K", "symbol", OwnerText, _
                    "loop-condition-kind:" + OpeningStatement), 4) <> "do" Then
                    FailureText = "post-tested loop has inconsistent opening and closing receipts"
                    Exit Do
                End If

                ' LLVM's IgnoreMacros option concerns the DO opening, not an
                ' independently expanded condition or closer. Keep that scope.
                Dim As LongInt MacroRow = Schema27Find("MR", "statement", OpeningStatement, "start")
                Dim As LongInt MacroId
                If MacroRow > 0 Then MacroId = Schema27Number(MacroRow, 3)
                If Options.PostTestLoopIgnoreMacros = 0 OrElse MacroId = 0 Then
                    If PendingCount >= POST_TEST_LOOP_FINDING_LIMIT Then
                        FailureText = "post-tested loop finding limit exceeded"
                        Exit Do
                    End If
                    If PendingCount > UBound(Pending) Then
                        Dim As LongInt NewCapacity = (UBound(Pending) + 1) * 2
                        If NewCapacity > POST_TEST_LOOP_FINDING_LIMIT Then NewCapacity = POST_TEST_LOOP_FINDING_LIMIT
                        ReDim Preserve Pending(0 To NewCapacity - 1)
                    End If
                    ' Logical #LINE coordinates do not invalidate an independently
                    ' mapped opening. Macro names are physical reporting anchors,
                    ' never the bytes of the generated DO statement.
                    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", OpeningStatement, "opening-token")
                    If MacroId > 0 Then
                        Dim As String MacroName
                        If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit Do
                    End If
                    If Schema27Value(LocationRow, 11) <> "mapped" Then
                        FailureText = "post-tested loop has no physical opening or macro invocation site"
                        Exit Do
                    End If
                    Pending(PendingCount).LocationRow = LocationRow
                    PendingCount += 1
                End If
            End If
        End If
        ClosingRow = Schema27Rows(ClosingRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "post-tested loop work budget exceeded"

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).Site, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    ' A condition at LOOP is evaluated after the body. Moving it to DO changes
    ' first-iteration effects, CONTINUE targets and body-local variable scope.
    ' Advice is intentional; this policy must never provide a mechanical fix.
    Dim As String MessageText = "post-tested DO loop checks its condition after the body; prefer a pre-tested loop only when first-iteration effects and scope are preserved."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                "FBL-LOOP-019", MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: post-tested loop finding publication budget exceeded for " + RootPath
            Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-LOOP-019", MessageText, "loop"
    Next Slot
End Sub

#EndIf
' end of fb_linter_post_test_loop_rules.bi
