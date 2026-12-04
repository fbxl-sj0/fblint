' Project: fb-linter recursive parameter data flow
' File: fb_linter_recursive_value_flow.bi
' Purpose: Review parameters and receivers whose values only contribute to self-recursion.
' Responsibilities: Compiler-owned calls, variable dependencies and atomic sites.
' This file intentionally does NOT remove parameters or promise trap-free edits.
#Ifndef FB_LINTER_RECURSIVE_VALUE_FLOW_BI
#Define FB_LINTER_RECURSIVE_VALUE_FLOW_BI
#Include Once "fb_linter_recursive_param_graph.bi"
#Include Once "fb_linter_single_use.bi"
#Include Once "fb_linter_receiver_policy.bi"

Const RECURSIVE_PARAM_SITE_LIMIT As LongInt = 100000
' At most 256 MiB of additional indexes, edges, queues and staged findings.
Const RECURSIVE_PARAM_STORAGE_LIMIT As LongInt = 268435456

Private Function RecursiveParamStore(ByVal NodeId As LongInt, ByRef Graph As RecursiveParamGraph, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer HasDereference, HasMember
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR, RECURSIVE_PARAM_INDEX_NODE
                Dim As LongInt VariableId = RecursiveParamVariable(.SymbolId, Graph, WorkLeft)
                If VariableId = 0 Then Return 0
                If HasDereference Then Return 0
                If (ContractSymbols(VariableId).DataTypeId And &H1E0) > 0 AndAlso _
                   (HasMember OrElse .ClassId = RECURSIVE_PARAM_INDEX_NODE OrElse (.DataTypeId And &H1E0) = 0) Then Return 0
                If Graph.FormalIds(VariableId) > 0 AndAlso Graph.FormalModes(VariableId) <> "byval" Then Return 0
                If (ContractSymbols(VariableId).Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
                    FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT)) Then Return 0
                Return VariableId
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                HasDereference = -1
            Case RECURSIVE_PARAM_MEMBER_NODE
                HasMember = -1
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            Case Else: Return 0
            End Select
            NodeId = .LeftId
        End With
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function RecursiveParamCaller(ByVal ArgumentId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
        ArgumentId = ContractNodes(ArgumentId).ParentId
        If ArgumentId < 1 Then Return 0
        If ContractNodes(ArgumentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return ArgumentId
        If ContractNodes(ArgumentId).ClassId <> RECURSIVE_PARAM_ARGUMENT_NODE Then Return 0
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function RecursiveParamTarget(ByVal ArgumentId As LongInt, ByRef Context As ParameterApiIndex, _
    ByRef Graph As RecursiveParamGraph, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt CallId = RecursiveParamCaller(ArgumentId, WorkLeft)
    If CallId < 1 Then Return 0
    With ContractNodes(CallId)
        If .CallKind <> "direct" OrElse EnumCanonicalSymbolId(.SymbolId) <> EnumCanonicalSymbolId(.OwnerId) Then Return 0
    End With
    Dim As LongInt FormalId = ContractNodes(ArgumentId).SymbolId
    If FormalId < 1 OrElse FormalId > UBound(Context.Slots) Then Return 0
    Dim As LongInt Slot = Context.Slots(FormalId)
    If Slot < 1 Then
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(ContractNodes(CallId).SymbolId)
        If EnumCanonicalSymbolId(FormalId) = EnumCanonicalSymbolId(ContractSymbols(ProcedureId).ReceiverParameterId) Then _
            Return RecursiveParamVariable(ContractSymbols(ProcedureId).ReceiverVariableId, Graph, WorkLeft)
        Return 0
    End If
    Return RecursiveParamVariable(ContractParameters(Slot - 1).VariableId, Graph, WorkLeft)
End Function

' One native reference is followed through value-only parents until its use
' is determined. Assignment dependencies preserve intermediate variables;
' escaping addresses, non-self calls, results and conditions are observations.
Private Sub RecursiveParamNativeUse(ByVal StartId As LongInt, ByVal VariableId As LongInt, _
    ByRef Context As ParameterApiIndex, ByRef Graph As RecursiveParamGraph, ByRef WorkLeft As LongInt)
    Dim As LongInt NodeId = StartId, PathIds(0 To MEMORY_SEMANTIC_DEPTH_LIMIT), PathCount
    Dim As LongInt DestinationId
    Dim As Integer Allowed, IsRecursive
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        PathIds(PathCount) = NodeId: PathCount += 1
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 Then Exit For
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case RECURSIVE_PARAM_MEMBER_NODE
                Graph.MemberUses(VariableId) = 1
                NodeId = ParentId: Continue For
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
                 FBLINT_SEMANTIC_NODE_CLASS_DEREF, RECURSIVE_PARAM_INDEX_NODE
                NodeId = ParentId: Continue For
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
                Dim As LongInt ModuleOrdinal = Schema27Rows(Schema27Find("N", LTrim(Str(ParentId)))).ModuleOrdinal
                If .LeftId > 0 AndAlso RecursiveParamPrimitive(ContractNodes(.LeftId).DataTypeId, ModuleOrdinal) = 0 Then Exit For
                If .RightId > 0 AndAlso RecursiveParamPrimitive(ContractNodes(.RightId).DataTypeId, ModuleOrdinal) = 0 Then Exit For
                NodeId = ParentId: Continue For
            Case RECURSIVE_PARAM_ARGUMENT_NODE
                DestinationId = RecursiveParamTarget(ParentId, Context, Graph, WorkLeft)
                If DestinationId > 0 Then Allowed = -1: IsRecursive = -1
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                DestinationId = RecursiveParamStore(.LeftId, Graph, WorkLeft)
                If DestinationId > 0 Then
                    Allowed = -1
                    If .LeftId = NodeId Then DestinationId = VariableId
                End If
            Case RECURSIVE_PARAM_MEMORY_NODE
                Dim As LongInt DeclarationId = .ParentId
                If DeclarationId > 0 AndAlso ContractNodes(DeclarationId).ClassId = RECURSIVE_PARAM_DECL_NODE Then Exit Sub
            End Select
        End With
        Exit For
    Next Depth
    If Allowed = 0 Then Graph.Live(VariableId) = 1: Exit Sub
    RecursiveParamDependency DestinationId, VariableId, Graph, WorkLeft
    If IsRecursive Then Graph.RecursiveUse(VariableId) = 1
    For Slot As LongInt = 0 To PathCount - 1
        RecursiveParamClaim PathIds(Slot), DestinationId, IsRecursive, Graph, WorkLeft
    Next Slot
End Sub

Private Function RecursiveParamSourceStore(ByVal ExpressionRow As LongInt, ByRef Graph As RecursiveParamGraph, _
    ByRef WorkLeft As LongInt) As LongInt
    ExpressionRow = RecursiveParamOriginal(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 OrElse Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt VariableId = RecursiveParamVariable(Schema27Number(ExpressionRow, 13), Graph, WorkLeft)
    If VariableId < 1 Then Return 0
    If Graph.FormalIds(VariableId) > 0 AndAlso Graph.FormalModes(VariableId) <> "byval" Then Return 0
    If (ContractSymbols(VariableId).Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT)) Then Return 0
    Return VariableId
End Function

Sub RunRecursiveValueChecks(ByRef RootPath As String)
    Dim As Integer CheckParameters, CheckReceivers
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    CheckParameters = RuleIsEnabled("FBL-API-044", "api")
    CheckReceivers = RuleIsEnabled("FBL-API-045", "api")
    If CheckParameters = 0 AndAlso CheckReceivers = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: recursive-parameter ownership is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 8) = {"lowered-ast", "parsed-expression-origins", "bound-expression-symbols", _
        "source-assignment-inputs", "selected-call-argument-inputs", "pointer-access-origins", _
        "parsed-expression-input-coverage", "parsed-iif-input-counts", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: complete recursive-parameter inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
        If CheckReceivers AndAlso ExpressionReceiptCapability(ModuleOrdinal, "procedure-callback-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: recursive receiver headers are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = RECURSIVE_PARAM_WORK_LIMIT, SymbolBound = UBound(ContractSymbols)
    If (SymbolBound + 1) * 64 + (Schema27RowCount + 1) * 24 + _
       (CLngInt(UBound(ContractNodes)) + 1) * 4 + 67108864 > RECURSIVE_PARAM_STORAGE_LIMIT Then
        RecordAnalysisFailure "fb-linter: recursive-parameter storage budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As RecursiveParamGraph Graph
    ReDim Graph.Owners(0 To SymbolBound): ReDim Graph.Aliases(0 To SymbolBound): ReDim Graph.FormalIds(0 To SymbolBound)
    ReDim Graph.FormalModes(0 To SymbolBound): ReDim Graph.Heads(0 To SymbolBound)
    ReDim Graph.Live(0 To SymbolBound): ReDim Graph.RecursiveUse(0 To SymbolBound)
    ReDim Graph.MemberUses(0 To SymbolBound)
    ReDim Graph.SourceKnown(0 To Schema27RowCount): ReDim Graph.Edges(0 To 128)
    ReDim Graph.NativeSourceHeads(0 To UBound(ContractNodes)): ReDim Graph.NativeSourceNext(0 To Schema27RowCount)
    Dim As LongInt MaxExpressionId
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), Graph.OriginHeads(), Graph.OriginNext(), WorkLeft
    For SymbolId As LongInt = 1 To SymbolBound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse EnumCanonicalSymbolId(SymbolId) <> SymbolId Then Continue For
        Graph.Owners(SymbolId) = CLng(RecursiveParamOwner(SymbolId, WorkLeft))
    Next SymbolId
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Graph.NativeSourceNext(RowIndex) = Graph.NativeSourceHeads(NodeId)
            Graph.NativeSourceHeads(NodeId) = CLng(RowIndex)
        ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso _
               Schema27Value(RowIndex, 5) = "array-descriptor" Then
            Dim As LongInt ArrayId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
            Dim As LongInt DescriptorId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 4))
            If ArrayId > 0 AndAlso DescriptorId > 0 AndAlso DescriptorId <> ArrayId AndAlso Graph.Owners(ArrayId) > 0 Then _
                Graph.Aliases(DescriptorId) = CLng(ArrayId)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As ParameterApiIndex Context
    Dim As String FailureText
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Reportable()
    ReDim Reportable(0 To SymbolBound)
    For Slot As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractParameters(Slot)
            Dim As LongInt ParameterId = .SymbolId, ProcedureId = Context.Owners(ParameterId)
            Dim As LongInt VariableId = RecursiveParamVariable(.VariableId, Graph, WorkLeft)
            If VariableId < 1 AndAlso ProcedureId > 0 AndAlso .ModeText <> "vararg" Then
                With ContractSymbols(ProcedureId)
                    If .OriginText = "source" AndAlso .BodyStartLine > 0 AndAlso _
                       Len(ContractSymbols(ParameterId).DeclaredParameterName) > 0 Then
                        FailureText = "recursive-parameter body variable is unavailable": Exit For
                    End If
                End With
            End If
            If VariableId < 1 Then Continue For
            If Graph.Owners(VariableId) <> EnumCanonicalSymbolId(ProcedureId) OrElse _
               (Graph.FormalIds(VariableId) > 0 AndAlso Graph.FormalIds(VariableId) <> ParameterId) Then
                FailureText = "recursive-parameter body identity is inconsistent": Exit For
            End If
            Graph.FormalIds(VariableId) = CLng(ParameterId): Graph.FormalModes(VariableId) = .ModeText
            ProcedureId = Graph.Owners(VariableId)
            Dim As String NameText = ParameterApiName(ParameterId, .Ordinal)
            If Left(NameText, 1) = "_" OrElse ContractSymbols(ProcedureId).BodyHasOpaqueCode Then
                Graph.Live(VariableId) = 1
            ElseIf ParameterId <> ContractSymbols(ProcedureId).ReceiverParameterId AndAlso Len(NameText) > 0 AndAlso _
                   (Context.Declarations(ParameterId) > 0 OrElse _
                    Schema27Find("MR", "symbol", LTrim(Str(ParameterId)), "formal-name") > 0) Then
                If CheckParameters Then Reportable(VariableId) = 1
            End If
            ' FreeBASIC ByVal objects can execute copy/destructor code. Those
            ' effects are part of this parameter's value semantics even when
            ' no source expression outside recursion mentions the object.
            Dim As LongInt TypeId = ContractSymbols(ParameterId).SubTypeId
            If .ModeText = "byval" AndAlso (ContractSymbols(ParameterId).DataTypeId And &H1FF) = 20 AndAlso TypeId > 0 Then
                With ContractSymbols(TypeId)
                    If .CopyConstructorId > 0 OrElse .ConstCopyConstructorId > 0 OrElse .DestructorId > 0 Then Graph.Live(VariableId) = 1
                End With
            End If
        End With
    Next Slot
    ' G's implicit THIS slot is not an ordinary explicit parameter. It still
    ' participates in slot dependencies, so calls through another instance
    ' are judged by the method's actual receiver uses rather than its spelling.
    For ProcedureId As LongInt = 1 To SymbolBound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           EnumCanonicalSymbolId(ProcedureId) <> ProcedureId Then Continue For
        If CheckReceivers AndAlso ContractSymbols(ProcedureId).OriginText = "source" AndAlso _
           ContractSymbols(ProcedureId).BodyStartLine > 0 AndAlso _
           (ContractSymbols(ProcedureId).ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0 Then
            If ReceiverPolicyIdentity(ProcedureId, FailureText) = 0 Then Exit For
        End If
        Dim As LongInt ReceiverId = RecursiveParamVariable(ContractSymbols(ProcedureId).ReceiverVariableId, Graph, WorkLeft)
        Dim As LongInt FormalId = ContractSymbols(ProcedureId).ReceiverParameterId
        If ReceiverId > 0 AndAlso FormalId > 0 Then
            Graph.FormalIds(ReceiverId) = CLng(FormalId): Graph.FormalModes(ReceiverId) = "byref"
            Reportable(ReceiverId) = 0
            With ContractSymbols(ProcedureId)
                If CheckReceivers AndAlso .OriginText = "source" AndAlso _
                   Schema20Choice(.ProcedureKind, "|sub|function|") AndAlso Len(.BodySourcePath) > 0 AndAlso _
                   (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
                    FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or CONTRACT_PROC_ATTRIB_NAKED)) = 0 AndAlso _
                   .OverrideId = 0 AndAlso .VirtualSlot = 0 AndAlso .BodyHasOpaqueCode = 0 Then Reportable(ReceiverId) = 2
                If .BodyHasOpaqueCode Then Graph.Live(ReceiverId) = 1
            End With
        End If
    Next ProcedureId
    Dim As AssignmentInput Assignments()
    Dim As LongInt AssignmentCount
    If IndexAssignmentInputs(Assignments(), AssignmentCount) = 0 Then FailureText = "recursive-parameter assignment closure is incomplete"
    For Slot As LongInt = 1 To AssignmentCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Assignments(Slot)
            Dim As LongInt DestinationId = RecursiveParamSourceStore(.LeftRow, Graph, WorkLeft)
            If DestinationId = 0 Then Continue For
            RecursiveParamSource .LeftRow, DestinationId, 0, -1, Graph, WorkLeft
            If RecursiveParamSource(.RightRow, DestinationId, 0, 0, Graph, WorkLeft) Then _
                RecursiveParamSource .RightRow, DestinationId, 0, -1, Graph, WorkLeft
        End With
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractNodes(NodeId)
            If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ClassId = RECURSIVE_PARAM_INDEX_NODE Then
                Dim As LongInt VariableId = RecursiveParamVariable(.SymbolId, Graph, WorkLeft)
                If VariableId > 0 Then RecursiveParamNativeUse NodeId, VariableId, Context, Graph, WorkLeft
            ElseIf .ClassId = RECURSIVE_PARAM_ARGUMENT_NODE Then
                Dim As LongInt DestinationId = RecursiveParamTarget(NodeId, Context, Graph, WorkLeft)
                If DestinationId = 0 Then Continue For
                Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(Schema27Find("K", "node", LTrim(Str(NodeId)), "call-argument-expression"), 4))
                If RecursiveParamSource(ExpressionRow, DestinationId, -1, 0, Graph, WorkLeft) Then _
                    RecursiveParamSource ExpressionRow, DestinationId, -1, -1, Graph, WorkLeft
            End If
        End With
    Next NodeId
    ' Unclaimed original variable occurrences include meaningful conditions,
    ' returns and effectful arguments, even if native folding erased the use.
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "bound-value-symbol" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            Dim As LongInt VariableId = RecursiveParamVariable(Schema27Number(RowIndex, 4), Graph, WorkLeft)
            If VariableId > 0 AndAlso RecursiveParamReferenceKnown(ExpressionRow, VariableId, Graph, WorkLeft) = 0 Then Graph.Live(VariableId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RecursiveParamPropagate Graph.RecursiveUse(), Graph, WorkLeft
    For VariableId As LongInt = 1 To SymbolBound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Graph.FormalIds(VariableId) > 0 AndAlso Graph.RecursiveUse(VariableId) = 0 Then Graph.Live(VariableId) = 1
    Next VariableId
    ' FreeBASIC's implicit THIS is borrowed. Upstream treats auto-dereferenced
    ' receiver fields as meaningful uses, unlike fields of a ByVal aggregate.
    ' Trace member bases through local aliases without changing that ByVal rule.
    RecursiveParamPropagate Graph.MemberUses(), Graph, WorkLeft
    For VariableId As LongInt = 1 To SymbolBound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt ProcedureId = Graph.Owners(VariableId)
        If ProcedureId > 0 AndAlso Graph.MemberUses(VariableId) AndAlso _
           VariableId = ContractSymbols(ProcedureId).ReceiverVariableId Then Graph.Live(VariableId) = 1
    Next VariableId
    RecursiveParamPropagate Graph.Live(), Graph, WorkLeft
    ' The header's statement identity selects the definition name binding,
    ' including macro introductions. Prototype names are never used as sites.
    Dim As ProcedureAbiInput Headers()
    Dim As CallbackConventionInput Callbacks()
    Dim As LongInt HeaderCount, CallbackCount, DefinitionSlots()
    ReDim DefinitionSlots(0 To SymbolBound)
    If CheckReceivers AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
        If IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount) = 0 Then
            FailureText = "recursive receiver definition coverage is incomplete"
        Else
            For Slot As LongInt = 1 To HeaderCount
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                If Headers(Slot).RoleText <> "definition" Then Continue For
                Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(Headers(Slot).SymbolRow, 1))
                If ProcedureId < 1 OrElse DefinitionSlots(ProcedureId) > 0 Then
                    FailureText = "recursive receiver definition identity is inconsistent": Exit For
                End If
                DefinitionSlots(ProcedureId) = Slot
            Next Slot
        End If
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As String Messages(), RuleIds()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31): ReDim RuleIds(0 To 31)
    Dim As LongInt PendingCount
    For VariableId As LongInt = 1 To SymbolBound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Reportable(VariableId) = 0 OrElse Graph.Live(VariableId) OrElse Graph.RecursiveUse(VariableId) = 0 Then Continue For
        If PendingCount >= RECURSIVE_PARAM_SITE_LIMIT Then FailureText = "recursive-parameter finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1): ReDim Preserve Messages(0 To UBound(Pending)): ReDim Preserve RuleIds(0 To UBound(Pending))
        End If
        If Reportable(VariableId) = 2 Then
            Dim As LongInt ProcedureId = Graph.Owners(VariableId), HeaderSlot = DefinitionSlots(ProcedureId)
            If HeaderSlot < 1 Then FailureText = "recursive receiver definition is unavailable": Exit For
            If SingleUseDefinitionSite(Headers(HeaderSlot), ProcedureId, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            RuleIds(PendingCount) = "FBL-API-045"
            Messages(PendingCount) = "Method " + ContractSymbols(ProcedureId).NameText + _
                " only uses its implicit THIS receiver to supply direct recursive arguments, including dependent local values. " + _
                "Review whether instance state is needed. Preserve argument effects, dispatch, callbacks and interface contracts; no automatic STATIC conversion."
        Else
            Dim As LongInt ParameterId = Graph.FormalIds(VariableId)
            Dim As AssignmentStorage Origin
            Origin.LocationRow = Schema27Find("LOC", "declaration", Schema27Value(Context.Declarations(ParameterId), 1), "range")
            Origin.MacroOriginRow = Schema27Find("MR", "symbol", LTrim(Str(ParameterId)), "formal-name")
            If Origin.MacroOriginRow Then Origin.LocationRow = 0
            If SelfAssignmentSite(Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            Messages(PendingCount) = "Parameter " + ParameterApiName(ParameterId, ContractParameters(Context.Slots(ParameterId) - 1).Ordinal) + _
                " only contributes to direct recursive arguments, including dependent local values. Review whether the parameter is needed or intentionally recursive-only. " + _
                "Preserve argument effects, checked arithmetic and interface contracts; no automatic removal."
            RuleIds(PendingCount) = "FBL-API-044"
        End If
        PendingCount += 1
    Next VariableId
    If WorkLeft < 0 Then FailureText = "recursive-parameter dependency budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleIds(Slot), Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: recursive-parameter publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleIds(Slot), Messages(Slot), "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_recursive_value_flow.bi
