' Project: fb-linter
' File: fb_linter_indirect_call_rules.bi
' Purpose: Find unsafe calls through compiler-confirmed procedure pointers.
' Responsibilities: Indirect-call targets, pointer value flow and exact sites.
' This file intentionally does NOT infer aggregate aliases, mutable ByRef
' targets, interprocedural pointer values or compatibility from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INDIRECT_CALL_RULES_BI
#Define FB_LINTER_INDIRECT_CALL_RULES_BI

' These bits describe distinct paths. Unknown pointer input is the union of
' null and non-null, while uninitialized remains separate because a comparison
' cannot make an indeterminate stored value safe to call.
Const INDIRECT_CALL_UNINITIALIZED As UByte = 1
Const INDIRECT_CALL_NULL As UByte = 2
Const INDIRECT_CALL_NONNULL As UByte = 4
Const INDIRECT_CALL_UNKNOWN As UByte = INDIRECT_CALL_NULL Or INDIRECT_CALL_NONNULL
Const INDIRECT_CALL_OPAQUE As UByte = 8
Const INDIRECT_CALL_INVALID_ACCESS As UByte = &HFF

' Arity provenance is evaluated separately for each call because two calls
' through one variable may provide different numbers of arguments. These
' states still retain nullness so a guard cannot make a bad target reachable
' on a path where the pointer was proved null.
Const INDIRECT_CALL_ARITY_NULL As UByte = 1
Const INDIRECT_CALL_ARITY_SAFE As UByte = 2
Const INDIRECT_CALL_ARITY_SHORT As UByte = 4
Const INDIRECT_CALL_ARITY_OPAQUE As UByte = 8
Const INDIRECT_CALL_FINDING_ARITY As UByte = 16

Const INDIRECT_CALL_ACCESS_READ As UByte = 1
Const INDIRECT_CALL_ACCESS_WRITE As UByte = 2
Const INDIRECT_CALL_ACCESS_CALLEE As UByte = 3
Const INDIRECT_CALL_STATUS_DONTINIT As LongInt = &H800

Type IndirectCallFinding
    Path As String
    LineNumber As Integer
    ColumnNumber As Integer
    State As UByte
End Type

Type IndirectCallContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    CallTargets(Any) As LongInt
    CallBindings(Any) As LongInt
    CallMacroInvocations(Any) As LongInt
    TargetCalls(Any) As LongInt
    NodeBindings(Any) As LongInt
    BindingRows(Any) As LongInt
    BindingSymbols(Any) As LongInt
    BindingRoles(Any) As UByte
    BindingNodes(Any) As LongInt
    Candidates(Any) As UByte
    UnsafeSymbols(Any) As UByte
    InitialStates(Any) As UByte
    SymbolPhases(Any) As LongInt
    Findings(Any) As UByte
    ArityFindings(Any) As UByte
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
End Type

