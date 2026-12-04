' Project: fb-linter native value provenance
' File: fb_linter_native_definitions.bi
' Purpose: Carry bounded local scalar definitions through accepted procedure CFGs.
' Responsibilities: Native writes, escape exclusions, reaching definitions and joins.
' This file intentionally does NOT parse source or infer global/heap call effects.
#Ifndef FB_LINTER_NATIVE_DEFINITIONS_BI
#Define FB_LINTER_NATIVE_DEFINITIONS_BI
#Include Once "fb_linter_semantic_flow_facts.bi"
#Include Once "fb_linter_semantic_known_bits.bi"

' One fact denotes one possible definition, not a guessed runtime value.
' The shared MAY solver retains alternatives at branches and loop backedges.
Const NATIVE_DEFINITION_LIMIT As LongInt = SEMANTIC_FLOW_FACT_LIMIT
Const NATIVE_DEFINITION_QUERY_DEPTH As Integer = 48
' AST_OPOPT_ALLOCRES selects a separate result. Its absence means that a
' non-branch operator writes its left operand, including GAS self operators.
Const NATIVE_DEFINITION_ALLOCRES As LongInt = &H1

Type NativeDefinitionFact
    SymbolId As LongInt
    RootSlot As LongInt
    ValueNode As LongInt
    NextSymbolFact As LongInt
End Type

Type NativeDefinitionContext
    Ready As Integer
    Graph As SemanticFlowGraph
    Problem As SemanticFlowProblem
    Solution As SemanticFlowSolution
    Facts(Any) As NativeDefinitionFact
    FactCount As LongInt
    Heads(Any) As LongInt
    UnknownFacts(Any) As LongInt
    RootSlots(Any) As LongInt
    ResetSlots(Any) As LongInt
    Candidates(Any) As UByte
    UnsafeSymbols(Any) As UByte
End Type

