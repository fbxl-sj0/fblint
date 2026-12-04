' Project: fb-linter debugger policy
' File: fb_linter_debugger_policy.bi
' Purpose: Review deliberately selected native debugger API invocations.
' Responsibilities: External ABI, single-definition aliases and physical sites.
' This file intentionally does NOT infer release builds, treat logging or STOP
' as debugging, execute traps, or remove intentionally selected breakpoints.
#Ifndef FB_LINTER_DEBUGGER_POLICY_BI
#Define FB_LINTER_DEBUGGER_POLICY_BI
#Include Once "fb_linter_default_call_rules.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"

' All indexes belong to one synchronous accepted-model epoch. No alias state
' survives a root or runs concurrently with another root's mutable reader.
Const DEBUGGER_POLICY_WORK_LIMIT As LongInt = 64000000
Const DEBUGGER_POLICY_SITE_LIMIT As Integer = 100000
Const DEBUGGER_POLICY_ALIAS_LIMIT As Integer = 64

Type DebuggerPolicyIndex
    Calls As SemanticCallIndex
    Flow As SemanticFlowIndex
    Bodies(Any) As UByte
    Parents(Any) As LongInt
    Phases(Any) As LongInt
    Blocks(Any) As LongInt
    Writers(Any) As LongInt
    UnsafeVariables(Any) As UByte
End Type

' -------------------------------------------------------------------------
' Real native declarations, not source names or debugger-looking text
' -------------------------------------------------------------------------

Private Function DebuggerPolicyIntegerResult(ByVal ProcedureId As LongInt) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", LTrim(Str(ProcedureId)), "value")
    Return (Schema27Number(TypeRow, 5) = 0 AndAlso Schema27Number(TypeRow, 6) = 0 AndAlso _
        Schema27Number(TypeRow, 9) = 4 AndAlso _
        Schema20Choice(Schema27Value(TypeRow, 4), "|long|integer|") <> 0)
End Function

Private Function DebuggerPolicyApi(ByVal ProcedureId As LongInt, ByRef Index As DebuggerPolicyIndex) As String
    Dim As String Identity = LTrim(Str(ProcedureId))
    Dim As LongInt SymbolRow = Schema27Find("T", Identity), ProcedureRow = Schema27Find("F", Identity)
    If SymbolRow = 0 OrElse ProcedureRow = 0 OrElse Index.Bodies(SymbolRow) Then Return ""
    If Schema27Value(SymbolRow, 3) <> "procedure" OrElse Schema27Number(ProcedureRow, 6) <> 0 OrElse _
       Schema27Find("G", Identity, "-1") > 0 Then Return ""
    Dim As String AliasText = Schema27Value(SymbolRow, 15)
    Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", Identity, "procedure-linkage"), 4)
    Dim As String Convention = Schema27Value(ProcedureRow, 3)
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(SymbolRow).ModuleOrdinal)))
    Dim As String TargetText = Schema27Value(TargetRow, 2)
    Dim As LongInt Count = Schema27Number(ProcedureRow, 4)
    Select Case AliasText
    Case "DebugBreak", "DebugBreakProcess"
        If TargetText <> "win32" AndAlso TargetText <> "win64" Then Return ""
        If Schema20Choice(Linkage, "|basic|c|windows|windows-ms|") = 0 Then Return ""
        ' Win32 WINAPI owns stack cleanup. On Win64 the compiler's CDECL and
        ' STDCALL declarations share the register ABI; neither implies Win32.
        If Convention <> "stdcall" Then
            If TargetText <> "win64" OrElse Convention <> "cdecl" Then Return ""
        End If
        If AliasText = "DebugBreak" Then
            If Schema27Value(ProcedureRow, 2) <> "sub" OrElse Count <> 0 Then Return ""
        Else
            If Schema27Value(ProcedureRow, 2) <> "function" OrElse Count <> 1 OrElse _
               DebuggerPolicyIntegerResult(ProcedureId) = 0 Then Return ""
            Dim As LongInt FormalRow = Schema27Find("G", Identity, "0")
            Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
            If Schema27Value(FormalRow, 4) <> "byval" OrElse Schema27Value(TypeRow, 4) <> "any" OrElse _
               Schema27Number(TypeRow, 5) <> 0 OrElse Schema27Number(TypeRow, 6) <> 1 Then Return ""
        End If
    Case "raise"
        ' SIGTRAP is 5 on Linux, independent of the Windows analysis host.
        ' Other operating systems need their own measured signal contract.
        If TargetText <> "linux" AndAlso Left(TargetText, 6) <> "linux-" Then Return ""
        If Convention <> "cdecl" OrElse (Linkage <> "c" AndAlso Linkage <> "basic") Then Return ""
        If Schema27Value(ProcedureRow, 2) <> "function" OrElse Count <> 1 OrElse _
           DebuggerPolicyIntegerResult(ProcedureId) = 0 OrElse SemanticCallFormal(ProcedureId, 0, "int") = 0 Then Return ""
    Case Else: Return ""
    End Select
    Return AliasText
