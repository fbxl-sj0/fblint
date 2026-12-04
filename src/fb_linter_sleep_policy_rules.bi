' Project: fb-linter sleep policies
' File: fb_linter_sleep_policy_rules.bi
' Purpose: Review selected sleeps inside accepted polling loops.
' Responsibilities: Block ancestry, original predicates and actual shared bindings.
' This file intentionally does NOT infer synchronization from names such as WAIT.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SLEEP_POLICY_RULES_BI
#Define FB_LINTER_SLEEP_POLICY_RULES_BI

Const SLEEP_PREDICATE_TIMER As Integer = 1
Const SLEEP_PREDICATE_SHARED As Integer = 2
Const SLEEP_PREDICATE_TIMED_COMPARISON As Integer = 4

' Original EX operands retain the read before folding and runtime adaptation.
' A Timer comparison is a deadline-policy exemption, not proof that an
' arbitrary body reaches its exit. A shared load selects polling review;
' it does not establish that another thread writes the value.
Private Function SleepPredicateFacts(ByVal ExpressionRow As LongInt, Origins() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, Origins(), NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow < 1 Then Return 0
    Dim As Integer Flags
    Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(ExpressionRow, 13))
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
        If Schema27Value(Schema27Find("T", Schema27Value(ExpressionRow, 13)), 15) = "fb_Timer" Then Flags Or= SLEEP_PREDICATE_TIMER
    ElseIf Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
           Schema27Number(SymbolRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
           (Schema27Number(SymbolRow, 7) And FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED) <> 0 Then
        Flags Or= SLEEP_PREDICATE_SHARED
    End If
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow > 0 AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded" Then
        For FieldIndex As Integer = 4 To 5
            Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(OperandRow, FieldIndex))
            If ChildRow > 0 Then Flags Or= SleepPredicateFacts(ChildRow, Origins(), NextOrigins(), WorkLeft, Depth + 1)
        Next FieldIndex
        If (Flags And SLEEP_PREDICATE_TIMER) AndAlso Schema20Choice(Schema27Value(OperandRow, 3), _
            "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") Then Flags Or= SLEEP_PREDICATE_TIMED_COMPARISON
    End If
    Return Flags
End Function

Private Function SleepCooperativeInterval(ByVal CallId As LongInt, ByRef RuntimeText As String, Origins() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    If RuntimeText = "fb_SleepEx" Then Return -1
    Dim As LongInt ExpressionRow = ExpressionParsedResult(MemorySemanticArgumentExpression(CallId, 0, WorkLeft), Origins(), NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(ExpressionRow, 13))
    If SymbolRow = 0 Then SymbolRow = Schema27Find("S", Schema27Value(Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "constant-symbol"), 4))
    Dim As String NameText = UCase(Schema27Value(SymbolRow, 2))
    ' A bound poll/yield interval is an explicit naming convention retained
    ' by this review policy. Other source words never select an exemption.
    If Schema20Choice(LTrim(Str(Schema27Number(SymbolRow, 3))), "|1|2|4|") = 0 Then Return 0
    Return InStr(NameText, "POLL") > 0 OrElse InStr(NameText, "YIELD") > 0
End Function