Declare Function NativeDefinitionBits(ByRef Context As NativeDefinitionContext, ByRef Calls As SemanticCallIndex, _
    ByVal NodeId As LongInt, ByVal UseSlot As LongInt, ByRef Result As SemanticKnownBits, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
Declare Function NativeDefinitionProcedure(ByRef Context As NativeDefinitionContext, ByVal NodeId As LongInt, _
    ByVal UseSlot As LongInt, ByVal StorageId As LongInt, ByRef TargetId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer

Function NativeDefinitionOwner(ByVal SymbolId As LongInt, ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt CurrentId = ContractSymbols(SymbolId).OwnerId
    Do While CurrentId > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If CurrentId = ProcedureId Then Return -1
        If CurrentId > UBound(ContractSymbols) OrElse ContractSymbols(CurrentId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Return 0
        CurrentId = ContractSymbols(CurrentId).OwnerId
    Loop
    Return 0
End Function

Function NativeDefinitionVariable(ByVal NodeId As LongInt, ByRef Context As NativeDefinitionContext, _
    ByRef WorkLeft As LongInt) As LongInt
    ' The older memory query intentionally accepts pointers only. This
    ' provider also owns integral locals, so retain its transparent-wrapper
    ' walk but check the already-established scalar candidate set here.
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(Context.Candidates) OrElse Context.Candidates(SymbolId) = 0 Then Return 0
    Return SymbolId
End Function

Function NativeDefinitionAppend(ByRef Context As NativeDefinitionContext, ByVal SymbolId As LongInt, _
    ByVal RootSlot As LongInt, ByVal ValueNode As LongInt) As Integer
    If Context.FactCount >= NATIVE_DEFINITION_LIMIT Then Return 0
    Context.FactCount += 1
    If Context.FactCount > UBound(Context.Facts) Then ReDim Preserve Context.Facts(0 To (UBound(Context.Facts) + 1) * 2)
    With Context.Facts(Context.FactCount)
        .SymbolId = SymbolId: .RootSlot = RootSlot: .ValueNode = ValueNode
        .NextSymbolFact = Context.Heads(SymbolId)
    End With
    Context.Heads(SymbolId) = Context.FactCount
    Return -1
End Function

Function NativeDefinitionSelfWrite(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_UOP Then Return 0
        Return .OperatorOptionsKnown AndAlso (.OperatorOptions And NATIVE_DEFINITION_ALLOCRES) = 0 AndAlso .BranchTargetId = 0
    End With
End Function

Function NativeDefinitionWrite(ByRef Context As NativeDefinitionContext, ByVal SymbolId As LongInt, _
    ByVal RootSlot As LongInt, ByVal ValueNode As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If RootSlot < 1 OrElse ValueNode < 1 Then FailureText = "native definition write is incomplete": Return 0
    Dim As LongInt Earlier = Context.Heads(SymbolId)
    Do While Earlier > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        ' Multiple writes inside one root need an intra-root interpreter.
        ' Until then, exclude the storage rather than guess evaluation order.
        If Context.Facts(Earlier).RootSlot = RootSlot Then Context.UnsafeSymbols(SymbolId) = 1
        Earlier = Context.Facts(Earlier).NextSymbolFact
    Loop
    If NativeDefinitionAppend(Context, SymbolId, RootSlot, ValueNode) = 0 Then FailureText = "native definition fact limit exceeded": Return 0
    Return -1
End Function

Function NativeDefinitionBuild(ByRef Index As SemanticFlowIndex, ByVal PhaseId As LongInt, _
    ByRef Context As NativeDefinitionContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Context.Ready = 0: Context.FactCount = 0
    If SemanticFlowGraphBuildReachability(Index, PhaseId, Context.Graph, WorkLeft, FailureText) = 0 Then Return 0
    ' Runtime error/GOSUB/assembly/unknown transfers cannot justify a value.
    ' Other consumers can still review an independently known literal request.
    If Context.Graph.HasUnknown Then Return -1
    ReDim Context.Facts(0 To 31)
    ReDim Context.Heads(0 To UBound(ContractSymbols)), Context.UnknownFacts(0 To UBound(ContractSymbols))
    ReDim Context.Candidates(0 To UBound(ContractSymbols)), Context.UnsafeSymbols(0 To UBound(ContractSymbols))
    ReDim Context.ResetSlots(0 To UBound(ContractSymbols)), Context.RootSlots(0 To UBound(ContractNodes))
    For Slot As LongInt = 1 To Context.Graph.NodeCount
        Dim As LongInt RootId = Context.Graph.Nodes(Slot).RootIdentity
        If RootId < 1 OrElse RootId > UBound(Context.RootSlots) Then FailureText = "native definition root is unavailable": Return 0
        Context.RootSlots(RootId) = Slot
    Next Slot
    Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or POINTER_LIFETIME_ARRAY_PARAMETER
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse .ArrayRank <> 0 OrElse _
               (.Attributes And Rejected) <> 0 OrElse (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
               FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) = 0 Then Continue For
            If (.DataTypeId And &H1E0) = 0 AndAlso _
               Schema20Choice(LCase(.TypeText), "|byte|ubyte|short|ushort|integer|uinteger|long|ulong|longint|ulongint|") = 0 Then Continue For
            If NativeDefinitionOwner(SymbolId, Context.Graph.ProcedureIdentity, WorkLeft) = 0 Then Continue For
            Context.Candidates(SymbolId) = 1
            If NativeDefinitionAppend(Context, SymbolId, 0, 0) = 0 Then FailureText = "native definition fact limit exceeded": Return 0
            Context.UnknownFacts(SymbolId) = Context.FactCount
            If .DeclarationRootId > 0 Then Context.ResetSlots(SymbolId) = Context.RootSlots(.DeclarationRootId)
        End With
    Next SymbolId
    Dim As IndirectCallContext Accesses
    If IndirectCallIndexBindings(Accesses, WorkLeft) = 0 Then FailureText = "native definition access index is incomplete": Return 0
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit For
        With ContractNodes(NodeId)
            If .OwnerId <> Context.Graph.ProcedureIdentity Then Continue For
            Dim As LongInt SymbolId
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                SymbolId = .SymbolId
                If SymbolId < 1 OrElse Context.Candidates(SymbolId) = 0 Then Continue For
                Dim As LongInt BindingId = Accesses.NodeBindings(NodeId)
                If BindingId > 0 Then
                    Dim As UByte RoleCode = Accesses.BindingRoles(BindingId)
                    If RoleCode = INDIRECT_CALL_ACCESS_WRITE OrElse RoleCode = INDIRECT_CALL_INVALID_ACCESS OrElse RoleCode = 0 Then
                        Dim As LongInt ParentId = .ParentId
                        Dim As Integer KnownWrite
                        If ParentId > 0 AndAlso ContractNodes(ParentId).LeftId = NodeId Then
                            KnownWrite = ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse NativeDefinitionSelfWrite(ParentId)
                        End If
                        If KnownWrite = 0 Then Context.UnsafeSymbols(SymbolId) = 1
                    End If
                End If
            Case 11, 12
                ' Stack/memory writes are not scalar assignment definitions.
                ' Permit only the compiler's own declaration initialization;
                ' SWAP/raw fills otherwise invalidate the local value proof.
                SymbolId = NativeDefinitionVariable(.LeftId, Context, WorkLeft)
                If SymbolId = 0 AndAlso .LeftId > 0 AndAlso ContractNodes(.LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
                    SymbolId = NativeDefinitionVariable(ContractNodes(.LeftId).LeftId, Context, WorkLeft)
                If SymbolId > 0 AndAlso Context.ResetSlots(SymbolId) <> Context.RootSlots(.RootId) Then Context.UnsafeSymbols(SymbolId) = 1
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
                SymbolId = NativeDefinitionVariable(.LeftId, Context, WorkLeft)
                If SymbolId > 0 Then
                    If .OperatorOptionsKnown = 0 Then
                        Context.UnsafeSymbols(SymbolId) = 1
                    ElseIf NativeDefinitionSelfWrite(NodeId) Then
                        ' The expression reads the incoming definition at this
                        ' root; only its result is generated on outgoing edges.
                        If NativeDefinitionWrite(Context, SymbolId, Context.RootSlots(.RootId), NodeId, WorkLeft, FailureText) = 0 Then Return 0
                    End If
                End If
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                SymbolId = NativeDefinitionVariable(.LeftId, Context, WorkLeft)
                If SymbolId > 0 AndAlso PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then Context.UnsafeSymbols(SymbolId) = 1
            Case POINTER_FLOW_NODE_CLASS_ARGUMENT
                SymbolId = NativeDefinitionVariable(.LeftId, Context, WorkLeft)
                If SymbolId > 0 Then
                    Dim As LongInt CallId = .ParentId
                    Do While CallId > 0 AndAlso ContractNodes(CallId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT
                        If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit Do
                        CallId = ContractNodes(CallId).ParentId
                    Loop
                    If MemorySemanticByValue(NodeId, CallId, WorkLeft) = 0 Then Context.UnsafeSymbols(SymbolId) = 1
                End If
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                SymbolId = NativeDefinitionVariable(.LeftId, Context, WorkLeft)
                If SymbolId < 1 Then Continue For
                If ContractNodes(.LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Context.UnsafeSymbols(SymbolId) = 1: Continue For
                If NativeDefinitionWrite(Context, SymbolId, Context.RootSlots(.RootId), .RightId, WorkLeft, FailureText) = 0 Then Return 0
            End Select
        End With
    Next NodeId
    If WorkLeft < 0 Then FailureText = "native definition indexing budget exceeded": Return 0
    If Context.FactCount = 0 Then Return -1
    If SemanticFlowProblemInit(Context.Graph, Context.FactCount, SEMANTIC_FLOW_MAY, Context.Problem) = 0 Then
        FailureText = "native definition problem exceeds its bounded graph storage": Return 0
    End If
    For SymbolId As LongInt = 1 To UBound(Context.Heads)
        If Context.Candidates(SymbolId) = 0 OrElse Context.UnsafeSymbols(SymbolId) Then Continue For
        Dim As LongInt FirstFact = Context.Heads(SymbolId), FactId = FirstFact
        If SemanticFlowProblemSet(Context.Problem, SEMANTIC_FLOW_ENTRY, 0, Context.UnknownFacts(SymbolId)) = 0 Then Return 0
        Dim As Integer HasResetWrite
        Do While FactId > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit Do
            Dim As LongInt RootSlot = Context.Facts(FactId).RootSlot
            If RootSlot > 0 Then
                If RootSlot = Context.ResetSlots(SymbolId) Then HasResetWrite = -1
                Dim As LongInt OldFact = FirstFact
                Do While OldFact > 0
                    If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit Do
                    If SemanticFlowProblemSet(Context.Problem, SEMANTIC_FLOW_KILL, RootSlot, OldFact) = 0 Then Return 0
                    OldFact = Context.Facts(OldFact).NextSymbolFact
                Loop
                If SemanticFlowProblemSet(Context.Problem, SEMANTIC_FLOW_GEN, RootSlot, FactId) = 0 Then Return 0
            End If
            FactId = Context.Facts(FactId).NextSymbolFact
        Loop
        If Context.ResetSlots(SymbolId) > 0 AndAlso HasResetWrite = 0 Then
            FactId = FirstFact
            Do While FactId > 0
                If SemanticFlowChargeWork(WorkLeft) = 0 Then Exit Do
                If SemanticFlowProblemSet(Context.Problem, SEMANTIC_FLOW_KILL, Context.ResetSlots(SymbolId), FactId) = 0 Then Return 0
                FactId = Context.Facts(FactId).NextSymbolFact
            Loop
            If SemanticFlowProblemSet(Context.Problem, SEMANTIC_FLOW_GEN, Context.ResetSlots(SymbolId), Context.UnknownFacts(SymbolId)) = 0 Then Return 0
        End If
    Next SymbolId
    If WorkLeft < 0 Then FailureText = "native definition transfer budget exceeded": Return 0
    If SemanticFlowSolve(Context.Graph, Context.Problem, Context.Solution, WorkLeft, FailureText) = 0 Then Return 0
    Context.Ready = -1
    Return -1
End Function

Function NativeDefinitionBits(ByRef Context As NativeDefinitionContext, ByRef Calls As SemanticCallIndex, _
    ByVal NodeId As LongInt, ByVal UseSlot As LongInt, ByRef Result As SemanticKnownBits, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    Dim As SemanticKnownBits EmptyValue
    Result = EmptyValue
    If Depth > NATIVE_DEFINITION_QUERY_DEPTH Then Return -1
    If SemanticValueSpendWork(WorkLeft, "native definition query budget exceeded", FailureText) = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then FailureText = "native definition expression is unavailable": Return 0
    Dim As LongInt RowIndex = Schema27Find("N", LTrim(Str(NodeId))), Slot = Calls.RowToNode(RowIndex)
    If Slot < 1 Then FailureText = "native definition expression has no call-index slot": Return 0
    If SemanticNativeKnownBits(Calls, Slot, Result, WorkLeft, FailureText) = 0 Then Return 0
    If Result.Bits = 0 Then Return -1
    Dim As ULongInt Mask = SemanticKnownBitsMask(Result.Bits)
    If (Result.OneBits Or Result.ZeroBits) = Mask Then Return -1
    Dim As LongInt ClassId = ContractNodes(NodeId).ClassId, SymbolId = ContractNodes(NodeId).SymbolId
    If ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        If Context.Ready = 0 OrElse UseSlot < 1 OrElse SymbolId < 1 OrElse SymbolId > UBound(Context.Candidates) Then Return -1
        If Context.Candidates(SymbolId) = 0 OrElse Context.UnsafeSymbols(SymbolId) OrElse Context.ResetSlots(SymbolId) = UseSlot Then Return -1
        Dim As LongInt FactId = Context.Heads(SymbolId), Seen
        Dim As SemanticKnownBits Joined = Result
        Do While FactId > 0
            If SemanticValueSpendWork(WorkLeft, "native reaching-value budget exceeded", FailureText) = 0 Then Return 0
            If SemanticFlowFact(Context.Graph, Context.Solution, UseSlot, FactId) = 1 Then
                If Context.Facts(FactId).ValueNode = 0 Then Return -1
                Dim As SemanticKnownBits ValueBits, Converted = Result
                If NativeDefinitionBits(Context, Calls, Context.Facts(FactId).ValueNode, Context.Facts(FactId).RootSlot, ValueBits, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
                SemanticKnownBitsConvert ValueBits, Converted
                If Seen = 0 Then
                    Joined = Converted
                Else
                    Joined.OneBits And= Converted.OneBits
                    Joined.ZeroBits And= Converted.ZeroBits
                End If
                Seen += 1
            End If
            FactId = Context.Facts(FactId).NextSymbolFact
        Loop
        If Seen Then Result = Joined
        Return -1
    End If
    Dim As String OperatorText = ContractNodes(NodeId).OperatorText
    If ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV AndAlso Not (ClassId = 4 AndAlso OperatorText = "not") AndAlso _
       Not (ClassId = 3 AndAlso Schema20Choice(OperatorText, "|or|and|xor|equivalence|implication|")) Then Return -1
    Dim As SemanticKnownBits LeftBits, RightBits, SelectedLeft = Result, SelectedRight = Result
    If NativeDefinitionBits(Context, Calls, ContractNodes(NodeId).LeftId, UseSlot, LeftBits, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    SemanticKnownBitsConvert LeftBits, SelectedLeft
    If ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then Result = SelectedLeft: Return -1
    If ClassId = 4 Then Result.OneBits = SelectedLeft.ZeroBits: Result.ZeroBits = SelectedLeft.OneBits: Return -1
    If NativeDefinitionBits(Context, Calls, ContractNodes(NodeId).RightId, UseSlot, RightBits, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    SemanticKnownBitsConvert RightBits, SelectedRight
    Select Case OperatorText
    Case "or": Result.OneBits = SelectedLeft.OneBits Or SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.ZeroBits And SelectedRight.ZeroBits
    Case "and": Result.OneBits = SelectedLeft.OneBits And SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.ZeroBits Or SelectedRight.ZeroBits
    Case "xor", "equivalence"
        Result.OneBits = (SelectedLeft.OneBits And SelectedRight.ZeroBits) Or (SelectedLeft.ZeroBits And SelectedRight.OneBits)
        Result.ZeroBits = (SelectedLeft.OneBits And SelectedRight.OneBits) Or (SelectedLeft.ZeroBits And SelectedRight.ZeroBits)
        If OperatorText = "equivalence" Then Swap Result.OneBits, Result.ZeroBits
    Case "implication": Result.OneBits = SelectedLeft.ZeroBits Or SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.OneBits And SelectedRight.ZeroBits
    End Select
    Return -1
End Function

Function NativeDefinitionProcedure(ByRef Context As NativeDefinitionContext, ByVal NodeId As LongInt, _
    ByVal UseSlot As LongInt, ByVal StorageId As LongInt, ByRef TargetId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    TargetId = 0
    If Depth > NATIVE_DEFINITION_QUERY_DEPTH Then Return -1
    If SemanticValueSpendWork(WorkLeft, "native procedure provenance budget exceeded", FailureText) = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then FailureText = "native procedure value is unavailable": Return 0
    If IndirectCallProcedureTarget(NodeId, StorageId, TargetId, WorkLeft) Then Return -1
    If WorkLeft < 0 Then FailureText = "native procedure-address signature budget exceeded": Return 0
    If Context.Ready = 0 OrElse UseSlot < 1 Then Return -1
    Dim As LongInt SymbolId = NativeDefinitionVariable(NodeId, Context, WorkLeft)
    If SymbolId < 1 OrElse Context.UnsafeSymbols(SymbolId) OrElse Context.ResetSlots(SymbolId) = UseSlot Then Return -1
    Dim As LongInt FactId = Context.Heads(SymbolId), Seen
    Do While FactId > 0
        If SemanticValueSpendWork(WorkLeft, "native reaching-procedure budget exceeded", FailureText) = 0 Then Return 0
        If SemanticFlowFact(Context.Graph, Context.Solution, UseSlot, FactId) = 1 Then
            If Context.Facts(FactId).ValueNode = 0 Then TargetId = 0: Return -1
            Dim As LongInt ValueTarget
            If NativeDefinitionProcedure(Context, Context.Facts(FactId).ValueNode, Context.Facts(FactId).RootSlot, SymbolId, ValueTarget, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
            If ValueTarget = 0 OrElse (Seen AndAlso ValueTarget <> TargetId) Then TargetId = 0: Return -1
            TargetId = ValueTarget: Seen += 1
        End If
        FactId = Context.Facts(FactId).NextSymbolFact
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_native_definitions.bi
