' Project: fb-linter runtime termination advice
' File: fb_linter_stop_rules.bi
' Purpose: Review actual calls to the compiler-selected runtime STOP alias.
' Responsibilities: Call ownership, physical/macro sites and atomic publication.
' This file intentionally does NOT infer targets from source spelling or follow pointers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STOP_RULES_BI
#Define FB_LINTER_STOP_RULES_BI

Function RuntimeStopTarget(ByVal SymbolRow As LongInt) As Integer
    Return (Schema27Value(SymbolRow, 3) = "procedure" AndAlso _
        Schema27Value(SymbolRow, 2) = "STOP" AndAlso _
        Schema27Value(SymbolRow, 18) = "runtime" AndAlso _
        Schema27Value(SymbolRow, 15) = "fb_End")
End Function

' -------------------------------------------------------------------------
' Selected calls, independent of unrelated declarations named Stop
' -------------------------------------------------------------------------

Sub RunRuntimeStopChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-CF-012", "cf") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: STOP policy requires complete compiler call ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, RowIndex, StatementRow, OwnerRow, TargetRow
    Dim As LongInt StatementRows(), Targets(), Expansions(), BindingSites()
    Dim As Integer CallCount
    Dim As String FailureText
    ReDim StatementRows(0 To Schema27Count("N"))
    ReDim Targets(0 To Schema27RowCount)
    ReDim Expansions(0 To Schema27RowCount)
    ReDim BindingSites(0 To Schema27RowCount)
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "STOP call work budget exceeded": Exit Do
        Dim As String NodeId = Schema27Value(RowIndex, 1)
        If Schema27Value(Schema27Find("K", "node", NodeId, "kind"), 4) = "call" AndAlso _
           Schema27Value(Schema27Find("K", "node", NodeId, "call-kind"), 4) = "runtime" Then
            TargetRow = Schema27Find("T", Schema27Value(RowIndex, 9))
            If RuntimeStopTarget(TargetRow) Then
                OwnerRow = Schema27Find("OWN", "node", NodeId)
                StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
                If StatementRow = 0 OrElse Schema27Value(Schema27Find("STE", _
                   Schema27Value(StatementRow, 1)), 3) <> "parsed" Then
                    FailureText = "STOP call has no accepted statement owner": Exit Do
                End If
                If Targets(StatementRow) = 0 Then
                    StatementRows(CallCount) = StatementRow: CallCount += 1
                    Targets(StatementRow) = TargetRow
                    Expansions(StatementRow) = Schema27Number(Schema27Find("MR", "statement", _
                        Schema27Value(StatementRow, 1), "start"), 3)
                ElseIf Targets(StatementRow) <> TargetRow Then
                    FailureText = "STOP statement has conflicting selected targets": Exit Do
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If CallCount = 0 AndAlso Len(FailureText) = 0 Then Exit Sub

    ' A reference alone could take a procedure address. The actual runtime CALL
    ' and its OWN statement above are required before a binding becomes a site.
    ' The parser binds the callee before its arguments, so retain its first
    ' matching reference, not an address of the same procedure in an argument.
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "STOP binding work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "reference" Then
            OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
            StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If StatementRow > 0 AndAlso Targets(StatementRow) > 0 AndAlso _
               BindingSites(StatementRow) = 0 AndAlso Schema27Value(RowIndex, 1) = _
               Schema27Value(Targets(StatementRow), 1) Then
                BindingSites(StatementRow) = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To CallCount)
    For Slot As Integer = 0 To CallCount - 1
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "STOP site work budget exceeded": Exit For
        StatementRow = StatementRows(Slot)
        Dim As LongInt LocationRow = BindingSites(StatementRow)
        Dim As String NameText = "STOP"
        If Expansions(StatementRow) > 0 Then
            Dim As LongInt CapabilityRow = Schema27Find("CAP", _
                LTrim(Str(Schema27Rows(StatementRow).ModuleOrdinal)), "macro-reference-origins")
            If Schema27Value(CapabilityRow, 3) <> "available" Then
                FailureText = "STOP expansion origins are unavailable": Exit For
            End If
            If DeniedApiMacroSite(Expansions(StatementRow), LocationRow, NameText, WorkLeft, FailureText) = 0 Then Exit For
        ElseIf LocationRow = 0 Then
            FailureText = "STOP call lacks a physical callee binding": Exit For
        End If
        Pending(Slot).NameText = NameText
        If DeniedNameAtLocation(LocationRow, Slot, Pending(), SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If CallCount > 0 AndAlso CallCount > WorkLeft \ (CLngInt(FindingCount) + CallCount) Then
        RecordAnalysisFailure "fb-linter: STOP publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To CallCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-CF-012", "Compiler-selected runtime STOP terminates the process; review or guard release-time termination.", "cf"
    Next Slot
End Sub

#EndIf
' end of fb_linter_stop_rules.bi
