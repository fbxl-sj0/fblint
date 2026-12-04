' Project: fb-linter native security policies
' File: fb_linter_weak_random.bi
' Purpose: Review selected weak C generators on the upstream Apple/BSD targets.
' Responsibilities: Target gate, external C identity, ABI shape and physical sites.
' This file intentionally does NOT infer seed quality, secret intent or Rnd state.
#Ifndef FB_LINTER_WEAK_RANDOM_BI
#Define FB_LINTER_WEAK_RANDOM_BI

Private Function WeakRandomApi(ByRef AliasText As String) As Integer
    Select Case AliasText
    Case "rand": Return 1
    Case "rand_r": Return 2
    Case "random": Return 3
    Case "drand48": Return 4
    Case "erand48": Return 5
    Case "jrand48": Return 6
    Case "lrand48": Return 7
    Case "mrand48": Return 8
    Case "nrand48": Return 9
    Case "lcong48": Return 10
    End Select
    Return 0
End Function

Private Function WeakRandomTarget(ByVal ModuleOrdinal As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    If TargetRow = 0 Then FailureText = "weak random target identity is unavailable": Return 0
    Dim As String TargetText = Schema27Value(TargetRow, 2)
    Dim As Integer Separator = InStr(TargetText, "-")
    If Separator > 0 Then TargetText = Left(TargetText, Separator - 1)
    ' This reproduces LLVM's fixed availability policy, not a claim about an
    ' arbitrary installed libc version. Linux may provide arc4random too, but
    ' the upstream rule deliberately does not infer that from the OS name.
    Return Schema20Choice(TargetText, "|darwin|freebsd|netbsd|openbsd|dragonfly|")
End Function

Private Function WeakRandomType(ByVal SymbolId As LongInt, ByRef TypeRow As LongInt, _
    ByRef BaseBytes As LongInt, ByRef FailureText As String) As Integer
    Dim As String IdentityText = LTrim(Str(SymbolId))
    Dim As LongInt SymbolRow = Schema27Find("T", IdentityText)
    TypeRow = Schema27Find("NT", "symbol", IdentityText, "value")
    If SymbolRow = 0 OrElse TypeRow = 0 Then FailureText = "weak random callable type is unavailable": Return 0
    Dim As LongInt Dtype = Schema27Number(SymbolRow, 6)
    Dim As LongInt PrimitiveRow = Schema27Find("Y", LTrim(Str(Schema27Rows(SymbolRow).ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    If PrimitiveRow = 0 OrElse Schema27Value(TypeRow, 4) <> Schema27Value(PrimitiveRow, 2) OrElse _
       Schema27Number(TypeRow, 5) <> Schema27Number(SymbolRow, 7) OrElse _
       Schema27Number(TypeRow, 6) <> ((Dtype And &H1E0) Shr 5) Then
        FailureText = "weak random native type projections are incomplete": Return 0
    End If
    ' NT storage bytes describe a pointer itself. Y gives the pointee's
    ' primitive width, including INTEGER's dialect/target-dependent width.
    BaseBytes = Schema27Number(PrimitiveRow, 4)
    Return -1
End Function

Private Function WeakRandomSignature(ByVal ProcedureId As LongInt, ByVal Api As Integer, _
    ByRef FailureText As String) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText), ResultRow, ResultBytes
    If ProcedureRow = 0 OrElse WeakRandomType(ProcedureId, ResultRow, ResultBytes, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "weak random callable signature is unavailable"
        Return 0
    End If
    Dim As Integer HasState = (Api = 2 OrElse Api = 5 OrElse Api = 6 OrElse Api = 9 OrElse Api = 10)
    If Schema27Number(ProcedureRow, 4) <> Abs(HasState <> 0) Then Return 0
    If Api = 10 Then
        If Schema27Value(ProcedureRow, 2) <> "sub" Then Return 0
    Else
        If Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Number(ResultRow, 5) <> 0 OrElse _
           Schema27Number(ResultRow, 6) <> 0 Then Return 0
        Dim As String PrimitiveText = Schema27Value(ResultRow, 4)
        If Api = 4 OrElse Api = 5 Then
            If PrimitiveText <> "double" OrElse ResultBytes <> 8 Then Return 0
        Else
            If Schema20Choice(PrimitiveText, "|long|integer|longint|") = 0 Then Return 0
            Dim As LongInt RequiredBytes = 4
            If Api <> 1 AndAlso Api <> 2 Then
                ' All supported BSD/Darwin ABIs use C long with pointer width.
                RequiredBytes = Schema27Number(Schema27Find("Q", LTrim(Str(Schema27Rows(ProcedureRow).ModuleOrdinal))), 6)
                If RequiredBytes <> 4 AndAlso RequiredBytes <> 8 Then FailureText = "weak random C long width is unavailable": Return 0
            End If
            If ResultBytes <> RequiredBytes Then Return 0
        End If
    End If
    If HasState Then
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, "0"), TypeRow, BaseBytes
        If FormalRow = 0 Then FailureText = "weak random state formal is unavailable": Return 0
        If Schema27Value(FormalRow, 4) <> "byval" AndAlso Schema27Value(FormalRow, 4) <> "byref" Then Return 0
        If WeakRandomType(Schema27Number(FormalRow, 2), TypeRow, BaseBytes, FailureText) = 0 Then Return 0
        Dim As LongInt Depth = Schema27Number(TypeRow, 6) + Abs(Schema27Value(FormalRow, 4) = "byref")
        If Depth <> 1 OrElse Schema27Number(TypeRow, 5) <> 0 Then Return 0
        If Api = 2 Then
            If BaseBytes <> 4 OrElse Schema20Choice(Schema27Value(TypeRow, 4), "|ulong|uinteger|") = 0 Then Return 0
        ElseIf BaseBytes <> 2 OrElse Schema27Value(TypeRow, 4) <> "ushort" Then
            Return 0
        End If
    End If
    Return -1
End Function

' A source definition under another BASIC name can interpose the same C
' symbol. Body ownership and C linkage, not spelling the selected prototype,
' distinguish that project implementation from the external library contract.
Private Function WeakRandomSourceBodies(KnownBodies() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "weak random body budget exceeded", FailureText) = 0 Then Return 0
        Dim As String ProcedureText = Schema27Value(RowIndex, 1)
        Dim As LongInt SymbolRow = Schema27Find("S", ProcedureText)
        Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
        ' A missing alias on a known procedure body is not evidence that it
        ' cannot interpose a library symbol. Module pseudo-procedures (class8)
        ' are not callable external definitions and need no C signature.
        If SymbolRow = 0 Then FailureText = "weak random body identity is unavailable": Return 0
        If Schema27Number(SymbolRow, 3) = 3 AndAlso (TypeRow = 0 OrElse _
           Schema27Find("F", ProcedureText) = 0 OrElse _
           Schema27Find("K", "symbol", ProcedureText, "procedure-linkage") = 0) Then
            FailureText = "weak random body alias/linkage facts are incomplete": Return 0
        End If
        Dim As String AliasText = Schema27Value(TypeRow, 15)
        Dim As Integer Api = WeakRandomApi(AliasText)
        If Api > 0 AndAlso Schema27Find("G", ProcedureText, "-1") = 0 Then
            Dim As LongInt LinkageRow = Schema27Find("K", "symbol", ProcedureText, "procedure-linkage")
            If LinkageRow = 0 Then FailureText = "weak random body linkage is unavailable": Return 0
            Dim As String LinkageText = Schema27Value(LinkageRow, 4)
            If Schema27Value(Schema27Find("F", ProcedureText), 3) = "cdecl" AndAlso _
               (LinkageText = "c" OrElse LinkageText = "basic") Then KnownBodies(Api) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunWeakRandomChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-SEC-032", "sec") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: weak random policy requires complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ByteCount = 0
    Dim As String FailureText
    Dim As UByte AllowedTargets()
    Dim As Integer HasAllowedTarget = 0
    ReDim AllowedTargets(0 To Schema27Count("M"))
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        AllowedTargets(ModuleOrdinal) = Abs(WeakRandomTarget(ModuleOrdinal, FailureText) <> 0)
        HasAllowedTarget Or= AllowedTargets(ModuleOrdinal)
        Dim As String Required(0 To 4) = {"procedure-linkage", "selected-call-argument-inputs", _
            "parsed-expression-origins", "statement-opening-tokens", "parsed-macro-expressions"}
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                FailureText = "weak random callable/origin capability is unavailable": Exit For
            End If
        Next Index
        If Len(FailureText) Then Exit For
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If HasAllowedTarget = 0 Then Exit Sub
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As UByte KnownBodies(0 To 10)
    If WeakRandomSourceBodies(KnownBodies(), WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount = 0, PendingCount = 0
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "weak random call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(CallRow, 9)
        If Schema27Number(CallRow, 4) <> 9 OrElse AllowedTargets(Schema27Rows(CallRow).ModuleOrdinal) = 0 OrElse _
           Schema27Property(Schema27Value(CallRow, 1), "call-kind") <> "direct" OrElse Calls.Nodes(Slot).LeftSlot <> 0 Then Continue For
        Dim As String ProcedureText = LTrim(Str(ProcedureId))
        If Schema27Find("T", ProcedureText) = 0 OrElse Schema27Find("F", ProcedureText) = 0 OrElse _
           Schema27Find("NT", "symbol", ProcedureText, "value") = 0 OrElse _
           Schema27Find("K", "symbol", ProcedureText, "procedure-linkage") = 0 Then
            FailureText = "weak random selected callable identity is unavailable": Exit For
        End If
        Dim As String RawAlias = Schema27Value(Schema27Find("T", ProcedureText), 15)
        Dim As Integer Api = WeakRandomApi(RawAlias)
        If Api = 0 OrElse KnownBodies(Api) Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, -1)
        If Len(FailureText) Then Exit For
        If AliasText <> RawAlias Then Continue For
        If WeakRandomSignature(ProcedureId, Api, FailureText) = 0 Then
            If Len(FailureText) Then Exit For
            Continue For
        End If
        Dim As LongInt PhaseRow = MemorySemanticPhase(Schema27Number(CallRow, 1))
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then FailureText = "weak random native phase is unaccepted": Exit For
        If Api = 2 OrElse Api = 5 OrElse Api = 6 OrElse Api = 9 OrElse Api = 10 Then
            Dim As LongInt ArgumentSlot
            If SemanticCallSelectedArgument(Calls, Slot, 0, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
        End If
        If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "weak random site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As LongInt LocationRow
        Dim As Integer Generated
        Dim As String AnchorText
        If NativeSecurityCallLocation(Calls, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 OrElse _
           UnusedRoundingLocation(LocationRow, Pending(PendingCount), AnchorText, SourceBytes(), VerifiedFiles(), _
               FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).NameText = "Compiler-selected C " + AliasText + " belongs to a non-cryptographic generator API family. " + _
            "Review arc4random on this Apple/BSD target when unpredictability is required; preserve state, range and reproducibility requirements. " + _
            "Deliberate simulation/game uses may be valid. No automatic rewrite."
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-SEC-032"
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, .NameText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: weak random publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .NameText, "sec", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_weak_random.bi
