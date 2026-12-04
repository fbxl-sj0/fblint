' Project: fb-linter process result policy
' File: fb_linter_process_result.bi
' Purpose: Review discarded native process launch and completion results.
' Responsibilities: Selected API contracts, accepted result use and physical sites.
' This file intentionally does NOT prove that a consumed result handles failure.
#Ifndef FB_LINTER_PROCESS_RESULT_BI
#Define FB_LINTER_PROCESS_RESULT_BI

Const PROCESS_RESULT_WORK_LIMIT As LongInt = 32000000
Const PROCESS_RESULT_SITE_LIMIT As Integer = 250000

' -------------------------------------------------------------------------
' Native declaration and source-definition ownership
' -------------------------------------------------------------------------

Private Function ProcessResultDeclaration(ByVal ProcedureId As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String IdentityText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", IdentityText)
    If Schema27Find("T", IdentityText) = 0 OrElse ProcedureRow = 0 OrElse _
       Schema27Find("NT", "symbol", IdentityText, "value") = 0 OrElse _
       Schema27Find("K", "symbol", IdentityText, "procedure-linkage") = 0 Then
        FailureText = "process result callable identity is incomplete": Return 0
    End If
    For Ordinal As LongInt = 0 To Schema27Number(ProcedureRow, 4) - 1
        Dim As LongInt FormalRow = Schema27Find("G", IdentityText, LTrim(Str(Ordinal)))
        If FormalRow = 0 Then FailureText = "process result formal identity is incomplete": Return 0
        If Schema27Value(FormalRow, 4) <> "vararg" AndAlso _
           Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value") = 0 Then
            FailureText = "process result formal type is incomplete": Return 0
        End If
    Next Ordinal
    Return -1
End Function

' A second BASIC declaration may bind to a C symbol defined by another source
' routine. Excluding only the selected procedure ID would miss that interposition.
' Keep actual source definitions by external alias, never by BASIC identifier.
Private Function ProcessResultBodies(BodyAliases() As String, ByRef BodyCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim BodyAliases(0 To Schema27Count("P"))
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt SymbolRow = Schema27Find("S", IdentityText)
        If SymbolRow = 0 Then FailureText = "process result body identity is incomplete": Return 0
        If Schema27Number(SymbolRow, 3) = 3 Then
            Dim As LongInt ProcedureRow = Schema27Find("F", IdentityText)
            If Schema27Find("T", IdentityText) = 0 OrElse ProcedureRow = 0 OrElse _
               Schema27Find("K", "symbol", IdentityText, "procedure-linkage") = 0 Then
                FailureText = "process result body linkage is incomplete": Return 0
            End If
            Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", IdentityText, "procedure-linkage"), 4)
            If Schema27Find("G", IdentityText, "-1") = 0 AndAlso _
               (LinkageText = "c" OrElse LinkageText = "basic") Then
                Dim As String ConventionText = Schema27Value(ProcedureRow, 3)
                If ConventionText = "cdecl" OrElse ConventionText = "stdcall" Then
                    BodyAliases(BodyCount) = Schema27Value(Schema27Find("T", IdentityText), 15)
                    BodyCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return WorkLeft >= 0
End Function

' -------------------------------------------------------------------------
' Accepted result use and atomic publication
' -------------------------------------------------------------------------

Sub RunProcessResultChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-ERR-020", "err") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: process results require complete native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"procedure-linkage", "selected-call-argument-inputs", _
            "parsed-expression-origins", "statement-opening-tokens"}
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: process result capability is unavailable for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = PROCESS_RESULT_WORK_LIMIT, ByteCount
    Dim As String FailureText, BodyAliases()
    Dim As Integer BodyCount
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If ProcessResultBodies(BodyAliases(), BodyCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "process result body budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, CallId = Schema27Number(CallRow, 1)
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        ' astIgnoreCallResult makes an actual discarded scalar CALL void at
        ' the accepted statement root. Automatic RTL error checking instead
        ' consumes its value. Parser snapshots and unevaluated expressions do
        ' not replace this accepted preload use with a spelling-based guess.
        If Schema27Value(CallRow, 3) <> "root" OrElse Schema27Number(CallRow, 8) <> 0 OrElse _
           Calls.Nodes(Slot).LeftSlot <> 0 Then Continue For
        Dim As LongInt KindRow = Schema27Find("K", "node", Schema27Value(CallRow, 1), "call-kind")
        If KindRow = 0 Then FailureText = "process result call identity is incomplete": Exit For
        Dim As String KindText = Schema27Value(KindRow, 4)
        If KindText <> "direct" AndAlso KindText <> "runtime" Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
        If Schema27Find("T", LTrim(Str(ProcedureId))) = 0 Then
            FailureText = "process result selected symbol is incomplete": Exit For
        End If
        Dim As String AliasText = FileCallRuntime(CallId)
        Dim As Integer RuntimeCall, Ordinal, WideBytes, CommandOrdinal
        Select Case AliasText
        Case "fb_Shell", "fb_Exec", "fb_Run", "fb_Chain": RuntimeCall = -1
        Case Else
            Dim As Integer Family = ProcessPathFamily(Schema27Rows(CallRow).ModuleOrdinal)
            If Family = 0 Then Continue For
            AliasText = Schema27Value(Schema27Find("T", LTrim(Str(ProcedureId))), 15)
            If ProcessResultDeclaration(ProcedureId, FailureText) = 0 Then Exit For
            If AliasText = "system" Then
                Dim As String Signature = "c"
                If ProcessPathPrototype(ProcedureId, Signature, 4, 0, Family) = 0 Then Continue For
            ElseIf ProcessPathContract(ProcedureId, AliasText, Family, Ordinal, WideBytes, CommandOrdinal) = 0 Then
                Continue For
            End If
            Dim As String SelectedAlias = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, 0, -1)
            If Len(FailureText) Then Exit For
            If Len(SelectedAlias) = 0 OrElse SelectedAlias <> AliasText Then Continue For
        End Select
        If RuntimeCall Then
            If ProcessResultDeclaration(ProcedureId, FailureText) = 0 Then Exit For
        End If
        ' Source can also replace an RTL linker symbol such as fb_Shell.
        ' The intrinsic binding alone cannot establish its library behavior
        ' when this compilation contains an actual replacement definition.
        Dim As Integer Interposed
        For Index As Integer = 0 To BodyCount - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            If BodyAliases(Index) = AliasText Then Interposed = -1: Exit For
        Next Index
        If Interposed Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
        If PhaseRow = 0 Then FailureText = "process result evaluation phase is incomplete": Exit For
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        If FileCount = 0 Then
            If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit For
        End If
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Calls, Slot, LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        If LocationRow = 0 Then Continue For
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If PendingCount >= PROCESS_RESULT_SITE_LIMIT Then FailureText = "process result site limit exceeded": Exit For
        Dim As String MessageText = "Process API " + AliasText + " discards its result. " + _
            "Check failure before relying on the process operation, or document an intentional discard with a narrow suppression. " + _
            "A stored or forwarded result alone does not prove failure handling. No automatic rewrite."
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-ERR-020", MessageText, WorkLeft
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "process result work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-ERR-020", Pending(Slot).MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: process result publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-ERR-020", Pending(Slot).MessageText, "err"
    Next Slot
End Sub

#EndIf
' end of fb_linter_process_result.bi
