' Project: fb-linter condition-wait analysis
' File: fb_linter_spurious_wakeup.bi
' Purpose: Review waits that lack a compiler-visible recurring application predicate.
' Responsibilities: Exact wait contracts, status flow, retry predicates and atomic sites.
' This file intentionally does NOT prove mutex ownership, infer wrappers or rewrite code.
#Ifndef FB_LINTER_SPURIOUS_WAKEUP_BI
#Define FB_LINTER_SPURIOUS_WAKEUP_BI
#Include Once "fb_linter_spurious_graph.bi"

Const SPURIOUS_WAIT_LIMIT As LongInt = 4096
Const SPURIOUS_EXPRESSION_DEPTH As Integer = 128

Type SpuriousWait
    CallSlot As LongInt
    ControlSlot As Long
    StatementRow As LongInt
    AliasText As String
End Type

' -------------------------------------------------------------------------
' Selected native wait identities
' -------------------------------------------------------------------------

Private Function SpuriousWaitArity(ByRef AliasText As String) As Integer
    Select Case AliasText
    Case "fb_CondWait", "cnd_wait", "pthread_cond_wait": Return 2
    Case "cnd_timedwait", "pthread_cond_timedwait": Return 3
    Case "pthread_cond_clockwait": Return 4
    End Select
    Return 0
End Function

