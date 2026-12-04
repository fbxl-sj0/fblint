' Project: fb-linter Darwin synchronization policy
' File: fb_linter_darwin_spinlock.bi
' Purpose: Review selected deprecated Darwin OSSpinLock API invocations.
' Responsibilities: Native target/linkage/signature identity and honest call sites.
' This file intentionally does NOT infer lock ownership or rewrite synchronization.
#Ifndef FB_LINTER_DARWIN_SPINLOCK_BI
#Define FB_LINTER_DARWIN_SPINLOCK_BI

' All scratch state belongs to one accepted synchronous model transaction.
' Reuse the native-call projection rather than retaining another global index.
Type DarwinSpinlockFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

Const DARWIN_SPINLOCK_WORK_LIMIT As LongInt = 16000000
Const DARWIN_SPINLOCK_SITE_LIMIT As LongInt = 100000

Function DarwinSpinlockReplacement(ByRef AliasText As String) As String
    ' C aliases are case sensitive even though BASIC source names are not.
    ' These spellings and signatures come from OSSpinLockDeprecated.h.
    Select Case AliasText
    Case "OSSpinLockLock": Return "os_unfair_lock_lock"
    Case "OSSpinLockTry": Return "os_unfair_lock_trylock"
    Case "OSSpinLockUnlock": Return "os_unfair_lock_unlock"
    End Select
    Return ""
End Function

Private Function DarwinSpinlockApi(ByRef AliasText As String) As Integer
    Select Case AliasText
    Case "OSSpinLockLock": Return 1
    Case "OSSpinLockTry": Return 2
    Case "OSSpinLockUnlock": Return 3
    End Select
    Return 0
End Function

Private Function DarwinSpinlockSourceBodies(KnownBodies() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ' A different BASIC procedure name can export the selected C symbol.
    ' Scan body ownership once so those project definitions do not inherit
    ' Apple's library contract through a separate bodyless declaration.
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "Darwin spinlock body budget exceeded", FailureText) = 0 Then Return 0
        Dim As String ProcedureText = Schema27Value(RowIndex, 1)
        Dim As LongInt SymbolRow = Schema27Find("S", ProcedureText)
        Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
        If SymbolRow = 0 Then FailureText = "Darwin spinlock body identity is unavailable": Return 0
        If Schema27Number(SymbolRow, 3) = 3 AndAlso (TypeRow = 0 OrElse _
           Schema27Find("F", ProcedureText) = 0 OrElse _
           Schema27Find("K", "symbol", ProcedureText, "procedure-linkage") = 0) Then
            FailureText = "Darwin spinlock body alias/linkage facts are incomplete": Return 0
        End If
        Dim As Integer Api = DarwinSpinlockApi(Schema27Value(TypeRow, 15))
        If Api > 0 AndAlso Schema27Find("G", ProcedureText, "-1") = 0 Then
            Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", ProcedureText, "procedure-linkage"), 4)
            If Schema27Value(Schema27Find("F", ProcedureText), 3) = "cdecl" AndAlso _
               (LinkageText = "c" OrElse LinkageText = "basic") Then KnownBodies(Api) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function DarwinSpinlockSignature(ByVal ProcedureId As LongInt, ByRef AliasText As String, ByRef FailureText As String) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, "0")
    Dim As LongInt ReturnTypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    If ProcedureRow = 0 OrElse ReturnTypeRow = 0 Then FailureText = "Darwin spinlock procedure signature is incomplete": Return 0
    If Schema27Number(ProcedureRow, 4) <> 1 Then Return 0
    If FormalRow = 0 Then FailureText = "Darwin spinlock formal identity is unavailable": Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If TypeRow = 0 Then FailureText = "Darwin spinlock formal type is unavailable": Return 0
    Dim As String PassingMode = Schema27Value(FormalRow, 4), PrimitiveText = Schema27Value(TypeRow, 4)
    If PassingMode <> "byval" AndAlso PassingMode <> "byref" Then Return 0
    ' OSSpinLock is int32_t. A BASIC ByRef Long and a ByVal Long Ptr both
    ' pass its address; an array descriptor or pointer-to-pointer does not.
    If Schema27Number(TypeRow, 6) + IIf(PassingMode = "byref", 1, 0) <> 1 OrElse _
       Schema27Number(TypeRow, 5) <> 0 Then Return 0
    If PrimitiveText <> "long" Then
        If PrimitiveText <> "integer" OrElse _
           Schema27Number(Schema27Find("Y", LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)), "8"), 4) <> 4 Then Return 0
    End If
    If AliasText = "OSSpinLockTry" Then
        TypeRow = ReturnTypeRow
        ' C bool returns one byte. Existing BASIC bindings may expose that
        ' value as Boolean, Byte or UByte; all have the same return ABI here.
        Return Schema27Value(ProcedureRow, 2) = "function" AndAlso _
            Schema20Choice(Schema27Value(TypeRow, 4), "|boolean|byte|ubyte|") AndAlso _
            Schema27Number(TypeRow, 5) = 0 AndAlso _
            Schema27Number(TypeRow, 6) = 0 AndAlso Schema27Number(TypeRow, 9) = 1
    End If
    Return Schema27Value(ProcedureRow, 2) = "sub"
End Function