Declare Function IndirectCallEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As IndirectCallContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UByte
Declare Function IndirectCallExpressionState(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef Context As IndirectCallContext, _
    ByRef State As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
Declare Function IndirectCallArityEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal SelectedCallId As LongInt, _
    ByVal ArgumentCount As LongInt, ByVal Incoming As UByte, _
    ByRef Context As IndirectCallContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UByte
Declare Function IndirectCallArityExpressionState(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal ArgumentCount As LongInt, _
    ByRef Context As IndirectCallContext, ByRef State As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer

' -------------------------------------------------------------------------
' Candidate and model contracts
' -------------------------------------------------------------------------

Function IndirectCallAccessCode(ByRef RoleText As String) As UByte
    Select Case RoleText
    Case "read": Return INDIRECT_CALL_ACCESS_READ
    Case "write": Return INDIRECT_CALL_ACCESS_WRITE
    Case "callee": Return INDIRECT_CALL_ACCESS_CALLEE
    End Select
    Return INDIRECT_CALL_INVALID_ACCESS
End Function

Function IndirectCallProcedurePointer(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse .ElementBytes < 1 OrElse _
           (.DataTypeId And &H1E0) <> &H20 OrElse _
           .SubTypeId < 1 OrElse .SubTypeId > UBound(ContractSymbols) OrElse _
           ContractSymbols(.SubTypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return 0
        Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And RejectedAttributes) <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        Dim As LongInt SignatureRow = Schema27Find("F", LTrim(Str(.SubTypeId)))
        If SignatureRow = 0 OrElse Schema27Value(SignatureRow, 2) <> "procedure-pointer" Then Return 0
    End With
    Return -1
End Function

Function IndirectCallInitialState(ByVal SymbolId As LongInt) As UByte
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    If (ContractSymbols(SymbolId).Attributes And _
       FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) <> 0 Then Return INDIRECT_CALL_UNKNOWN
    If (ContractSymbols(SymbolId).StatusFlags And _
       INDIRECT_CALL_STATUS_DONTINIT) <> 0 Then Return INDIRECT_CALL_UNINITIALIZED
    ' FreeBASIC zero-initializes an ordinary local procedure pointer before
    ' the source body. Some backends keep that pre-load fill outside the CFG
    ' block sequence, so the compiler's DONTINIT status is the stable contract.
    Return INDIRECT_CALL_NULL
End Function

Function IndirectCallCapabilities(ByRef RootPath As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, _
           "symbol-identities"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "lowered-ast"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "source-call-bindings"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: indirect-call target facts are unavailable for " + RootPath
            Return 0
        End If
        Dim As String LinkText = Schema27Value(Schema27Find("CAP", _
            ModuleText, "expression-node-links"), 3)
        Dim As String AccessText = Schema27Value(Schema27Find("CAP", _
            ModuleText, "source-access-roles"), 3)
        If Schema20Choice(LinkText, "|partial|available|") = 0 OrElse _
           Schema20Choice(AccessText, "|partial|available|") = 0 OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "sequence-tail-branch-contracts"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: indirect-call flow facts are unavailable for " + RootPath
            Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Exact call targets and source ownership
' -------------------------------------------------------------------------

Function IndirectCallIndexBindings(ByRef Context As IndirectCallContext, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt BindingCount = Schema27Count("B")
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then Return 0
    ReDim Context.BindingRows(0 To BindingCount)
    ReDim Context.BindingSymbols(0 To BindingCount)
    ReDim Context.BindingRoles(0 To BindingCount)
    ReDim Context.BindingNodes(0 To BindingCount)
    ReDim Context.NodeBindings(0 To UBound(ContractNodes))

    Dim As LongInt RowIndex = Schema27First("B"), BindingId
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 OrElse BindingId > BindingCount Then Return 0
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId < 0 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        Context.BindingRows(BindingId) = RowIndex
        Context.BindingSymbols(BindingId) = SymbolId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then Return 0
        Dim As UByte RoleCode = IndirectCallAccessCode(Schema27Value(RowIndex, 2))
        If Context.BindingRoles(BindingId) = 0 Then
            Context.BindingRoles(BindingId) = RoleCode
        ElseIf Context.BindingRoles(BindingId) <> RoleCode Then
            Context.BindingRoles(BindingId) = INDIRECT_CALL_INVALID_ACCESS
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               BindingId < 1 OrElse BindingId > BindingCount OrElse _
               Context.NodeBindings(NodeId) <> 0 Then Return 0
            Context.NodeBindings(NodeId) = BindingId
            If Context.BindingNodes(BindingId) = 0 Then
                Context.BindingNodes(BindingId) = NodeId
            ElseIf Context.BindingNodes(BindingId) <> NodeId Then
                ' One source use can legitimately lower to several reads, as
                ' DELETE does. Candidate procedure-pointer uses require one
                ' exact node and are rejected later if this marker remains.
                Context.BindingNodes(BindingId) = -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function IndirectCallMacroInvocation(ByVal TargetId As LongInt, _
    ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(TargetId)))
    Dim As LongInt StatementId = Schema27Number(OwnerRow, 3)
    If StatementId < 1 Then Return 0
    Dim As LongInt RowIndex = Schema27First("MR"), InvocationId
    Dim As Integer StartCount, EndCount
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "statement" AndAlso _
           Schema27Number(RowIndex, 2) = StatementId Then
            Dim As LongInt CandidateId = Schema27Number(RowIndex, 3)
            If CandidateId < 1 OrElse _
               (InvocationId <> 0 AndAlso InvocationId <> CandidateId) Then Return 0
            InvocationId = CandidateId
            If Schema27Value(RowIndex, 4) = "start" Then StartCount += 1
            If Schema27Value(RowIndex, 4) = "end" Then EndCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If InvocationId = 0 OrElse StartCount <> 1 OrElse EndCount <> 1 OrElse _
       Schema27Find("MI", LTrim(Str(InvocationId))) = 0 Then Return 0

    Dim As Integer SymbolReferenceCount
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ' Optional type-hint and access observations can describe the same
        ' macro use. Only the generic reference receipt counts a source use;
        ' two distinct reference receipts still reject ambiguous ownership.
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Number(RowIndex, 2) = SymbolId AndAlso _
           Schema27Number(RowIndex, 3) = InvocationId AndAlso _
           Left(Schema27Value(RowIndex, 4), Len("reference-")) = "reference-" Then SymbolReferenceCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If SymbolReferenceCount <> 1 Then Return 0

    ' Replacement invocations have no independent physical name. Walk their
    ' compiler-owned parent chain to the root invocation that the programmer
    ' wrote, rejecting cycles or broken chains instead of guessing a location.
    Dim As LongInt ReportInvocationId = InvocationId
    Dim As Integer Depth
    Do
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        Dim As LongInt InvocationRow = Schema27Find("MI", _
            LTrim(Str(ReportInvocationId)))
        If InvocationRow = 0 Then Return 0
        Dim As LongInt ParentInvocationId = Schema27Number(InvocationRow, 2)
        If ParentInvocationId = 0 Then Exit Do
        If ParentInvocationId = ReportInvocationId Then Return 0
        ReportInvocationId = ParentInvocationId
    Loop
    Dim As LongInt RootInvocationRow = Schema27Find("MI", _
        LTrim(Str(ReportInvocationId)))
    Dim As String ModuleText = LTrim(Str(Schema27Rows(RootInvocationRow).ModuleOrdinal))
    If Schema27Value(Schema27Find("CAP", ModuleText, _
       "macro-reference-origins"), 3) <> "available" Then Return 0
    Dim As LongInt LocationRow = Schema27Find("LOC", "macro-attempt", _
        LTrim(Str(ReportInvocationId)), "name")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Return ReportInvocationId
End Function

Function IndirectCallIndexTargets(ByRef Context As IndirectCallContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.CallTargets(0 To UBound(ContractNodes))
    ReDim Context.CallBindings(0 To UBound(ContractNodes))
    ReDim Context.CallMacroInvocations(0 To UBound(ContractNodes))
    ReDim Context.TargetCalls(0 To UBound(ContractNodes))
    ReDim Context.Candidates(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeSymbols(0 To UBound(ContractSymbols))
    ReDim Context.InitialStates(0 To UBound(ContractSymbols))
    ReDim Context.SymbolPhases(0 To UBound(ContractSymbols))
    ReDim Context.Findings(0 To UBound(ContractNodes))
    ReDim Context.ArityFindings(0 To UBound(ContractNodes))

    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(CallId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               .CallKind <> "indirect" Then Continue For
            Dim As LongInt EdgeRow = Context.Heads(CallId)
            Dim As LongInt TargetId, TargetCount
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                If Schema27Value(EdgeRow, 4) = "call-target" Then
                    TargetCount += 1: TargetId = Schema27Number(EdgeRow, 2)
                End If
                EdgeRow = Context.NextEdges(EdgeRow)
            Loop
            If TargetCount <> 1 OrElse TargetId < 1 OrElse _
               TargetId > UBound(ContractNodes) Then Return 0
            If ContractNodes(TargetId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
            Dim As LongInt SymbolId = ContractNodes(TargetId).SymbolId
            If IndirectCallProcedurePointer(SymbolId) = 0 Then Continue For
            If .LeftId <> TargetId OrElse .SymbolId <> ContractSymbols(SymbolId).SubTypeId OrElse _
               ContractNodes(TargetId).DataTypeId <> ContractSymbols(SymbolId).DataTypeId OrElse _
               ContractNodes(TargetId).SubTypeId <> ContractSymbols(SymbolId).SubTypeId Then Return 0
            Dim As LongInt BindingId = Context.NodeBindings(TargetId)
            Dim As LongInt MacroInvocationId
            If BindingId > 0 Then
                If BindingId > UBound(Context.BindingRows) OrElse _
                   Context.BindingSymbols(BindingId) <> SymbolId OrElse _
                   Context.BindingRoles(BindingId) <> INDIRECT_CALL_ACCESS_CALLEE OrElse _
                   Context.BindingNodes(BindingId) <> TargetId OrElse _
                   Schema27Value(Context.BindingRows(BindingId), 2) <> "reference" Then Return 0
            Else
                MacroInvocationId = IndirectCallMacroInvocation(TargetId, SymbolId, WorkLeft)
                If MacroInvocationId = 0 Then Return 0
            End If
            If Context.TargetCalls(TargetId) <> 0 Then Return 0
            Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
            If PhaseRow = 0 OrElse PhaseRow <> MemorySemanticPhase(TargetId) OrElse _
               Schema27Number(PhaseRow, 4) <> 1 Then Return 0
            If Context.SymbolPhases(SymbolId) <> 0 AndAlso _
               Context.SymbolPhases(SymbolId) <> PhaseRow Then Return 0
            Context.CallTargets(CallId) = TargetId
            Context.CallBindings(CallId) = BindingId
            Context.CallMacroInvocations(CallId) = MacroInvocationId
            Context.TargetCalls(TargetId) = CallId
            Context.Candidates(SymbolId) = 1
            Context.InitialStates(SymbolId) = IndirectCallInitialState(SymbolId)
            Context.SymbolPhases(SymbolId) = PhaseRow
        End With
    Next CallId
    Return -1
End Function

' Missing callee ownership would hide a report and is therefore a model
' failure. Unsupported aliases instead reject that symbol so an unrelated,
' fully proved call in the same translation unit can still be checked.
Function IndirectCallValidateUses(ByRef Context As IndirectCallContext, _
    ByRef WorkLeft As LongInt) As Integer
    For BindingId As LongInt = 1 To UBound(Context.BindingRows)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
        If SymbolId < 1 OrElse Context.Candidates(SymbolId) = 0 OrElse _
           Schema27Value(Context.BindingRows(BindingId), 2) <> "reference" Then Continue For
        Dim As UByte RoleCode = Context.BindingRoles(BindingId)
        If RoleCode = INDIRECT_CALL_INVALID_ACCESS OrElse RoleCode = 0 Then
            Context.UnsafeSymbols(SymbolId) = 1: Continue For
        End If
        Dim As LongInt NodeId = Context.BindingNodes(BindingId)
        If RoleCode = INDIRECT_CALL_ACCESS_CALLEE Then
            If NodeId < 1 OrElse Context.TargetCalls(NodeId) = 0 Then Return 0
        ElseIf RoleCode = INDIRECT_CALL_ACCESS_WRITE Then
            If NodeId < 1 Then Context.UnsafeSymbols(SymbolId) = 1
        End If
        If NodeId > 0 AndAlso (ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
           ContractNodes(NodeId).SymbolId <> SymbolId) Then _
            Context.UnsafeSymbols(SymbolId) = 1
    Next BindingId

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            Dim As LongInt SymbolId = PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
            If SymbolId > 0 AndAlso Context.Candidates(SymbolId) AndAlso _
               PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then _
                Context.UnsafeSymbols(SymbolId) = 1
        ElseIf ContractNodes(NodeId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT Then
            Dim As LongInt SymbolId = PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
            If SymbolId > 0 AndAlso Context.Candidates(SymbolId) Then
                Dim As LongInt CallId = ContractNodes(NodeId).ParentId
                Do While CallId > 0 AndAlso _
                         ContractNodes(CallId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Return 0
                    CallId = ContractNodes(CallId).ParentId
                Loop
                If MemorySemanticByValue(NodeId, CallId, WorkLeft) = 0 Then _
                    Context.UnsafeSymbols(SymbolId) = 1
            End If
        End If
    Next NodeId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Procedure-address provenance and ABI arity
' -------------------------------------------------------------------------

Function IndirectCallAddressSignature(ByVal SignatureId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then Return 0
    If SignatureId < 1 OrElse SignatureId > UBound(ContractSymbols) OrElse _
       ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then _
        WorkLeft = -1: Return 0
    With ContractSymbols(SignatureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .ProcedureKind <> "procedure-pointer" Then WorkLeft = -1: Return 0
    End With
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then WorkLeft = -1: Return 0
        ' Instance methods carry a receiver through a distinct compiler ABI.
        ' CallAndMessage's method-receiver subcheck is handled separately;
        ' treating that hidden slot as an ordinary callback argument is wrong.
        If .ReceiverParameterId > 0 OrElse _
           (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0 Then Return 0
    End With
    If Schema27Find("F", LTrim(Str(SignatureId))) = 0 OrElse _
       Schema27Find("F", LTrim(Str(ProcedureId))) = 0 Then WorkLeft = -1: Return 0
    With ContractSymbols(SignatureId)
        If .CallingConvention <> ContractSymbols(ProcedureId).CallingConvention OrElse _
           .ExplicitCount <> ContractSymbols(ProcedureId).ExplicitCount OrElse _
           .ReturnByRef <> ContractSymbols(ProcedureId).ReturnByRef OrElse _
           .DataTypeId <> ContractSymbols(ProcedureId).DataTypeId OrElse _
           .SubTypeId <> ContractSymbols(ProcedureId).SubTypeId Then Return 0
    End With

    Dim As LongInt SignatureSlot = ContractSymbols(SignatureId).FirstParameter
    Dim As LongInt ProcedureSlot = ContractSymbols(ProcedureId).FirstParameter
    Dim As LongInt Seen
    Do While SignatureSlot > 0 OrElse ProcedureSlot > 0
        WorkLeft -= 1: Seen += 1
        If WorkLeft < 0 OrElse Seen > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
           SignatureSlot < 1 OrElse SignatureSlot > ContractParameterCount OrElse _
           ProcedureSlot < 1 OrElse ProcedureSlot > ContractParameterCount Then _
            WorkLeft = -1: Return 0
        Dim As LongInt SignatureIndex = SignatureSlot - 1
        Dim As LongInt ProcedureIndex = ProcedureSlot - 1
        With ContractParameters(SignatureIndex)
            If .Ordinal <> ContractParameters(ProcedureIndex).Ordinal OrElse _
               .ModeText <> ContractParameters(ProcedureIndex).ModeText OrElse _
               .OptionalFlag <> ContractParameters(ProcedureIndex).OptionalFlag OrElse _
               .DescriptorRank <> ContractParameters(ProcedureIndex).DescriptorRank Then Return 0
            Dim As LongInt SignatureParameter = .SymbolId
            Dim As LongInt ProcedureParameter = ContractParameters(ProcedureIndex).SymbolId
            If SignatureParameter < 1 OrElse SignatureParameter > UBound(ContractSymbols) OrElse _
               ProcedureParameter < 1 OrElse ProcedureParameter > UBound(ContractSymbols) Then _
                WorkLeft = -1: Return 0
            If ContractSymbols(SignatureParameter).DataTypeId <> _
               ContractSymbols(ProcedureParameter).DataTypeId OrElse _
               ContractSymbols(SignatureParameter).SubTypeId <> _
               ContractSymbols(ProcedureParameter).SubTypeId OrElse _
               ContractSymbols(SignatureParameter).ArrayRank <> _
               ContractSymbols(ProcedureParameter).ArrayRank Then Return 0
            SignatureSlot = .NextParameter
        End With
        ProcedureSlot = ContractParameters(ProcedureIndex).NextParameter
    Loop
    If Seen <> ContractSymbols(ProcedureId).ExplicitCount Then _
        WorkLeft = -1: Return 0
    Return -1
End Function

Function IndirectCallProcedureTarget(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef ProcedureId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    ProcedureId = 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    ' The stored value must first have the candidate's selected pointer type.
    ' Following a pointer-to-pointer conversion is safe for provenance; an
    ' integer bridge can truncate or manufacture an address and stays opaque.
    If ContractNodes(NodeId).DataTypeId <> ContractSymbols(SymbolId).DataTypeId OrElse _
       ContractNodes(NodeId).SubTypeId <> ContractSymbols(SymbolId).SubTypeId Then Return 0
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
             ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        Dim As LongInt ChildId = ContractNodes(NodeId).LeftId
        If ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then _
            WorkLeft = -1: Return 0
        If (ContractNodes(NodeId).DataTypeId And &H1E0) = 0 OrElse _
           (ContractNodes(ChildId).DataTypeId And &H1E0) = 0 Then Return 0
        NodeId = ChildId
    Loop
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_OFFSET AndAlso _
           .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Return 0
        If .SymbolId > 0 AndAlso .SymbolId <= UBound(ContractSymbols) AndAlso _
           ContractSymbols(.SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            ProcedureId = .SymbolId
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
               .LeftId > 0 AndAlso .LeftId <= UBound(ContractNodes) Then
            Dim As LongInt TargetSymbol = ContractNodes(.LeftId).SymbolId
            If TargetSymbol > 0 AndAlso TargetSymbol <= UBound(ContractSymbols) AndAlso _
               ContractSymbols(TargetSymbol).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then _
                ProcedureId = TargetSymbol
        End If
        If ProcedureId = 0 Then Return 0
        If IndirectCallAddressSignature(.SubTypeId, ProcedureId, WorkLeft) = 0 Then
            ProcedureId = 0: Return 0
        End If
    End With
    Return -1
End Function

Function IndirectCallFixedParameterCount(ByVal ProcedureId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return -1
    Dim As LongInt Count = ContractSymbols(ProcedureId).ExplicitCount
    Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter
    Dim As LongInt Seen
    Do While Slot > 0
        WorkLeft -= 1: Seen += 1
        If WorkLeft < 0 OrElse Seen > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
           Slot > ContractParameterCount Then WorkLeft = -1: Return -1
        Dim As LongInt ParameterIndex = Slot - 1
        If ContractParameters(ParameterIndex).Ordinal = Count - 1 AndAlso _
           ContractParameters(ParameterIndex).ModeText = "vararg" Then Count -= 1
        Slot = ContractParameters(ParameterIndex).NextParameter
    Loop
    If Seen <> ContractSymbols(ProcedureId).ExplicitCount OrElse Count < 0 Then _
        WorkLeft = -1: Return -1
    Return Count
End Function

' -------------------------------------------------------------------------
' Value transfer and branch refinement
' -------------------------------------------------------------------------

Function IndirectCallProcedureAddress(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_OFFSET AndAlso _
           .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Return 0
        If .DataTypeId <> ContractSymbols(SymbolId).DataTypeId OrElse _
           .SubTypeId <> ContractSymbols(SymbolId).SubTypeId Then Return 0
        If .SymbolId > 0 AndAlso .SymbolId <= UBound(ContractSymbols) AndAlso _
           ContractSymbols(.SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return -1
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
           .LeftId > 0 AndAlso .LeftId <= UBound(ContractNodes) Then
            Dim As LongInt TargetSymbol = ContractNodes(.LeftId).SymbolId
            If TargetSymbol > 0 AndAlso TargetSymbol <= UBound(ContractSymbols) AndAlso _
               ContractSymbols(TargetSymbol).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return -1
        End If
    End With
    Return 0
End Function

' Lowered IIf values use a compiler temporary and one assignment in each arm.
' Inspect those actual EV arms instead of treating the temporary name as an
' alias. Both arms must have a proved null/non-null value before this helper
' supplies a state; otherwise the caller keeps the assignment opaque.
Function IndirectCallExpressionState(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef Context As IndirectCallContext, _
    ByRef State As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer) As Integer
    State = 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then
        State = INDIRECT_CALL_NULL: Return -1
    End If
    Dim As LongInt ProcedureId
    If IndirectCallProcedureTarget(NodeId, SymbolId, ProcedureId, WorkLeft) Then
        State = INDIRECT_CALL_NONNULL: Return -1
    End If
    If WorkLeft < 0 Then Return 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If IndirectCallProcedureAddress(NodeId, SymbolId, WorkLeft) Then
        State = INDIRECT_CALL_NONNULL: Return -1
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return IndirectCallExpressionState(ContractNodes(NodeId).RightId, SymbolId, _
            Context, State, WorkLeft, Depth + 1)
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_IIF Then Return 0

    Dim As LongInt EdgeRow = Context.Heads(NodeId), TrueId, FalseId
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Select Case Schema27Value(EdgeRow, 4)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    If TrueId < 1 OrElse FalseId < 1 Then Return 0
    Dim As UByte TrueState, FalseState
    If IndirectCallExpressionState(TrueId, SymbolId, Context, TrueState, _
       WorkLeft, Depth + 1) = 0 OrElse _
       IndirectCallExpressionState(FalseId, SymbolId, Context, FalseState, _
       WorkLeft, Depth + 1) = 0 Then Return 0
    State = TrueState Or FalseState
    Return -1
End Function

Function IndirectCallEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As IndirectCallContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0: Return 0
    End If
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0: Return 0
    End If

    Dim As UByte State = Incoming
    Dim As UByte ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Dim As LongInt ChildId, ConditionId, TrueId, FalseId
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            ChildId = Schema27Number(EdgeRow, 2)
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = ChildId
            Case "true": TrueId = ChildId
            Case "false": FalseId = ChildId
            End Select
            EdgeRow = Context.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then WorkLeft = -1: Return 0
        State = IndirectCallEvaluate(ConditionId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = IndirectCallEvaluate(TrueId, SymbolId, TrueInput, _
            Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = IndirectCallEvaluate(FalseId, SymbolId, FalseInput, _
            Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = IndirectCallEvaluate(ChildId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop

    With ContractNodes(NodeId)
        If Context.CallTargets(NodeId) > 0 AndAlso _
           ContractNodes(Context.CallTargets(NodeId)).SymbolId = SymbolId Then
            If Publish Then Context.Findings(NodeId) Or= _
                State And (INDIRECT_CALL_UNINITIALIZED Or INDIRECT_CALL_NULL)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
            Dim As LongInt ValueId = .RightId
            Dim As UByte ValueState
            If PointerFlowVariable(ValueId, WorkLeft) = SymbolId Then
                ' A direct self-assignment does not change the stored value.
            ElseIf IndirectCallExpressionState(ValueId, SymbolId, Context, _
                   ValueState, WorkLeft) Then
                State = ValueState
            Else
                State = INDIRECT_CALL_OPAQUE
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If DestinationId > 0 AndAlso _
               ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
               PointerFlowVariable(ContractNodes(DestinationId).LeftId, WorkLeft) = SymbolId Then
                State = INDIRECT_CALL_OPAQUE
                Dim As ULongInt Bytes
                Dim As Integer NegativeValue
                If .IsZeroFill AndAlso .FillByte = 0 Then
                    If .MemoryBytes = ContractSymbols(SymbolId).ElementBytes Then
                        State = INDIRECT_CALL_NULL
                    ElseIf MemorySizeInteger(.RightId, Bytes, NegativeValue) AndAlso _
                           NegativeValue = 0 AndAlso _
                           Bytes = ContractSymbols(SymbolId).ElementBytes Then
                        State = INDIRECT_CALL_NULL
                    End If
                End If
            End If
        ElseIf MemoryRawOperation(NodeId) > 0 Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap( _
                MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            If DestinationId > 0 AndAlso _
               ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
               PointerFlowVariable(ContractNodes(DestinationId).LeftId, WorkLeft) = SymbolId Then
                State = INDIRECT_CALL_OPAQUE
                Dim As ULongInt Bytes
                Dim As Integer NegativeValue
                If MemoryRawOperation(NodeId) <= 2 AndAlso _
                   PointerFlowZero(MemorySizeArgument(NodeId, 1, WorkLeft), WorkLeft) AndAlso _
                   MemorySizeInteger(MemorySizeArgument(NodeId, 2, WorkLeft), Bytes, NegativeValue) AndAlso _
                   NegativeValue = 0 AndAlso Bytes = ContractSymbols(SymbolId).ElementBytes Then _
                    State = INDIRECT_CALL_NULL
            End If
        End If

        TrueStates = State: FalseStates = State
        Dim As Integer Guard = PointerFlowGuard(NodeId, SymbolId, WorkLeft)
        If Guard <> 0 Then
            Dim As UByte Indeterminate = State And INDIRECT_CALL_UNINITIALIZED
            Dim As UByte OpaqueState = State And INDIRECT_CALL_OPAQUE
            If Guard = 1 Then
                TrueStates = Indeterminate Or (State And INDIRECT_CALL_NULL) Or _
                    IIf(OpaqueState, INDIRECT_CALL_NULL, 0)
                FalseStates = Indeterminate Or (State And INDIRECT_CALL_NONNULL) Or _
                    IIf(OpaqueState, INDIRECT_CALL_NONNULL, 0)
            Else
                TrueStates = Indeterminate Or (State And INDIRECT_CALL_NONNULL) Or _
                    IIf(OpaqueState, INDIRECT_CALL_NONNULL, 0)
                FalseStates = Indeterminate Or (State And INDIRECT_CALL_NULL) Or _
                    IIf(OpaqueState, INDIRECT_CALL_NULL, 0)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               PointerFlowZero(.RightId, WorkLeft) AndAlso _
               (.OperatorText = "equal" OrElse .OperatorText = "not-equal") Then
            TrueStates = IIf(.OperatorText = "equal", LeftFalse, LeftTrue)
            FalseStates = IIf(.OperatorText = "equal", LeftTrue, LeftFalse)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            If PointerFlowVariable(.LeftId, WorkLeft) <> SymbolId Then _
                TrueStates = RightTrue: FalseStates = RightFalse
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            TrueStates = LeftTrue: FalseStates = LeftFalse
        Else
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
                If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
            End If
        End If
    End With
    Return State
End Function

' The null-state pass above can analyze every call for one symbol together.
' Parameter-count compatibility cannot: the same pointer may be called with
' different optional arguments. Run this smaller domain once per call and
' classify every reached procedure-address assignment against that call's
' compiler-recorded ABI argument count.
Function IndirectCallArityExpressionState(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal ArgumentCount As LongInt, _
    ByRef Context As IndirectCallContext, ByRef State As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer) As Integer
    State = 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then
        State = INDIRECT_CALL_ARITY_NULL: Return -1
    End If
    Dim As LongInt ProcedureId
    If IndirectCallProcedureTarget(NodeId, SymbolId, ProcedureId, WorkLeft) Then
        Dim As LongInt RequiredCount = IndirectCallFixedParameterCount(ProcedureId, WorkLeft)
        If RequiredCount < 0 Then Return 0
        If RequiredCount > ArgumentCount Then
            State = INDIRECT_CALL_ARITY_SHORT
        Else
            State = INDIRECT_CALL_ARITY_SAFE
        End If
        Return -1
    End If
    If WorkLeft < 0 Then Return 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return IndirectCallArityExpressionState(ContractNodes(NodeId).RightId, _
            SymbolId, ArgumentCount, Context, State, WorkLeft, Depth + 1)
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_IIF Then Return 0

    Dim As LongInt EdgeRow = Context.Heads(NodeId), TrueId, FalseId
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Select Case Schema27Value(EdgeRow, 4)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    If TrueId < 1 OrElse FalseId < 1 Then Return 0
    Dim As UByte TrueState, FalseState
    If IndirectCallArityExpressionState(TrueId, SymbolId, ArgumentCount, _
       Context, TrueState, WorkLeft, Depth + 1) = 0 OrElse _
       IndirectCallArityExpressionState(FalseId, SymbolId, ArgumentCount, _
       Context, FalseState, WorkLeft, Depth + 1) = 0 Then Return 0
    State = TrueState Or FalseState
    Return -1
End Function

Function IndirectCallArityEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal SelectedCallId As LongInt, _
    ByVal ArgumentCount As LongInt, ByVal Incoming As UByte, _
    ByRef Context As IndirectCallContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0: Return 0
    End If
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0: Return 0
    End If

    Dim As UByte State = Incoming
    Dim As UByte ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Dim As LongInt ChildId, ConditionId, TrueId, FalseId
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            ChildId = Schema27Number(EdgeRow, 2)
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = ChildId
            Case "true": TrueId = ChildId
            Case "false": FalseId = ChildId
            End Select
            EdgeRow = Context.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then _
            WorkLeft = -1: Return 0
        State = IndirectCallArityEvaluate(ConditionId, SymbolId, SelectedCallId, _
            ArgumentCount, State, Context, ChildTrue, ChildFalse, WorkLeft, _
            Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = IndirectCallArityEvaluate(TrueId, SymbolId, _
            SelectedCallId, ArgumentCount, TrueInput, Context, LeftTrue, _
            LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = IndirectCallArityEvaluate(FalseId, SymbolId, _
            SelectedCallId, ArgumentCount, FalseInput, Context, RightTrue, _
            RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = IndirectCallArityEvaluate(ChildId, SymbolId, SelectedCallId, _
            ArgumentCount, State, Context, ChildTrue, ChildFalse, WorkLeft, _
            Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then _
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then _
            RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop

    With ContractNodes(NodeId)
        If NodeId = SelectedCallId AndAlso Context.CallTargets(NodeId) > 0 AndAlso _
           ContractNodes(Context.CallTargets(NodeId)).SymbolId = SymbolId Then
            If Publish AndAlso (State And INDIRECT_CALL_ARITY_SHORT) Then _
                Context.ArityFindings(NodeId) = INDIRECT_CALL_FINDING_ARITY
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
            Dim As LongInt ValueId = .RightId
            Dim As UByte ValueState
            If PointerFlowVariable(ValueId, WorkLeft) = SymbolId Then
                ' A direct self-assignment preserves the target provenance.
            ElseIf IndirectCallArityExpressionState(ValueId, SymbolId, _
                   ArgumentCount, Context, ValueState, WorkLeft) Then
                State = ValueState
            Else
                State = INDIRECT_CALL_ARITY_OPAQUE
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If DestinationId > 0 AndAlso _
               ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
               PointerFlowVariable(ContractNodes(DestinationId).LeftId, WorkLeft) = SymbolId Then _
                State = INDIRECT_CALL_ARITY_OPAQUE
        ElseIf MemoryRawOperation(NodeId) > 0 Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap( _
                MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            If DestinationId > 0 AndAlso _
               ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
               PointerFlowVariable(ContractNodes(DestinationId).LeftId, WorkLeft) = SymbolId Then _
                State = INDIRECT_CALL_ARITY_OPAQUE
        End If

        TrueStates = State: FalseStates = State
        Dim As Integer Guard = PointerFlowGuard(NodeId, SymbolId, WorkLeft)
        If Guard <> 0 Then
            Dim As UByte NullState = State And INDIRECT_CALL_ARITY_NULL
            Dim As UByte NonNullState = State And _
                (INDIRECT_CALL_ARITY_SAFE Or INDIRECT_CALL_ARITY_SHORT)
            Dim As UByte OpaqueState = State And INDIRECT_CALL_ARITY_OPAQUE
            If Guard = 1 Then
                TrueStates = NullState Or OpaqueState
                FalseStates = NonNullState Or OpaqueState
            Else
                TrueStates = NonNullState Or OpaqueState
                FalseStates = NullState Or OpaqueState
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            If PointerFlowVariable(.LeftId, WorkLeft) <> SymbolId Then _
                TrueStates = RightTrue: FalseStates = RightFalse
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            TrueStates = LeftTrue: FalseStates = LeftFalse
        Else
            Dim As ULongInt ConstantMagnitude
            Dim As Integer ConstantNegative
            If MemorySizeInteger(NodeId, ConstantMagnitude, ConstantNegative) Then
                If ConstantMagnitude = 0 Then TrueStates = 0 Else FalseStates = 0
            End If
        End If
    End With
    Return State
End Function

' -------------------------------------------------------------------------
' Bounded fixed-point propagation
' -------------------------------------------------------------------------

Sub IndirectCallQueue(ByVal TargetSlot As LongInt, ByVal State As UByte, _
    ByRef Context As IndirectCallContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse State = 0 OrElse TargetSlot < 1 OrElse _
       TargetSlot > UBound(Context.Incoming) Then Exit Sub
    Dim As UByte Joined = Context.Incoming(TargetSlot) Or State
    If Joined = Context.Incoming(TargetSlot) Then Exit Sub
    Context.Incoming(TargetSlot) = Joined
    If Context.Queued(TargetSlot) Then Exit Sub
    If QueueCount > UBound(Context.Queue) Then WorkLeft = -1: Exit Sub
    Context.Queue(WriteIndex) = TargetSlot
    WriteIndex = (WriteIndex + 1) Mod (UBound(Context.Queue) + 1)
    QueueCount += 1: Context.Queued(TargetSlot) = 1
End Sub

Sub IndirectCallFollowEdges(ByVal Slot As LongInt, ByVal State As UByte, _
    ByVal TrueStates As UByte, ByVal FalseStates As UByte, _
    ByRef Context As IndirectCallContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    If Context.Blocks(Slot).Terminates Then Exit Sub
    Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        Dim As UByte EdgeState = State
        If ContractNodes(RootId).BranchTargetId > 0 Then
            If KindText = "conditional-label" Then EdgeState = TrueStates
            If KindText = "fallthrough" Then EdgeState = FalseStates
        End If
        If Schema20Choice(KindText, _
           "|label|conditional-label|fallthrough|case-label|default-label|") <> 0 Then _
            IndirectCallQueue Schema27Rows(EdgeRow).WorkValue, EdgeState, Context, _
                WriteIndex, QueueCount, WorkLeft
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

Sub IndirectCallAnalyzeSymbol(ByVal SymbolId As LongInt, _
    ByRef Context As IndirectCallContext, ByRef WorkLeft As LongInt)
    Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Context.UnsafeSymbols(SymbolId) OrElse Context.UnknownPhases(PhaseRow) Then Exit Sub
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Context.Blocks) Then Exit Sub

    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Context.Incoming(EntrySlot) = Context.InitialStates(SymbolId)
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = IndirectCallEvaluate(NodeId, SymbolId, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, WorkLeft, 0)
        IndirectCallFollowEdges Slot, State, TrueStates, FalseStates, Context, _
            WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then Exit Sub

    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = IndirectCallEvaluate(NodeId, SymbolId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

Sub IndirectCallAnalyzeArityCall(ByVal CallId As LongInt, _
    ByVal ArgumentCount As LongInt, ByRef Context As IndirectCallContext, _
    ByRef WorkLeft As LongInt)
    If CallId < 1 OrElse CallId > UBound(Context.CallTargets) Then _
        WorkLeft = -1: Exit Sub
    Dim As LongInt TargetId = Context.CallTargets(CallId)
    If TargetId < 1 OrElse TargetId > UBound(ContractNodes) Then _
        WorkLeft = -1: Exit Sub
    Dim As LongInt SymbolId = ContractNodes(TargetId).SymbolId
    Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Context.UnsafeSymbols(SymbolId) OrElse Context.UnknownPhases(PhaseRow) Then Exit Sub
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Context.Blocks) Then Exit Sub

    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    If Context.InitialStates(SymbolId) = INDIRECT_CALL_NULL Then
        Context.Incoming(EntrySlot) = INDIRECT_CALL_ARITY_NULL
    Else
        Context.Incoming(EntrySlot) = INDIRECT_CALL_ARITY_OPAQUE
    End If
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = IndirectCallArityEvaluate(NodeId, SymbolId, _
            CallId, ArgumentCount, Context.Incoming(Slot), Context, _
            TrueStates, FalseStates, WorkLeft, 0)
        IndirectCallFollowEdges Slot, State, TrueStates, FalseStates, Context, _
            WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then Exit Sub

    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = IndirectCallArityEvaluate(NodeId, SymbolId, _
                CallId, ArgumentCount, Context.Incoming(Slot), Context, _
                TrueStates, FalseStates, WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

' -------------------------------------------------------------------------
' Atomic reporting and entry point
' -------------------------------------------------------------------------

Function IndirectCallCollectFindings(ByRef Context As IndirectCallContext, _
    Pending() As IndirectCallFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Pending(0 To UBound(Context.Findings))
    For CallId As LongInt = 1 To UBound(Context.Findings)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As UByte State = Context.Findings(CallId) Or _
            Context.ArityFindings(CallId)
        If State = 0 Then Continue For
        Dim As LongInt BindingId = Context.CallBindings(CallId)
        Dim As LongInt LocationRow
        If BindingId > 0 Then
            LocationRow = Schema27Find("LOC", "binding", _
                LTrim(Str(BindingId)), "range")
        Else
            Dim As LongInt InvocationId = Context.CallMacroInvocations(CallId)
            If InvocationId > 0 Then LocationRow = Schema27Find("LOC", _
                "macro-attempt", LTrim(Str(InvocationId)), "name")
        End If
        If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
        Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
        If FileRow = 0 OrElse LineValue < 1 OrElse _
           LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse _
           ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
        PendingCount += 1
        With Pending(PendingCount)
            .Path = Schema27Value(FileRow, 2)
            .LineNumber = CInt(LineValue)
            .ColumnNumber = CInt(ColumnValue + 1)
            .State = State
        End With
    Next CallId
    Return -1
End Function

Sub IndirectCallPublish(Pending() As IndirectCallFinding, _
    ByVal PendingCount As LongInt)
    For Slot As LongInt = 1 To PendingCount
        Dim As String MessageText
        Dim As Integer HasArity = _
            (Pending(Slot).State And INDIRECT_CALL_FINDING_ARITY) <> 0
        Dim As Integer HasUninitialized = _
            (Pending(Slot).State And INDIRECT_CALL_UNINITIALIZED) <> 0
        Dim As Integer HasNull = _
            (Pending(Slot).State And INDIRECT_CALL_NULL) <> 0
        If HasArity AndAlso HasUninitialized AndAlso HasNull Then
            MessageText = "compiler control flow permits a null or uninitialized procedure pointer, or a target requiring more arguments than this indirect call provides."
        ElseIf HasArity AndAlso HasUninitialized Then
            MessageText = "compiler control flow permits an uninitialized procedure pointer or a target requiring more arguments than this indirect call provides."
        ElseIf HasArity AndAlso HasNull Then
            MessageText = "compiler control flow permits a null procedure pointer or a target requiring more arguments than this indirect call provides."
        ElseIf HasArity Then
            MessageText = "compiler control flow permits a procedure target that requires more arguments than this indirect call provides."
        ElseIf HasUninitialized AndAlso HasNull Then
            MessageText = "compiler control flow permits a null or uninitialized procedure pointer at this indirect call."
        ElseIf HasUninitialized Then
            MessageText = "compiler control flow permits an uninitialized procedure pointer at this indirect call."
        Else
            MessageText = "compiler control flow permits a null procedure pointer at this indirect call."
        End If
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, _
            Pending(Slot).ColumnNumber, "FBL-PTR-040", MessageText, "ptr"
    Next Slot
End Sub

Sub RunIndirectCallChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-PTR-040", "ptr") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    If IndirectCallCapabilities(RootPath) = 0 Then Exit Sub

    Dim As IndirectCallContext Context
    Dim As LongInt BlockCount, WorkLeft
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: indirect-call " + FailureText + " for " + RootPath
        Exit Sub
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - WorkLeft)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Context.Reachable(), _
       Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: indirect-call reachability is incomplete for " + RootPath
        Exit Sub
    End If

    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)
    Dim As LongInt Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), BlockCount, Context.Heads(), _
        Tails(), Context.NextEdges(), Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    If WorkLeft < 0 OrElse _
       IndirectCallIndexBindings(Context, WorkLeft) = 0 OrElse _
       IndirectCallIndexTargets(Context, WorkLeft) = 0 OrElse _
       IndirectCallValidateUses(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: indirect-call model ownership is incomplete for " + RootPath
        Exit Sub
    End If

    For SymbolId As LongInt = 1 To UBound(Context.Candidates)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.Candidates(SymbolId) Then _
            IndirectCallAnalyzeSymbol SymbolId, Context, WorkLeft
    Next SymbolId
    For CallId As LongInt = 1 To UBound(Context.CallTargets)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.CallTargets(CallId) = 0 Then Continue For
        Dim As LongInt CountRow = Schema27Find("K", "node", _
            LTrim(Str(CallId)), "argument-count")
        Dim As LongInt ArgumentCount = Schema27Number(CountRow, 4)
        If CountRow = 0 OrElse ArgumentCount < 0 OrElse _
           ArgumentCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            WorkLeft = -1: Exit For
        End If
        IndirectCallAnalyzeArityCall CallId, ArgumentCount, Context, WorkLeft
    Next CallId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: indirect-call value-flow budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As IndirectCallFinding Pending()
    Dim As LongInt PendingCount
    If IndirectCallCollectFindings(Context, Pending(), PendingCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: indirect-call reporting origins are incomplete for " + RootPath
        Exit Sub
    End If
    IndirectCallPublish Pending(), PendingCount
End Sub

#EndIf
' end of fb_linter_indirect_call_rules.bi
