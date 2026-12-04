' Project: fb-linter
' File: fb_linter_pointer_lifetime_rules.bi
' Purpose: Review addresses that outlive compiler-owned local storage.
' Responsibilities: Typed storage owners, result slots, aliases and containing scopes.
' This file intentionally does NOT infer heap ownership, aggregate-field aliases or
' interprocedural pointer effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_LIFETIME_RULES_BI
#Define FB_LINTER_POINTER_LIFETIME_RULES_BI

' FBC 1.20.4 symb.bi: result slots and parameter storage are distinct from
' a caller-owned reference. ByVal parameters are local copies with local life.
Const POINTER_LIFETIME_RESULT As LongInt = &H00020000
Const POINTER_LIFETIME_BYREF_PARAMETER As LongInt = &H00010000
Const POINTER_LIFETIME_ARRAY_PARAMETER As LongInt = &H00004000

#Ifdef FBLINT_POINTER_LIFETIME_TEST_STATE_CELL_LIMIT
#If FBLINT_POINTER_LIFETIME_TEST_STATE_CELL_LIMIT < 1
#Error FBLINT_POINTER_LIFETIME_TEST_STATE_CELL_LIMIT must be positive
#EndIf
Const POINTER_LIFETIME_STATE_CELL_LIMIT As LongInt = _
    FBLINT_POINTER_LIFETIME_TEST_STATE_CELL_LIMIT
#Else
Const POINTER_LIFETIME_STATE_CELL_LIMIT As LongInt = 262144
#EndIf
Const POINTER_LIFETIME_WORK_LIMIT As LongInt = _
    32 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
Const POINTER_LIFETIME_SOURCE_ADDRESS As UByte = 1
Const POINTER_LIFETIME_SOURCE_STRING As UByte = 2

Type PointerLifetimeAliasContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    NodeOwners(Any) As LongInt
    CandidatePhases(Any) As LongInt
    CandidateUnstable(Any) As UByte
    SourcePhases(Any) As LongInt
    SourceKinds(Any) As UByte
    SourceInvalid(Any) As UByte
End Type