Sub RunSemanticSleepPolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse (RuleIsEnabled("FBL602", "control-flow") = 0 AndAlso _
        RuleIsEnabled("FBL713", "threads") = 0 AndAlso RuleIsEnabled("FBL-PAIR-007", "pair") = 0) Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse Schema27ValidateLoopConditionCoverage() = 0 Then
        RecordAnalysisFailure "fb-linter: sleep policy requires complete native loops for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "loop-condition-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: sleep policy requires original loop predicates for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), MaxExpressionId, Origins(), NextOrigins(), ByteCount
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), Origins(), NextOrigins(), WorkLeft
    Dim As Long NearestLoop(), Openings(), Closings()
    Dim As UByte Bounded(), SharedPolling(), Reported()
    ReDim NearestLoop(0 To Schema27RowCount), Openings(0 To Schema27RowCount), Closings(0 To Schema27RowCount)
    ReDim Bounded(0 To Schema27RowCount), SharedPolling(0 To Schema27RowCount), Reported(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ParentRow = Schema27Find("BLK", Schema27Value(RowIndex, 2))
        NearestLoop(RowIndex) = NearestLoop(ParentRow)
        Dim As String KindText = Schema27Value(RowIndex, 5)
        If Schema20Choice(KindText, "|for|do|while|") Then
            NearestLoop(RowIndex) = CLng(RowIndex)
            Openings(Schema27Find("ST", Schema27Value(RowIndex, 3))) = CLng(RowIndex)
            If KindText = "for" Then Bounded(RowIndex) = 1
        ElseIf KindText = "procedure" Then
            NearestLoop(RowIndex) = 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Closings(Schema27Find("ST", Schema27Value(RowIndex, 2))) = CLng(Schema27Find("BLK", Schema27Value(RowIndex, 1)))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Left(Schema27Value(RowIndex, 3), 26) = "loop-condition-expression:" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Mid(Schema27Value(RowIndex, 3), 27))
            Dim As LongInt BlockRow = Openings(StatementRow)
            If BlockRow = 0 Then BlockRow = Closings(StatementRow)
            If BlockRow > 0 Then
                Dim As Integer Flags = SleepPredicateFacts(Schema27Find("E", Schema27Value(RowIndex, 4)), Origins(), NextOrigins(), WorkLeft)
                If Flags And SLEEP_PREDICATE_TIMED_COMPARISON Then Bounded(BlockRow) = 1
                If Flags And SLEEP_PREDICATE_SHARED Then SharedPolling(BlockRow) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To Snapshot.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt CallId = Schema27Number(Snapshot.Nodes(Slot).RowIndex, 1)
        Dim As String RuntimeText = FileCallRuntime(CallId)
        If Schema20Choice(RuntimeText, "|fb_Sleep|fb_SleepQB|fb_SleepEx|") = 0 OrElse Schema27Number(MemorySemanticPhase(CallId), 4) <> 1 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(CallId))), 3))
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3)), LoopRow = NearestLoop(BlockRow)
        If LoopRow = 0 Then Continue For
        Dim As Integer IsBounded, IsShared
        Dim As LongInt ParentRow = BlockRow
        Do While ParentRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            If Schema27Value(ParentRow, 5) = "procedure" Then Exit Do
            If Bounded(ParentRow) Then IsBounded = -1
            If SharedPolling(ParentRow) Then IsShared = -1
            ParentRow = Schema27Find("BLK", Schema27Value(ParentRow, 2))
        Loop
        Dim As String RuleId, MessageText
        If IsShared Then
            If RuleIsEnabled("FBL-PAIR-007", "pair") Then
                RuleId = "FBL-PAIR-007"
            ElseIf RuleIsEnabled("FBL713", "threads") Then
                RuleId = "FBL713"
            End If
            MessageText = "Selected Sleep polls a compiler-bound shared value; review a synchronization primitive instead of timing-based coordination."
        End If
        If Len(RuleId) = 0 AndAlso IsBounded = 0 AndAlso Reported(LoopRow) = 0 AndAlso _
            RuleIsEnabled("FBL602", "control-flow") AndAlso SleepCooperativeInterval(CallId, RuntimeText, Origins(), NextOrigins(), WorkLeft) = 0 Then
            RuleId = "FBL602": Reported(LoopRow) = 1
            MessageText = "Selected Sleep occurs in a native loop without a FOR or Timer-comparison deadline policy; review event handling and synchronization."
        End If
        If Len(RuleId) = 0 Then Continue For
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Snapshot, Slot, LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
    Next Slot
    If WorkLeft < 0 Then FailureText = "sleep policy traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: sleep policy publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = "control-flow"
            If .RuleId = "FBL713" Then CategoryText = "threads"
            If .RuleId = "FBL-PAIR-007" Then CategoryText = "pair"
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_sleep_policy_rules.bi
