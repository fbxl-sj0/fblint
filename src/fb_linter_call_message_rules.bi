' Project: fb-linter
' File: fb_linter_call_message_rules.bi
' Purpose: Complete FreeBASIC mappings for clang CallAndMessage checks.
' Responsibilities: Risky call inputs, method receivers and by-value records.
' This file intentionally does NOT parse call text, infer arbitrary aliases or
' model Objective-C message behavior that FreeBASIC cannot express.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CALL_MESSAGE_RULES_BI
#Define FB_LINTER_CALL_MESSAGE_RULES_BI

Const CALL_MESSAGE_TARGET_DELETE As UByte = 1
Const CALL_MESSAGE_TARGET_CONST_REFERENCE As UByte = 2
Const CALL_MESSAGE_TARGET_CONST_POINTER As UByte = 4

Type CallMessagePointerAliasIndex
    AssignmentNodes(Any) As LongInt
    AddressNodes(Any) As LongInt
    TargetNodes(Any) As LongInt
    TargetSymbols(Any) As LongInt
    ArgumentNodes(Any) As LongInt
    ArgumentBindings(Any) As LongInt
    UseCounts(Any) As LongInt
    Unsafe(Any) As UByte
End Type

' -------------------------------------------------------------------------
' Exact immutable pointer aliases
' -------------------------------------------------------------------------

' FBC correctly records @Target as an address escape.  That conservative fact
' normally ends initializedness tracking.  A single local pointer definition is
' narrower: when the pointer has exactly one later use, that use is the selected
' const input, and the definition dominates it, the callee can only observe the
' original local.  TargetNodes identifies the one address binding whose generic
' escape transfer may be suppressed after all of those conditions are proven.

Private Function CallMessagePointerAliasCandidate(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt RejectedAttributes = _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        Dim As LongInt PointerDepth = _
            (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) Shr _
                FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse PointerDepth <> 1 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And RejectedAttributes) <> 0 Then Return 0
    End With
    Return -1
End Function