Private Function SpuriousWaitIdentity(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef AliasText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    AliasText = ""
    Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
    If Schema27Number(NodeRow, 4) <> 9 Then Return -1
    Dim As String TargetId = Schema27Value(NodeRow, 9)
    Dim As LongInt TargetRow = Schema27Find("T", TargetId), SignatureRow = Schema27Find("F", TargetId)
    Dim As String SelectedAlias = Schema27Value(TargetRow, 15)
    Dim As Integer Count = SpuriousWaitArity(SelectedAlias)
    If Count = 0 Then Return -1
    Dim As LongInt KindRow = Schema27Find("K", "node", Schema27Value(NodeRow, 1), "call-kind")
    If KindRow = 0 OrElse SignatureRow = 0 Then FailureText = "condition-wait selected signature is incomplete": Return 0
    If SelectedAlias = "fb_CondWait" Then
        ' Source declarations cannot impersonate a language intrinsic. Both
        ' the runtime symbol origin and the selected runtime call are needed.
        If Schema27Value(TargetRow, 18) <> "runtime" OrElse Schema27Value(KindRow, 4) <> "runtime" OrElse _
           Schema27Value(SignatureRow, 2) <> "sub" OrElse Schema27Number(SignatureRow, 7) <> 0 Then Return -1
    Else
        If Schema27Find("K", "symbol", TargetId, "procedure-linkage") = 0 Then FailureText = "condition-wait C linkage is incomplete": Return 0
        SelectedAlias = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Len(SelectedAlias) = 0 Then Return -1
        Dim As LongInt ReturnType = Schema27Find("NT", "symbol", TargetId, "value")
        If ReturnType = 0 Then FailureText = "condition-wait result type is incomplete": Return 0
        If Schema27Value(SignatureRow, 2) <> "function" OrElse Schema27Number(ReturnType, 9) <> 4 OrElse _
           Schema27Number(ReturnType, 6) <> 0 OrElse Schema27Number(ReturnType, 5) <> 0 OrElse _
           Schema20Choice(Schema27Value(ReturnType, 4), "|long|integer|") = 0 Then Return -1
    End If
    If Schema27Number(SignatureRow, 4) <> Count OrElse Schema27Number(SignatureRow, 6) <> 0 OrElse _
       Schema27Find("G", TargetId, "-1") > 0 Then Return -1
    For Ordinal As Integer = 0 To Count - 1
        Dim As String Kind = "ptr"
        If SelectedAlias = "pthread_cond_clockwait" AndAlso Ordinal = 2 Then Kind = "int"
        If SemanticCallFormal(Schema27Number(NodeRow, 9), Ordinal, Kind) = 0 Then Return -1
    Next Ordinal
    AliasText = SelectedAlias
    Return -1
End Function

Private Function SpuriousSymbol(ByVal SymbolId As LongInt, ByRef FailureText As String) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "condition-wait symbol is out of bounds": Return 0
    Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
    If CanonicalId < 1 OrElse CanonicalId > UBound(ContractSymbols) Then FailureText = "condition-wait canonical symbol is invalid": Return 0
    Return CanonicalId
End Function

Private Function SpuriousControlSlot(ByVal NodeRow As LongInt, NodeSlots() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Long
    Do While NodeRow > 0
        If SemanticValueSpendWork(WorkLeft, "condition-wait root walk budget exceeded", FailureText) = 0 Then Return 0
        If NodeSlots(NodeRow) Then Return NodeSlots(NodeRow)
        Dim As String EdgeKind = Schema27Value(NodeRow, 3)
        If EdgeKind = "root" Then Exit Do
        Dim As LongInt Parent = Schema27Find("N", Schema27Value(NodeRow, 2))
        If Parent = 0 OrElse Schema27Number(Parent, 1) >= Schema27Number(NodeRow, 1) Then
            FailureText = "condition-wait native parent is incomplete": Return 0
        End If
        NodeRow = Parent
    Loop
    FailureText = "condition-wait has no observed control-flow root"
    Return 0
End Function

' -------------------------------------------------------------------------
' Application inputs and pure wait-status propagation
' -------------------------------------------------------------------------

' A returned error code is not a protected-state predicate. The same applies
' to copies or arithmetic derived only from that code and constants. Other
' storage or calls are application inputs; this does not establish their
' logical suitability or which mutex protects them.
Private Function SpuriousInputs(ByVal ExpressionId As LongInt, WaitSymbols() As UByte, StatusSymbols() As UByte, _
    ByRef HasApplication As Integer, ByRef HasWaitStatus As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    If Depth > SPURIOUS_EXPRESSION_DEPTH OrElse SemanticValueSpendWork(WorkLeft, "condition-wait predicate budget exceeded", FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "condition-wait predicate depth exceeded"
        Return 0
    End If
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(ExpressionId, Fact) = 0 Then FailureText = "condition-wait predicate input is incomplete": Return 0
    If Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST Then
        If Fact.ValueRow = 0 Then FailureText = "condition-wait predicate constant is incomplete": Return 0
        Return -1
    End If
    If Fact.OperatorRow Then
        Dim As LongInt FirstId = Schema27Number(Fact.OperatorRow, 4), LastId = Schema27Number(Fact.OperatorRow, 5)
        If FirstId Then
            If SpuriousInputs(FirstId, WaitSymbols(), StatusSymbols(), HasApplication, HasWaitStatus, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        End If
        If LastId Then
            If SpuriousInputs(LastId, WaitSymbols(), StatusSymbols(), HasApplication, HasWaitStatus, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        End If
        If FirstId = 0 AndAlso LastId = 0 Then HasApplication = -1
        Return -1
    End If
    Dim As LongInt SymbolId = Fact.SymbolId
    Dim As LongInt Binding = Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "bound-value-symbol")
    If Binding Then SymbolId = Schema27Number(Binding, 4)
    If SymbolId > 0 Then
        SymbolId = SpuriousSymbol(SymbolId, FailureText)
        If SymbolId = 0 Then Return 0
        If (Fact.ClassId = 9 AndAlso WaitSymbols(SymbolId)) OrElse StatusSymbols(SymbolId) Then
            HasWaitStatus = -1
        Else
            HasApplication = -1
        End If
        Return -1
    End If
    Dim As SemanticExpressionFact Previous
    If SemanticExpressionPredecessor(Fact, Previous) Then
        If Previous.Identity >= Fact.Identity Then FailureText = "condition-wait predicate predecessor is cyclic": Return 0
        Return SpuriousInputs(Previous.Identity, WaitSymbols(), StatusSymbols(), HasApplication, HasWaitStatus, WorkLeft, FailureText, Depth + 1)
    End If
    HasApplication = -1
    Return -1
End Function

Private Function SpuriousExpose(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, Exposed() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    If Slot = 0 Then Return -1
    If Depth > SPURIOUS_EXPRESSION_DEPTH OrElse SemanticValueSpendWork(WorkLeft, "condition-wait escape budget exceeded", FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "condition-wait escape depth exceeded"
        Return 0
    End If
    Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
    If Schema27Number(NodeRow, 4) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As LongInt SymbolId = SpuriousSymbol(Schema27Number(NodeRow, 9), FailureText)
        If SymbolId = 0 Then Return 0
        Exposed(SymbolId) = 1
    End If
    If SpuriousExpose(Calls, Calls.Nodes(Slot).LeftSlot, Exposed(), WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    Return SpuriousExpose(Calls, Calls.Nodes(Slot).RightSlot, Exposed(), WorkLeft, FailureText, Depth + 1)
End Function

Private Function SpuriousStatusLocal(ByVal SymbolId As LongInt, Exposed() As UByte) As Integer
    If Exposed(SymbolId) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse (.Attributes And Rejected) OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.DataTypeId And &H1E0) OrElse .SubTypeId <> 0 OrElse .ArrayRank <> 0 Then Return 0
        Dim As LongInt TypeRow = Schema27Find("NT", "symbol", LTrim(Str(SymbolId)), "value")
        Return Schema20Choice(Schema27Value(TypeRow, 4), "|boolean|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|")
    End With
End Function

Private Function SpuriousStatuses(ByRef Calls As SemanticCallIndex, WaitSymbols() As UByte, StatusSymbols() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Field identities belong to a type, not one object. Shared, persistent,
    ' reference and address-exposed storage can receive application updates
    ' absent from direct assignments. Only private scalar locals can acquire
    ' a pure-status label. In particular, ByRef refresh calls must not create
    ' false warnings merely because their writes occur in another procedure.
    Dim Exposed() As UByte
    ReDim Exposed(0 To UBound(StatusSymbols))
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "condition-wait exposure inventory budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
        Dim As LongInt Kind = Schema27Number(NodeRow, 4)
        If Kind = FBLINT_SEMANTIC_NODE_CLASS_ADDROF OrElse _
           (Kind = 22 AndAlso Schema27Property(Schema27Value(NodeRow, 1), "passing-mode") <> "byval") Then
            If SpuriousExpose(Calls, Calls.Nodes(Slot).LeftSlot, Exposed(), WorkLeft, FailureText) = 0 Then Return 0
        End If
    Next Slot
    Dim As Integer Changed
    ' Discovery grows monotonically; pruning then removes a status label if
    ' any assignment supplies independent application data. This avoids
    ' treating a reused result variable as permanently owned by the wait API.
    For Pass As Integer = 0 To 1
        Do
            Changed = 0
            Dim As LongInt RowIndex = Schema27First("K")
            Do While RowIndex > 0
                If SemanticValueSpendWork(WorkLeft, "condition-wait status flow budget exceeded", FailureText) = 0 Then Return 0
                If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "source-assignment-symbol" Then
                    Dim As LongInt Target = SpuriousSymbol(Schema27Number(RowIndex, 4), FailureText)
                    If Target = 0 Then Return 0
                    If SpuriousStatusLocal(Target, Exposed()) = 0 Then
                        RowIndex = Schema27Rows(RowIndex).NextTag
                        Continue Do
                    End If
                    Dim As Integer HasApplication, HasStatus
                    If SpuriousInputs(Schema27Number(RowIndex, 2), WaitSymbols(), StatusSymbols(), HasApplication, HasStatus, WorkLeft, FailureText) = 0 Then Return 0
                    If Pass = 0 AndAlso HasStatus AndAlso HasApplication = 0 AndAlso StatusSymbols(Target) = 0 Then
                        StatusSymbols(Target) = 1: Changed = -1
                    ElseIf Pass = 1 AndAlso HasApplication AndAlso StatusSymbols(Target) Then
                        StatusSymbols(Target) = 0: Changed = -1
                    End If
                End If
                RowIndex = Schema27Rows(RowIndex).NextTag
            Loop
        Loop While Changed
    Next Pass
    Return -1
End Function

' -------------------------------------------------------------------------
' Recurring predicates and exact source sites
' -------------------------------------------------------------------------

Private Function SpuriousPredicates(ByRef Graph As SpuriousRetryGraph, Blocks() As CompilerControlBlock, _
    WaitSymbols() As UByte, StatusSymbols() As UByte, Guarded() As UByte, BranchGuards() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Guarded(0 To Graph.ComponentCount), BranchGuards(0 To Schema27RowCount)
    Dim Openings() As LongInt
    ReDim Openings(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "condition-wait construct budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt Opening = Schema27Find("ST", Schema27Value(RowIndex, 3))
        If Opening Then Openings(Opening) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Long = 1 To Graph.Count
        If SemanticValueSpendWork(WorkLeft, "condition-wait guard budget exceeded", FailureText) = 0 Then Return 0
        Dim As Long Component = Graph.Components(Slot)
        If Graph.Cyclic(Component) = 0 OrElse Graph.Reachable(Slot) = 0 Then Continue For
        Dim As LongInt StatementRow = Blocks(Slot).OwnerRow
        Dim As String StatementId = Schema27Value(StatementRow, 1), OwnerId = Schema27Value(StatementRow, 4)
        Dim As LongInt Condition = Schema27Find("K", "symbol", OwnerId, "if-condition-expression:" + StatementId)
        If Condition = 0 Then Condition = Schema27Find("K", "symbol", OwnerId, "loop-condition-expression:" + StatementId)
        If Condition = 0 OrElse Schema27Number(Condition, 4) = 0 Then Continue For
        Dim As Integer IsBranch
        Dim As LongInt EdgeRow = Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            If SemanticValueSpendWork(WorkLeft, "condition-wait branch budget exceeded", FailureText) = 0 Then Return 0
            If Schema27Value(EdgeRow, 4) = "conditional-label" Then IsBranch = -1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
        If IsBranch = 0 Then Continue For
        Dim As Integer HasApplication, HasStatus
        If SpuriousInputs(Schema27Number(Condition, 4), WaitSymbols(), StatusSymbols(), HasApplication, HasStatus, WorkLeft, FailureText) = 0 Then Return 0
        If HasApplication = 0 Then Continue For
        ' An application condition on a cycle exit is a retry predicate even
        ' for an explicit DO/EXIT or a resolved GOTO loop. A conditional branch
        ' that stays in the cycle only guards waits in its own source arm.
        Dim As Long EdgeSlot = Graph.Heads(Slot)
        Do While EdgeSlot > 0
            If SemanticValueSpendWork(WorkLeft, "condition-wait exit budget exceeded", FailureText) = 0 Then Return 0
            If Graph.Components(Graph.ToSlots(EdgeSlot)) <> Component Then Guarded(Component) = 1
            EdgeSlot = Graph.NextEdges(EdgeSlot)
        Loop
        If Openings(StatementRow) Then BranchGuards(Openings(StatementRow)) = Component
    Next Slot
    Return -1
End Function

Private Function SpuriousWaitLocation(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    BindingLocations() As LongInt, ByRef Location As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
    Location = BindingLocations(NodeRow)
    If Location Then Return -1
    Dim As String CallId = Schema27Value(NodeRow, 1)
    Dim As LongInt Reference = Schema27Find("K", "node", CallId, "source-call-macro-reference")
    If Reference Then
        Dim As LongInt MacroRow = Schema27Find("MR", "symbol", Schema27Value(NodeRow, 9), "reference-" + Schema27Value(Reference, 4))
        If MacroRow = 0 Then FailureText = "condition-wait macro reference is incomplete": Return 0
        Dim As String NameText
        Return DeniedApiMacroSite(Schema27Number(MacroRow, 3), Location, NameText, WorkLeft, FailureText, -1)
    End If
    If Calls.Nodes(Slot).ExpressionId > 0 Then
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) AndAlso SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) Then
            Location = Origin.LocationRow: Return -1
        End If
    End If
    FailureText = "condition-wait has no exact source call origin"
    Return 0
End Function

Sub RunSpuriousWakeupChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-THREAD-006", "thread") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: condition waits require complete native ownership for " + RootPath: Exit Sub
    End If
    ' Absence is meaningful only in a complete native inventory. Most units
    ' contain no waits; avoid building a control graph or walking assignments
    ' merely to rediscover that fact during a whole-project selected-rule run.
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            RecordAnalysisFailure "fb-linter: condition waits require native call inventory for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As Integer Potential
    Dim As LongInt ScanRow = Schema27First("N"), PreflightWork = SPURIOUS_WORK_LIMIT
    Dim As String FailureText
    Do While ScanRow > 0
        If SemanticValueSpendWork(PreflightWork, "condition-wait preflight budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Number(ScanRow, 4) = 9 Then
            Dim As LongInt TargetRow = Schema27Find("T", Schema27Value(ScanRow, 9))
            Dim As String Candidate = Schema27Value(TargetRow, 15)
            If Schema27Value(TargetRow, 3) = "procedure" AndAlso SpuriousWaitArity(Candidate) Then Potential = -1: Exit Do
        End If
        ScanRow = Schema27Rows(ScanRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If Potential = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 6) = {"source-call-macro-references", "procedure-linkage", "if-condition-inputs", _
            "loop-condition-inputs", "parsed-expression-origins", "statement-control-operations", "lowered-ast"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: condition waits require " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = PreflightWork
    Dim As CompilerControlBlock Blocks()
    Dim As SpuriousRetryGraph Graph
    Dim NodeSlots() As Long, UnknownPhases() As UByte
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim WaitSymbols() As UByte, StatusSymbols() As UByte
    ReDim WaitSymbols(0 To UBound(ContractSymbols)), StatusSymbols(0 To UBound(ContractSymbols))
    Dim Waits() As SpuriousWait
    ReDim Waits(0 To 31)
    Dim As LongInt WaitCount
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "condition-wait inventory budget exceeded", FailureText) = 0 Then Exit For
        Dim As String AliasText
        If SpuriousWaitIdentity(Calls, Slot, AliasText, WorkLeft, FailureText) = 0 Then Exit For
        If Len(AliasText) = 0 Then Continue For
        If WaitCount >= SPURIOUS_WAIT_LIMIT Then FailureText = "condition-wait site limit exceeded": Exit For
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
        Dim As LongInt Target = SpuriousSymbol(Schema27Number(NodeRow, 9), FailureText)
        If Target = 0 Then Exit For
        WaitSymbols(Target) = 1
        If WaitCount > UBound(Waits) Then ReDim Preserve Waits(0 To (UBound(Waits) + 1) * 2 - 1)
        With Waits(WaitCount)
            .CallSlot = Slot: .AliasText = AliasText
            .StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", Schema27Value(NodeRow, 1)), 3))
            If .StatementRow = 0 Then FailureText = "condition-wait statement is incomplete": Exit For
        End With
        WaitCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If WaitCount = 0 Then Exit Sub
    Dim As LongInt Spent = SPURIOUS_WORK_LIMIT - WorkLeft
    If SpuriousRetryBuild(Graph, Blocks(), NodeSlots(), UnknownPhases(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft -= Spent
    For Position As LongInt = 0 To WaitCount - 1
        Dim As LongInt NodeRow = Calls.Nodes(Waits(Position).CallSlot).RowIndex
        Waits(Position).ControlSlot = SpuriousControlSlot(NodeRow, NodeSlots(), WorkLeft, FailureText)
        If Waits(Position).ControlSlot = 0 Then Exit For
        If UnknownPhases(Blocks(Waits(Position).ControlSlot).PhaseRow) Then FailureText = "condition-wait control flow contains an opaque transfer": Exit For
    Next Position
    Dim Guarded() As UByte, BranchGuards() As Long
    If Len(FailureText) = 0 AndAlso SpuriousStatuses(Calls, WaitSymbols(), StatusSymbols(), WorkLeft, FailureText) = 0 Then FailureText = "condition-wait status flow is incomplete: " + FailureText
    If Len(FailureText) = 0 AndAlso SpuriousPredicates(Graph, Blocks(), WaitSymbols(), StatusSymbols(), Guarded(), BranchGuards(), WorkLeft, FailureText) = 0 Then FailureText = "condition-wait predicates are incomplete: " + FailureText
    Dim BindingLocations() As LongInt
    ReDim BindingLocations(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "condition-wait binding budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            If NodeRow = 0 OrElse BindingLocations(NodeRow) Then FailureText = "condition-wait source binding is ambiguous": Exit Do
            BindingLocations(NodeRow) = Schema27Find("LOC", "binding", Schema27Value(RowIndex, 4), "range")
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As PrivateUseFinding Pending()
    ReDim Pending(0 To WaitCount)
    Dim As LongInt PendingCount, ByteCount
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 AndAlso DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then FailureText = "condition-wait sources are incomplete: " + FailureText
    For Position As LongInt = 0 To WaitCount - 1
        If Len(FailureText) Then Exit For
        If Graph.Reachable(Waits(Position).ControlSlot) = 0 Then Continue For
        Dim As Long Component = Graph.Components(Waits(Position).ControlSlot)
        Dim As Integer HasPredicate = Guarded(Component)
        Dim As LongInt Parent = Schema27Find("BLK", Schema27Value(Waits(Position).StatementRow, 3))
        Do While Parent > 0 AndAlso HasPredicate = 0
            If SemanticValueSpendWork(WorkLeft, "condition-wait arm walk budget exceeded", FailureText) = 0 Then Exit Do
            If Graph.Cyclic(Component) AndAlso BranchGuards(Parent) = Component Then HasPredicate = -1
            Parent = Schema27Find("BLK", Schema27Value(Parent, 2))
        Loop
        If Len(FailureText) Then Exit For
        If HasPredicate Then Continue For
        Dim As LongInt Location
        If SpuriousWaitLocation(Calls, Waits(Position).CallSlot, BindingLocations(), Location, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String AnchorText
        With Pending(PendingCount)
            If UnusedRoundingLocation(Location, .Site, AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            .RuleId = "FBL-THREAD-006"
            .MessageText = "Wait '" + Waits(Position).AliasText + "' has no recurring application predicate in the observed control flow. " + _
                "Recheck protected state after every wakeup, normally in a While/Do loop while holding the associated mutex. " + _
                "A wakeup or success/error result alone does not establish readiness; no automatic rewrite."
        End With
        PendingCount += 1
    Next Position
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "condition-wait work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To PendingCount - 1
        With Pending(Position)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: condition-wait publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To PendingCount - 1
        With Pending(Position)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "thread"
        End With
    Next Position
End Sub

#EndIf
' end of fb_linter_spurious_wakeup.bi
