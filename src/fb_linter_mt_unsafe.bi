' Project: fb-linter native thread-safety policies
' File: fb_linter_mt_unsafe.bi
' Purpose: Review selected C calls listed as non-thread-safe by clang-tidy.
' Responsibilities: Exact imported identities, configured sets and source sites.
' This file intentionally does NOT infer concurrent execution, lock coverage,
' indirect targets or the safety of a platform's replacement implementation.
#Ifndef FB_LINTER_MT_UNSAFE_BI
#Define FB_LINTER_MT_UNSAFE_BI

Const MT_UNSAFE_RULE As String = "FBL-THREAD-007"
Const MT_UNSAFE_WORK_LIMIT As LongInt = 64000000
Const MT_UNSAFE_SITE_LIMIT As LongInt = 100000

#Include Once "fb_linter_mt_unsafe_sets.bi"

Function ConfigureMtUnsafeFunctionSet(ByRef ValueText As String) As Integer
    Dim As String Normalized = LCase(Trim(ValueText))
    If Normalized <> "any" AndAlso Normalized <> "posix" AndAlso Normalized <> "glibc" Then Return 0
    Options.MtUnsafeFunctionSet = Normalized
    Return -1
End Function

Private Function MtUnsafeMember(ByRef AliasText As String) As Integer
    Dim As String Needle = "|" + AliasText + "|"
    Dim As Integer Posix = InStr(MT_UNSAFE_POSIX, Needle) > 0
    Dim As Integer Glibc = InStr(MT_UNSAFE_GLIBC, Needle) > 0
    Select Case Options.MtUnsafeFunctionSet
    Case "posix": Return Posix
    Case "glibc": Return Glibc
    End Select
    Return Posix Or Glibc
End Function

' The name sets describe library contracts, rather than a platform autodetect
' heuristic. Explicit selection uses the same any/posix/glibc policy as the
' original checker. A warning is not proof that two threads actually race.
Sub RunMtUnsafeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(MT_UNSAFE_RULE, "thread") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: non-thread-safe calls require complete compiler identities for " + RootPath: Exit Sub
    End If
    If Options.MtUnsafeFunctionSet <> "any" AndAlso Options.MtUnsafeFunctionSet <> "posix" AndAlso Options.MtUnsafeFunctionSet <> "glibc" Then
        RecordAnalysisFailure "fb-linter: non-thread-safe function set is invalid for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"procedure-linkage", "parsed-expression-origins", "statement-opening-tokens", "parsed-macro-expressions"}
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                FailureText = "non-thread-safe call identities or origins are unavailable": Exit For
            End If
        Next Index
        If Len(FailureText) Then Exit For
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = MT_UNSAFE_WORK_LIMIT, ByteCount
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "non-thread-safe call work budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As String ProcedureText = Schema27Value(CallRow, 9)
        If ProcedureText = "0" Then Continue For
        Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
        If TypeRow = 0 OrElse Schema27Find("F", ProcedureText) = 0 Then
            FailureText = "non-thread-safe selected callable is unavailable": Exit For
        End If
        Dim As String RawAlias = Schema27Value(TypeRow, 15)
        If MtUnsafeMember(RawAlias) = 0 Then Continue For
        If Schema27Find("K", "symbol", ProcedureText, "procedure-linkage") = 0 Then
            FailureText = "non-thread-safe selected C linkage is unavailable": Exit For
        End If
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, -1)
        If Len(FailureText) Then Exit For
        If AliasText <> RawAlias Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(Schema27Number(CallRow, 1))
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then
            FailureText = "non-thread-safe call phase is unaccepted": Exit For
        End If
        If PendingCount >= MT_UNSAFE_SITE_LIMIT Then FailureText = "non-thread-safe call site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As LongInt LocationRow
        Dim As Integer Generated
        Dim As String AnchorText
        If NativeSecurityCallLocation(Calls, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 OrElse _
           UnusedRoundingLocation(LocationRow, Pending(PendingCount), AnchorText, SourceBytes(), VerifiedFiles(), _
               FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).NameText = "Selected C routine '" + AliasText + "' is in the " + _
            Options.MtUnsafeFunctionSet + " non-thread-safe function set. Review shared library state or use a suitable thread-safe API. No automatic rewrite."
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, MT_UNSAFE_RULE, .NameText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: non-thread-safe publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, MT_UNSAFE_RULE, .NameText, "thread", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_mt_unsafe.bi