Private Function CallMessagePointerAliasAddress(ByVal NodeId As LongInt, _
    ByRef AddressNodeId As LongInt, ByRef TargetNodeId As LongInt, _
    ByRef TargetSymbol As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    AddressNodeId = 0: TargetNodeId = 0: TargetSymbol = 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If WorkLeft < 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF OrElse _
       ContractNodes(NodeId).RightId <> 0 Then Return -1
    AddressNodeId = NodeId
    NodeId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
    If WorkLeft < 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then _
        AddressNodeId = 0: Return -1
    TargetNodeId = NodeId
    TargetSymbol = ContractNodes(NodeId).SymbolId
    If TargetSymbol < 1 OrElse TargetSymbol > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(TargetSymbol)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 Then
            TargetSymbol = 0: TargetNodeId = 0: AddressNodeId = 0
            Return -1
        End If
    End With
    Return -1
End Function

Private Function CallMessageIndexPointerAliases( _
    NodeBindings() As LongInt, BindingSymbols() As LongInt, _
    ByRef Context As CallMessagePointerAliasIndex, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.AssignmentNodes(0 To UBound(ContractSymbols))
    ReDim Context.AddressNodes(0 To UBound(ContractSymbols))
    ReDim Context.TargetNodes(0 To UBound(ContractSymbols))
    ReDim Context.TargetSymbols(0 To UBound(ContractSymbols))
    ReDim Context.ArgumentNodes(0 To UBound(ContractSymbols))
    ReDim Context.ArgumentBindings(0 To UBound(ContractSymbols))
    ReDim Context.UseCounts(0 To UBound(ContractSymbols))
    ReDim Context.Unsafe(0 To UBound(ContractSymbols))

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
        Dim As LongInt AliasSymbol = _
            PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
        If WorkLeft < 0 Then Return 0
        If CallMessagePointerAliasCandidate(AliasSymbol) = 0 Then Continue For
        If Context.AssignmentNodes(AliasSymbol) <> 0 OrElse _
           ContractNodes(NodeId).InitializationFlag = 0 Then
            Context.Unsafe(AliasSymbol) = 1
            Continue For
        End If
        Dim As LongInt AddressNodeId, TargetNodeId, TargetSymbol
        If CallMessagePointerAliasAddress(ContractNodes(NodeId).RightId, _
           AddressNodeId, TargetNodeId, TargetSymbol, WorkLeft) = 0 Then Return 0
        If TargetSymbol = 0 OrElse TargetSymbol = AliasSymbol OrElse _
           (ContractSymbols(AliasSymbol).DataTypeId And 31) <> _
                (ContractSymbols(TargetSymbol).DataTypeId And 31) OrElse _
           ContractSymbols(AliasSymbol).SubTypeId <> _
                ContractSymbols(TargetSymbol).SubTypeId Then
            Context.Unsafe(AliasSymbol) = 1
            Continue For
        End If
        Context.AssignmentNodes(AliasSymbol) = NodeId
        Context.AddressNodes(AliasSymbol) = AddressNodeId
        Context.TargetNodes(AliasSymbol) = TargetNodeId
        Context.TargetSymbols(AliasSymbol) = TargetSymbol
    Next NodeId

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt AliasSymbol = ContractNodes(NodeId).SymbolId
        If CallMessagePointerAliasCandidate(AliasSymbol) = 0 Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt CurrentId = NodeId
        Dim As LongInt ParentId = ContractNodes(CurrentId).ParentId
        Do While ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
                 ContractNodes(ParentId).ClassId = _
                    FBLINT_SEMANTIC_NODE_CLASS_CONV AndAlso _
                 ContractNodes(ParentId).LeftId = CurrentId
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            CurrentId = ParentId
            ParentId = ContractNodes(CurrentId).ParentId
        Loop
        If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
           ParentId = Context.AssignmentNodes(AliasSymbol) AndAlso _
           ContractNodes(ParentId).LeftId = CurrentId Then Continue For
        If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
           ContractNodes(ParentId).ClassId = _
                POINTER_FLOW_NODE_CLASS_ARGUMENT AndAlso _
           ContractNodes(ParentId).LeftId = CurrentId Then
            Dim As LongInt BindingId
            Dim As LongInt BindingNode = NodeId
            Do While BindingNode > 0 AndAlso _
                     BindingNode <= UBound(ContractNodes)
                If BindingNode <= UBound(NodeBindings) AndAlso _
                   NodeBindings(BindingNode) > 0 Then
                    BindingId = NodeBindings(BindingNode)
                    Exit Do
                End If
                If ContractNodes(BindingNode).ClassId <> _
                   FBLINT_SEMANTIC_NODE_CLASS_CONV Then Exit Do
                BindingNode = ContractNodes(BindingNode).LeftId
            Loop
            If BindingId < 1 OrElse BindingId > UBound(BindingSymbols) OrElse _
               BindingSymbols(BindingId) <> AliasSymbol Then
                Context.Unsafe(AliasSymbol) = 1
                Continue For
            End If
            Context.UseCounts(AliasSymbol) += 1
            If Context.UseCounts(AliasSymbol) <> 1 Then
                Context.Unsafe(AliasSymbol) = 1
            Else
                Context.ArgumentNodes(AliasSymbol) = ParentId
                Context.ArgumentBindings(AliasSymbol) = BindingId
            End If
        Else
            Context.Unsafe(AliasSymbol) = 1
        End If
    Next NodeId
    Return -1
End Function

Private Function CallMessagePointerAliasDominates( _
    Blocks() As CompilerControlBlock, ByVal AssignmentId As LongInt, _
    ByVal ArgumentId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If AssignmentId < 1 OrElse AssignmentId > UBound(ContractNodes) OrElse _
       ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    Dim As LongInt AssignmentRoot = ContractNodes(AssignmentId).RootId
    Dim As LongInt ArgumentRoot = ContractNodes(ArgumentId).RootId
    If AssignmentRoot = 0 Then AssignmentRoot = AssignmentId
    If ArgumentRoot = 0 Then ArgumentRoot = ArgumentId
    Dim As LongInt AssignmentRow = Schema27Find("N", _
        LTrim(Str(AssignmentRoot)))
    Dim As LongInt ArgumentRow = Schema27Find("N", LTrim(Str(ArgumentRoot)))
    If AssignmentRow < 1 OrElse ArgumentRow < 1 Then Return 0
    Dim As LongInt AssignmentSlot = Schema27Rows(AssignmentRow).WorkOrdinal
    Dim As LongInt ArgumentSlot = Schema27Rows(ArgumentRow).WorkOrdinal
    If AssignmentSlot < 1 OrElse AssignmentSlot > UBound(Blocks) OrElse _
       ArgumentSlot < 1 OrElse ArgumentSlot > UBound(Blocks) OrElse _
       AssignmentSlot = ArgumentSlot OrElse _
       Blocks(AssignmentSlot).PhaseRow <> Blocks(ArgumentSlot).PhaseRow Then Return 0
    Dim As LongInt PhaseRow = Blocks(ArgumentSlot).PhaseRow
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    If EntryRow < 1 Then Return 0
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Blocks) OrElse _
       Blocks(EntrySlot).PhaseRow <> PhaseRow Then Return 0

    ' Dominance is tested directly against the compiler CFG: if the argument is
    ' still reachable after the definition block is removed, some path can use
    ' the pointer without executing its exact @Target initializer.
    Dim Queue() As LongInt
    Dim Marks() As LongInt
    ReDim Queue(0 To UBound(Blocks))
    ReDim Marks(0 To UBound(Blocks))
    Dim As LongInt Count, ReadIndex
    Dim As Integer HasUnknown
    ControlFlowQueue EntrySlot, Queue(), Marks(), 1, Count, WorkLeft
    Do While ReadIndex < Count AndAlso WorkLeft >= 0
        Dim As LongInt Slot = Queue(ReadIndex): ReadIndex += 1
        If Slot = AssignmentSlot Then Continue Do
        If Slot = ArgumentSlot Then Return 0
        If QueueCompilerControlSuccessors(Blocks(), Slot, Queue(), Marks(), _
           1, Count, HasUnknown, WorkLeft) = 0 Then Return 0
    Loop
    If WorkLeft < 0 OrElse HasUnknown Then Return 0
    Return -1
End Function

Private Function CallMessagePointerAliasTarget( _
    ByVal AliasSymbol As LongInt, ByVal ArgumentId As LongInt, _
    Blocks() As CompilerControlBlock, ByRef Context As CallMessagePointerAliasIndex, _
    ByRef TargetSymbol As LongInt, ByRef AddressNodeId As LongInt, _
    ByRef TargetNodeId As LongInt, ByRef BindingId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    TargetSymbol = 0: AddressNodeId = 0: TargetNodeId = 0: BindingId = 0
    If AliasSymbol < 1 OrElse AliasSymbol > UBound(Context.TargetSymbols) Then _
        Return -1
    If Context.Unsafe(AliasSymbol) OrElse _
       Context.AssignmentNodes(AliasSymbol) = 0 OrElse _
       Context.UseCounts(AliasSymbol) <> 1 OrElse _
       Context.ArgumentNodes(AliasSymbol) <> ArgumentId Then Return -1
    If CallMessagePointerAliasDominates(Blocks(), _
       Context.AssignmentNodes(AliasSymbol), ArgumentId, WorkLeft) = 0 Then
        If WorkLeft < 0 Then Return 0
        Return -1
    End If
    TargetSymbol = Context.TargetSymbols(AliasSymbol)
    AddressNodeId = Context.AddressNodes(AliasSymbol)
    TargetNodeId = Context.TargetNodes(AliasSymbol)
    BindingId = Context.ArgumentBindings(AliasSymbol)
    Return -1
End Function

Private Function CallMessageSourceLocation(ByVal BindingId As LongInt, _
    ByVal MacroInvocationId As LongInt, _
    ByRef SitePath As String, ByRef LineValue As LongInt, _
    ByRef ColumnValue As LongInt) As Integer
    Dim As LongInt LocationRow
    If BindingId > 0 Then
        If BindingId > Schema27Count("B") Then Return 0
        LocationRow = Schema27Find("LOC", "binding", _
            LTrim(Str(BindingId)), "range")
    ElseIf MacroInvocationId > 0 Then
        LocationRow = Schema27Find("LOC", "macro-attempt", _
            LTrim(Str(MacroInvocationId)), "name")
    Else
        Return 0
    End If
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    LineValue = Schema27Number(LocationRow, 5)
    ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse _
       ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    SitePath = Schema27Value(FileRow, 2)
    Return -1
End Function

' -------------------------------------------------------------------------
' Explicit Any scalar inputs hidden by lowering
' -------------------------------------------------------------------------

Private Function CallMessageRawBindingIndex(ByRef Context As DefiniteInitializationContext, _
    RawNodeBindings() As LongInt, ByRef WorkLeft As LongInt) As Integer
    ReDim RawNodeBindings(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               BindingId < 1 OrElse BindingId > UBound(Context.BindingRows) OrElse _
               (RawNodeBindings(NodeId) <> 0 AndAlso _
                RawNodeBindings(NodeId) <> BindingId) Then Return 0
            RawNodeBindings(NodeId) = BindingId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CallMessageArgumentVariable(ByVal ArgumentId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) OrElse _
       ContractNodes(ArgumentId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then Return 0
    Dim As LongInt NodeId = ContractNodes(ArgumentId).LeftId
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        Select Case ContractNodes(NodeId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            NodeId = ContractNodes(NodeId).LeftId
        Case Else
            If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
            Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
               ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               ContractSymbols(SymbolId).OriginText <> "source" OrElse _
               ContractSymbols(SymbolId).StorageText <> "local" Then Return 0
            Return SymbolId
        End Select
    Loop
    Return 0
End Function

Private Function CallMessageFormalMode(ByVal CallId As LongInt, _
    ByVal ParameterId As LongInt, ByRef ModeText As String, _
    ByRef WorkLeft As LongInt) As Integer
    ModeText = ""
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter
    Dim As LongInt Seen
    Do While Slot > 0
        WorkLeft -= 1: Seen += 1
        If WorkLeft < 0 OrElse Seen > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
           Slot > ContractParameterCount Then WorkLeft = -1: Return 0
        Dim As LongInt ParameterIndex = Slot - 1
        If ContractParameters(ParameterIndex).SymbolId = ParameterId Then
            ModeText = ContractParameters(ParameterIndex).ModeText
            Return -1
        End If
        Slot = ContractParameters(ParameterIndex).NextParameter
    Loop
    Return 0
End Function

Private Function CallMessageIndexInitializationTargets( _
    ByRef Context As DefiniteInitializationContext, RawNodeBindings() As LongInt, _
    ByRef PointerAliases As CallMessagePointerAliasIndex, _
    TargetSymbols() As LongInt, TargetBindings() As LongInt, _
    TargetMacroInvocations() As LongInt, TargetKinds() As UByte, _
    SafeAddressTargets() As UByte, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim TargetSymbols(0 To UBound(ContractNodes))
    ReDim TargetBindings(0 To UBound(ContractNodes))
    ReDim TargetMacroInvocations(0 To UBound(ContractNodes))
    ReDim TargetKinds(0 To UBound(ContractNodes))
    ReDim SafeAddressTargets(0 To UBound(ContractNodes))

    ' DELETE and DELETE[] have an original expression receipt even though the
    ' lowered tree is an internal null guard followed by a runtime release.
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As String ExpressionText = Schema27Value(RowIndex, 4)
            If Schema27Find("K", "expression", ExpressionText, _
               "memory-release-kind") > 0 Then
                Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
                If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
                Dim As LongInt SymbolId = MemorySemanticVariable(NodeId, WorkLeft)
                Dim As LongInt BindingId = RawNodeBindings(NodeId)
                If SymbolId > 0 AndAlso Context.CandidateSymbols(SymbolId) AndAlso _
                   BindingId > 0 AndAlso _
                   Context.BindingSymbols(BindingId) = SymbolId Then
                    TargetSymbols(NodeId) = SymbolId
                    TargetBindings(NodeId) = BindingId
                    TargetKinds(NodeId) Or= CALL_MESSAGE_TARGET_DELETE
                    Dim As LongInt RootId = ContractNodes(NodeId).RootId
                    If RootId > 0 AndAlso RootId <= UBound(TargetSymbols) AndAlso _
                       (TargetSymbols(RootId) = 0 OrElse _
                        TargetSymbols(RootId) = SymbolId) Then
                        TargetSymbols(RootId) = SymbolId
                        TargetBindings(RootId) = BindingId
                        TargetKinds(RootId) Or= CALL_MESSAGE_TARGET_DELETE
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' A const reference or pointer observes the referent but cannot initialize
    ' it. FBC passes a reference address by value in the lowered ABI, so use the
    ' selected G formal rather than the ARG node's mechanical passing mode.
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ArgumentId = Schema27Number(RowIndex, 1)
        If Schema27Number(RowIndex, 4) = POINTER_FLOW_NODE_CLASS_ARGUMENT Then
            Dim As LongInt CallId = ContractNodes(ArgumentId).ParentId
            Do While CallId > 0 AndAlso _
                     ContractNodes(CallId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                CallId = ContractNodes(CallId).ParentId
            Loop
            Dim As LongInt ParameterId = ContractNodes(ArgumentId).SymbolId
            Dim As String ModeText
            If ParameterId > 0 AndAlso ParameterId <= UBound(ContractSymbols) Then
                Dim As Integer ModeKnown = CallMessageFormalMode( _
                    CallId, ParameterId, ModeText, WorkLeft)
                If ModeKnown Then
                    Dim As LongInt FormalType = ContractSymbols(ParameterId).DataTypeId
                    Dim As LongInt PointerDepth = _
                        (FormalType And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) Shr _
                            FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION
                    Dim As LongInt ConstBit = _
                        FBLINT_SEMANTIC_DATATYPE_CONST Shl PointerDepth
                    Dim As UByte TargetKind
                    If PointerDepth = 0 AndAlso ModeText = "byref" AndAlso _
                       (FormalType And ConstBit) <> 0 Then
                        TargetKind = CALL_MESSAGE_TARGET_CONST_REFERENCE
                    ElseIf PointerDepth > 0 AndAlso ModeText = "byval" AndAlso _
                           (FormalType And ConstBit) <> 0 Then
                        TargetKind = CALL_MESSAGE_TARGET_CONST_POINTER
                    End If
                    If TargetKind Then
                        Dim As LongInt ArgumentSymbol = _
                            CallMessageArgumentVariable(ArgumentId, WorkLeft)
                        Dim As LongInt SymbolId = ArgumentSymbol
                        Dim As LongInt AliasAddressNode, AliasTargetNode, AliasBindingId
                        Dim As Integer UsesPointerAlias
                        If TargetKind = CALL_MESSAGE_TARGET_CONST_POINTER AndAlso _
                           (SymbolId < 1 OrElse _
                            SymbolId > UBound(Context.CandidateSymbols) OrElse _
                            Context.CandidateSymbols(SymbolId) = 0) Then
                            If CallMessagePointerAliasTarget(ArgumentSymbol, ArgumentId, _
                               Context.Blocks(), PointerAliases, SymbolId, _
                               AliasAddressNode, AliasTargetNode, AliasBindingId, _
                               WorkLeft) = 0 Then _
                                Return 0
                            If SymbolId > 0 AndAlso _
                               SymbolId <= UBound(Context.CandidateSymbols) AndAlso _
                               Context.CandidateSymbols(SymbolId) Then _
                                UsesPointerAlias = -1
                        End If
                        If SymbolId > 0 AndAlso _
                           SymbolId <= UBound(Context.CandidateSymbols) AndAlso _
                           Context.CandidateSymbols(SymbolId) Then
                            Dim As LongInt NodeId = ArgumentId
                            Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
                                WorkLeft -= 1
                                If WorkLeft < 0 Then Return 0
                                If RawNodeBindings(NodeId) > 0 OrElse _
                                   ContractNodes(NodeId).ClassId = _
                                        FBLINT_SEMANTIC_NODE_CLASS_VAR Then Exit Do
                                NodeId = ContractNodes(NodeId).LeftId
                            Loop
                            Dim As LongInt BindingId
                            If UsesPointerAlias Then
                                BindingId = AliasBindingId
                                If NodeId < 1 OrElse _
                                   NodeId > UBound(RawNodeBindings) OrElse _
                                   BindingId < 1 OrElse _
                                   BindingId > UBound(Context.BindingSymbols) OrElse _
                                   RawNodeBindings(NodeId) <> BindingId OrElse _
                                   Context.BindingSymbols(BindingId) <> ArgumentSymbol Then _
                                    Return 0
                            ElseIf NodeId > 0 AndAlso _
                               NodeId <= UBound(RawNodeBindings) Then _
                                BindingId = RawNodeBindings(NodeId)
                            End If
                            Dim As LongInt MacroInvocationId
                            If UsesPointerAlias = 0 AndAlso _
                               BindingId = 0 AndAlso NodeId > 0 Then _
                                MacroInvocationId = IndirectCallMacroInvocation( _
                                    NodeId, SymbolId, WorkLeft)
                            If (BindingId > 0 AndAlso _
                                ((UsesPointerAlias AndAlso _
                                  Context.BindingSymbols(BindingId) = ArgumentSymbol) OrElse _
                                 (UsesPointerAlias = 0 AndAlso _
                                  Context.BindingSymbols(BindingId) = SymbolId))) OrElse _
                               MacroInvocationId > 0 Then
                                Dim As LongInt PhaseRow = _
                                    MemorySemanticPhase(ArgumentId)
                                If PhaseRow = 0 Then PhaseRow = _
                                    MemorySemanticPhase(NodeId)
                                If PhaseRow < 1 OrElse _
                                   Schema27Number(PhaseRow, 4) <> 1 Then Return 0
                                If Context.SymbolPhases(SymbolId) <> 0 AndAlso _
                                   Context.SymbolPhases(SymbolId) <> PhaseRow Then Return 0
                                Context.SymbolPhases(SymbolId) = PhaseRow
                                TargetSymbols(NodeId) = SymbolId
                                TargetBindings(NodeId) = BindingId
                                TargetMacroInvocations(NodeId) = MacroInvocationId
                                TargetKinds(NodeId) Or= TargetKind
                                If UsesPointerAlias Then
                                    If AliasTargetNode < 1 OrElse _
                                       AliasTargetNode > UBound(SafeAddressTargets) Then _
                                        Return 0
                                    SafeAddressTargets(AliasTargetNode) = 1
                                End If
                            End If
                        End If
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CallMessageInitializationMacroSafety( _
    ByRef Context As DefiniteInitializationContext, _
    TargetSymbols() As LongInt, TargetMacroInvocations() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt TargetCounts(0 To UBound(Context.CandidateSymbols))
    Dim As LongInt ReferenceCounts(0 To UBound(Context.CandidateSymbols))
    For NodeId As LongInt = 1 To UBound(TargetSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = TargetSymbols(NodeId)
        If TargetMacroInvocations(NodeId) > 0 AndAlso SymbolId > 0 AndAlso _
           SymbolId <= UBound(TargetCounts) Then TargetCounts(SymbolId) += 1
    Next NodeId
    Dim As LongInt RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId > 0 AndAlso SymbolId <= UBound(TargetCounts) AndAlso _
               TargetCounts(SymbolId) > 0 Then ReferenceCounts(SymbolId) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(TargetCounts)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If TargetCounts(SymbolId) > 0 AndAlso _
           TargetCounts(SymbolId) <> ReferenceCounts(SymbolId) Then _
            Context.UnsafeSymbols(SymbolId) = 1
    Next SymbolId
    Return -1
End Function

Private Function CallMessageInitializationEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DefiniteInitializationContext, _
    TargetSymbols() As LongInt, TargetBindings() As LongInt, _
    TargetMacroInvocations() As LongInt, SafeAddressTargets() As UByte, _
    Findings() As UByte, _
    MacroFindings() As UByte, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0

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
        State = CallMessageInitializationEvaluate(ConditionId, SymbolId, _
            State, Context, TargetSymbols(), TargetBindings(), _
            TargetMacroInvocations(), SafeAddressTargets(), Findings(), _
            MacroFindings(), ChildTrue, _
            ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = CallMessageInitializationEvaluate(TrueId, _
            SymbolId, TrueInput, Context, TargetSymbols(), TargetBindings(), _
            TargetMacroInvocations(), SafeAddressTargets(), Findings(), _
            MacroFindings(), LeftTrue, _
            LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = CallMessageInitializationEvaluate(FalseId, _
            SymbolId, FalseInput, Context, TargetSymbols(), TargetBindings(), _
            TargetMacroInvocations(), SafeAddressTargets(), Findings(), _
            MacroFindings(), RightTrue, _
            RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = CallMessageInitializationEvaluate(ChildId, SymbolId, State, _
            Context, TargetSymbols(), TargetBindings(), _
            TargetMacroInvocations(), SafeAddressTargets(), Findings(), _
            MacroFindings(), ChildTrue, _
            ChildFalse, WorkLeft, Publish, Depth + 1)
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    If Publish AndAlso TargetSymbols(NodeId) = SymbolId Then
        If State And DEFINITE_INIT_UNINITIALIZED Then
            Dim As LongInt BindingId = TargetBindings(NodeId)
            If BindingId > 0 AndAlso BindingId <= UBound(Findings) Then
                Findings(BindingId) = 1
            ElseIf TargetMacroInvocations(NodeId) > 0 Then
                MacroFindings(NodeId) = 1
            Else
                WorkLeft = -1: Return 0
            End If
        End If
    End If
    ' Only a proven pointer-alias initializer is exempt from the generic address
    ' escape transfer.  Every other address or ByRef use remains opaque.
    If SafeAddressTargets(NodeId) = 0 Then _
        State = DefiniteInitializationApplyNode(NodeId, SymbolId, State, _
            Context, 0, WorkLeft)
    TrueStates = State: FalseStates = State
    If ContractNodes(NodeId).BranchTargetId > 0 AndAlso _
       NodeId <> ContractNodes(NodeId).RootId AndAlso _
       Context.IIfConditions(NodeId) = 0 Then
        ' DELETE, short-circuiting and other compiler expansions can embed a
        ' branch inside one CFG root. Its condition has already been visited.
        ' Preserve the pre-branch fact instead of sequentially treating a
        ' conditional write as definite or killing every later source use.
        TrueStates = Incoming: FalseStates = Incoming: Return Incoming
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
    End If
    Return State
End Function

Private Sub CallMessageAnalyzeInitialization(ByVal SymbolId As LongInt, _
    ByRef Context As DefiniteInitializationContext, _
    TargetSymbols() As LongInt, TargetBindings() As LongInt, _
    TargetMacroInvocations() As LongInt, SafeAddressTargets() As UByte, _
    Findings() As UByte, _
    MacroFindings() As UByte, ByRef WorkLeft As LongInt)
    Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Context.UnsafeSymbols(SymbolId) OrElse Context.UnsafePhases(PhaseRow) Then Exit Sub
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
    Context.Incoming(EntrySlot) = DEFINITE_INIT_UNINITIALIZED
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = CallMessageInitializationEvaluate(NodeId, _
            SymbolId, Context.Incoming(Slot), Context, TargetSymbols(), _
            TargetBindings(), TargetMacroInvocations(), SafeAddressTargets(), _
            Findings(), MacroFindings(), TrueStates, FalseStates, WorkLeft, 0)
        DefiniteInitializationFollowEdges Slot, State, TrueStates, FalseStates, _
            Context, WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then Exit Sub

    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = CallMessageInitializationEvaluate(NodeId, _
                SymbolId, Context.Incoming(Slot), Context, TargetSymbols(), _
                TargetBindings(), TargetMacroInvocations(), SafeAddressTargets(), _
                Findings(), MacroFindings(), TrueStates, FalseStates, WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

Private Sub RunCallMessageInitializationChecks(ByRef RootPath As String)
    If RuleIsEnabled("FBL-INIT-001", "init") = 0 Then Exit Sub
    Dim As DefiniteInitializationContext Context
    Dim As LongInt WorkLeft
    If DefiniteInitializationIndex(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    Dim As LongInt RawNodeBindings(), TargetSymbols(), TargetBindings()
    Dim As LongInt TargetMacroInvocations()
    Dim As UByte TargetKinds(), SafeAddressTargets(), Findings(), MacroFindings()
    Dim As CallMessagePointerAliasIndex PointerAliases
    ReDim Findings(0 To UBound(Context.BindingRows))
    ReDim MacroFindings(0 To UBound(ContractNodes))
    If CallMessageRawBindingIndex(Context, RawNodeBindings(), WorkLeft) = 0 OrElse _
       CallMessageIndexPointerAliases(RawNodeBindings(), _
           Context.BindingSymbols(), PointerAliases, WorkLeft) = 0 OrElse _
       CallMessageIndexInitializationTargets(Context, RawNodeBindings(), _
           PointerAliases, _
           TargetSymbols(), TargetBindings(), TargetMacroInvocations(), _
           TargetKinds(), SafeAddressTargets(), WorkLeft) = 0 OrElse _
       CallMessageInitializationMacroSafety(Context, TargetSymbols(), _
           TargetMacroInvocations(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: call-message input ownership is incomplete for " + RootPath
        Exit Sub
    End If
    Dim As UByte SelectedSymbols(0 To UBound(Context.CandidateSymbols))
    For NodeId As LongInt = 1 To UBound(TargetSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If TargetSymbols(NodeId) > 0 Then SelectedSymbols(TargetSymbols(NodeId)) = 1
    Next NodeId
    For SymbolId As LongInt = 1 To UBound(SelectedSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If SelectedSymbols(SymbolId) Then CallMessageAnalyzeInitialization _
            SymbolId, Context, TargetSymbols(), TargetBindings(), _
            TargetMacroInvocations(), SafeAddressTargets(), Findings(), _
            MacroFindings(), WorkLeft
    Next SymbolId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: call-message input value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    ' Validate every macro source before publishing any of them. This retains
    ' the same all-or-nothing origin guarantee as the compiler binding path.
    For NodeId As LongInt = 1 To UBound(MacroFindings)
        If MacroFindings(NodeId) = 0 Then Continue For
        Dim As String SitePath
        Dim As LongInt LineValue, ColumnValue
        If CallMessageSourceLocation(0, TargetMacroInvocations(NodeId), _
           SitePath, LineValue, ColumnValue) = 0 Then
            RecordAnalysisFailure "fb-linter: call-message macro input origins are incomplete for " + RootPath
            Exit Sub
        End If
    Next NodeId
    For BindingId As LongInt = 1 To UBound(Findings)
        If Findings(BindingId) Then _
            DefiniteInitializationReport RootPath, BindingId, Context
    Next BindingId
    For NodeId As LongInt = 1 To UBound(MacroFindings)
        If MacroFindings(NodeId) = 0 Then Continue For
        Dim As String SitePath
        Dim As LongInt LineValue, ColumnValue
        If CallMessageSourceLocation(0, TargetMacroInvocations(NodeId), _
           SitePath, LineValue, ColumnValue) Then _
            ConstantReportAt SitePath, CInt(LineValue), CInt(ColumnValue + 1), _
                "FBL-INIT-001", _
                "compiler control flow reaches this read of an explicit Any local before any definite write.", _
                "init"
    Next NodeId
End Sub

' -------------------------------------------------------------------------
' Null instance-method receivers
' -------------------------------------------------------------------------

Type CallMessageReceiverContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    ReceiverSymbols(Any) As LongInt
    ReceiverBindings(Any) As LongInt
    ReceiverMacroInvocations(Any) As LongInt
    ReceiverArguments(Any) As UByte
    Candidates(Any) As UByte
    InitialStates(Any) As UByte
    SymbolPhases(Any) As LongInt
    Findings(Any) As UByte
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
End Type

Private Function CallMessageReceiverInitialState(ByVal SymbolId As LongInt) As UByte
    If (ContractSymbols(SymbolId).Attributes And _
       FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) <> 0 Then _
        Return INDIRECT_CALL_UNKNOWN
    If (ContractSymbols(SymbolId).StatusFlags And _
       DEFINITE_INIT_STATUS_DONTINIT) <> 0 Then _
        Return INDIRECT_CALL_UNINITIALIZED
    Return INDIRECT_CALL_NULL
End Function

Private Function CallMessageReceiverValueNode(ByVal ArgumentId As LongInt, _
    ByRef ValueNodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    ValueNodeId = 0
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) OrElse _
       ContractNodes(ArgumentId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then Return 0
    Dim As LongInt NodeId = ContractNodes(ArgumentId).LeftId
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            NodeId = ContractNodes(NodeId).LeftId
        Else
            ValueNodeId = NodeId
            Return PointerFlowVariable(NodeId, WorkLeft)
        End If
    Loop
    Return 0
End Function

Private Function CallMessageIndexReceivers(ByRef Context As CallMessageReceiverContext, _
    ByRef Bindings As IndirectCallContext, ByRef WorkLeft As LongInt) As Integer
    ReDim Context.ReceiverSymbols(0 To UBound(ContractNodes))
    ReDim Context.ReceiverBindings(0 To UBound(ContractNodes))
    ReDim Context.ReceiverMacroInvocations(0 To UBound(ContractNodes))
    ReDim Context.ReceiverArguments(0 To UBound(ContractNodes))
    ReDim Context.Candidates(0 To UBound(ContractSymbols))
    ReDim Context.InitialStates(0 To UBound(ContractSymbols))
    ReDim Context.SymbolPhases(0 To UBound(ContractSymbols))
    ReDim Context.Findings(0 To UBound(ContractNodes))
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(CallId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               (.CallKind <> "direct" AndAlso .CallKind <> "virtual") Then Continue For
            Dim As LongInt ProcedureId = .SymbolId
            If (ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
               ContractSymbols(ProcedureId).ReceiverParameterId = 0) AndAlso _
               .StaticTargetId > 0 AndAlso .StaticTargetId <= UBound(ContractSymbols) Then _
                ProcedureId = .StaticTargetId
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
               ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               (ContractSymbols(ProcedureId).ProcedureAttributes And _
                FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 OrElse _
               ContractSymbols(ProcedureId).ReceiverParameterId < 1 Then Continue For
            Dim As LongInt ReceiverParameter = _
                ContractSymbols(ProcedureId).ReceiverParameterId
            Dim As LongInt ArgumentId = .RightId, ReceiverArgument, Visits
            Do While ArgumentId > 0
                WorkLeft -= 1: Visits += 1
                If WorkLeft < 0 OrElse Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
                   ArgumentId > UBound(ContractNodes) OrElse _
                   ContractNodes(ArgumentId).ClassId <> _
                   POINTER_FLOW_NODE_CLASS_ARGUMENT Then Return 0
                If ContractNodes(ArgumentId).SymbolId = ReceiverParameter Then
                    If ReceiverArgument <> 0 Then Return 0
                    ReceiverArgument = ArgumentId
                End If
                ArgumentId = ContractNodes(ArgumentId).RightId
            Loop
            If ReceiverArgument = 0 Then Continue For
            Dim As LongInt ValueNodeId
            Dim As LongInt SymbolId = CallMessageReceiverValueNode( _
                ReceiverArgument, ValueNodeId, WorkLeft)
            If SymbolId < 1 OrElse ValueNodeId < 1 Then Continue For
            If (ContractSymbols(SymbolId).DataTypeId And &H1E0) = 0 OrElse _
               ContractSymbols(SymbolId).SubTypeId < 1 Then Continue For
            Dim As LongInt BindingId = Bindings.NodeBindings(ValueNodeId)
            Dim As LongInt MacroInvocationId
            If BindingId > 0 Then
                If BindingId > UBound(Bindings.BindingRows) OrElse _
                   Bindings.BindingSymbols(BindingId) <> SymbolId OrElse _
                   Bindings.BindingRoles(BindingId) <> INDIRECT_CALL_ACCESS_READ OrElse _
                   Schema27Value(Bindings.BindingRows(BindingId), 2) <> _
                        "reference" Then Return 0
            Else
                MacroInvocationId = IndirectCallMacroInvocation( _
                    ValueNodeId, SymbolId, WorkLeft)
                If MacroInvocationId = 0 Then Return 0
            End If
            Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
            If PhaseRow = 0 OrElse PhaseRow <> MemorySemanticPhase(ValueNodeId) OrElse _
               Schema27Number(PhaseRow, 4) <> 1 Then Return 0
            If Context.SymbolPhases(SymbolId) <> 0 AndAlso _
               Context.SymbolPhases(SymbolId) <> PhaseRow Then Return 0
            Context.ReceiverSymbols(CallId) = SymbolId
            Context.ReceiverBindings(CallId) = BindingId
            Context.ReceiverMacroInvocations(CallId) = MacroInvocationId
            Context.ReceiverArguments(ReceiverArgument) = 1
            Context.Candidates(SymbolId) = 1
            Context.InitialStates(SymbolId) = _
                CallMessageReceiverInitialState(SymbolId)
            Context.SymbolPhases(SymbolId) = PhaseRow
        End With
    Next CallId
    Return -1
End Function

Private Sub CallMessageIndexReceiverStability( _
    ByRef Context As CallMessageReceiverContext, Unstable() As UByte, _
    ByRef WorkLeft As LongInt)
    ReDim Unstable(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Select Case ContractNodes(NodeId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            Dim As LongInt SymbolId = _
                PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
            If SymbolId > 0 AndAlso Context.Candidates(SymbolId) AndAlso _
               PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then _
                Unstable(SymbolId) = 1
        Case POINTER_FLOW_NODE_CLASS_ARGUMENT
            If Context.ReceiverArguments(NodeId) = 0 Then
                Dim As LongInt SymbolId = _
                    PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
                Dim As LongInt CallId = ContractNodes(NodeId).ParentId
                Do While CallId > 0 AndAlso CallId <= UBound(ContractNodes) AndAlso _
                         ContractNodes(CallId).ClassId = _
                            POINTER_FLOW_NODE_CLASS_ARGUMENT
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit Sub
                    CallId = ContractNodes(CallId).ParentId
                Loop
                If SymbolId > 0 AndAlso Context.Candidates(SymbolId) AndAlso _
                   MemorySemanticByValue(NodeId, CallId, WorkLeft) = 0 Then _
                    Unstable(SymbolId) = 1
            End If
        End Select
    Next NodeId
End Sub

Private Function CallMessageReceiverExpressionState(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef Context As CallMessageReceiverContext, _
    ByRef State As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    State = 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        State = IIf(Magnitude = 0, INDIRECT_CALL_NULL, INDIRECT_CALL_NONNULL)
        Return -1
    End If
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return CallMessageReceiverExpressionState(ContractNodes(NodeId).RightId, _
            SymbolId, Context, State, WorkLeft, Depth + 1)
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
        State = INDIRECT_CALL_NONNULL: Return -1
    End If
    If PointerFlowVariable(NodeId, WorkLeft) = SymbolId Then Return 0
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
    If CallMessageReceiverExpressionState(TrueId, SymbolId, Context, _
       TrueState, WorkLeft, Depth + 1) = 0 OrElse _
       CallMessageReceiverExpressionState(FalseId, SymbolId, Context, _
       FalseState, WorkLeft, Depth + 1) = 0 Then Return 0
    State = TrueState Or FalseState
    Return -1
End Function

Private Function CallMessageReceiverEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As CallMessageReceiverContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal Depth As Integer = 0) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0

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
        State = CallMessageReceiverEvaluate(ConditionId, SymbolId, State, _
            Context, ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = CallMessageReceiverEvaluate(TrueId, SymbolId, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = CallMessageReceiverEvaluate(FalseId, SymbolId, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = CallMessageReceiverEvaluate(ChildId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then _
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then _
            RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop

    With ContractNodes(NodeId)
        If Context.ReceiverSymbols(NodeId) = SymbolId Then
            If Publish Then Context.Findings(NodeId) Or= _
                State And (INDIRECT_CALL_UNINITIALIZED Or INDIRECT_CALL_NULL)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
            Dim As UByte ValueState
            If PointerFlowVariable(.RightId, WorkLeft) = SymbolId Then
                ' A direct self-assignment preserves the receiver value.
            ElseIf CallMessageReceiverExpressionState(.RightId, SymbolId, _
                   Context, ValueState, WorkLeft) Then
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
                If .IsZeroFill AndAlso .FillByte = 0 AndAlso _
                   ((.MemoryBytes = ContractSymbols(SymbolId).ElementBytes) OrElse _
                    (MemorySizeInteger(.RightId, Bytes, NegativeValue) AndAlso _
                     NegativeValue = 0 AndAlso _
                     Bytes = ContractSymbols(SymbolId).ElementBytes)) Then _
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

Private Sub CallMessageReceiverQueue(ByVal TargetSlot As LongInt, _
    ByVal State As UByte, ByRef Context As CallMessageReceiverContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt)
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

Private Sub CallMessageReceiverFollowEdges(ByVal Slot As LongInt, _
    ByVal State As UByte, ByVal TrueStates As UByte, _
    ByVal FalseStates As UByte, ByRef Context As CallMessageReceiverContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt)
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
            CallMessageReceiverQueue Schema27Rows(EdgeRow).WorkValue, _
                EdgeState, Context, WriteIndex, QueueCount, WorkLeft
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

Private Sub CallMessageAnalyzeReceiver(ByVal SymbolId As LongInt, _
    Unstable() As UByte, ByRef Context As CallMessageReceiverContext, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Unstable(SymbolId) OrElse Context.UnknownPhases(PhaseRow) Then Exit Sub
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
        Dim As UByte State = CallMessageReceiverEvaluate(NodeId, SymbolId, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, WorkLeft, 0)
        CallMessageReceiverFollowEdges Slot, State, TrueStates, FalseStates, _
            Context, WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then Exit Sub
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = CallMessageReceiverEvaluate(NodeId, SymbolId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

Private Function CallMessagePublishReceivers(ByRef Context As CallMessageReceiverContext, _
    ByRef Bindings As IndirectCallContext) As Integer
    For CallId As LongInt = 1 To UBound(Context.Findings)
        Dim As UByte State = Context.Findings(CallId)
        If State = 0 Then Continue For
        Dim As String SitePath
        Dim As LongInt LineValue, ColumnValue
        If CallMessageSourceLocation(Context.ReceiverBindings(CallId), _
           Context.ReceiverMacroInvocations(CallId), SitePath, _
           LineValue, ColumnValue) = 0 Then Return 0
        If (State And INDIRECT_CALL_NULL) AndAlso _
           RuleIsEnabled("FBL-PTR-001", "ptr") Then _
            ConstantReportAt SitePath, CInt(LineValue), CInt(ColumnValue + 1), _
                "FBL-PTR-001", _
                "compiler control flow permits a null local pointer receiver at this method call.", _
                "ptr"
    Next CallId
    Return -1
End Function

Private Sub RunCallMessageReceiverChecks(ByRef RootPath As String)
    If RuleIsEnabled("FBL-PTR-001", "ptr") = 0 Then Exit Sub
    Dim As CallMessageReceiverContext Context
    Dim As LongInt BlockCount, WorkLeft
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, WorkLeft, _
       FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: call-message " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - _
        (CONTROL_FLOW_WORK_LIMIT - WorkLeft)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: call-message receiver reachability is incomplete for " + RootPath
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
        Tails(), Context.NextEdges(), Context.FirstBlocks(), _
        Context.NextBlocks(), WorkLeft
    Dim As IndirectCallContext Bindings
    If WorkLeft < 0 OrElse _
       IndirectCallIndexBindings(Bindings, WorkLeft) = 0 OrElse _
       CallMessageIndexReceivers(Context, Bindings, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: call-message receiver ownership is incomplete for " + RootPath
        Exit Sub
    End If
    Dim As UByte Unstable()
    CallMessageIndexReceiverStability Context, Unstable(), WorkLeft
    For SymbolId As LongInt = 1 To UBound(Context.Candidates)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.Candidates(SymbolId) Then _
            CallMessageAnalyzeReceiver SymbolId, Unstable(), Context, WorkLeft
    Next SymbolId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: call-message receiver value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    If CallMessagePublishReceivers(Context, Bindings) = 0 Then _
        RecordAnalysisFailure "fb-linter: call-message receiver origins are incomplete for " + RootPath
End Sub

' -------------------------------------------------------------------------
' Uninitialized data passed through whole records
' -------------------------------------------------------------------------

Const CALL_MESSAGE_RECORD_UNINITIALIZED As UByte = 1
Const CALL_MESSAGE_RECORD_INITIALIZED As UByte = 2
Const CALL_MESSAGE_RECORD_OPAQUE As UByte = 4
Const CALL_MESSAGE_RECORD_ARGUMENT_BY_VALUE As UByte = 1
Const CALL_MESSAGE_RECORD_ARGUMENT_CONST_INPUT As UByte = 2
Const CALL_MESSAGE_RECORD_ARGUMENT_MUTABLE As UByte = 3
Const CALL_MESSAGE_RECORD_ACCESS_READ As UByte = 1
Const CALL_MESSAGE_RECORD_ACCESS_WRITE As UByte = 2
Const CALL_MESSAGE_RECORD_ACCESS_READ_WRITE As UByte = 3
Const CALL_MESSAGE_RECORD_ACCESS_ADDRESS As UByte = 4
Const CALL_MESSAGE_RECORD_ACCESS_BYREF As UByte = 5
Const CALL_MESSAGE_RECORD_ACCESS_CALLEE As UByte = 6
Const CALL_MESSAGE_RECORD_ACCESS_INVALID As UByte = &HFF
Const CALL_MESSAGE_RECORD_FIELD_NODE As LongInt = 19
Const CALL_MESSAGE_RECORD_LEAF_LIMIT As LongInt = 64
Const CALL_MESSAGE_RECORD_TOTAL_LEAF_LIMIT As LongInt = 4096

Type CallMessageRecordContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    IIfConditions(Any) As UByte
    CandidateTypes(Any) As LongInt
    CandidatePhases(Any) As LongInt
    SelectedSymbols(Any) As UByte
    UnsafeSymbols(Any) As UByte
    TypeStates(Any) As UByte
    TypeFirstLeaves(Any) As LongInt
    TypeLeafCounts(Any) As LongInt
    LeafOffsets(Any) As LongInt
    LeafBytes(Any) As LongInt
    LeafPaths(Any) As String
    LeafCount As LongInt
    ArgumentSymbols(Any) As LongInt
    ArgumentBindings(Any) As LongInt
    ArgumentMacroInvocations(Any) As LongInt
    ArgumentKinds(Any) As UByte
    SafeAddresses(Any) As UByte
    Findings(Any) As LongInt
    BindingAccess(Any) As UByte
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
End Type

Private Function CallMessageRecordScalarField(ByVal FieldId As LongInt) As Integer
    If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(FieldId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
           .OriginText <> "source" OrElse .ElementBytes < 1 OrElse _
           .HasFieldArrayRank = 0 OrElse .FieldArrayRank <> 0 Then Return 0
        If (.DataTypeId And &H1E0) <> 0 Then Return -1
        Select Case CInt(.DataTypeId And 31)
        Case 1 To 3, 5, 6, 8 To 16
            Return -1
        End Select
    End With
    Return 0
End Function

Private Function CallMessageRecordTypeHeader(ByVal TypeId As LongInt) As Integer
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(TypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           .OriginText <> "source" OrElse .IsUnion OrElse .BaseTypeId <> 0 OrElse _
           .ElementBytes < 1 OrElse .HasDeclaredFieldCount = 0 OrElse _
           .DeclaredFieldCount < 1 OrElse .DefaultConstructorId <> 0 OrElse _
           .CopyConstructorId <> 0 OrElse .ConstCopyConstructorId <> 0 OrElse _
           .DestructorId <> 0 OrElse .CopyAssignmentId <> 0 OrElse _
           .ConstCopyAssignmentId <> 0 OrElse .VirtualTableId <> 0 OrElse _
           .VirtualTableElements <> 0 Then Return 0
    End With
    Return (Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TypeId)), _
        "layout-finalized"), 4) = "1")
End Function

Private Function CallMessageRecordAppendLeaves( _
    ByRef Context As CallMessageRecordContext, ByVal TypeId As LongInt, _
    ByVal TopTypeId As LongInt, ByVal BaseOffset As LongInt, _
    ByRef PrefixText As String, TypeStack() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "record layout work budget exceeded": Return 0
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse TypeId < 1 OrElse _
       TypeId > UBound(ContractSymbols) Then
        FailureText = "record layout nesting is invalid": Return 0
    End If
    If TypeStack(TypeId) Then FailureText = "record layout contains a by-value cycle": Return 0
    If CallMessageRecordTypeHeader(TypeId) = 0 Then Return 0
    TypeStack(TypeId) = 1

    Dim As LongInt FieldId, Visits, PreviousEnd
    For FieldOrdinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 Then FailureText = "record field work budget exceeded": Exit For
        Dim As LongInt FieldProperty = Schema27Find("K", "symbol", _
            LTrim(Str(TypeId)), "declared-field:" + LTrim(Str(FieldOrdinal)))
        FieldId = Schema27Number(FieldProperty, 4)
        If FieldProperty = 0 OrElse FieldId < 1 OrElse _
           FieldId > UBound(ContractSymbols) Then
            FailureText = "record declared-field order is incomplete": Exit For
        End If
        With ContractSymbols(FieldId)
            If .OwnerId <> TypeId OrElse _
               .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
               .OriginText <> "source" OrElse .HasFieldArrayRank = 0 OrElse _
               .FieldArrayRank <> 0 OrElse .ArrayIsRuntime OrElse _
               .ElementBytes < 1 Then
                TypeStack(TypeId) = 0: Return 0
            End If
        End With
        Dim As LongInt FieldRow = Schema27Find("T", LTrim(Str(FieldId)))
        If FieldRow = 0 Then FailureText = "record field layout receipt is missing": Exit For
        Dim As LongInt FieldOffset = Schema27Number(FieldRow, 14)
        Dim As LongInt FieldBytes = ContractSymbols(FieldId).ElementBytes
        If FieldOffset < PreviousEnd OrElse FieldOffset < 0 OrElse _
           FieldBytes > ContractSymbols(TypeId).ElementBytes OrElse _
           FieldOffset > ContractSymbols(TypeId).ElementBytes - FieldBytes OrElse _
           Schema27Value(Schema27Find("K", "symbol", LTrim(Str(FieldId)), _
               "bit-width"), 4) <> "0" Then
            TypeStack(TypeId) = 0: Return 0
        End If
        PreviousEnd = FieldOffset + FieldBytes
        If BaseOffset > ContractSymbols(TopTypeId).ElementBytes - _
           PreviousEnd Then
            FailureText = "nested record field offset exceeds its owner": Exit For
        End If

        Dim As String FieldPath = PrefixText + ContractSymbols(FieldId).NameText
        If CallMessageRecordScalarField(FieldId) Then
            Context.LeafCount += 1
            If Context.LeafCount > CALL_MESSAGE_RECORD_TOTAL_LEAF_LIMIT Then
                FailureText = "record leaf total exceeds analysis limit": Exit For
            End If
            Context.LeafOffsets(Context.LeafCount) = BaseOffset + FieldOffset
            Context.LeafBytes(Context.LeafCount) = FieldBytes
            Context.LeafPaths(Context.LeafCount) = FieldPath
        ElseIf (ContractSymbols(FieldId).DataTypeId And 31) = 20 AndAlso _
               ContractSymbols(FieldId).SubTypeId > 0 Then
            FieldPath += "."
            If CallMessageRecordAppendLeaves(Context, _
               ContractSymbols(FieldId).SubTypeId, TopTypeId, _
               BaseOffset + FieldOffset, FieldPath, TypeStack(), WorkLeft, _
               FailureText, Depth + 1) = 0 Then
                TypeStack(TypeId) = 0: Return 0
            End If
        Else
            TypeStack(TypeId) = 0: Return 0
        End If
        If Len(FailureText) > 0 Then Exit For
    Next FieldOrdinal
    TypeStack(TypeId) = 0
    If Len(FailureText) > 0 Then Return 0
    If Visits <> ContractSymbols(TypeId).DeclaredFieldCount Then
        FailureText = "record field count is incomplete": Return 0
    End If
    Return -1
End Function

Private Function CallMessageRecordIndexType( _
    ByRef Context As CallMessageRecordContext, ByVal TypeId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If TypeId < 1 OrElse TypeId > UBound(Context.TypeStates) Then Return 0
    If Context.TypeStates(TypeId) = 2 Then Return -1
    If Context.TypeStates(TypeId) = 3 Then Return 0
    If Context.TypeStates(TypeId) = 1 Then _
        FailureText = "record type indexing is cyclic": Return 0
    Context.TypeStates(TypeId) = 1
    Dim As LongInt FirstLeaf = Context.LeafCount + 1
    Dim As UByte TypeStack(0 To UBound(ContractSymbols))
    Dim As String EmptyPrefix
    If CallMessageRecordAppendLeaves(Context, TypeId, TypeId, 0, EmptyPrefix, _
       TypeStack(), WorkLeft, FailureText) = 0 Then
        For LeafId As LongInt = FirstLeaf To Context.LeafCount
            Context.LeafPaths(LeafId) = ""
        Next LeafId
        Context.LeafCount = FirstLeaf - 1
        Context.TypeStates(TypeId) = 3
        Return 0
    End If
    Dim As LongInt LeafCount = Context.LeafCount - FirstLeaf + 1
    If LeafCount < 1 OrElse LeafCount > CALL_MESSAGE_RECORD_LEAF_LIMIT Then
        FailureText = "record has more than " + _
            LTrim(Str(CALL_MESSAGE_RECORD_LEAF_LIMIT)) + " scalar leaves"
        Context.TypeStates(TypeId) = 3: Return 0
    End If
    For LeftLeaf As LongInt = FirstLeaf To Context.LeafCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "record leaf validation budget exceeded": Return 0
        For RightLeaf As LongInt = LeftLeaf + 1 To Context.LeafCount
            Dim As LongInt LeftEnd = Context.LeafOffsets(LeftLeaf) + _
                Context.LeafBytes(LeftLeaf)
            Dim As LongInt RightEnd = Context.LeafOffsets(RightLeaf) + _
                Context.LeafBytes(RightLeaf)
            If Context.LeafOffsets(LeftLeaf) < RightEnd AndAlso _
               Context.LeafOffsets(RightLeaf) < LeftEnd Then
                Context.TypeStates(TypeId) = 3: Return 0
            End If
        Next RightLeaf
    Next LeftLeaf
    Context.TypeFirstLeaves(TypeId) = FirstLeaf
    Context.TypeLeafCounts(TypeId) = LeafCount
    Context.TypeStates(TypeId) = 2
    Return -1
End Function

Private Function CallMessageRecordIndexCandidates( _
    ByRef Context As CallMessageRecordContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.CandidateTypes(0 To UBound(ContractSymbols))
    ReDim Context.CandidatePhases(0 To UBound(ContractSymbols))
    ReDim Context.SelectedSymbols(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeSymbols(0 To UBound(ContractSymbols))
    ReDim Context.TypeStates(0 To UBound(ContractSymbols))
    ReDim Context.TypeFirstLeaves(0 To UBound(ContractSymbols))
    ReDim Context.TypeLeafCounts(0 To UBound(ContractSymbols))
    ReDim Context.LeafOffsets(0 To CALL_MESSAGE_RECORD_TOTAL_LEAF_LIMIT)
    ReDim Context.LeafBytes(0 To CALL_MESSAGE_RECORD_TOTAL_LEAF_LIMIT)
    ReDim Context.LeafPaths(0 To CALL_MESSAGE_RECORD_TOTAL_LEAF_LIMIT)
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "record candidate budget exceeded": Return 0
        With ContractSymbols(SymbolId)
            Dim As LongInt RejectedAttributes = _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               (.DataTypeId And 31) <> 20 OrElse .SubTypeId < 1 OrElse _
               .ArrayRank <> 0 OrElse .ElementBytes < 1 OrElse _
               (.Attributes And RejectedAttributes) <> 0 OrElse _
               (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
               (.StatusFlags And DEFINITE_INIT_STATUS_DONTINIT) = 0 Then Continue For
            Dim As LongInt TypeId = .SubTypeId
            If TypeId > UBound(ContractSymbols) OrElse _
               .ElementBytes <> ContractSymbols(TypeId).ElementBytes Then Continue For
            If CallMessageRecordIndexType(Context, TypeId, WorkLeft, _
               FailureText) Then Context.CandidateTypes(SymbolId) = TypeId
            If Len(FailureText) > 0 Then Return 0
        End With
    Next SymbolId
    Return -1
End Function

Private Function CallMessageRecordAccessCode(ByRef RoleText As String) As UByte
    Select Case RoleText
    Case "read": Return CALL_MESSAGE_RECORD_ACCESS_READ
    Case "write": Return CALL_MESSAGE_RECORD_ACCESS_WRITE
    Case "read-write": Return CALL_MESSAGE_RECORD_ACCESS_READ_WRITE
    Case "address": Return CALL_MESSAGE_RECORD_ACCESS_ADDRESS
    Case "byref": Return CALL_MESSAGE_RECORD_ACCESS_BYREF
    Case "callee": Return CALL_MESSAGE_RECORD_ACCESS_CALLEE
    End Select
    Return CALL_MESSAGE_RECORD_ACCESS_INVALID
End Function

Private Function CallMessageRecordIndexBindingAccess( _
    ByRef Context As CallMessageRecordContext, _
    ByRef Bindings As IndirectCallContext, ByRef WorkLeft As LongInt) As Integer
    ReDim Context.BindingAccess(0 To UBound(Bindings.BindingRows))
    Dim As LongInt RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > UBound(Context.BindingAccess) Then Return 0
        Dim As UByte RoleCode = _
            CallMessageRecordAccessCode(Schema27Value(RowIndex, 2))
        If Context.BindingAccess(BindingId) = 0 Then
            Context.BindingAccess(BindingId) = RoleCode
        ElseIf Context.BindingAccess(BindingId) <> RoleCode Then
            Context.BindingAccess(BindingId) = _
                CALL_MESSAGE_RECORD_ACCESS_INVALID
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CallMessageRecordStorage(ByVal NodeId As LongInt, _
    ByRef Bindings As IndirectCallContext, ByRef SymbolId As LongInt, _
    ByRef OffsetBytes As LongInt, ByRef LengthBytes As LongInt, _
    ByRef BindingId As LongInt, ByRef WorkLeft As LongInt) As Integer
    SymbolId = 0: OffsetBytes = 0: LengthBytes = 0: BindingId = 0
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        If BindingId = 0 AndAlso NodeId <= UBound(Bindings.NodeBindings) Then _
            BindingId = Bindings.NodeBindings(NodeId)
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, _
                 FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                If .RightId <> 0 Then Return 0
                NodeId = .LeftId
            Case CALL_MESSAGE_RECORD_FIELD_NODE
                If .RightId <> 0 OrElse .SymbolId < 1 OrElse _
                   .SymbolId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(.SymbolId).ClassId <> _
                        FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
                If LengthBytes = 0 Then _
                    LengthBytes = ContractSymbols(.SymbolId).ElementBytes
                NodeId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                SymbolId = .SymbolId: OffsetBytes = .ByteOffset
                If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(SymbolId).ClassId <> _
                        FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
                   ContractSymbols(SymbolId).OriginText <> "source" OrElse _
                   ContractSymbols(SymbolId).StorageText <> "local" OrElse _
                   OffsetBytes < 0 Then Return 0
                If LengthBytes = 0 Then
                    If (.DataTypeId And 31) = 20 AndAlso .SubTypeId > 0 AndAlso _
                       .SubTypeId <= UBound(ContractSymbols) Then
                        LengthBytes = ContractSymbols(.SubTypeId).ElementBytes
                    Else
                        ' Plain scalar variable nodes do not have a field node
                        ' from which to inherit their storage width.
                        LengthBytes = ContractSymbols(SymbolId).ElementBytes
                    End If
                End If
                If LengthBytes < 1 OrElse _
                   LengthBytes > ContractSymbols(SymbolId).ElementBytes OrElse _
                   OffsetBytes > ContractSymbols(SymbolId).ElementBytes - _
                        LengthBytes Then Return 0
                Return -1
            Case Else
                Return 0
            End Select
        End With
    Loop
    Return 0
End Function

Private Function CallMessageRecordArgumentAddress(ByVal ArgumentId As LongInt, _
    ByRef AddressNodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    AddressNodeId = 0
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    Dim As LongInt NodeId = ContractNodes(ArgumentId).LeftId
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            NodeId = ContractNodes(NodeId).LeftId
        ElseIf ContractNodes(NodeId).ClassId = _
               FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            AddressNodeId = NodeId: Return -1
        Else
            Return 0
        End If
    Loop
    Return 0
End Function

Private Function CallMessageRecordParentCall(ByVal ArgumentId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt CallId = ContractNodes(ArgumentId).ParentId
    Dim As Integer Depth
    Do While CallId > 0 AndAlso CallId <= UBound(ContractNodes) AndAlso _
             ContractNodes(CallId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then _
            WorkLeft = -1: Return 0
        CallId = ContractNodes(CallId).ParentId
    Loop
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Return CallId
End Function

Private Function CallMessageRecordArgumentKind(ByVal ArgumentId As LongInt, _
    ByVal CallId As LongInt, ByVal TypeId As LongInt, _
    ByVal HasAddress As Integer, ByRef WorkLeft As LongInt) As UByte
    Dim As LongInt ParameterId = ContractNodes(ArgumentId).SymbolId
    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
    Dim As String ModeText
    If CallMessageFormalMode(CallId, ParameterId, ModeText, WorkLeft) = 0 Then Return 0
    With ContractSymbols(ParameterId)
        ' Aggregate ByRef arguments are lowered through a compiler-generated
        ' address node.  The formal dtype, not the lowered actual shape,
        ' distinguishes them from source-level pointer arguments.
        If (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) = 0 AndAlso _
           (.DataTypeId And 31) = 20 AndAlso .SubTypeId = TypeId Then
            If ModeText = "byval" Then Return CALL_MESSAGE_RECORD_ARGUMENT_BY_VALUE
            If ModeText = "byref" Then
                If (.DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0 Then _
                    Return CALL_MESSAGE_RECORD_ARGUMENT_CONST_INPUT
                Return CALL_MESSAGE_RECORD_ARGUMENT_MUTABLE
            End If
        ElseIf HasAddress AndAlso (.DataTypeId And &H1E0) <> 0 AndAlso _
               .SubTypeId = TypeId AndAlso ModeText = "byval" Then
            ' A pointee qualifier occupies the const bit selected by the
            ' encoded pointer depth.  For a one-level pointer this is &h400.
            Dim As LongInt ConstBit = FBLINT_SEMANTIC_DATATYPE_CONST Shl _
                ((.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) Shr _
                    FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION)
            If (.DataTypeId And ConstBit) <> 0 Then _
                Return CALL_MESSAGE_RECORD_ARGUMENT_CONST_INPUT
            Return CALL_MESSAGE_RECORD_ARGUMENT_MUTABLE
        End If
    End With
    Return 0
End Function

Private Function CallMessageRecordIndexArguments( _
    ByRef Context As CallMessageRecordContext, _
    ByRef Bindings As IndirectCallContext, _
    ByRef PointerAliases As CallMessagePointerAliasIndex, _
    ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.ArgumentSymbols(0 To UBound(ContractNodes))
    ReDim Context.ArgumentBindings(0 To UBound(ContractNodes))
    ReDim Context.ArgumentMacroInvocations(0 To UBound(ContractNodes))
    ReDim Context.ArgumentKinds(0 To UBound(ContractNodes))
    ReDim Context.Findings(0 To UBound(ContractNodes))
    ReDim Context.SafeAddresses(0 To UBound(ContractNodes))
    For ArgumentId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "record argument budget exceeded": Return 0
        If ContractNodes(ArgumentId).ClassId <> _
           POINTER_FLOW_NODE_CLASS_ARGUMENT Then Continue For
        Dim As LongInt SymbolId, OffsetBytes, LengthBytes, BindingId
        Dim As Integer StorageKnown = CallMessageRecordStorage( _
            ContractNodes(ArgumentId).LeftId, Bindings, SymbolId, _
            OffsetBytes, LengthBytes, BindingId, WorkLeft)
        If WorkLeft < 0 Then
            FailureText = "record argument storage budget exceeded"
            Return 0
        End If
        Dim As LongInt ArgumentSymbol = SymbolId
        If StorageKnown = 0 Then
            ArgumentSymbol = CallMessageArgumentVariable(ArgumentId, WorkLeft)
            SymbolId = ArgumentSymbol
            OffsetBytes = 0: LengthBytes = 0: BindingId = 0
        End If
        Dim As LongInt AliasAddressNode, AliasTargetNode, AliasBindingId
        Dim As LongInt AliasTargetSymbol
        Dim As Integer UsesPointerAlias
        If SymbolId < 1 OrElse SymbolId > UBound(Context.CandidateTypes) OrElse _
           Context.CandidateTypes(SymbolId) = 0 Then
            If CallMessagePointerAliasTarget(ArgumentSymbol, ArgumentId, _
               Context.Blocks(), PointerAliases, AliasTargetSymbol, _
               AliasAddressNode, AliasTargetNode, AliasBindingId, WorkLeft) = 0 Then
                FailureText = "record pointer-alias budget exceeded"
                Return 0
            End If
            If AliasTargetSymbol > 0 AndAlso _
               AliasTargetSymbol <= UBound(Context.CandidateTypes) AndAlso _
               Context.CandidateTypes(AliasTargetSymbol) Then
                UsesPointerAlias = -1
                SymbolId = AliasTargetSymbol
                OffsetBytes = 0
                LengthBytes = ContractSymbols(SymbolId).ElementBytes
                BindingId = AliasBindingId
            End If
        End If
        If SymbolId < 1 OrElse SymbolId > UBound(Context.CandidateTypes) OrElse _
           Context.CandidateTypes(SymbolId) = 0 OrElse OffsetBytes <> 0 OrElse _
           LengthBytes <> ContractSymbols(SymbolId).ElementBytes Then Continue For
        Dim As LongInt MacroInvocationId
        If BindingId > 0 Then
            If BindingId > UBound(Bindings.BindingRows) OrElse _
               ((UsesPointerAlias AndAlso _
                 Bindings.BindingSymbols(BindingId) <> ArgumentSymbol) OrElse _
                (UsesPointerAlias = 0 AndAlso _
                 Bindings.BindingSymbols(BindingId) <> SymbolId)) OrElse _
               Schema27Value(Bindings.BindingRows(BindingId), 2) <> _
                    "reference" Then
                FailureText = "record argument source binding is incomplete"
                Return 0
            End If
        Else
            MacroInvocationId = IndirectCallMacroInvocation( _
                ContractNodes(ArgumentId).LeftId, SymbolId, WorkLeft)
            If MacroInvocationId = 0 Then
                FailureText = "record argument source ownership is incomplete"
                Return 0
            End If
        End If
        Dim As LongInt CallId = CallMessageRecordParentCall(ArgumentId, WorkLeft)
        If CallId = 0 Then FailureText = "record argument call owner is incomplete": Return 0
        Dim As LongInt AddressNodeId
        Dim As Integer HasAddress = CallMessageRecordArgumentAddress( _
            ArgumentId, AddressNodeId, WorkLeft)
        If UsesPointerAlias Then
            HasAddress = -1
            AddressNodeId = AliasAddressNode
        End If
        Dim As UByte ArgumentKind = CallMessageRecordArgumentKind(ArgumentId, _
            CallId, Context.CandidateTypes(SymbolId), HasAddress, WorkLeft)
        If ArgumentKind = 0 Then Continue For
        If BindingId > 0 AndAlso _
           (ArgumentKind = CALL_MESSAGE_RECORD_ARGUMENT_BY_VALUE OrElse _
            ArgumentKind = CALL_MESSAGE_RECORD_ARGUMENT_CONST_INPUT) Then
            If Context.BindingAccess(BindingId) <> CALL_MESSAGE_RECORD_ACCESS_READ AndAlso _
               Context.BindingAccess(BindingId) <> CALL_MESSAGE_RECORD_ACCESS_BYREF AndAlso _
               Context.BindingAccess(BindingId) <> CALL_MESSAGE_RECORD_ACCESS_ADDRESS Then
                FailureText = "record input access role is incomplete": Return 0
            End If
        End If
        Dim As LongInt PhaseRow = MemorySemanticPhase(ArgumentId)
        If PhaseRow = 0 Then PhaseRow = _
            MemorySemanticPhase(ContractNodes(ArgumentId).LeftId)
        If PhaseRow < 1 OrElse Schema27Number(PhaseRow, 4) <> 1 Then
            FailureText = "record argument phase is incomplete": Return 0
        End If
        If Context.CandidatePhases(SymbolId) <> 0 AndAlso _
           Context.CandidatePhases(SymbolId) <> PhaseRow Then
            FailureText = "record local spans multiple semantic phases": Return 0
        End If
        Context.CandidatePhases(SymbolId) = PhaseRow
        Context.SelectedSymbols(SymbolId) = 1
        Context.ArgumentSymbols(ArgumentId) = SymbolId
        Context.ArgumentBindings(ArgumentId) = BindingId
        Context.ArgumentMacroInvocations(ArgumentId) = MacroInvocationId
        Context.ArgumentKinds(ArgumentId) = ArgumentKind
        If HasAddress Then Context.SafeAddresses(AddressNodeId) = 1
    Next ArgumentId
    Return -1
End Function

Private Function CallMessageRecordFirstAddress(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            NodeId = ContractNodes(NodeId).LeftId
        ElseIf ContractNodes(NodeId).ClassId = _
               FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            Return NodeId
        Else
            Return 0
        End If
    Loop
    Return 0
End Function

Private Function CallMessageRecordIndexAddressSafety( _
    ByRef Context As CallMessageRecordContext, _
    ByRef Bindings As IndirectCallContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt AddressId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "record address budget exceeded": Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
                AddressId = CallMessageRecordFirstAddress(.LeftId, WorkLeft)
                If AddressId > 0 Then Context.SafeAddresses(AddressId) = 1
                AddressId = CallMessageRecordFirstAddress(.RightId, WorkLeft)
                If AddressId > 0 Then Context.SafeAddresses(AddressId) = 1
            ElseIf MemoryRawOperation(NodeId) > 0 Then
                Dim As LongInt ArgumentId = .RightId, Visits
                Do While ArgumentId > 0
                    WorkLeft -= 1: Visits += 1
                    If WorkLeft < 0 OrElse _
                       Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
                       ArgumentId > UBound(ContractNodes) OrElse _
                       ContractNodes(ArgumentId).ClassId <> _
                            POINTER_FLOW_NODE_CLASS_ARGUMENT Then
                        FailureText = "raw record argument chain is invalid": Return 0
                    End If
                    AddressId = CallMessageRecordFirstAddress( _
                        ContractNodes(ArgumentId).LeftId, WorkLeft)
                    If AddressId > 0 Then Context.SafeAddresses(AddressId) = 1
                    ArgumentId = ContractNodes(ArgumentId).RightId
                Loop
            End If
        End With
    Next NodeId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "record alias budget exceeded": Return 0
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_ADDROF OrElse _
           Context.SafeAddresses(NodeId) Then Continue For
        Dim As LongInt SymbolId, OffsetBytes, LengthBytes, BindingId
        If CallMessageRecordStorage(NodeId, Bindings, SymbolId, OffsetBytes, _
           LengthBytes, BindingId, WorkLeft) AndAlso SymbolId > 0 AndAlso _
           SymbolId <= UBound(Context.SelectedSymbols) AndAlso _
           Context.SelectedSymbols(SymbolId) Then Context.UnsafeSymbols(SymbolId) = 1
    Next NodeId
    Return -1
End Function

Private Function CallMessageRecordCoversLeaf(ByVal OffsetBytes As LongInt, _
    ByVal LengthBytes As LongInt, ByVal LeafOffset As LongInt, _
    ByVal LeafBytes As LongInt) As Integer
    If OffsetBytes < 0 OrElse LengthBytes < 1 OrElse LeafOffset < 0 OrElse _
       LeafBytes < 1 Then Return 0
    If OffsetBytes > LeafOffset Then Return 0
    Return (LeafOffset - OffsetBytes <= LengthBytes - 1 AndAlso _
        LeafBytes <= LengthBytes - (LeafOffset - OffsetBytes))
End Function

Private Function CallMessageRecordValueState(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal LeafOffset As LongInt, _
    ByVal LeafBytes As LongInt, ByVal Incoming As UByte, _
    ByRef Context As CallMessageRecordContext, _
    ByRef Bindings As IndirectCallContext, ByRef State As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    State = CALL_MESSAGE_RECORD_OPAQUE
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If Len(ContractNodes(NodeId).ConstantKey) > 0 Then
        State = CALL_MESSAGE_RECORD_INITIALIZED: Return -1
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
        State = CALL_MESSAGE_RECORD_INITIALIZED: Return -1
    End If
    ' IIf lowers each selected result through an assignment to a compiler
    ' temporary.  The assignment expression has the value of its right side;
    ' following that side preserves Any provenance without depending on the
    ' temporary's implementation-only symbol identity.
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
        If ContractNodes(NodeId).RightId < 1 Then Return 0
        Return CallMessageRecordValueState(ContractNodes(NodeId).RightId, _
            SymbolId, LeafOffset, LeafBytes, Incoming, Context, Bindings, _
            State, WorkLeft, Depth + 1)
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ClassId = CALL_MESSAGE_RECORD_FIELD_NODE Then
        Dim As LongInt SourceSymbol, SourceOffset, SourceBytes, SourceBinding
        If CallMessageRecordStorage(NodeId, Bindings, SourceSymbol, _
           SourceOffset, SourceBytes, SourceBinding, WorkLeft) = 0 Then Return 0
        If SourceSymbol = SymbolId AndAlso SourceOffset = LeafOffset AndAlso _
           SourceBytes = LeafBytes Then
            State = Incoming
        ElseIf (ContractSymbols(SourceSymbol).StatusFlags And _
                DEFINITE_INIT_STATUS_DONTINIT) <> 0 Then
            If (ContractSymbols(SourceSymbol).DataTypeId And 31) = 20 Then
                State = CALL_MESSAGE_RECORD_OPAQUE
            Else
                State = CALL_MESSAGE_RECORD_UNINITIALIZED
            End If
        Else
            State = CALL_MESSAGE_RECORD_INITIALIZED
        End If
        Return -1
    End If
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
    If CallMessageRecordValueState(TrueId, SymbolId, LeafOffset, LeafBytes, _
       Incoming, Context, Bindings, TrueState, WorkLeft, Depth + 1) = 0 OrElse _
       CallMessageRecordValueState(FalseId, SymbolId, LeafOffset, LeafBytes, _
       Incoming, Context, Bindings, FalseState, WorkLeft, Depth + 1) = 0 Then _
        Return 0
    State = TrueState Or FalseState
    Return -1
End Function

Private Function CallMessageRecordCopyState(ByVal SourceId As LongInt, _
    ByVal SymbolId As LongInt, ByVal DestinationOffset As LongInt, _
    ByVal LeafOffset As LongInt, ByVal LeafBytes As LongInt, _
    ByVal Incoming As UByte, ByRef Bindings As IndirectCallContext, _
    ByRef WorkLeft As LongInt) As UByte
    Dim As LongInt SourceSymbol, SourceOffset, SourceBytes, SourceBinding
    If CallMessageRecordStorage(SourceId, Bindings, SourceSymbol, SourceOffset, _
       SourceBytes, SourceBinding, WorkLeft) = 0 Then _
        Return CALL_MESSAGE_RECORD_OPAQUE
    Dim As LongInt RelativeOffset = LeafOffset - DestinationOffset
    If RelativeOffset < 0 OrElse RelativeOffset > SourceBytes - 1 OrElse _
       LeafBytes > SourceBytes - RelativeOffset Then _
        Return CALL_MESSAGE_RECORD_OPAQUE
    If SourceSymbol = SymbolId AndAlso _
       SourceOffset + RelativeOffset = LeafOffset Then Return Incoming
    If (ContractSymbols(SourceSymbol).StatusFlags And _
       DEFINITE_INIT_STATUS_DONTINIT) = 0 Then _
        Return CALL_MESSAGE_RECORD_INITIALIZED
    Return CALL_MESSAGE_RECORD_OPAQUE
End Function

Private Function CallMessageRecordApplyNode(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal LeafOffset As LongInt, _
    ByVal LeafBytes As LongInt, ByVal Incoming As UByte, _
    ByRef Context As CallMessageRecordContext, _
    ByRef Bindings As IndirectCallContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer) As UByte
    Dim As UByte State = Incoming
    With ContractNodes(NodeId)
        If Context.ArgumentSymbols(NodeId) = SymbolId Then
            If Publish AndAlso _
               (Context.ArgumentKinds(NodeId) = _
                    CALL_MESSAGE_RECORD_ARGUMENT_BY_VALUE OrElse _
                Context.ArgumentKinds(NodeId) = _
                    CALL_MESSAGE_RECORD_ARGUMENT_CONST_INPUT) AndAlso _
               (State And CALL_MESSAGE_RECORD_UNINITIALIZED) Then
                Dim As LongInt TypeId = Context.CandidateTypes(SymbolId)
                Dim As LongInt FirstLeaf = Context.TypeFirstLeaves(TypeId)
                Dim As LongInt LeafSlot = FirstLeaf
                Do While LeafSlot < FirstLeaf + Context.TypeLeafCounts(TypeId)
                    If Context.LeafOffsets(LeafSlot) = LeafOffset AndAlso _
                       Context.LeafBytes(LeafSlot) = LeafBytes Then Exit Do
                    LeafSlot += 1
                Loop
                If LeafSlot < FirstLeaf + Context.TypeLeafCounts(TypeId) AndAlso _
                   Context.Findings(NodeId) = 0 Then Context.Findings(NodeId) = LeafSlot
            End If
            If Context.ArgumentKinds(NodeId) = _
               CALL_MESSAGE_RECORD_ARGUMENT_MUTABLE Then _
                State = CALL_MESSAGE_RECORD_OPAQUE
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt TargetSymbol, TargetOffset, TargetBytes, TargetBinding
            If CallMessageRecordStorage(.LeftId, Bindings, TargetSymbol, _
               TargetOffset, TargetBytes, TargetBinding, WorkLeft) AndAlso _
               TargetSymbol = SymbolId AndAlso _
               CallMessageRecordCoversLeaf(TargetOffset, TargetBytes, _
                   LeafOffset, LeafBytes) Then
                If TargetBinding < 1 OrElse _
                   TargetBinding > UBound(Context.BindingAccess) Then
                    WorkLeft = -1: Return 0
                End If
                Select Case Context.BindingAccess(TargetBinding)
                Case CALL_MESSAGE_RECORD_ACCESS_WRITE
                    Dim As UByte ValueState
                    If CallMessageRecordValueState(.RightId, SymbolId, _
                       LeafOffset, LeafBytes, State, Context, Bindings, _
                       ValueState, WorkLeft) Then
                        State = ValueState
                    Else
                        State = CALL_MESSAGE_RECORD_OPAQUE
                    End If
                Case CALL_MESSAGE_RECORD_ACCESS_READ_WRITE
                    ' A compound update cannot define bytes that were already
                    ' uninitialized, and it preserves known initialized state.
                Case Else
                    WorkLeft = -1: Return 0
                End Select
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt TargetSymbol, TargetOffset, TargetBytes, TargetBinding
            If CallMessageRecordStorage(.LeftId, Bindings, TargetSymbol, _
               TargetOffset, TargetBytes, TargetBinding, WorkLeft) AndAlso _
               TargetSymbol = SymbolId AndAlso _
               CallMessageRecordCoversLeaf(TargetOffset, .MemoryBytes, _
                   LeafOffset, LeafBytes) Then
                If .MemoryOperation = "fill" Then
                    State = CALL_MESSAGE_RECORD_INITIALIZED
                ElseIf .MemoryOperation = "move" Then
                    State = CallMessageRecordCopyState(.RightId, SymbolId, _
                        TargetOffset, LeafOffset, LeafBytes, State, Bindings, _
                        WorkLeft)
                Else
                    State = CALL_MESSAGE_RECORD_OPAQUE
                End If
            End If
        Else
            Dim As Integer RawOperation = MemoryRawOperation(NodeId)
            If RawOperation > 0 Then
                Dim As LongInt DestinationId = _
                    MemorySizeArgument(NodeId, 0, WorkLeft)
                Dim As LongInt TargetSymbol, TargetOffset, TargetBytes, TargetBinding
                If CallMessageRecordStorage(DestinationId, Bindings, _
                   TargetSymbol, TargetOffset, TargetBytes, TargetBinding, _
                   WorkLeft) AndAlso TargetSymbol = SymbolId Then
                    Dim As ULongInt Bytes
                    Dim As Integer NegativeValue
                    If MemorySizeInteger(MemorySizeArgument(NodeId, 2, WorkLeft), _
                       Bytes, NegativeValue) AndAlso NegativeValue = 0 AndAlso _
                       Bytes <= &H7FFFFFFF AndAlso _
                       CallMessageRecordCoversLeaf(TargetOffset, CLng(Bytes), _
                           LeafOffset, LeafBytes) Then
                        If RawOperation <= 2 Then
                            State = CALL_MESSAGE_RECORD_INITIALIZED
                        Else
                            State = CallMessageRecordCopyState( _
                                MemorySizeArgument(NodeId, 1, WorkLeft), _
                                SymbolId, TargetOffset, LeafOffset, LeafBytes, _
                                State, Bindings, WorkLeft)
                        End If
                    End If
                End If
            End If
        End If
    End With
    Return State
End Function

Private Function CallMessageRecordEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal LeafOffset As LongInt, _
    ByVal LeafBytes As LongInt, ByVal Incoming As UByte, _
    ByRef Context As CallMessageRecordContext, _
    ByRef Bindings As IndirectCallContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0

    Dim As UByte State = Incoming
    Dim As UByte ChildTrue, ChildFalse, LeftTrue, LeftFalse
    Dim As UByte RightTrue, RightFalse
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
        State = CallMessageRecordEvaluate(ConditionId, SymbolId, LeafOffset, _
            LeafBytes, State, Context, Bindings, ChildTrue, ChildFalse, _
            WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = CallMessageRecordEvaluate(TrueId, SymbolId, _
            LeafOffset, LeafBytes, TrueInput, Context, Bindings, LeftTrue, _
            LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = CallMessageRecordEvaluate(FalseId, SymbolId, _
            LeafOffset, LeafBytes, FalseInput, Context, Bindings, RightTrue, _
            RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue
        FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = CallMessageRecordEvaluate(ChildId, SymbolId, LeafOffset, _
            LeafBytes, State, Context, Bindings, ChildTrue, ChildFalse, _
            WorkLeft, Publish, Depth + 1)
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = CallMessageRecordApplyNode(NodeId, SymbolId, LeafOffset, _
        LeafBytes, State, Context, Bindings, WorkLeft, Publish)
    TrueStates = State: FalseStates = State
    If ContractNodes(NodeId).BranchTargetId > 0 AndAlso _
       NodeId <> ContractNodes(NodeId).RootId AndAlso _
       Context.IIfConditions(NodeId) = 0 Then
        TrueStates = Incoming: FalseStates = Incoming
        Return Incoming
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
    End If
    Return State
End Function

Private Sub CallMessageRecordQueue(ByVal TargetSlot As LongInt, _
    ByVal State As UByte, ByRef Context As CallMessageRecordContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt)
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

Private Sub CallMessageRecordFollowEdges(ByVal Slot As LongInt, _
    ByVal State As UByte, ByVal TrueStates As UByte, _
    ByVal FalseStates As UByte, ByRef Context As CallMessageRecordContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt)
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
            CallMessageRecordQueue Schema27Rows(EdgeRow).WorkValue, EdgeState, _
                Context, WriteIndex, QueueCount, WorkLeft
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

Private Sub CallMessageAnalyzeRecordLeaf(ByVal SymbolId As LongInt, _
    ByVal LeafId As LongInt, ByRef Context As CallMessageRecordContext, _
    ByRef Bindings As IndirectCallContext, ByRef WorkLeft As LongInt)
    Dim As LongInt PhaseRow = Context.CandidatePhases(SymbolId)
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
    Context.Incoming(EntrySlot) = CALL_MESSAGE_RECORD_UNINITIALIZED
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = CallMessageRecordEvaluate(NodeId, SymbolId, _
            Context.LeafOffsets(LeafId), Context.LeafBytes(LeafId), _
            Context.Incoming(Slot), Context, Bindings, TrueStates, _
            FalseStates, WorkLeft, 0)
        CallMessageRecordFollowEdges Slot, State, TrueStates, FalseStates, _
            Context, WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then Exit Sub
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number( _
                Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = CallMessageRecordEvaluate(NodeId, SymbolId, _
                Context.LeafOffsets(LeafId), Context.LeafBytes(LeafId), _
                Context.Incoming(Slot), Context, Bindings, TrueStates, _
                FalseStates, WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

Private Function CallMessagePublishRecordFindings(ByRef RootPath As String, _
    ByRef Context As CallMessageRecordContext, _
    ByRef Bindings As IndirectCallContext) As Integer
    Dim As String SitePaths(0 To UBound(Context.Findings))
    Dim As LongInt SiteLines(0 To UBound(Context.Findings))
    Dim As LongInt SiteColumns(0 To UBound(Context.Findings))
    For ArgumentId As LongInt = 1 To UBound(Context.Findings)
        If Context.Findings(ArgumentId) = 0 Then Continue For
        If CallMessageSourceLocation(Context.ArgumentBindings(ArgumentId), _
           Context.ArgumentMacroInvocations(ArgumentId), _
           SitePaths(ArgumentId), SiteLines(ArgumentId), _
           SiteColumns(ArgumentId)) = 0 Then Return 0
    Next ArgumentId
    For ArgumentId As LongInt = 1 To UBound(Context.Findings)
        Dim As LongInt LeafId = Context.Findings(ArgumentId)
        If LeafId = 0 Then Continue For
        Dim As String MessageText
        If Context.ArgumentKinds(ArgumentId) = _
           CALL_MESSAGE_RECORD_ARGUMENT_BY_VALUE Then
            MessageText = "compiler control flow passes this record by value while field '" + _
                Context.LeafPaths(LeafId) + "' may still contain explicit Any data."
        Else
            MessageText = "compiler control flow passes this record to a const input while field '" + _
                Context.LeafPaths(LeafId) + "' may still contain explicit Any data."
        End If
        ConstantReportAt SitePaths(ArgumentId), CInt(SiteLines(ArgumentId)), _
            CInt(SiteColumns(ArgumentId) + 1), "FBL-INIT-003", MessageText, "init"
    Next ArgumentId
    Return -1
End Function

Private Function CallMessageRecordCapabilities(ByRef RootPath As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, _
           "symbol-identities"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "lowered-ast"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "source-call-bindings"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "aggregate-field-order"), 3) <> "available" OrElse _
           Schema20Choice(Schema27Value(Schema27Find("CAP", ModuleText, _
           "source-access-roles"), 3), "|partial|available|") = 0 Then
            RecordAnalysisFailure "fb-linter: record call-input facts are unavailable for " + RootPath
            Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

Private Sub RunCallMessageRecordChecks(ByRef RootPath As String)
    If RuleIsEnabled("FBL-INIT-003", "init") = 0 Then Exit Sub
    If CallMessageRecordCapabilities(RootPath) = 0 Then Exit Sub
    Dim As CallMessageRecordContext Context
    Dim As LongInt BlockCount, WorkLeft
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, WorkLeft, _
       FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: call-message " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - _
        (CONTROL_FLOW_WORK_LIMIT - WorkLeft)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: record call-input reachability is incomplete for " + RootPath
        Exit Sub
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.IIfConditions(0 To UBound(ContractNodes))
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)
    Dim As LongInt Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), BlockCount, Context.Heads(), _
        Tails(), Context.NextEdges(), Context.FirstBlocks(), _
        Context.NextBlocks(), WorkLeft
    Dim As LongInt EdgeRow = Schema27First("EV")
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt ParentId = Schema27Number(EdgeRow, 1)
        Dim As LongInt ChildId = Schema27Number(EdgeRow, 2)
        If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
           ChildId > 0 AndAlso ChildId <= UBound(ContractNodes) AndAlso _
           ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF AndAlso _
           Schema27Value(EdgeRow, 4) = "condition" Then _
            Context.IIfConditions(ChildId) = 1
        EdgeRow = Schema27Rows(EdgeRow).NextTag
    Loop
    Dim As IndirectCallContext Bindings
    Dim As CallMessagePointerAliasIndex PointerAliases
    If WorkLeft < 0 OrElse _
       IndirectCallIndexBindings(Bindings, WorkLeft) = 0 OrElse _
       CallMessageIndexPointerAliases(Bindings.NodeBindings(), _
           Bindings.BindingSymbols(), PointerAliases, WorkLeft) = 0 OrElse _
       CallMessageRecordIndexBindingAccess(Context, Bindings, WorkLeft) = 0 OrElse _
       CallMessageRecordIndexCandidates(Context, WorkLeft, FailureText) = 0 OrElse _
       CallMessageRecordIndexArguments(Context, Bindings, PointerAliases, _
           WorkLeft, FailureText) = 0 OrElse _
       CallMessageRecordIndexAddressSafety(Context, Bindings, WorkLeft, _
           FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = _
            "record call-input ownership is incomplete"
        RecordAnalysisFailure "fb-linter: call-message " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    For SymbolId As LongInt = 1 To UBound(Context.SelectedSymbols)
        If Context.SelectedSymbols(SymbolId) = 0 OrElse _
           Context.UnsafeSymbols(SymbolId) Then Continue For
        Dim As LongInt TypeId = Context.CandidateTypes(SymbolId)
        Dim As LongInt FirstLeaf = Context.TypeFirstLeaves(TypeId)
        Dim As LongInt LastLeaf = FirstLeaf + Context.TypeLeafCounts(TypeId) - 1
        For LeafId As LongInt = FirstLeaf To LastLeaf
            CallMessageAnalyzeRecordLeaf SymbolId, LeafId, Context, _
                Bindings, WorkLeft
            If WorkLeft < 0 Then Exit For
        Next LeafId
        If WorkLeft < 0 Then Exit For
    Next SymbolId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: record call-input value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    If CallMessagePublishRecordFindings(RootPath, Context, Bindings) = 0 Then _
        RecordAnalysisFailure "fb-linter: record call-input origins are incomplete for " + RootPath
End Sub

' -------------------------------------------------------------------------
' Entry point
' -------------------------------------------------------------------------

Sub RunCallMessageChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    RunCallMessageInitializationChecks RootPath
    RunCallMessageReceiverChecks RootPath
    RunCallMessageRecordChecks RootPath
End Sub

#EndIf
' end of fb_linter_call_message_rules.bi