Declare Function PointerLifetimeAddressOwner(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt
Declare Function PointerFlowVariable(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
Declare Function PointerFlowPointeeBase(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
Declare Function PointerFlowAddressWrite(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
Declare Sub PointerFlowConditionalBlocks(Blocks() As CompilerControlBlock, _
    ByVal BlockCount As LongInt, ByRef WorkLeft As LongInt)
Declare Sub PointerFlowIndexExecution(Blocks() As CompilerControlBlock, _
    ByVal BlockCount As LongInt, Heads() As LongInt, Tails() As LongInt, _
    NextEdges() As LongInt, FirstBlocks() As LongInt, NextBlocks() As LongInt, _
    ByRef WorkLeft As LongInt)
Declare Function PointerLifetimeExpressionCarries(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    CandidateSlots() As LongInt, State() As UByte, _
    ByRef Context As PointerLifetimeAliasContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
Declare Sub PointerLifetimeEvaluate(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    CandidateSlots() As LongInt, ByVal CandidateCount As LongInt, _
    State() As UByte, Findings() As UByte, _
    ByRef Context As PointerLifetimeAliasContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0)

' -------------------------------------------------------------------------
' Addressed storage and accepted lexical ownership
' -------------------------------------------------------------------------

Function PointerLifetimeStorageOwner(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            Dim As LongInt SymbolId = .SymbolId
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
            With ContractSymbols(SymbolId)
                If (.Attributes And (POINTER_LIFETIME_BYREF_PARAMETER Or POINTER_LIFETIME_ARRAY_PARAMETER)) <> 0 Then Return 0
                If .Attributes And CONTRACT_SYMBOL_ATTRIB_REF Then
                    Dim As LongInt InitializerId = .InitializerAssignmentId
                    If InitializerId < 1 OrElse InitializerId > UBound(ContractNodes) Then Return 0
                    Return PointerLifetimeAddressOwner(ContractNodes(InitializerId).RightId, WorkLeft, Depth + 1)
                End If
            End With
            Return SymbolId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, 19 ' FIELD retains the containing object's storage.
            Return PointerLifetimeStorageOwner(.LeftId, WorkLeft, Depth + 1)
        Case 18 ' IDX: left is the index; right is the actual array variable.
            Return PointerLifetimeStorageOwner(.RightId, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
            ' @*p addresses p's pointee, not the local variable holding p.
            ' Only an observed address expression can establish local storage.
            Return PointerLifetimeAddressOwner(.LeftId, WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Function PointerLifetimeTargetOwner(ByVal NodeId As LongInt, _
    ByRef CallerOwned As Integer, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            Dim As LongInt SymbolId = .SymbolId
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
            With ContractSymbols(SymbolId)
                If .Attributes And (POINTER_LIFETIME_BYREF_PARAMETER Or _
                   POINTER_LIFETIME_ARRAY_PARAMETER) Then
                    CallerOwned = -1
                    Return SymbolId
                End If
            End With
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, 19 ' FIELD stores into its containing object.
            Return PointerLifetimeTargetOwner(.LeftId, CallerOwned, WorkLeft, Depth + 1)
        Case 18 ' IDX stores into the array represented by its right operand.
            Return PointerLifetimeTargetOwner(.RightId, CallerOwned, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
            ' A write through a pointer parameter updates storage supplied by
            ' the caller. Rebinding a ByVal pointer variable itself remains a
            ' local operation and reaches the ordinary owner query below.
            Dim As LongInt ValueId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            Dim As LongInt SymbolId
            If ValueId > 0 AndAlso ValueId <= UBound(ContractNodes) AndAlso _
               ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
               ContractNodes(ValueId).ByteOffset = 0 Then _
                SymbolId = ContractNodes(ValueId).SymbolId
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
                With ContractSymbols(SymbolId)
                    If .Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
                       FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
                       FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC) Then
                        CallerOwned = -1
                        Return SymbolId
                    End If
                End With
            End If
        End Select
    End With
    Return PointerLifetimeStorageOwner(NodeId, WorkLeft, Depth + 1)
End Function

Function PointerLifetimeAddressOwner(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            Return PointerLifetimeStorageOwner(.LeftId, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Return PointerLifetimeAddressOwner(.LeftId, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If (.DataTypeId And &H1E0) <> 0 AndAlso (.OperatorText = "add" OrElse .OperatorText = "subtract") Then _
                Return PointerLifetimeAddressOwner(.LeftId, WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Function PointerLifetimeContains(ByVal AncestorId As LongInt, ByVal DescendantId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Depth
    Do While DescendantId > 0 AndAlso DescendantId <= UBound(ContractSymbols)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        If DescendantId = AncestorId Then Return -1
        DescendantId = ContractSymbols(DescendantId).OwnerId
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Lifetime relations and direct diagnostics
' -------------------------------------------------------------------------

Function PointerLifetimeEscapeBits(ByVal SourceId As LongInt, ByVal TargetId As LongInt, _
    ByRef WorkLeft As LongInt, ByVal CallerOwned As Integer = 0) As UByte
    If SourceId < 1 OrElse SourceId > UBound(ContractSymbols) OrElse _
       TargetId < 1 OrElse TargetId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SourceId)
        If .OriginText <> "source" OrElse .StorageText <> "local" Then Return 0
    End With
    With ContractSymbols(TargetId)
        If CallerOwned Then Return 1
        If .Attributes And POINTER_LIFETIME_RESULT Then Return 2
        If .StorageText = "static" OrElse .StorageText = "shared" OrElse _
           .StorageText = "global" OrElse .StorageText = "external" Then Return 1
        If .StorageText = "local" AndAlso .OwnerId <> ContractSymbols(SourceId).OwnerId Then
            If PointerLifetimeContains(.OwnerId, ContractSymbols(SourceId).OwnerId, WorkLeft) Then Return 1
        End If
    End With
    Return 0
End Function

Function PointerLifetimeExecutableNode(ByVal NodeId As LongInt, _
    ByRef Context As PointerLifetimeAliasContext) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
    If NodeRow = 0 Then Return 0
    Dim As LongInt Slot = Schema27Rows(NodeRow).WorkOrdinal
    If Slot < 1 OrElse Slot > UBound(Context.Blocks) Then Return 0
    Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.UnknownPhases) Then Return 0
    Return (Context.Reachable(Slot) <> 0 AndAlso Context.UnknownPhases(PhaseRow) = 0)
End Function

Function PointerLifetimeCollectDirect(ByRef Context As PointerLifetimeAliasContext, _
    Findings() As UByte, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt SourceId, TargetId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
           PointerLifetimeExecutableNode(NodeId, Context) = 0 Then Continue For
        Dim As LongInt StringSourceId = _
            StringStorageBorrowBase(ContractNodes(NodeId).RightId, Context.NodeOwners(), WorkLeft)
        Dim As Integer CallerOwned
        TargetId = PointerLifetimeTargetOwner(ContractNodes(NodeId).LeftId, _
            CallerOwned, WorkLeft)
        If TargetId = 0 Then Continue For
        If StringSourceId = -1 Then
            If (ContractSymbols(TargetId).OriginText = "source" OrElse _
                (ContractSymbols(TargetId).Attributes And POINTER_LIFETIME_RESULT) <> 0) AndAlso _
               (ContractNodes(ContractNodes(NodeId).LeftId).DataTypeId And &H1E0) <> 0 Then _
                Findings(NodeId) Or= 4
            Continue For
        End If
        SourceId = PointerLifetimeAddressOwner(ContractNodes(NodeId).RightId, WorkLeft)
        If SourceId = 0 Then SourceId = StringSourceId
        If SourceId = 0 Then Continue For
        Dim As UByte EscapeBits = _
            PointerLifetimeEscapeBits(SourceId, TargetId, WorkLeft, CallerOwned)
        Findings(NodeId) Or= EscapeBits
        If EscapeBits > 0 AndAlso StringSourceId > 0 Then Findings(NodeId) Or= 4
    Next NodeId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Alias candidates and local origins
' -------------------------------------------------------------------------

Sub PointerLifetimeMarkSource(ByVal SourceId As LongInt, ByVal PhaseRow As LongInt, _
    ByVal SourceKind As UByte, ByRef Context As PointerLifetimeAliasContext)
    If SourceId < 1 OrElse SourceId > UBound(Context.SourceKinds) OrElse PhaseRow < 1 Then Exit Sub
    With ContractSymbols(SourceId)
        If .OriginText <> "source" OrElse .StorageText <> "local" Then Exit Sub
    End With
    If Context.SourcePhases(SourceId) = 0 Then
        Context.SourcePhases(SourceId) = PhaseRow
    ElseIf Context.SourcePhases(SourceId) <> PhaseRow Then
        Context.SourceInvalid(SourceId) = 1
    End If
    Context.SourceKinds(SourceId) Or= SourceKind
End Sub

Sub PointerLifetimeConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As PointerLifetimeAliasContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, ByRef ResultId As LongInt, _
    ByRef WorkLeft As LongInt)
    ConditionId = 0: TrueId = 0: FalseId = 0: ResultId = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.Heads) Then WorkLeft = -1: Exit Sub
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then WorkLeft = -1: Exit Sub
        Select Case Schema27Value(EdgeRow, 4)
        Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        Case "result": ResultId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
End Sub

Sub PointerLifetimeCollectExpressionSources(ByVal NodeId As LongInt, _
    ByVal PhaseRow As LongInt, ByRef Context As PointerLifetimeAliasContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
    Dim As LongInt SourceId = PointerLifetimeAddressOwner(NodeId, WorkLeft)
    If SourceId > 0 Then _
        PointerLifetimeMarkSource SourceId, PhaseRow, POINTER_LIFETIME_SOURCE_ADDRESS, Context
    SourceId = StringStorageBorrowBase(NodeId, Context.NodeOwners(), WorkLeft)
    If SourceId > 0 Then _
        PointerLifetimeMarkSource SourceId, PhaseRow, POINTER_LIFETIME_SOURCE_STRING, Context
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As LongInt ConditionId, TrueId, FalseId, ResultId
            PointerLifetimeConditionalChildren NodeId, Context, ConditionId, TrueId, FalseId, _
                ResultId, WorkLeft
            If TrueId < 1 OrElse FalseId < 1 Then WorkLeft = -1: Exit Sub
            PointerLifetimeCollectExpressionSources TrueId, PhaseRow, Context, WorkLeft, Depth + 1
            PointerLifetimeCollectExpressionSources FalseId, PhaseRow, Context, WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            ' IIf arms are lowered to assignments into a compiler temporary.
            ' The source address is therefore below the arm assignment rather
            ' than below the conditional's result expression.
            PointerLifetimeCollectExpressionSources .RightId, PhaseRow, Context, WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            PointerLifetimeCollectExpressionSources .LeftId, PhaseRow, Context, WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               (.DataTypeId And &H1E0) <> 0 AndAlso _
               (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
            If .LeftId > 0 AndAlso (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then _
                PointerLifetimeCollectExpressionSources .LeftId, PhaseRow, Context, WorkLeft, Depth + 1
            If .OperatorText = "add" AndAlso .RightId > 0 AndAlso _
               (ContractNodes(.RightId).DataTypeId And &H1E0) <> 0 Then _
                PointerLifetimeCollectExpressionSources .RightId, PhaseRow, Context, WorkLeft, Depth + 1
        End If
    End With
End Sub

Function PointerLifetimeAliasVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt SymbolId = PointerFlowVariable(NodeId, WorkLeft)
    If SymbolId > 0 Then Return SymbolId
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    SymbolId = ContractNodes(NodeId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or POINTER_LIFETIME_ARRAY_PARAMETER
        ' FBC lowers IIf into a procedure-local pointer temporary. Track that
        ' value without widening the user-symbol policy shared with pointer flow.
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           (.DataTypeId And &H1E0) = 0 OrElse .ArrayRank <> 0 OrElse _
           (.Attributes And RejectedAttributes) <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) = 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
    End With
    Return SymbolId
End Function

Function PointerLifetimeIndexAliases(ByRef Context As PointerLifetimeAliasContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.CandidatePhases(0 To UBound(ContractSymbols))
    ReDim Context.CandidateUnstable(0 To UBound(ContractSymbols))
    ReDim Context.SourcePhases(0 To UBound(ContractSymbols))
    ReDim Context.SourceKinds(0 To UBound(ContractSymbols))
    ReDim Context.SourceInvalid(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt SymbolId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
                If SymbolId > 0 Then
                    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                    If PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then
                        If Context.CandidatePhases(SymbolId) = 0 Then
                            Context.CandidatePhases(SymbolId) = PhaseRow
                        ElseIf Context.CandidatePhases(SymbolId) <> PhaseRow Then
                            Context.CandidateUnstable(SymbolId) = 1
                        End If
                    End If
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                Dim As LongInt SymbolId = PointerLifetimeAliasVariable(.LeftId, WorkLeft)
                If SymbolId > 0 AndAlso PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then _
                    Context.CandidateUnstable(SymbolId) = 1
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                If .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) OrElse _
                   (ContractNodes(.LeftId).DataTypeId And &H1E0) = 0 Then Continue For
                Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                If PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then _
                    PointerLifetimeCollectExpressionSources .RightId, PhaseRow, Context, WorkLeft
            End If
        End With
    Next NodeId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Evaluation-order transfer
' -------------------------------------------------------------------------

Function PointerLifetimeExpressionCarries(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    CandidateSlots() As LongInt, State() As UByte, _
    ByRef Context As PointerLifetimeAliasContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
    If SourceKind = POINTER_LIFETIME_SOURCE_ADDRESS Then
        If PointerLifetimeAddressOwner(NodeId, WorkLeft) = SourceId Then Return -1
    ElseIf SourceKind = POINTER_LIFETIME_SOURCE_STRING Then
        If StringStorageBorrowBase(NodeId, Context.NodeOwners(), WorkLeft) = SourceId Then Return -1
    Else
        WorkLeft = -1
        Return 0
    End If
    Dim As LongInt SymbolId = PointerFlowPointeeBase(NodeId, WorkLeft)
    If SymbolId = 0 Then SymbolId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
    If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
        Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
        If CandidateSlot > 0 AndAlso CandidateSlot <= UBound(State) Then _
            Return (State(CandidateSlot) <> 0)
    End If
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As LongInt ConditionId, TrueId, FalseId, ResultId
            PointerLifetimeConditionalChildren NodeId, Context, ConditionId, TrueId, FalseId, _
                ResultId, WorkLeft
            If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then WorkLeft = -1: Return 0
            If ResultId < 1 Then WorkLeft = -1: Return 0
            ' PointerLifetimeEvaluate has already joined the selected arm states.
            ' Read the compiler-selected result instead of treating the lowered
            ' arm assignments themselves as pointer expressions.
            Return PointerLifetimeExpressionCarries(ResultId, SourceId, SourceKind, _
                CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then _
            Return PointerLifetimeExpressionCarries(.LeftId, SourceId, SourceKind, _
                CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           (.DataTypeId And &H1E0) <> 0 AndAlso _
           (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
            If .LeftId > 0 AndAlso (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then
                If PointerLifetimeExpressionCarries(.LeftId, SourceId, SourceKind, _
                   CandidateSlots(), State(), Context, WorkLeft, Depth + 1) Then Return -1
            End If
            If .OperatorText = "add" AndAlso .RightId > 0 AndAlso _
               (ContractNodes(.RightId).DataTypeId And &H1E0) <> 0 Then _
                Return PointerLifetimeExpressionCarries(.RightId, SourceId, SourceKind, _
                    CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        End If
    End With
    Return 0
End Function

Sub PointerLifetimeCopyState(Source() As UByte, Target() As UByte, _
    ByVal CandidateCount As LongInt, ByRef WorkLeft As LongInt)
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Target(CandidateSlot) = Source(CandidateSlot)
    Next CandidateSlot
End Sub

Sub PointerLifetimeEvaluate(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    CandidateSlots() As LongInt, ByVal CandidateCount As LongInt, _
    State() As UByte, Findings() As UByte, _
    ByRef Context As PointerLifetimeAliasContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId, ResultId
        PointerLifetimeConditionalChildren NodeId, Context, ConditionId, TrueId, FalseId, _
            ResultId, WorkLeft
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then WorkLeft = -1: Exit Sub
        PointerLifetimeEvaluate ConditionId, SourceId, SourceKind, CandidateSlots(), CandidateCount, _
            State(), Findings(), Context, WorkLeft, Publish, Depth + 1
        If WorkLeft < 0 Then Exit Sub
        Dim As UByte TrueState(), FalseState()
        ReDim TrueState(0 To CandidateCount)
        ReDim FalseState(0 To CandidateCount)
        PointerLifetimeCopyState State(), TrueState(), CandidateCount, WorkLeft
        PointerLifetimeCopyState State(), FalseState(), CandidateCount, WorkLeft
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue, ArmMask = 3
        If MemorySizeInteger(ConditionId, Magnitude, NegativeValue) Then _
            ArmMask = IIf(Magnitude = 0, 2, 1)
        If ArmMask And 1 Then _
            PointerLifetimeEvaluate TrueId, SourceId, SourceKind, CandidateSlots(), CandidateCount, _
                TrueState(), Findings(), Context, WorkLeft, Publish, Depth + 1
        If ArmMask And 2 Then _
            PointerLifetimeEvaluate FalseId, SourceId, SourceKind, CandidateSlots(), CandidateCount, _
                FalseState(), Findings(), Context, WorkLeft, Publish, Depth + 1
        For CandidateSlot As LongInt = 1 To CandidateCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            If ArmMask = 1 Then
                State(CandidateSlot) = TrueState(CandidateSlot)
            ElseIf ArmMask = 2 Then
                State(CandidateSlot) = FalseState(CandidateSlot)
            Else
                State(CandidateSlot) = TrueState(CandidateSlot) Or FalseState(CandidateSlot)
            End If
        Next CandidateSlot
        Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then WorkLeft = -1: Exit Sub
        PointerLifetimeEvaluate Schema27Number(EdgeRow, 2), SourceId, SourceKind, _
            CandidateSlots(), CandidateCount, State(), Findings(), Context, WorkLeft, Publish, Depth + 1
        If WorkLeft < 0 Then Exit Sub
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As Integer CarriesSource = PointerLifetimeExpressionCarries(.RightId, _
                SourceId, SourceKind, CandidateSlots(), State(), Context, WorkLeft)
            If WorkLeft < 0 Then Exit Sub
            Dim As Integer CallerOwned
            Dim As LongInt TargetId = _
                PointerLifetimeTargetOwner(.LeftId, CallerOwned, WorkLeft)
            If Publish AndAlso CarriesSource AndAlso TargetId > 0 Then
                Dim As UByte Finding = _
                    PointerLifetimeEscapeBits(SourceId, TargetId, WorkLeft, CallerOwned)
                If Finding > 0 AndAlso SourceKind = POINTER_LIFETIME_SOURCE_STRING Then Finding Or= 4
                Findings(NodeId) Or= Finding
            End If
            Dim As LongInt SymbolId = PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
                Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
                If CandidateSlot > 0 Then State(CandidateSlot) = Abs(CarriesSource <> 0)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If DestinationId > 0 AndAlso DestinationId <= UBound(ContractNodes) AndAlso _
               ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                Dim As LongInt SymbolId = _
                    PointerLifetimeAliasVariable(ContractNodes(DestinationId).LeftId, WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
                    Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
                    If CandidateSlot > 0 Then State(CandidateSlot) = 0
                End If
            End If
        ElseIf MemoryRawOperation(NodeId) > 0 Then
            Dim As LongInt DestinationId = _
                MemorySemanticUnwrap(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            If DestinationId > 0 AndAlso DestinationId <= UBound(ContractNodes) AndAlso _
               ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                Dim As LongInt SymbolId = _
                    PointerLifetimeAliasVariable(ContractNodes(DestinationId).LeftId, WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
                    Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
                    If CandidateSlot > 0 Then State(CandidateSlot) = 0
                End If
            End If
        End If
    End With
End Sub

' -------------------------------------------------------------------------
' Bounded graph propagation
' -------------------------------------------------------------------------

Function PointerLifetimeAnalyzeOrigin(ByVal SourceId As LongInt, _
    ByVal SourceKind As UByte, ByVal BlockCount As LongInt, _
    Findings() As UByte, ByRef Context As PointerLifetimeAliasContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt PhaseRow = Context.SourcePhases(SourceId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.UnknownPhases) OrElse _
       Context.UnknownPhases(PhaseRow) Then Return -1
    Dim As LongInt CandidateSlots()
    ReDim CandidateSlots(0 To UBound(Context.CandidatePhases))
    Dim As LongInt CandidateCount
    For SymbolId As LongInt = 1 To UBound(Context.CandidatePhases)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "pointer lifetime work budget exceeded": Return 0
        If Context.CandidatePhases(SymbolId) = PhaseRow AndAlso _
           Context.CandidateUnstable(SymbolId) = 0 Then
            CandidateCount += 1
            CandidateSlots(SymbolId) = CandidateCount
        End If
    Next SymbolId
    Dim As LongInt BlockLocal(), PhaseBlockCount
    ReDim BlockLocal(0 To BlockCount)
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot > BlockCount Then _
            FailureText = "pointer lifetime block index is incomplete": Return 0
        PhaseBlockCount += 1
        BlockLocal(Slot) = PhaseBlockCount
        Slot = Context.NextBlocks(Slot)
    Loop
    If PhaseBlockCount = 0 Then Return -1
    Dim As LongInt Stride = CandidateCount + 1
    If Stride > POINTER_LIFETIME_STATE_CELL_LIMIT \ (PhaseBlockCount + 1) Then
        FailureText = "pointer lifetime phase exceeds its state memory limit"
        Return 0
    End If
    Dim As LongInt StateCellCount = Stride * (PhaseBlockCount + 1)
    Dim As UByte Incoming(), State(), Seen(), Queued()
    Dim As LongInt Queue()
    ReDim Incoming(0 To StateCellCount - 1)
    ReDim State(0 To CandidateCount)
    ReDim Seen(0 To BlockCount)
    ReDim Queued(0 To BlockCount)
    ReDim Queue(0 To PhaseBlockCount)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > BlockCount OrElse BlockLocal(EntrySlot) = 0 Then
        FailureText = "pointer lifetime entry block is incomplete"
        Return 0
    End If
    If Context.Reachable(EntrySlot) = 0 Then Return -1
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Queue(0) = EntrySlot: Queued(EntrySlot) = 1: Seen(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (PhaseBlockCount + 1)
        QueueCount -= 1: Queued(Slot) = 0
        Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
        For CandidateSlot As LongInt = 1 To CandidateCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            State(CandidateSlot) = Incoming(IncomingBase + CandidateSlot)
        Next CandidateSlot
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        PointerLifetimeEvaluate NodeId, SourceId, SourceKind, CandidateSlots(), CandidateCount, _
            State(), Findings(), Context, WorkLeft, 0
        If WorkLeft < 0 OrElse Context.Blocks(Slot).Terminates Then Continue Do
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso TargetSlot <= BlockCount AndAlso _
               Context.Blocks(TargetSlot).PhaseRow = PhaseRow AndAlso _
               Context.Reachable(TargetSlot) <> 0 Then
                If BlockLocal(TargetSlot) = 0 Then _
                    FailureText = "pointer lifetime successor block is incomplete": Return 0
                Dim As LongInt TargetBase = BlockLocal(TargetSlot) * Stride
                Dim As Integer Changed = (Seen(TargetSlot) = 0)
                For CandidateSlot As LongInt = 1 To CandidateCount
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit For
                    Dim As UByte Joined = Incoming(TargetBase + CandidateSlot) Or State(CandidateSlot)
                    If Joined <> Incoming(TargetBase + CandidateSlot) Then
                        Incoming(TargetBase + CandidateSlot) = Joined
                        Changed = -1
                    End If
                Next CandidateSlot
                If WorkLeft < 0 Then Exit Do
                Seen(TargetSlot) = 1
                If Changed AndAlso Queued(TargetSlot) = 0 Then
                    If QueueCount >= PhaseBlockCount Then _
                        FailureText = "pointer lifetime work queue overflow": Return 0
                    Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod (PhaseBlockCount + 1)
                    QueueCount += 1: Queued(TargetSlot) = 1
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then FailureText = "pointer lifetime work budget exceeded": Return 0
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "pointer lifetime work budget exceeded": Return 0
        If Seen(Slot) Then
            Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
            For CandidateSlot As LongInt = 1 To CandidateCount
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit For
                State(CandidateSlot) = Incoming(IncomingBase + CandidateSlot)
            Next CandidateSlot
            If WorkLeft < 0 Then FailureText = "pointer lifetime work budget exceeded": Return 0
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            PointerLifetimeEvaluate NodeId, SourceId, SourceKind, CandidateSlots(), CandidateCount, _
                State(), Findings(), Context, WorkLeft, -1
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    If WorkLeft < 0 Then FailureText = "pointer lifetime work budget exceeded": Return 0
    Return -1
End Function

Function PointerLifetimeCollectAliases(ByRef Context As PointerLifetimeAliasContext, _
    ByVal BlockCount As LongInt, Findings() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If PointerLifetimeIndexAliases(Context, WorkLeft) = 0 Then
        FailureText = "pointer lifetime alias index budget exceeded"
        Return 0
    End If
    For SourceId As LongInt = 1 To UBound(Context.SourceKinds)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "pointer lifetime work budget exceeded": Return 0
        If Context.SourceKinds(SourceId) = 0 OrElse Context.SourceInvalid(SourceId) Then Continue For
        If Context.SourceKinds(SourceId) And POINTER_LIFETIME_SOURCE_ADDRESS Then
            If PointerLifetimeAnalyzeOrigin(SourceId, POINTER_LIFETIME_SOURCE_ADDRESS, _
               BlockCount, Findings(), Context, WorkLeft, FailureText) = 0 Then Return 0
        End If
        If Context.SourceKinds(SourceId) And POINTER_LIFETIME_SOURCE_STRING Then
            If PointerLifetimeAnalyzeOrigin(SourceId, POINTER_LIFETIME_SOURCE_STRING, _
               BlockCount, Findings(), Context, WorkLeft, FailureText) = 0 Then Return 0
        End If
    Next SourceId
    Return -1
End Function

' -------------------------------------------------------------------------
' Local lifetime diagnostics
' -------------------------------------------------------------------------

Sub RunPointerLifetimeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL-PTR-011", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-012", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL427", "lifetime") = 0 AndAlso RuleIsEnabled("FBL316", "memory") = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-addresses"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed local storage addresses are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As PointerLifetimeAliasContext Context
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: pointer lifetime " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = _
        POINTER_LIFETIME_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If WorkLeft < 0 OrElse ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: pointer lifetime reachability is incomplete for " + RootPath
        Exit Sub
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), BlockCount, Context.Heads(), _
        Tails(), Context.NextEdges(), Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    Dim As UByte Unevaluated()
    StringStorageBorrowIndex Context.NodeOwners(), Unevaluated(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: pointer lifetime index budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As UByte Findings()
    ReDim Findings(0 To UBound(ContractNodes))
    If PointerLifetimeCollectDirect(Context, Findings(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: pointer lifetime direct-analysis budget exceeded for " + RootPath
        Exit Sub
    End If
    If PointerLifetimeCollectAliases(Context, BlockCount, Findings(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For NodeId As LongInt = 1 To UBound(Findings)
        If Findings(NodeId) And 1 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-011", _
            "compiler-owned local storage address is assigned to pointer storage with a longer lifetime.", "ptr"
        If Findings(NodeId) And 2 Then
            Dim As String RuleId = "FBL-PTR-012", CategoryText = "ptr"
            If RuleIsEnabled(RuleId, CategoryText) = 0 Then RuleId = "FBL316": CategoryText = "memory"
            MemorySemanticReport RootPath, NodeId, RuleId, _
                "compiler-selected result slot receives an address of local storage that expires before its caller can use it.", CategoryText
        End If
        If Findings(NodeId) And 4 Then MemorySemanticReport RootPath, NodeId, "FBL427", _
            "compiler-confirmed character-buffer pointer is retained beyond its temporary or local owner's storage lifetime.", "lifetime"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_pointer_lifetime_rules.bi
