' Project: fb-linter floating FOR policy
' File: fb_linter_floating_loop_counters.bi
' Purpose: Review accepted FOR loops with native Single or Double counter values.
' Responsibilities: Actual types, physical opening sites and atomic publication.
' This file intentionally does NOT predict a stall or rewrite iteration semantics.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FLOATING_LOOP_COUNTERS_BI
#Define FB_LINTER_FLOATING_LOOP_COUNTERS_BI
#Include Once "fb_linter_semantic_for_counters.bi"

Sub RunFloatingLoopCounterChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticFloatingLoopCountersEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        ' Optional default analysis may have no accepted compiler model. Keep
        ' unrelated source-only checks usable without claiming a counter type.
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 OrElse Len(Schema27Failure) > 0 Then _
            RecordAnalysisFailure "fb-linter: floating FOR counters require complete native ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, Counters(), ByteCount
    Dim As String FailureText
    Dim As Integer MissingCapabilities
    If SemanticForCounterBuild(Counters(), WorkLeft, FailureText, MissingCapabilities) = 0 Then
        ' An older optional producer is not damaged evidence. Explicit policy
        ' requests still fail, as do missing observations from a capable one.
        If MissingCapabilities AndAlso Options.RequireSemantic = 0 AndAlso SelectedRuleCount = 0 Then Exit Sub
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "floating FOR site budget exceeded", FailureText) = 0 Then Exit Do
        If Counters(RowIndex) > 0 Then
            Dim As SemanticScalarView Counter
            If SemanticScalarRead(SEMANTIC_SCALAR_SYMBOL, Counters(RowIndex), Counter, FailureText) = 0 Then Exit Do
            If SemanticScalarFloating(Counter) Then
                If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "floating FOR site limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Dim As String StatementText = Schema27Value(RowIndex, 1), AnchorText
                Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
                ' FOR's opening token is stable even for qualified counters and
                ' counter-name macros. A generated opening names its invocation.
                If LocationRow > 0 Then
                    If UnusedRoundingLocation(LocationRow, Pending(PendingCount), AnchorText, SourceBytes(), _
                        VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    If UCase(AnchorText) <> "FOR" Then FailureText = "floating FOR opening disagrees with its source": Exit Do
                Else
                    Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementText, "start")
                    If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, Pending(PendingCount).NameText, _
                        WorkLeft, FailureText, -1) = 0 Then Exit Do
                    If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                        FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt PublicationCount = PendingCount
    If PublicationCount > 0 AndAlso PublicationCount > WorkLeft \ (CLngInt(FindingCount) + PublicationCount) Then
        RecordAnalysisFailure "fb-linter: floating FOR publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String MessageText = "Compiler-confirmed floating-point FOR counter can accumulate rounding error or stop advancing. Review an integer counter for fixed iteration counts; this does not prove this loop stalls. No automatic rewrite is applied."
        If Len(Pending(Slot).NameText) Then MessageText = "Macro expansion at this invocation: " + MessageText
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-LOOP-010", MessageText, "loop"
    Next Slot
End Sub

#EndIf
' end of fb_linter_floating_loop_counters.bi