Function DarwinSpinlockSite(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByVal BindingLink As LongInt, Site() As FormalSpanFinding, SourceBytes() As String, _
    VerifiedFiles() As LongInt, ByVal FileCount As Integer, ByRef Generated As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
    Dim As String NodeText = Schema27Value(CallRow, 1), TargetText = Schema27Value(CallRow, 9)
    Dim As LongInt MacroLink = Schema27Find("K", "node", NodeText, "source-call-macro-reference")
    Dim As LongInt LocationRow
    Generated = 0
    If Calls.Nodes(Slot).SourceAmbiguous Then
        FailureText = "Darwin spinlock call has ambiguous source expressions": Return 0
    End If
    If Calls.Nodes(Slot).ExpressionId > 0 Then
        ' Expression and binding origins describe the same selected call.
        ' A surviving binding must not hide a deleted macro-expression origin.
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
            FailureText = "Darwin spinlock call expression origin is unavailable": Return 0
        End If
    End If
    If BindingLink > 0 Then
        If MacroLink > 0 Then FailureText = "Darwin spinlock call has conflicting origins": Return 0
        Dim As String BindingText = Schema27Value(BindingLink, 4)
        Dim As LongInt BindingRow = Schema27Find("B", BindingText)
        If Schema27Value(BindingRow, 1) <> TargetText OrElse Schema27Value(BindingRow, 2) <> "reference" Then
            FailureText = "Darwin spinlock call binding disagrees with selected target": Return 0
        End If
        LocationRow = Schema27Find("LOC", "binding", BindingText, "range")
        Site(0).NameText = UCase(Schema27Value(Schema27Find("S", TargetText), 2))
    ElseIf MacroLink > 0 Then
        Dim As LongInt ReferenceRow = Schema27Find("MR", "symbol", TargetText, "reference-" + Schema27Value(MacroLink, 4))
        If ReferenceRow = 0 Then FailureText = "Darwin spinlock macro occurrence is unavailable": Return 0
        If DeniedApiMacroSite(Schema27Number(ReferenceRow, 3), LocationRow, _
            Site(0).NameText, WorkLeft, FailureText) = 0 Then Return 0
        Generated = -1
    Else
        ' SUB invocations have no result E receipt. Never use a nearby
        ' expression or a matching spelling to invent their source range.
        FailureText = "Darwin spinlock call lacks a native source occurrence": Return 0
    End If
    Return DeniedNameAtLocation(LocationRow, 0, Site(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
End Function

Sub RunDarwinSpinlockChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-THREAD-003"
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse RuleIsEnabled(RuleId, "thread") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: Darwin spinlock policy requires complete native facts for " + RootPath: Exit Sub
    End If
    Dim As Integer DarwinModule
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 2)
        If TargetText = "darwin" OrElse Left(TargetText, 7) = "darwin-" Then DarwinModule = -1
    Next ModuleOrdinal
    If DarwinModule = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-call-bindings") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-call-macro-references") = 0 Then
            RecordAnalysisFailure "fb-linter: Darwin spinlock call contracts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27ValidateMacroCalls() = 0 Then
        RecordAnalysisFailure "fb-linter: Darwin spinlock macro-call closure is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = DARWIN_SPINLOCK_WORK_LIMIT, ByteCount, PendingCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte KnownBodies(1 To 3)
    If DarwinSpinlockSourceBodies(KnownBodies(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt BindingLinks()
    ReDim BindingLinks(0 To Calls.NodeCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2)), Slot = Calls.RowToNode(NodeRow)
            If Slot > 0 AndAlso Schema27Number(NodeRow, 4) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                If BindingLinks(Slot) Then FailureText = "Darwin spinlock source call has duplicate bindings": Exit Do
                BindingLinks(Slot) = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As DarwinSpinlockFinding Pending()
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
        Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal))), 2)
        If TargetText <> "darwin" AndAlso Left(TargetText, 7) <> "darwin-" Then Continue For
        ' An available feature is not permission to treat a deleted quiet
        ' receipt as a different linkage. Check candidate identity before
        ' the shared API query can correctly exclude non-C declarations.
        Dim As String ProcedureText = Schema27Value(CallRow, 9)
        Dim As String ObservedAlias = Schema27Value(Schema27Find("T", ProcedureText), 15)
        If Schema27Number(CallRow, 4) = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
           Schema27Property(Schema27Value(CallRow, 1), "call-kind") = "direct" AndAlso _
           Len(DarwinSpinlockReplacement(ObservedAlias)) > 0 Then
            If Schema27Find("K", "symbol", ProcedureText, "procedure-linkage") = 0 Then
                FailureText = "Darwin spinlock candidate linkage is unavailable": Exit For
            End If
        End If
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, -1)
        If Len(FailureText) Then Exit For
        Dim As String ReplacementText = DarwinSpinlockReplacement(AliasText)
        Dim As Integer Api = DarwinSpinlockApi(AliasText)
        If Api = 0 Then Continue For
        If KnownBodies(Api) OrElse DarwinSpinlockSignature(Schema27Number(CallRow, 9), AliasText, FailureText) = 0 Then Continue For
        Dim As FormalSpanFinding Site(0 To 0)
        Dim As Integer Generated
        If DarwinSpinlockSite(Calls, Slot, BindingLinks(Slot), Site(), SourceBytes(), VerifiedFiles(), FileCount, Generated, WorkLeft, FailureText) = 0 Then Exit For
        If PendingCount >= DARWIN_SPINLOCK_SITE_LIMIT Then FailureText = "Darwin spinlock site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
        Pending(PendingCount).Site = Site(0)
        Pending(PendingCount).MessageText = "Deprecated Darwin C API '" + AliasText + _
            "' can cause priority-related livelock. Review '" + ReplacementText + _
            "' with its proper lock storage, or higher-level pthread/dispatch synchronization. " + _
            "Check deployment availability and lifetime; no automatic replacement is safe."
        If Generated Then Pending(PendingCount).MessageText += " Anchored to the introducing macro invocation."
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "Darwin spinlock analysis exceeded its work budget"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: Darwin spinlock publication budget exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText, "thread"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_darwin_spinlock.bi
