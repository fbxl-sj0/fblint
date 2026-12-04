' Project: fb-linter inherited method policy
' File: fb_linter_parent_delegation.bi
' Purpose: Review methods whose complete body only forwards to their parent.
' Responsibilities: Source body coverage, actual calls, lifetime barriers and sites.
' This file intentionally does NOT remove exported symbols or change vtables.
#Ifndef FB_LINTER_PARENT_DELEGATION_BI
#Define FB_LINTER_PARENT_DELEGATION_BI
#Include Once "fb_linter_parent_delegation_inputs.bi"

' -------------------------------------------------------------------------
' One original statement and a matching forwarded result
' -------------------------------------------------------------------------

Private Function ParentDelegationResult(ByVal ProcedureId As LongInt, ByVal TargetId As LongInt, _
    ByVal StatementRow As LongInt, ByVal CallSlot As LongInt, ByRef Calls As SemanticCallIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String ProcedureKey = LTrim(Str(ProcedureId))
    Dim As LongInt CountRow = Schema27Find("K", "symbol", ProcedureKey, "function-result-input-count")
    If CountRow = 0 Then FailureText = "parent delegation result coverage is unavailable": Return 0
    If ContractSymbols(ProcedureId).ProcedureKind = "sub" Then Return Schema27Number(CountRow, 4) = 0
    If Schema27Number(CountRow, 4) <> 1 Then Return 0
    Dim As LongInt InputRow = Schema27Find("K", "symbol", ProcedureKey, _
        "function-result-input:" + Schema27Value(StatementRow, 1))
    If InputRow = 0 Then FailureText = "parent delegation original result input is unavailable": Return 0
    Dim As String Payload = Schema27Value(InputRow, 4)
    Dim As SemanticExpressionFact Fact, Original
    If SemanticExpressionRead(ValLng(FblintTsvField(Payload, 2)), Fact) = 0 OrElse _
       SemanticExpressionUngroup(Fact, Original, WorkLeft) = 0 Then
        FailureText = "parent delegation original result expression is unavailable": Return 0
    End If
    If Original.OperatorRow > 0 Then Return 0
    If ContractSymbols(ProcedureId).ReturnByRef = 0 Then
        Return Original.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
            EnumCanonicalSymbolId(Original.SymbolId) = TargetId
    End If
    If Original.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF Then Return 0
    ' FBC's original ByRef call result is an implicit DEREF with no separate
    ' source CALL observation. The actual result-address assignment must use
    ' the selected call directly; a field, offset or computed pointer cannot
    ' acquire forwarding status from that source range alone.
    Dim As LongInt CallId = Schema27Number(Calls.Nodes(CallSlot).RowIndex, 1)
    Dim As LongInt ParentId = ContractNodes(CallId).ParentId
    If ParentId < 1 OrElse ContractNodes(ParentId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
       ContractNodes(ParentId).RightId <> CallId Then Return 0
    Dim As LongInt LeftId = ContractNodes(ParentId).LeftId
    If LeftId < 1 OrElse ContractNodes(LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt ResultId = ContractNodes(LeftId).SymbolId
    Return ResultId > 0 AndAlso (ContractSymbols(ResultId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT) <> 0
End Function

' -------------------------------------------------------------------------
' Complete source and native body indexes; all state belongs to this root
' -------------------------------------------------------------------------

Sub RunParentDelegationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-METH-008", "method") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: parent delegation requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 10) = {"formal-passing-modes", "formal-default-inputs", "function-result-inputs", _
        "selected-call-argument-inputs", "bound-expression-symbols", "lowered-ast", "statement-opening-tokens", _
        "statement-control-operations", "procedure-abi-policy-inputs", "macro-reference-origins", "selected-nonfield-member-roles"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: parent delegation requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt Bound = UBound(ContractSymbols), WorkLeft = PARENT_DELEGATION_WORK_LIMIT, ByteCount
    ' Include the shared call projection's row/node scratch as well as this
    ' pass's symbol indexes. Refuse before those independent arrays allocate.
    If Bound > PARENT_DELEGATION_MEMORY_LIMIT \ 80 OrElse _
       Schema27RowCount > (PARENT_DELEGATION_MEMORY_LIMIT - Bound * 80) \ 96 Then
        RecordAnalysisFailure "fb-linter: parent delegation indexes exceed their storage limit for " + RootPath: Exit Sub
    End If
    Dim As String FailureText, Keywords(), SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As ParameterApiIndex Context
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 OrElse _
       UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 OrElse EmptyBodyKeywordNames(Keywords()) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "parent delegation statement keywords are unavailable"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As AbiPolicyInput Headers()
    Dim As LongInt HeaderCount, HeaderSlots()
    Dim As UByte Blocked(), BodyCounts(), EndCounts(), ForeignHeaders()
    Dim As Long BodyRows(), CallSlots(), Targets()
    ReDim HeaderSlots(0 To Bound): ReDim Blocked(0 To Bound)
    ReDim BodyCounts(0 To Bound): ReDim EndCounts(0 To Bound)
    ReDim ForeignHeaders(0 To Bound)
    ReDim BodyRows(0 To Bound): ReDim CallSlots(0 To Bound): ReDim Targets(0 To Bound)
    If IndexAbiPolicyInputs(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: parent delegation headers are incomplete for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Headers(Slot)
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(.Header.SymbolRow, 1))
            If .Header.HasAlias OrElse .Header.HasLibrary OrElse .HasWrittenConvention Then
                Blocked(ProcedureId) = 1: ForeignHeaders(ProcedureId) = 1
            End If
            If .Header.RoleText = "definition" Then HeaderSlots(ProcedureId) = Slot
        End With
    Next Slot
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 4))
        If ProcedureId > 0 AndAlso ParentDelegationMethod(ProcedureId) Then
            Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
            If EndRow = 0 Then FailureText = "parent delegation statement closure is unavailable": Exit Do
            Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
            If EmptyBodyKeyword(RowIndex, Keywords()) = "END" AndAlso Schema27Value(EndRow, 2) = "compound" AndAlso _
               Schema27Value(BlockRow, 5) = "procedure" Then
                If EndCounts(ProcedureId) < 2 Then EndCounts(ProcedureId) += 1
            Else
                If BodyCounts(ProcedureId) < 2 Then BodyCounts(ProcedureId) += 1
                BodyRows(ProcedureId) = CLng(RowIndex)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ProcedureId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractSymbols(ProcedureId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
               (.ReturnByRef <> 0) <> ((.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_RETURNBYREF) <> 0) Then
                FailureText = "parent delegation result mode disagrees with procedure attributes": Exit For
            End If
        End With
        If ParentDelegationMethod(ProcedureId) = 0 Then Blocked(ProcedureId) = 1: Continue For
        With ContractSymbols(ProcedureId)
            If .BodyStartLine < 1 OrElse BodyCounts(ProcedureId) <> 1 OrElse EndCounts(ProcedureId) <> 1 OrElse _
               ContractSymbols(.OwnerId).BaseTypeId = 0 OrElse HeaderSlots(ProcedureId) = 0 Then Blocked(ProcedureId) = 1
        End With
    Next ProcedureId
    Dim As Long LookupTypes(), SelectionTargets()
    Dim As UByte SelectionCounts()
    If Len(FailureText) = 0 AndAlso ParentDelegationSelections(BodyRows(), LookupTypes(), SelectionTargets(), _
        SelectionCounts(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SemanticCallIndex Calls
    If Len(FailureText) = 0 AndAlso SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte ActiveNodes()
    ReDim ActiveNodes(0 To UBound(ContractNodes))
    RowIndex = Schema27First("NP")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
            Dim As LongInt PhaseRow = Schema27Find("PH", Schema27Value(RowIndex, 2))
            Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(PhaseRow, 2))
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
               ContractNodes(NodeId).OwnerId <> ProcedureId Then
                FailureText = "parent delegation native phase ownership disagrees": Exit Do
            End If
            ActiveNodes(NodeId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex, NodeId = Schema27Number(NodeRow, 1)
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt ProcedureId = ContractNodes(NodeId).OwnerId
        If ProcedureId < 1 OrElse ProcedureId > Bound OrElse Blocked(ProcedureId) Then Continue For
        If ActiveNodes(NodeId) = 0 Then
            If Len(Schema27Value(NodeRow, 12)) Then FailureText = "parent delegation native call phase is unavailable": Exit For
            Continue For
        End If
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        Dim As LongInt TargetId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
        If ContractNodes(NodeId).CallKind <> "direct" OrElse Calls.Nodes(Slot).LeftSlot > 0 OrElse _
           StatementRow <> BodyRows(ProcedureId) OrElse TargetId < 1 Then Blocked(ProcedureId) = 1: Continue For
        If ForeignHeaders(TargetId) Then Blocked(ProcedureId) = 1: Continue For
        ' The selected method can belong to a grandparent. The compiler's
        ' lookup receiver must still be the immediate parent of this type.
        ' This preserves deliberate casts that bypass a nearer implementation.
        If SelectionCounts(ProcedureId) <> 1 OrElse SelectionTargets(ProcedureId) <> TargetId OrElse _
           LookupTypes(ProcedureId) <> ContractSymbols(ContractSymbols(ProcedureId).OwnerId).BaseTypeId Then
            Blocked(ProcedureId) = 1: Continue For
        End If
        If Schema27Value(Schema27Find("K", "node", LTrim(Str(NodeId)), "copyback-count"), 4) <> "0" Then
            Blocked(ProcedureId) = 1: Continue For
        End If
        Dim As Integer SameSignature = ParentDelegationSignature(ProcedureId, TargetId, Context, WorkLeft, FailureText)
        If TraceEnabled() Then TraceLog "parent delegation call owner=" + LTrim(Str(ProcedureId)) + _
            " target=" + LTrim(Str(TargetId)) + " signature=" + LTrim(Str(SameSignature))
        If SameSignature = 0 OrElse ParentDelegationArguments(ProcedureId, Slot, Calls, Context, WorkLeft, FailureText) = 0 Then
            Blocked(ProcedureId) = 1: Continue For
        End If
        If Targets(ProcedureId) > 0 AndAlso Targets(ProcedureId) <> TargetId Then Blocked(ProcedureId) = 1: Continue For
        Targets(ProcedureId) = CLng(TargetId): CallSlots(ProcedureId) = CLng(Slot)
    Next Slot
    If WorkLeft < 0 Then FailureText = "parent delegation index budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For ProcedureId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Blocked(ProcedureId) OrElse CallSlots(ProcedureId) = 0 Then Continue For
        If ParentDelegationResult(ProcedureId, Targets(ProcedureId), BodyRows(ProcedureId), CallSlots(ProcedureId), _
            Calls, WorkLeft, FailureText) = 0 Then Continue For
        If PendingCount >= PARENT_DELEGATION_SITE_LIMIT Then FailureText = "parent delegation finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        If SingleUseDefinitionSite(Headers(HeaderSlots(ProcedureId)).Header, ProcedureId, _
            Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
        PendingCount += 1
    Next ProcedureId
    If WorkLeft < 0 Then FailureText = "parent delegation analysis budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-METH-008"
    Dim As String MessageText = "Method only forwards its unchanged receiver, arguments and result to the matching inherited implementation. " + _
        "Review whether the wrapper is needed for ABI, visibility or method identity; no automatic removal."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: parent delegation publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "method"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_parent_delegation.bi