End Function

' -------------------------------------------------------------------------
' Single-definition local aliases, with native dominance and no address escape
' -------------------------------------------------------------------------

Private Function DebuggerPolicyIndexBuild(ByRef Index As DebuggerPolicyIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticCallIndexBuild(Index.Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Index.Flow, WorkLeft, FailureText) = 0 Then Return 0
    ReDim Index.Bodies(0 To Schema27RowCount)
    ReDim Index.Writers(0 To Schema27RowCount)
    ReDim Index.UnsafeVariables(0 To Schema27RowCount)
    ReDim Index.Parents(0 To Index.Calls.NodeCount)
    ReDim Index.Phases(0 To Index.Calls.NodeCount)
    ReDim Index.Blocks(0 To Index.Calls.NodeCount)
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Index.Bodies(Schema27Find("T", Schema27Value(RowIndex, 1))) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Index.Flow.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt RootSlot = Index.Calls.RowToNode(Schema27Find("N", LTrim(Str(Index.Flow.Nodes(Slot).RootIdentity))))
        If RootSlot = 0 Then Continue For
        If Index.Phases(RootSlot) Then FailureText = "debugger alias has duplicate native roots": Return 0
        Index.Phases(RootSlot) = Index.Flow.Nodes(Slot).PhaseRow
        Index.Blocks(RootSlot) = Index.Flow.Nodes(Slot).Ordinal + 1
    Next Slot
    For Slot As LongInt = 1 To Index.Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        RowIndex = Index.Calls.Nodes(Slot).RowIndex
        Dim As LongInt LeftSlot = Index.Calls.Nodes(Slot).LeftSlot, RightSlot = Index.Calls.Nodes(Slot).RightSlot
        If LeftSlot > 0 Then
            Index.Parents(LeftSlot) = Slot: Index.Phases(LeftSlot) = Index.Phases(Slot): Index.Blocks(LeftSlot) = Index.Blocks(Slot)
        End If
        If RightSlot > 0 Then
            Index.Parents(RightSlot) = Slot: Index.Phases(RightSlot) = Index.Phases(Slot): Index.Blocks(RightSlot) = Index.Blocks(Slot)
        End If
        If Schema27Number(RowIndex, 4) <> 2 OrElse LeftSlot = 0 Then Continue For
        Dim As LongInt LeftRow = Index.Calls.Nodes(LeftSlot).RowIndex
        If Schema27Number(LeftRow, 4) <> 17 OrElse Schema27Property(Schema27Value(LeftRow, 1), "byte-offset") <> "0" Then Continue For
        Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(LeftRow, 9))
        If SymbolRow = 0 Then Continue For
        If Index.Writers(SymbolRow) = 0 Then
            Index.Writers(SymbolRow) = Slot
        Else
            Index.Writers(SymbolRow) = -1
        End If
    Next Slot
    ' A pointer is immutable only if every use is a plain value load or its
    ' one scalar assignment. Address taking, BYREF, field access and opaque
    ' operations cannot inherit this proof. Static/shared storage is excluded
    ' later, so a called procedure cannot mutate a nonescaped local variable.
    For Slot As LongInt = 1 To Index.Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        RowIndex = Index.Calls.Nodes(Slot).RowIndex
        If Schema27Number(RowIndex, 4) <> 17 Then Continue For
        Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(RowIndex, 9))
        If SymbolRow = 0 OrElse Index.Writers(SymbolRow) <= 0 Then Continue For
        Dim As LongInt ParentSlot = Index.Parents(Slot)
        Dim As LongInt ParentRow = Index.Calls.Nodes(ParentSlot).RowIndex
        Dim As LongInt ParentClass = Schema27Number(ParentRow, 4)
        Dim As Integer SafeUse
        If ParentClass = 9 AndAlso Index.Calls.Nodes(ParentSlot).LeftSlot = Slot AndAlso _
           Schema27Property(Schema27Value(ParentRow, 1), "call-kind") = "indirect" Then SafeUse = -1
        If ParentClass = 2 Then
            If Index.Calls.Nodes(ParentSlot).LeftSlot = Slot AndAlso Index.Writers(SymbolRow) = ParentSlot Then SafeUse = -1
            If Index.Calls.Nodes(ParentSlot).RightSlot = Slot Then SafeUse = -1
        End If
        If SafeUse = 0 OrElse Schema27Property(Schema27Value(RowIndex, 1), "byte-offset") <> "0" Then _
            Index.UnsafeVariables(SymbolRow) = 1
    Next Slot
    Return -1
