' Project: fb-linter
' File: fb_linter_definite_initialization_rules.bi
' Purpose: Find explicit Any locals read before a definite compiler-proven write.
' Responsibilities: Compiler access roles, AST writes, bounded flow and exact sites.
' This file intentionally does NOT guess through missing access roles, opaque aliases,
' aggregate storage, static storage or opaque transfers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DEFINITE_INITIALIZATION_RULES_BI
#Define FB_LINTER_DEFINITE_INITIALIZATION_RULES_BI

Const DEFINITE_INIT_UNINITIALIZED As UByte = 1
Const DEFINITE_INIT_INITIALIZED As UByte = 2
Const DEFINITE_INIT_ESCAPED As UByte = 4
Const DEFINITE_INIT_STATUS_DONTINIT As LongInt = &H800

Const DEFINITE_INIT_ACCESS_READ As UByte = 1
Const DEFINITE_INIT_ACCESS_WRITE As UByte = 2
Const DEFINITE_INIT_ACCESS_READ_WRITE As UByte = 3
Const DEFINITE_INIT_ACCESS_ADDRESS As UByte = 4
Const DEFINITE_INIT_ACCESS_BYREF As UByte = 5
Const DEFINITE_INIT_ACCESS_INVALID As UByte = &HFF

Type DefiniteInitializationContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    EvaluationParentHeads(Any) As LongInt
    NextEvaluationParents(Any) As LongInt
    IIfConditions(Any) As UByte
    NodeBindings(Any) As LongInt
    BindingRows(Any) As LongInt
    BindingSymbols(Any) As LongInt
    BindingRoles(Any) As UByte
    BindingMapped(Any) As UByte
    Findings(Any) As UByte
    CandidateSymbols(Any) As UByte
    UnsafeSymbols(Any) As UByte
    SymbolPhases(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    UnsafePhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
End Type

' -------------------------------------------------------------------------
' Compiler-confirmed candidates and access roles
' -------------------------------------------------------------------------

Function DefiniteInitializationCandidate(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse .ElementBytes < 1 OrElse _
           (.StatusFlags And DEFINITE_INIT_STATUS_DONTINIT) = 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And RejectedAttributes) <> 0 Then Return 0

        ' Pointer storage is scalar even when its pointee is an aggregate.
        ' Non-pointer candidates are limited to FBC's intrinsic numeric types.
        If (.DataTypeId And &H1E0) <> 0 OrElse (.DataTypeId And 31) = 24 Then Return -1
        Select Case CInt(.DataTypeId And 31)
        Case 1 To 3, 5, 6, 8 To 16
            Return -1
        End Select
    End With
    Return 0
End Function

Function DefiniteInitializationAccessCode(ByRef RoleText As String) As UByte
    Select Case RoleText
    Case "read": Return DEFINITE_INIT_ACCESS_READ
    Case "write": Return DEFINITE_INIT_ACCESS_WRITE
    Case "read-write": Return DEFINITE_INIT_ACCESS_READ_WRITE
    Case "address": Return DEFINITE_INIT_ACCESS_ADDRESS
    Case "byref": Return DEFINITE_INIT_ACCESS_BYREF
    End Select
    Return DEFINITE_INIT_ACCESS_INVALID
End Function

Function DefiniteInitializationCapabilities(ByVal PhaseRow As LongInt) As Integer
    If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount OrElse _
       Schema27Number(PhaseRow, 4) <> 1 Then Return 0
    Dim As String ModuleText = LTrim(Str(Schema27Rows(PhaseRow).ModuleOrdinal))
    If Schema27Value(Schema27Find("CAP", ModuleText, "symbol-identities"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, "lowered-ast"), 3) <> "available" Then Return 0
    Dim As String AccessText = Schema27Value( _
        Schema27Find("CAP", ModuleText, "source-access-roles"), 3)
    Dim As String LinkText = Schema27Value( _
        Schema27Find("CAP", ModuleText, "expression-node-links"), 3)
    If Schema20Choice(AccessText, "|partial|available|") = 0 OrElse _
       Schema20Choice(LinkText, "|partial|available|") = 0 Then Return 0
    ' Direct destinations close parser routes that bypass an AST access hook.
    ' Sequence-tail edges keep lowered conditional transfers in the CFG.
    If Schema27Value(Schema27Find("CAP", ModuleText, _
       "direct-source-writes"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, _
       "for-counter-writes"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, _
       "sequence-tail-branch-contracts"), 3) <> "available" Then Return 0
    Return -1
End Function

Function DefiniteInitializationReachesRoot(ByVal NodeId As LongInt, _
    ByVal RootId As LongInt, ByRef Context As DefiniteInitializationContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If NodeId = RootId Then Return -1
    If NodeId < 1 OrElse NodeId > UBound(Context.EvaluationParentHeads) Then Return 0
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As LongInt EdgeRow = Context.EvaluationParentHeads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = Schema27Number(EdgeRow, 1)
        If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
           ContractNodes(ParentId).RootId = RootId AndAlso _
           DefiniteInitializationReachesRoot(ParentId, RootId, Context, _
               WorkLeft, Depth + 1) Then Return -1
        EdgeRow = Context.NextEvaluationParents(EdgeRow)
    Loop
    Return 0
End Function

' A source binding participates in runtime transfer only when its node has a
' complete EV chain to a compiler control-flow root. EV can bypass structural
' argument and LINK wrappers and can retain both semantic and structural IIf
' parents, so the bounded relationship graph is authoritative. Compile-time
' references, such as SizeOf operands, deliberately fail this test.
Function DefiniteInitializationEvaluatedNode(ByVal NodeId As LongInt, _
    ByRef Context As DefiniteInitializationContext, ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt RootId = ContractNodes(NodeId).RootId
    If RootId < 1 OrElse RootId > UBound(ContractNodes) OrElse _
       DefiniteInitializationReachesRoot(NodeId, RootId, Context, WorkLeft) = 0 Then Return 0
    Dim As LongInt RootRow = Schema27Find("N", LTrim(Str(RootId)))
    Dim As LongInt Slot = Schema27Rows(RootRow).WorkOrdinal
    Return (Slot > 0 AndAlso Slot <= UBound(Context.Blocks) AndAlso _
        Context.Blocks(Slot).NodeRow = RootRow)
End Function

' -------------------------------------------------------------------------
' Evaluation-order transfer
' -------------------------------------------------------------------------

Function DefiniteInitializationApplyNode(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DefiniteInitializationContext, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt) As UByte
    If NodeId < 1 OrElse NodeId > UBound(Context.NodeBindings) Then
        WorkLeft = -1
        Return 0
    End If

    ' The compiler AST is authoritative for a direct local assignment. Macro
    ' replacement tokens can have no physical binding, while the assignment
    ' node and its exact destination symbol remain in the evaluated AST. EV
    ' children have already run here, so the assignment takes effect afterward.
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
        Dim As LongInt TargetId = ContractNodes(NodeId).LeftId
        If TargetId > 0 AndAlso TargetId <= UBound(ContractNodes) AndAlso _
           ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
           ContractNodes(TargetId).SymbolId = SymbolId Then
            Return DEFINITE_INIT_INITIALIZED
        End If
    End If

    Dim As LongInt BindingId = Context.NodeBindings(NodeId)
    If BindingId = 0 Then Return Incoming
    If BindingId < 1 OrElse BindingId > UBound(Context.BindingSymbols) Then
        WorkLeft = -1
        Return 0
    End If
    If Context.BindingSymbols(BindingId) <> SymbolId Then Return Incoming
    Select Case Context.BindingRoles(BindingId)
    Case DEFINITE_INIT_ACCESS_READ
        If Publish AndAlso (Incoming And DEFINITE_INIT_UNINITIALIZED) Then _
            Context.Findings(BindingId) = 1
        Return Incoming
    Case DEFINITE_INIT_ACCESS_WRITE
        Return DEFINITE_INIT_INITIALIZED
    Case DEFINITE_INIT_ACCESS_READ_WRITE
        If Publish AndAlso (Incoming And DEFINITE_INIT_UNINITIALIZED) Then _
            Context.Findings(BindingId) = 1
        Return DEFINITE_INIT_INITIALIZED
    Case DEFINITE_INIT_ACCESS_ADDRESS, DEFINITE_INIT_ACCESS_BYREF
        ' The model does not claim what an escaped alias does. Retain a distinct
        ' state so another unescaped path can still prove a later bad read.
        Return DEFINITE_INIT_ESCAPED
    End Select
    WorkLeft = -1
    Return 0
End Function

Function DefiniteInitializationEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DefiniteInitializationContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0
        Return 0
    End If
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0
        Return 0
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
        If ConditionId < 1 OrElse ConditionId > UBound(ContractNodes) OrElse _
           TrueId < 1 OrElse TrueId > UBound(ContractNodes) OrElse _
           FalseId < 1 OrElse FalseId > UBound(ContractNodes) Then
            WorkLeft = -1
            Return 0
        End If
        State = DefiniteInitializationEvaluate(ConditionId, SymbolId, State, _
            Context, ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = DefiniteInitializationEvaluate(TrueId, SymbolId, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = DefiniteInitializationEvaluate(FalseId, SymbolId, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue
        FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    ' EV is the compiler's actual evaluation order. In particular, assignment
    ' input values execute before a write-role destination binding.
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = DefiniteInitializationEvaluate(ChildId, SymbolId, State, _
            Context, ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = DefiniteInitializationApplyNode(NodeId, SymbolId, State, Context, _
        Publish, WorkLeft)
    TrueStates = State: FalseStates = State
    ' A nested branch can skip the remainder of this lowered root. IIf owns an
    ' explicit three-arm transfer above; other embedded transfers end proof at
    ' this point after their condition inputs have been evaluated.
    If ContractNodes(NodeId).BranchTargetId > 0 AndAlso _
       NodeId <> ContractNodes(NodeId).RootId AndAlso _
       Context.IIfConditions(NodeId) = 0 Then
        TrueStates = 0: FalseStates = 0
        Return 0
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
    End If
    Return State
End Function

' -------------------------------------------------------------------------
' Bounded graph indexing and propagation
' -------------------------------------------------------------------------

Sub DefiniteInitializationQueue(ByVal TargetSlot As LongInt, ByVal State As UByte, _
    ByRef Context As DefiniteInitializationContext, ByRef WriteIndex As LongInt, _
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

Sub DefiniteInitializationFollowEdges(ByVal Slot As LongInt, ByVal State As UByte, _
    ByVal TrueStates As UByte, ByVal FalseStates As UByte, _
    ByRef Context As DefiniteInitializationContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    If Slot < 1 OrElse Slot > UBound(Context.Blocks) Then WorkLeft = -1: Exit Sub
    If Context.Blocks(Slot).Terminates Then Exit Sub
    Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    If RootId < 1 OrElse RootId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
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
           "|label|conditional-label|fallthrough|case-label|default-label|") <> 0 Then
            DefiniteInitializationQueue Schema27Rows(EdgeRow).WorkValue, EdgeState, _
                Context, WriteIndex, QueueCount, WorkLeft
        End If
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

Function DefiniteInitializationIndexBindings( _
    ByRef Context As DefiniteInitializationContext, ByVal BindingCount As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If DefiniteInitializationCandidate(SymbolId) Then Context.CandidateSymbols(SymbolId) = 1
    Next SymbolId

    Dim As LongInt RowIndex = Schema27First("B")
    Dim As LongInt BindingId
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1: BindingId += 1
        If BindingId > BindingCount Then WorkLeft = -1: Exit Do
        Context.BindingRows(BindingId) = RowIndex
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId < 0 OrElse SymbolId > UBound(ContractSymbols) Then WorkLeft = -1: Exit Do
        Context.BindingSymbols(BindingId) = SymbolId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then WorkLeft = -1: Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then WorkLeft = -1: Exit Do
        Dim As UByte RoleCode = DefiniteInitializationAccessCode(Schema27Value(RowIndex, 2))
        If Context.BindingRoles(BindingId) = 0 Then
            Context.BindingRoles(BindingId) = RoleCode
        ElseIf Context.BindingRoles(BindingId) <> RoleCode Then
            Context.BindingRoles(BindingId) = DEFINITE_INIT_ACCESS_INVALID
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (WorkLeft >= 0)
End Function

Function DefiniteInitializationIndexEvaluation( _
    ByRef Context As DefiniteInitializationContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(Context.Heads) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then WorkLeft = -1: Exit Do
        If Context.Heads(ParentId) = 0 Then
            Context.Heads(ParentId) = RowIndex
        Else
            Context.NextEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        Context.NextEvaluationParents(RowIndex) = Context.EvaluationParentHeads(ChildId)
        Context.EvaluationParentHeads(ChildId) = RowIndex
        If Schema27Value(RowIndex, 4) = "condition" AndAlso _
           ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then _
            Context.IIfConditions(ChildId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (WorkLeft >= 0)
End Function

Function DefiniteInitializationIndexSourceLinks( _
    ByRef Context As DefiniteInitializationContext, ByVal BindingCount As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("H")
    Dim As LongInt BindingId
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               BindingId < 1 OrElse BindingId > BindingCount Then WorkLeft = -1: Exit Do
            Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
            If SymbolId > 0 AndAlso Context.CandidateSymbols(SymbolId) Then
                If Context.BindingRoles(BindingId) = 0 OrElse _
                   Context.BindingRoles(BindingId) = DEFINITE_INIT_ACCESS_INVALID OrElse _
                   ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
                   ContractNodes(NodeId).SymbolId <> SymbolId Then
                    Context.UnsafeSymbols(SymbolId) = 1
                ElseIf DefiniteInitializationEvaluatedNode(NodeId, Context, WorkLeft) Then
                    If Context.NodeBindings(NodeId) = 0 Then
                        Context.NodeBindings(NodeId) = BindingId
                    ElseIf Context.NodeBindings(NodeId) <> BindingId Then
                        Context.UnsafeSymbols(SymbolId) = 1
                    End If
                    Context.BindingMapped(BindingId) = 1
                    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                    If PhaseRow = 0 Then
                        Context.UnsafeSymbols(SymbolId) = 1
                    ElseIf Context.SymbolPhases(SymbolId) = 0 Then
                        Context.SymbolPhases(SymbolId) = PhaseRow
                    ElseIf Context.SymbolPhases(SymbolId) <> PhaseRow Then
                        Context.UnsafeSymbols(SymbolId) = 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (WorkLeft >= 0)
End Function

Function DefiniteInitializationValidateBindings( _
    ByRef Context As DefiniteInitializationContext, ByVal BindingCount As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    For BindingId As LongInt = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
        If SymbolId < 1 OrElse Context.CandidateSymbols(SymbolId) = 0 OrElse _
           Schema27Value(Context.BindingRows(BindingId), 2) <> "reference" Then Continue For
        Dim As UByte RoleCode = Context.BindingRoles(BindingId)
        If RoleCode = 0 OrElse RoleCode = DEFINITE_INIT_ACCESS_INVALID Then
            Context.UnsafeSymbols(SymbolId) = 1
        ElseIf RoleCode <> DEFINITE_INIT_ACCESS_READ AndAlso _
               Context.BindingMapped(BindingId) = 0 Then
            ' Missing reads only reduce coverage. Missing writes or escapes can
            ' invalidate every later state and therefore reject this symbol.
            Context.UnsafeSymbols(SymbolId) = 1
        End If
    Next BindingId
    Return -1
End Function

Function DefiniteInitializationIndexPhases( _
    ByRef Context As DefiniteInitializationContext, ByVal BlockCount As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then _
            WorkLeft = -1: Exit For
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
        If Context.Blocks(Slot).HasEmbeddedAssembly OrElse _
           (Context.Blocks(Slot).HasOpaqueFlow AndAlso _
            Context.Blocks(Slot).EmbeddedBound = 0) Then Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") <> 0 Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    Return (WorkLeft >= 0)
End Function

Function DefiniteInitializationValidateCapabilities( _
    ByRef Context As DefiniteInitializationContext, ByRef WorkLeft As LongInt) As Integer
    For SymbolId As LongInt = 1 To UBound(Context.CandidateSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.CandidateSymbols(SymbolId) Then
            Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
            If PhaseRow > 0 AndAlso DefiniteInitializationCapabilities(PhaseRow) = 0 Then _
                Context.UnsafeSymbols(SymbolId) = 1
        End If
    Next SymbolId
    Return -1
End Function

' Exact source ByRef aliases are owned by the storage-place supplement. The
' scalar engine must not interpret the alias initializer as a value read or
' ignore later writes performed through the compiler's dereference node.
Function DefiniteInitializationExcludeAliasedSymbols( _
    ByRef Context As DefiniteInitializationContext, _
    ByRef WorkLeft As LongInt) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
               .InitializationFlag = 0 Then Continue For
            Dim As LongInt LeftId = .LeftId, RightId = .RightId
            Do While LeftId > 0 AndAlso LeftId <= UBound(ContractNodes) AndAlso _
                     ContractNodes(LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                LeftId = ContractNodes(LeftId).LeftId
            Loop
            Do While RightId > 0 AndAlso RightId <= UBound(ContractNodes) AndAlso _
                     ContractNodes(RightId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                RightId = ContractNodes(RightId).LeftId
            Loop
            If LeftId < 1 OrElse LeftId > UBound(ContractNodes) OrElse _
               ContractNodes(LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               RightId < 1 OrElse RightId > UBound(ContractNodes) OrElse _
               ContractNodes(RightId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Continue For
            Dim As LongInt AliasId = ContractNodes(LeftId).SymbolId
            If AliasId < 1 OrElse AliasId > UBound(ContractSymbols) OrElse _
               (ContractSymbols(AliasId).Attributes And _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) = 0 Then Continue For
            Dim As LongInt TargetId = ContractNodes(RightId).LeftId
            Do While TargetId > 0 AndAlso TargetId <= UBound(ContractNodes) AndAlso _
                     ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                TargetId = ContractNodes(TargetId).LeftId
            Loop
            If TargetId < 1 OrElse TargetId > UBound(ContractNodes) OrElse _
               ContractNodes(TargetId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               ContractNodes(TargetId).ByteOffset <> 0 Then Continue For
            Dim As LongInt SymbolId = ContractNodes(TargetId).SymbolId
            If SymbolId > 0 AndAlso SymbolId <= UBound(Context.UnsafeSymbols) AndAlso _
               Context.CandidateSymbols(SymbolId) Then Context.UnsafeSymbols(SymbolId) = 1
        End With
    Next NodeId
    Return -1
End Function

Function DefiniteInitializationIndex(ByRef Context As DefiniteInitializationContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: definite-initialization " + FailureText + " for " + RootPath
        Return 0
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Context.Reachable(), _
       Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: definite-initialization reachability is incomplete for " + RootPath
        Return 0
    End If

    Dim As LongInt BindingCount = Schema27Count("B")
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
        RecordAnalysisFailure "fb-linter: definite-initialization binding count is invalid for " + RootPath
        Return 0
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.EvaluationParentHeads(0 To UBound(ContractNodes))
    ReDim Context.NextEvaluationParents(0 To Schema27RowCount)
    ReDim Context.IIfConditions(0 To UBound(ContractNodes))
    ReDim Context.NodeBindings(0 To UBound(ContractNodes))
    ReDim Context.BindingRows(0 To BindingCount)
    ReDim Context.BindingSymbols(0 To BindingCount)
    ReDim Context.BindingRoles(0 To BindingCount)
    ReDim Context.BindingMapped(0 To BindingCount)
    ReDim Context.Findings(0 To BindingCount)
    ReDim Context.CandidateSymbols(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeSymbols(0 To UBound(ContractSymbols))
    ReDim Context.SymbolPhases(0 To UBound(ContractSymbols))
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)

    If DefiniteInitializationIndexBindings(Context, BindingCount, WorkLeft) = 0 OrElse _
       DefiniteInitializationIndexEvaluation(Context, WorkLeft) = 0 OrElse _
       DefiniteInitializationIndexSourceLinks(Context, BindingCount, WorkLeft) = 0 OrElse _
       DefiniteInitializationValidateBindings(Context, BindingCount, WorkLeft) = 0 OrElse _
       DefiniteInitializationIndexPhases(Context, BlockCount, WorkLeft) = 0 OrElse _
       DefiniteInitializationValidateCapabilities(Context, WorkLeft) = 0 OrElse _
       DefiniteInitializationExcludeAliasedSymbols(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: definite-initialization indexing budget exceeded for " + RootPath
        Return 0
    End If
    Return -1
End Function

Sub DefiniteInitializationAnalyzeSymbol(ByVal SymbolId As LongInt, _
    ByRef Context As DefiniteInitializationContext, ByRef WorkLeft As LongInt)
    Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
    ' The shared reachability pass marks any nested lowered branch unknown.
    ' This analyzer handles IIf and stops at every other embedded transfer, so
    ' UnsafePhases is the narrower gate for paths it cannot model safely.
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
        Dim As UByte State = DefiniteInitializationEvaluate(NodeId, SymbolId, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, WorkLeft, 0)
        DefiniteInitializationFollowEdges Slot, State, TrueStates, FalseStates, _
            Context, WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then Exit Sub

    ' Findings are published only from the stable block inputs. This avoids a
    ' transient warning before a loop backedge or alternate predecessor joins.
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = DefiniteInitializationEvaluate(NodeId, SymbolId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

' -------------------------------------------------------------------------
' Atomic entry point and exact binding publication
' -------------------------------------------------------------------------

Sub DefiniteInitializationReport(ByRef RootPath As String, ByVal BindingId As LongInt, _
    ByRef Context As DefiniteInitializationContext)
    Dim As LongInt LocationRow = Schema27Find("LOC", "binding", _
        LTrim(Str(BindingId)), "range")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Exit Sub
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse _
       ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
    Dim As String SitePath = Schema27Value(FileRow, 2)
    Dim As String RuleId = "FBL-INIT-001", CategoryText = "init"
    If RuleIsEnabled(RuleId, CategoryText) = 0 Then RuleId = "FBL312": CategoryText = "data-flow"
    ConstantReportAt SitePath, CInt(LineValue), CInt(ColumnValue + 1), _
        RuleId, _
        "compiler control flow reaches this read of an explicit Any local before any definite write.", _
        CategoryText
End Sub

Sub RunDefiniteInitializationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse (RuleIsEnabled("FBL-INIT-001", "init") = 0 AndAlso _
       RuleIsEnabled("FBL312", "data-flow") = 0) OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    Dim As DefiniteInitializationContext Context
    Dim As LongInt WorkLeft
    If DefiniteInitializationIndex(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    For SymbolId As LongInt = 1 To UBound(Context.CandidateSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.CandidateSymbols(SymbolId) Then _
            DefiniteInitializationAnalyzeSymbol SymbolId, Context, WorkLeft
    Next SymbolId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: definite-initialization value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    For BindingId As LongInt = 1 To UBound(Context.Findings)
        If Context.Findings(BindingId) Then _
            DefiniteInitializationReport RootPath, BindingId, Context
    Next BindingId
End Sub

#EndIf
' end of fb_linter_definite_initialization_rules.bi
