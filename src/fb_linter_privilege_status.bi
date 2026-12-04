' Project: fb-linter native security policies
' File: fb_linter_privilege_status.bi
' Purpose: Review discarded statuses from selected privilege-changing C calls.
' Responsibilities: External C contracts, native discard ownership and verified sites.
' This file intentionally does NOT treat value use as proof of failure handling.
#Ifndef FB_LINTER_PRIVILEGE_STATUS_BI
#Define FB_LINTER_PRIVILEGE_STATUS_BI

Private Function PrivilegeStatusApi(ByRef AliasText As String) As Integer
    Select Case AliasText
    Case "setuid": Return 1
    Case "setgid": Return 2
    Case "seteuid": Return 3
    Case "setegid": Return 4
    Case "setreuid": Return 5
    Case "setregid": Return 6
    End Select
    Return 0
End Function

Private Function PrivilegeStatusTarget(ByVal ModuleOrdinal As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    If TargetRow = 0 Then FailureText = "privilege status target identity is unavailable": Return 0
    Return -1
End Function

Private Function PrivilegeStatusType(ByVal SymbolId As LongInt, ByRef TypeRow As LongInt, _
    ByRef BaseBytes As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = LTrim(Str(SymbolId))
    Dim As LongInt SymbolRow = Schema27Find("T", IdentityText)
    TypeRow = Schema27Find("NT", "symbol", IdentityText, "value")
    If SymbolRow = 0 OrElse TypeRow = 0 Then FailureText = "privilege status callable type is unavailable": Return 0
    Dim As LongInt Dtype = Schema27Number(SymbolRow, 6)
    Dim As LongInt PrimitiveRow = Schema27Find("Y", LTrim(Str(Schema27Rows(SymbolRow).ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    If PrimitiveRow = 0 OrElse Schema27Value(TypeRow, 4) <> Schema27Value(PrimitiveRow, 2) OrElse _
       Schema27Number(TypeRow, 5) <> Schema27Number(SymbolRow, 7) OrElse _
       Schema27Number(TypeRow, 6) <> ((Dtype And &H1E0) Shr 5) Then
        FailureText = "privilege status native type projections are incomplete": Return 0
    End If
    ' Y describes the ABI integer width. Pointer storage and INTEGER spelling
    ' alone do not establish a 32-bit C int or identity parameter.
    BaseBytes = Schema27Number(PrimitiveRow, 4)
    Return -1
End Function

Private Function PrivilegeStatusSignature(ByVal ProcedureId As LongInt, ByVal Api As Integer, _
    ByRef FailureText As String) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), ResultRow, ResultBytes
    If ProcedureRow = 0 OrElse PrivilegeStatusType(ProcedureId, ResultRow, ResultBytes, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "privilege status signature is unavailable"
        Return 0
    End If
    Dim As Integer ParameterCount = IIf(Api < 5, 1, 2)
    If Schema27Number(ProcedureRow, 4) <> ParameterCount OrElse _
       Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Number(ResultRow, 5) <> 0 OrElse Schema27Number(ResultRow, 6) <> 0 OrElse _
       ResultBytes <> 4 OrElse Schema20Choice(Schema27Value(ResultRow, 4), "|long|integer|") = 0 Then Return 0
    For Ordinal As Integer = 0 To ParameterCount - 1
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, LTrim(Str(Ordinal))), TypeRow, BaseBytes
        If FormalRow = 0 Then FailureText = "privilege status formal is unavailable": Return 0
        If Schema27Value(FormalRow, 4) <> "byval" Then Return 0
        If PrivilegeStatusType(Schema27Number(FormalRow, 2), TypeRow, BaseBytes, FailureText) = 0 Then Return 0
        If Schema27Number(TypeRow, 6) <> 0 OrElse BaseBytes <> 4 OrElse _
           Schema20Choice(Schema27Value(TypeRow, 4), "|long|ulong|integer|uinteger|enum|") = 0 Then Return 0
        If Schema27Number(TypeRow, 5) <> 0 AndAlso Schema27Value(TypeRow, 4) <> "enum" Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function PrivilegeStatusSourceBodies(KnownBodies() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "privilege status body budget exceeded", FailureText) = 0 Then Return 0
        Dim As String ProcedureText = Schema27Value(RowIndex, 1)
        Dim As LongInt SymbolRow = Schema27Find("S", ProcedureText), TypeRow = Schema27Find("T", ProcedureText)
        ' Missing metadata for a known body cannot prove that a differently
        ' named BASIC definition does not interpose this external C symbol.
        If SymbolRow = 0 Then FailureText = "privilege status body identity is unavailable": Return 0
        If Schema27Number(SymbolRow, 3) = 3 AndAlso (TypeRow = 0 OrElse _
           Schema27Find("F", ProcedureText) = 0 OrElse _
           Schema27Find("K", "symbol", ProcedureText, "procedure-linkage") = 0) Then
            FailureText = "privilege status body alias/linkage facts are incomplete": Return 0
        End If
        Dim As String AliasText = Schema27Value(TypeRow, 15)
        Dim As Integer Api = PrivilegeStatusApi(AliasText)
        If Api > 0 AndAlso Schema27Find("G", ProcedureText, "-1") = 0 Then
            Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", ProcedureText, "procedure-linkage"), 4)
            Dim As String ConventionText = Schema27Value(Schema27Find("F", ProcedureText), 3)
            Dim As Integer CompatibleConvention = (ConventionText = "cdecl")
            If ConventionText = "stdcall" Then
                Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)))
                ' Mirror the selected-call contract: Win64 has one C ABI, so
                ' a STDCALL source body can interpose a CDECL declaration.
                CompatibleConvention = (Schema27Value(TargetRow, 2) = "win64" AndAlso Schema27Number(TargetRow, 6) = 8)
            End If
            If CompatibleConvention AndAlso (LinkageText = "c" OrElse LinkageText = "basic") Then KnownBodies(Api) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunPrivilegeStatusChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-SEC-033", "sec") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: privilege status policy requires complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ByteCount = 0
    Dim As String FailureText
    Dim As UByte AllowedTargets()
    Dim As Integer HasAllowedTarget = 0
    ReDim AllowedTargets(0 To Schema27Count("M"))
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        AllowedTargets(ModuleOrdinal) = Abs(PrivilegeStatusTarget(ModuleOrdinal, FailureText) <> 0)
        HasAllowedTarget Or= AllowedTargets(ModuleOrdinal)
        Dim As String Required(0 To 4) = {"procedure-linkage", "selected-call-argument-inputs", _
            "parsed-expression-origins", "statement-opening-tokens", "parsed-macro-expressions"}
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                FailureText = "privilege status callable/origin capability is unavailable": Exit For
            End If
        Next Index
        If Len(FailureText) Then Exit For
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If HasAllowedTarget = 0 Then Exit Sub
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As UByte KnownBodies(0 To 6)
    If PrivilegeStatusSourceBodies(KnownBodies(), WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount = 0, PendingCount = 0
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "privilege status call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(CallRow, 9)
        If Schema27Number(CallRow, 4) <> 9 OrElse AllowedTargets(Schema27Rows(CallRow).ModuleOrdinal) = 0 OrElse _
           Schema27Property(Schema27Value(CallRow, 1), "call-kind") <> "direct" OrElse Calls.Nodes(Slot).LeftSlot <> 0 Then Continue For
        ' The accepted preload tree records an explicitly discarded function
        ' result as a void CALL at the statement root. Its parent field holds
        ' the owning procedure ID, not zero. Value uses retain a typed result
        ' or operand edge and must not be classified as discarded statements.
        If Schema27Value(CallRow, 3) <> "root" OrElse _
           Schema27Number(CallRow, 8) <> 0 Then Continue For
        Dim As String ProcedureText = LTrim(Str(ProcedureId))
        If Schema27Find("T", ProcedureText) = 0 OrElse Schema27Find("F", ProcedureText) = 0 OrElse _
           Schema27Find("NT", "symbol", ProcedureText, "value") = 0 OrElse _
           Schema27Find("K", "symbol", ProcedureText, "procedure-linkage") = 0 Then
            FailureText = "privilege status selected callable identity is unavailable": Exit For
        End If
        Dim As String RawAlias = Schema27Value(Schema27Find("T", ProcedureText), 15)
        Dim As Integer Api = PrivilegeStatusApi(RawAlias)
        If Api = 0 OrElse KnownBodies(Api) Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        If AliasText <> RawAlias Then Continue For
        If PrivilegeStatusSignature(ProcedureId, Api, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        Dim As LongInt PhaseRow = MemorySemanticPhase(Schema27Number(CallRow, 1)), ArgumentSlot
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then FailureText = "privilege status native phase is unaccepted": Exit For
        For Ordinal As Integer = 0 To IIf(Api < 5, 0, 1)
            If SemanticCallSelectedArgument(Calls, Slot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
        Next Ordinal
        If Len(FailureText) Then Exit For
        If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "privilege status site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As LongInt LocationRow
        Dim As Integer Generated
        Dim As String AnchorText
        If NativeSecurityCallLocation(Calls, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 OrElse _
           UnusedRoundingLocation(LocationRow, Pending(PendingCount), AnchorText, SourceBytes(), VerifiedFiles(), _
               FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).NameText = "Compiler-selected C " + AliasText + _
            " discards its status. Failure can leave the following code running with unintended privileges. " + _
            "Check the return value and handle failure before relying on the identity change; " + _
            "preserving a value alone is not proof of a check. No automatic rewrite."
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-SEC-033"
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, .NameText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: privilege status publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .NameText, "sec", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_privilege_status.bi