End Function

Private Function DebuggerPolicyResolve(ByRef Index As DebuggerPolicyIndex, ByVal OperandSlot As LongInt, _
    ByVal UseSlot As LongInt, ByRef Graph As SemanticFlowGraph, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    For Depth As Integer = 1 To DEBUGGER_POLICY_ALIAS_LIMIT
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If OperandSlot < 1 Then Return 0
        Dim As LongInt RowIndex = Index.Calls.Nodes(OperandSlot).RowIndex
        Dim As LongInt ClassId = Schema27Number(RowIndex, 4)
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 9)
        If ClassId = 23 Then
            ' Native OFFSET of the selected procedure, not a numeric cast or
            ' an unrelated symbol whose spelling resembles a debugger API.
            If Schema27Property(Schema27Value(RowIndex, 1), "byte-offset") = "0" AndAlso _
               Len(DebuggerPolicyApi(SymbolId, Index)) > 0 Then Return SymbolId
            Return 0
        End If
        If ClassId <> 17 Then Return 0
        Dim As String Identity = LTrim(Str(SymbolId))
        Dim As LongInt SymbolRow = Schema27Find("T", Identity)
        Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Identity, "value")
        If Schema27Value(SymbolRow, 3) <> "variable" OrElse Schema27Value(SymbolRow, 17) <> "local" OrElse _
           Schema27Value(TypeRow, 4) <> "function" OrElse Schema27Number(TypeRow, 6) <> 1 OrElse _
           Index.UnsafeVariables(SymbolRow) Then Return 0
        Dim As LongInt WriterSlot = Index.Writers(SymbolRow)
        If WriterSlot < 1 OrElse Index.Phases(WriterSlot) = 0 OrElse Index.Phases(UseSlot) <> Index.Phases(WriterSlot) Then Return 0
        Dim As LongInt PhaseId = Schema27Number(Index.Phases(WriterSlot), 1)
        If Graph.PhaseIdentity <> PhaseId Then
            If SemanticFlowGraphBuild(Index.Flow, PhaseId, Graph, WorkLeft, FailureText) = 0 Then Return 0
        End If
        If Graph.HasUnknown OrElse Index.Blocks(WriterSlot) = Index.Blocks(UseSlot) Then Return 0
        If SemanticFlowDominates(Graph, Index.Blocks(WriterSlot), Index.Blocks(UseSlot), WorkLeft) <> 1 Then Return 0
        UseSlot = WriterSlot: OperandSlot = Index.Calls.Nodes(WriterSlot).RightSlot
    Next Depth
    ' Cyclic aliases are unknown, not evidence of an API selection.
    Return 0
End Function

