' Project: fb-linter loop conventions
' File: fb_linter_manual_loop_policy.bi
' Purpose: Enforce an explicitly selected non-counted-loop convention.
' Responsibilities: Accepted WHILE/DO ownership, fresh sites and atomic advice.
' This file intentionally does NOT prove termination or rewrite loops as FOR.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MANUAL_LOOP_POLICY_BI
#Define FB_LINTER_MANUAL_LOOP_POLICY_BI

' Kept below the independently validated model limit. Collection and decoded
' source verification share one work budget and one synchronous model epoch.
Const MANUAL_LOOP_SITE_LIMIT As LongInt = 100000

Type ManualLoopFinding
    Site As FormalSpanFinding
    LocationRow As LongInt
    MacroOpening As Integer
    KindText As String
End Type

Sub RunManualLoopPolicyChecks(ByRef RootPath As String)
    If SemanticManualLoopPolicyEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then
        FailureText = "manual-loop convention requires complete compiler block ownership"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "loop-condition-inputs"), 3) <> "available" Then
                FailureText = "manual-loop condition coverage is unavailable": Exit For
            End If
        Next ModuleOrdinal
        If Len(FailureText) = 0 AndAlso Schema27ValidateLoopConditionCoverage() = 0 Then _
            FailureText = "manual-loop opening, closing or condition receipts are incomplete"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    Dim As ManualLoopFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, WorkLeft = FormalSpanWorkBudget()
    Dim As LongInt BlockRow = Schema27First("BLK")
    Do While BlockRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KindText = Schema27Value(BlockRow, 5)
        If KindText = "while" OrElse KindText = "do" Then
            Dim As String StatementText = Schema27Value(BlockRow, 3)
            Dim As LongInt EndingRow = Schema27Find("BEND", Schema27Value(BlockRow, 1))
            If EndingRow = 0 Then
                FailureText = "manual-loop convention has no accepted closing statement": Exit Do
            End If
            If PendingCount >= MANUAL_LOOP_SITE_LIMIT Then
                FailureText = "manual-loop site limit exceeded": Exit Do
            End If
            If PendingCount > UBound(Pending) Then
                Dim As LongInt NewCapacity = (UBound(Pending) + 1) * 2
                If NewCapacity > MANUAL_LOOP_SITE_LIMIT Then NewCapacity = MANUAL_LOOP_SITE_LIMIT
                ReDim Preserve Pending(0 To NewCapacity - 1)
            End If
            Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", StatementText, "start"), 3)
            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
            If MacroId > 0 Then
                Dim As String MacroName
                If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Exit Do
            End If
            If Schema27Value(LocationRow, 11) <> "mapped" Then
                FailureText = "manual loop has no physical opening or invocation site": Exit Do
            End If
            Pending(PendingCount).LocationRow = LocationRow
            Pending(PendingCount).MacroOpening = (MacroId > 0)
            Pending(PendingCount).KindText = KindText
            PendingCount += 1
        End If
        BlockRow = Schema27Rows(BlockRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "manual-loop work budget exceeded"

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    ' Even a quiet model must be fresh; otherwise an old FOR-only snapshot
    ' could conceal a newly written WHILE or DO statement.
    If Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).Site, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If Pending(Slot).MacroOpening = 0 AndAlso LCase(AnchorText) <> Pending(Slot).KindText Then
            FailureText = "manual-loop opening bytes disagree with the accepted native keyword": Exit For
        End If
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    ' DO is FreeBASIC's alternative spelling for manual condition-controlled
    ' or unbounded iteration. UNTIL, post-tests and EXIT DO do not make it a
    ' counted FOR loop. Event/polling loops are intentional suppression sites.
    ' Changing any of these forms can alter first-iteration or CONTINUE effects.
    Dim As String MessageText = "WHILE or DO loop used; this opt-in convention favors counted FOR loops where semantics permit. Suppress intentional event or polling loops; no automatic rewrite is safe."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                "FBL-LOOP-021", MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: manual-loop publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-LOOP-021", MessageText, "manual-loop-policy"
    Next Slot
End Sub

#EndIf
' end of fb_linter_manual_loop_policy.bi