' -------------------------------------------------------------------------
' Original physical invocation and atomic opt-in publication
' -------------------------------------------------------------------------

Private Function DebuggerPolicyLocation(ByRef Index As DebuggerPolicyIndex, ByVal Slot As LongInt, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt CallRow = Index.Calls.Nodes(Slot).RowIndex
    Dim As String CallText = Schema27Value(CallRow, 1)
    Dim As LongInt RowIndex = Schema27First("H"), BindingLocation
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 2) = CallText AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt Candidate = Schema27Find("LOC", "binding", Schema27Value(RowIndex, 4), "range")
            If Schema27Value(Candidate, 11) = "mapped" Then
                If BindingLocation > 0 AndAlso BindingLocation <> Candidate Then
                    FailureText = "debugger call has conflicting source bindings": Return 0
                End If
                BindingLocation = Candidate
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingLocation > 0 Then LocationRow = BindingLocation: Return -1
    If Index.Calls.Nodes(Slot).LeftSlot = 0 AndAlso _
       Schema27Find("K", "node", CallText, "source-call-macro-reference") = 0 Then
        FailureText = "debugger API call lacks its original source reference": Return 0
    End If
    Dim As Integer Generated
    Return DefaultCallLocation(Index.Calls, Slot, LocationRow, Generated, WorkLeft, FailureText)
End Function

Sub RunDebuggerPolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-DBG-001", "debugger") = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: debugger policy requires complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 4) = {"procedure-linkage", "selected-call-argument-inputs", _
        "parsed-expression-origins", "source-call-bindings", "source-call-macro-references"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(FeatureIndex)) = 0 Then
                RecordAnalysisFailure "fb-linter: debugger policy requires " + Features(FeatureIndex) + " for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = DEBUGGER_POLICY_WORK_LIMIT, ByteCount
    Dim As DebuggerPolicyIndex Index
    If DebuggerPolicyIndexBuild(Index, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "debugger index work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As DefaultCallFinding Pending()
    ReDim Pending(0 To 31)
    DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As SemanticFlowGraph Graph
    For Slot As LongInt = 1 To Index.Calls.NodeCount
        If Len(FailureText) Then Exit For
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
        Dim As LongInt CallRow = Index.Calls.Nodes(Slot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As LongInt ProcedureId, OperandSlot = Index.Calls.Nodes(Slot).LeftSlot
        Dim As String CallKind = Schema27Property(Schema27Value(CallRow, 1), "call-kind")
        If OperandSlot = 0 AndAlso CallKind = "direct" Then
            ProcedureId = Schema27Number(CallRow, 9)
        ElseIf OperandSlot > 0 AndAlso CallKind = "indirect" Then
            ProcedureId = DebuggerPolicyResolve(Index, OperandSlot, Slot, Graph, WorkLeft, FailureText)
        End If
        Dim As String AliasText = DebuggerPolicyApi(ProcedureId, Index)
        If Len(AliasText) = 0 Then Continue For
        If AliasText = "raise" Then
            Dim As LongInt ArgumentSlot
            Dim As SemanticExpressionFact Fact
            If SemanticCallArgument(Index.Calls, Slot, 0, ArgumentSlot, Fact, WorkLeft, FailureText) = 0 Then Exit For
            If Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 OrElse _
               (Fact.ValueKind <> "signed" AndAlso Fact.ValueKind <> "unsigned") OrElse Fact.ValueText <> "5" Then Continue For
        End If
        If PendingCount >= DEBUGGER_POLICY_SITE_LIMIT Then FailureText = "debugger finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            If DebuggerPolicyLocation(Index, Slot, .LocationRow, WorkLeft, FailureText) = 0 Then Exit For
            Dim As String Anchor
            If UnusedRoundingLocation(.LocationRow, .Site, Anchor, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            .MessageText = "Debugger invocation through " + AliasText + _
                "; review before release. Explicit rule selection is the policy, not proof that debugging was accidental. No automatic removal."
        End With
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "debugger policy work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-DBG-001"
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: debugger publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText, "debugger"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_debugger_policy.bi
