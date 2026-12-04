''
'' Project: fb-linter
'' File: fb_linter_environment_pointer_rules.bi
'' Purpose: Detect uses of C library-owned pointers after invalidating calls.
'' Responsibilities: Exact C ABI identities, local aliases, ordered invalidation,
'' control-flow joins and verified source sites.
'' This file intentionally does NOT model main's C envp parameter, putenv storage
'' ownership, arbitrary interprocedural aliases or configurable getenv invalidation.
''
'' Targets: Native FreeBASIC host build; lint subjects use shared target options.
'' Module API: Internal include surface for the linter build; not a standalone library interface.
'' This file intentionally does NOT contain:
''     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ENVIRONMENT_POINTER_RULES_BI
#Define FB_LINTER_ENVIRONMENT_POINTER_RULES_BI

#Include Once "fb_linter_semantic_native_calls.bi"

Const ENVIRONMENT_POINTER_ABSENT As UByte = 1
Const ENVIRONMENT_POINTER_VALID As UByte = 2
Const ENVIRONMENT_POINTER_INVALID As UByte = 4

Const ENVIRONMENT_POINTER_FAMILY_ENVIRONMENT As UByte = 1
Const ENVIRONMENT_POINTER_FAMILY_STRERROR As UByte = 2
Const ENVIRONMENT_POINTER_FAMILY_SETLOCALE As UByte = 4
Const ENVIRONMENT_POINTER_FAMILY_LOCALECONV As UByte = 8
Const ENVIRONMENT_POINTER_FAMILY_ASCTIME As UByte = 16

Const ENVIRONMENT_POINTER_NODE_CLASS_ARGUMENT As LongInt = 22

#Ifdef FBLINT_ENVIRONMENT_POINTER_TEST_STATE_CELL_LIMIT
#If FBLINT_ENVIRONMENT_POINTER_TEST_STATE_CELL_LIMIT < 1
#Error FBLINT_ENVIRONMENT_POINTER_TEST_STATE_CELL_LIMIT must be positive
#EndIf
Const ENVIRONMENT_POINTER_STATE_CELL_LIMIT As LongInt = _
    FBLINT_ENVIRONMENT_POINTER_TEST_STATE_CELL_LIMIT
#Else
Const ENVIRONMENT_POINTER_STATE_CELL_LIMIT As LongInt = 262144
#EndIf

#Ifdef FBLINT_ENVIRONMENT_POINTER_TEST_SOURCE_LIMIT
#If FBLINT_ENVIRONMENT_POINTER_TEST_SOURCE_LIMIT < 1
#Error FBLINT_ENVIRONMENT_POINTER_TEST_SOURCE_LIMIT must be positive
#EndIf
Const ENVIRONMENT_POINTER_SOURCE_LIMIT As LongInt = _
    FBLINT_ENVIRONMENT_POINTER_TEST_SOURCE_LIMIT
#Else
Const ENVIRONMENT_POINTER_SOURCE_LIMIT As LongInt = 4096
#EndIf

#Ifdef FBLINT_ENVIRONMENT_POINTER_TEST_WORK_LIMIT
#If FBLINT_ENVIRONMENT_POINTER_TEST_WORK_LIMIT < 1
#Error FBLINT_ENVIRONMENT_POINTER_TEST_WORK_LIMIT must be positive
#EndIf
Const ENVIRONMENT_POINTER_WORK_LIMIT As LongInt = _
    FBLINT_ENVIRONMENT_POINTER_TEST_WORK_LIMIT
#Else
Const ENVIRONMENT_POINTER_WORK_LIMIT As LongInt = _
    64 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
#EndIf

Type EnvironmentPointerContext
    Calls As SemanticCallIndex
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    Reads(Any) As UByte
    CandidatePhases(Any) As LongInt
    CandidateUnstable(Any) As UByte
    CallFamilies(Any) As UByte
    InvalidationMasks(Any) As UByte
    ExternalCalls(Any) As UByte
    NodeSiteStates(Any) As UByte
    NodeSiteGenerated(Any) As UByte
    NodeSitePaths(Any) As String
    NodeSiteLines(Any) As LongInt
    NodeSiteColumns(Any) As LongInt
    SourceCount As LongInt
End Type

Declare Sub EnvironmentPointerEvaluate(ByVal NodeId As LongInt, _
    ByVal SourceCallId As LongInt, ByVal SourceFamily As UByte, _
    CandidateSlots() As LongInt, ByVal CandidateCount As LongInt, _
    State() As UByte, Findings() As UByte, _
    ByRef Context As EnvironmentPointerContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0)

'' -------------------------------------------------------------------------
'' Exact imported C contracts
'' -------------------------------------------------------------------------

Private Function EnvironmentPointerFixedArity(ByVal ProcedureId As LongInt, _
    ByVal ParameterCount As Integer, ByVal RequireFunction As Integer) As Integer
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If ProcedureRow = 0 OrElse Schema27Number(ProcedureRow, 4) <> ParameterCount OrElse _
       Schema27Number(ProcedureRow, 5) <> 0 Then Return 0
    If RequireFunction AndAlso Schema27Value(ProcedureRow, 2) <> "function" Then Return 0
    If RequireFunction = 0 AndAlso Schema27Value(ProcedureRow, 2) <> "function" AndAlso _
       Schema27Value(ProcedureRow, 2) <> "sub" Then Return 0
    For Ordinal As Integer = 0 To ParameterCount - 1
        Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), _
            LTrim(Str(Ordinal)))
        If FormalRow = 0 OrElse Schema27Value(FormalRow, 4) = "vararg" OrElse _
           Schema27Number(FormalRow, 5) <> 0 Then Return 0
    Next Ordinal
    If Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(ParameterCount))) <> 0 Then _
        Return 0
    Return -1
End Function

Private Function EnvironmentPointerReturnPointer(ByVal ProcedureId As LongInt, _
    ByVal CharacterPointer As Integer) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        LTrim(Str(ProcedureId)), "value")
    If TypeRow = 0 OrElse Schema27Number(TypeRow, 6) <> 1 Then Return 0
    If CharacterPointer = 0 Then Return -1
    If Schema27Number(TypeRow, 5) <> 0 Then Return 0
    Return (Schema20Choice(Schema27Value(TypeRow, 4), _
        "|zstring|byte|ubyte|") <> 0)
End Function

Private Function EnvironmentPointerSourceFamily(ByRef AliasText As String, _
    ByVal ProcedureId As LongInt) As UByte
    Select Case AliasText
    Case "getenv"
        If EnvironmentPointerFixedArity(ProcedureId, 1, -1) AndAlso _
           EnvironmentPointerReturnPointer(ProcedureId, -1) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "char") Then _
            Return ENVIRONMENT_POINTER_FAMILY_ENVIRONMENT
    Case "strerror"
        If EnvironmentPointerFixedArity(ProcedureId, 1, -1) AndAlso _
           EnvironmentPointerReturnPointer(ProcedureId, -1) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "int") Then _
            Return ENVIRONMENT_POINTER_FAMILY_STRERROR
    Case "setlocale"
        If EnvironmentPointerFixedArity(ProcedureId, 2, -1) AndAlso _
           EnvironmentPointerReturnPointer(ProcedureId, -1) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "int") AndAlso _
           SemanticCallFormal(ProcedureId, 1, "char") Then _
            Return ENVIRONMENT_POINTER_FAMILY_SETLOCALE
    Case "localeconv"
        If EnvironmentPointerFixedArity(ProcedureId, 0, -1) AndAlso _
           EnvironmentPointerReturnPointer(ProcedureId, 0) Then _
            Return ENVIRONMENT_POINTER_FAMILY_LOCALECONV
    Case "asctime"
        If EnvironmentPointerFixedArity(ProcedureId, 1, -1) AndAlso _
           EnvironmentPointerReturnPointer(ProcedureId, -1) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "ptr") Then _
            Return ENVIRONMENT_POINTER_FAMILY_ASCTIME
    End Select
    Return 0
End Function

Private Function EnvironmentPointerInvalidationMask(ByRef AliasText As String, _
    ByVal ProcedureId As LongInt, ByVal SourceFamily As UByte) As UByte
    If SourceFamily = ENVIRONMENT_POINTER_FAMILY_STRERROR OrElse _
       SourceFamily = ENVIRONMENT_POINTER_FAMILY_SETLOCALE OrElse _
       SourceFamily = ENVIRONMENT_POINTER_FAMILY_LOCALECONV OrElse _
       SourceFamily = ENVIRONMENT_POINTER_FAMILY_ASCTIME Then Return SourceFamily
    Select Case AliasText
    Case "setenv"
        If EnvironmentPointerFixedArity(ProcedureId, 3, 0) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "char") AndAlso _
           SemanticCallFormal(ProcedureId, 1, "char") AndAlso _
           SemanticCallFormal(ProcedureId, 2, "int") Then _
            Return ENVIRONMENT_POINTER_FAMILY_ENVIRONMENT
    Case "unsetenv", "putenv"
        If EnvironmentPointerFixedArity(ProcedureId, 1, 0) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "char") Then _
            Return ENVIRONMENT_POINTER_FAMILY_ENVIRONMENT
    Case "_putenv_s"
        If EnvironmentPointerFixedArity(ProcedureId, 2, 0) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "char") AndAlso _
           SemanticCallFormal(ProcedureId, 1, "char") Then _
            Return ENVIRONMENT_POINTER_FAMILY_ENVIRONMENT
    Case "_wputenv_s"
        If EnvironmentPointerFixedArity(ProcedureId, 2, 0) AndAlso _
           SemanticCallFormal(ProcedureId, 0, "wide") AndAlso _
           SemanticCallFormal(ProcedureId, 1, "wide") Then _
            Return ENVIRONMENT_POINTER_FAMILY_ENVIRONMENT
    End Select
    Return 0
End Function

Private Function EnvironmentPointerIndexCalls(ByRef Context As EnvironmentPointerContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.CallFamilies(0 To UBound(ContractNodes))
    ReDim Context.InvalidationMasks(0 To UBound(ContractNodes))
    ReDim Context.ExternalCalls(0 To UBound(ContractNodes))
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then Return 0
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "environment pointer call budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt CallId = Schema27Number(CallRow, 1)
        If CallId < 1 OrElse CallId > UBound(ContractNodes) Then
            FailureText = "environment pointer call identity is out of range"
            Return 0
        End If
        Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
            CallSlot, WorkLeft, FailureText, -1)
        If Len(FailureText) > 0 Then Return 0
        If Len(AliasText) = 0 Then Continue For
        Context.ExternalCalls(CallId) = 1
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
        Dim As UByte SourceFamily = _
            EnvironmentPointerSourceFamily(AliasText, ProcedureId)
        Context.CallFamilies(CallId) = SourceFamily
        Context.InvalidationMasks(CallId) = _
            EnvironmentPointerInvalidationMask(AliasText, ProcedureId, SourceFamily)
        TraceLog "environment pointer external call alias=" + AliasText + _
            " source-family=" + LTrim(Str(SourceFamily)) + _
            " invalidation-mask=" + _
            LTrim(Str(Context.InvalidationMasks(CallId)))
        If SourceFamily Then
            Context.SourceCount += 1
            If Context.SourceCount > ENVIRONMENT_POINTER_SOURCE_LIMIT Then
                FailureText = "environment pointer source limit exceeded"
                Return 0
            End If
        End If
    Next CallSlot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Original pointer reads and exact reporting sites
'' -------------------------------------------------------------------------

Private Sub EnvironmentPointerRememberSite(ByVal NodeId As LongInt, _
    ByVal ExpressionId As LongInt, ByRef Context As EnvironmentPointerContext, _
    ByRef WorkLeft As LongInt)
    If NodeId < 1 OrElse NodeId > UBound(Context.NodeSiteStates) Then _
        WorkLeft = -1: Exit Sub
    Dim As SemanticExpressionFact Fact
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
       SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
        Context.NodeSiteStates(NodeId) = 2
        Exit Sub
    End If
    If Len(Origin.Path) = 0 OrElse Origin.LineNumber < 1 OrElse _
       Origin.ColumnNumber < 1 Then
        Context.NodeSiteStates(NodeId) = 2
        Exit Sub
    End If
    If Context.NodeSiteStates(NodeId) = 0 Then
        Context.NodeSiteStates(NodeId) = 1
        Context.NodeSitePaths(NodeId) = Origin.Path
        Context.NodeSiteLines(NodeId) = Origin.LineNumber
        Context.NodeSiteColumns(NodeId) = Origin.ColumnNumber
        Context.NodeSiteGenerated(NodeId) = IIf(Origin.Generated, 1, 0)
    ElseIf Context.NodeSitePaths(NodeId) <> Origin.Path OrElse _
           Context.NodeSiteLines(NodeId) <> Origin.LineNumber OrElse _
           Context.NodeSiteColumns(NodeId) <> Origin.ColumnNumber OrElse _
           Context.NodeSiteGenerated(NodeId) <> IIf(Origin.Generated, 1, 0) Then
        Context.NodeSiteStates(NodeId) = 2
    End If
End Sub

Private Function EnvironmentPointerIndexReads(Unevaluated() As UByte, _
    ByRef Context As EnvironmentPointerContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As UByte Inputs(), MappedInputs()
    Dim As LongInt NodeBindingSymbols()
    ReDim Inputs(0 To UBound(Unevaluated))
    ReDim MappedInputs(0 To UBound(Unevaluated))
    ReDim NodeBindingSymbols(0 To UBound(ContractNodes))
    ReDim Context.Reads(0 To UBound(ContractNodes))
    ReDim Context.NodeSiteStates(0 To UBound(ContractNodes))
    ReDim Context.NodeSiteGenerated(0 To UBound(ContractNodes))
    ReDim Context.NodeSitePaths(0 To UBound(ContractNodes))
    ReDim Context.NodeSiteLines(0 To UBound(ContractNodes))
    ReDim Context.NodeSiteColumns(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "environment pointer read budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           (Schema27Value(RowIndex, 3) = "pointer-dereference-operand" OrElse _
            Schema27Value(RowIndex, 3) = "pointer-index-operand") Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If ExpressionId < 1 OrElse ExpressionId > UBound(Inputs) Then
                FailureText = "environment pointer read expression is out of range"
                Return 0
            End If
            If Unevaluated(ExpressionId) = 0 Then Inputs(ExpressionId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "environment pointer origin budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt BindingNodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt BindingRow = _
                Schema27Find("B", Schema27Value(RowIndex, 4))
            If BindingNodeId < 1 OrElse _
               BindingNodeId > UBound(NodeBindingSymbols) OrElse _
               BindingRow = 0 Then
                FailureText = _
                    "environment pointer source binding is out of range"
                Return 0
            End If
            Dim As LongInt BindingSymbol = Schema27Number(BindingRow, 1)
            If NodeBindingSymbols(BindingNodeId) = 0 Then
                NodeBindingSymbols(BindingNodeId) = BindingSymbol
            ElseIf NodeBindingSymbols(BindingNodeId) <> BindingSymbol Then
                FailureText = _
                    "environment pointer source binding is ambiguous"
                Return 0
            End If
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso _
               Schema27Value(RowIndex, 3) = "expression" AndAlso _
               Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               ExpressionId < 1 OrElse ExpressionId > UBound(Inputs) Then
                FailureText = "environment pointer source relationship is out of range"
                Return 0
            End If
            Dim As Integer RememberSite
            If Inputs(ExpressionId) Then
                Context.Reads(NodeId) = 1
                MappedInputs(ExpressionId) = 1
                RememberSite = -1
            ElseIf ContractNodes(NodeId).ClassId = _
                   ENVIRONMENT_POINTER_NODE_CLASS_ARGUMENT Then
                Dim As LongInt ArgumentExpressionRow = Schema27Find("K", "node", _
                    LTrim(Str(NodeId)), "call-argument-expression")
                RememberSite = (ArgumentExpressionRow > 0 AndAlso _
                    Schema27Number(ArgumentExpressionRow, 4) = ExpressionId)
            ElseIf ContractNodes(NodeId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
                RememberSite = -1
            End If
            If RememberSite Then _
                EnvironmentPointerRememberSite NodeId, ExpressionId, Context, WorkLeft
            If WorkLeft < 0 Then _
                FailureText = "environment pointer source-site budget exceeded": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ExpressionId As LongInt = 1 To UBound(Inputs)
        WorkLeft -= 1
        If WorkLeft < 0 Then _
            FailureText = "environment pointer read-map budget exceeded": Return 0
        If Inputs(ExpressionId) AndAlso MappedInputs(ExpressionId) = 0 Then
            FailureText = _
                "environment pointer read source relationship is incomplete"
            Return 0
        End If
    Next ExpressionId
    For NodeId As LongInt = 1 To UBound(Context.Reads)
        WorkLeft -= 1
        If WorkLeft < 0 Then _
            FailureText = "environment pointer read-binding budget exceeded": Return 0
        If Context.Reads(NodeId) AndAlso _
           ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
           Context.NodeSiteGenerated(NodeId) = 0 AndAlso _
           (ContractNodes(NodeId).SymbolId < 1 OrElse _
            NodeBindingSymbols(NodeId) <> ContractNodes(NodeId).SymbolId) Then
            FailureText = _
                "environment pointer read binding relationship is incomplete"
            Return 0
        End If
    Next NodeId
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Local pointer candidates and ordered evaluation
'' -------------------------------------------------------------------------

Private Function EnvironmentPointerIndexCandidates( _
    ByRef Context As EnvironmentPointerContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.CandidatePhases(0 To UBound(ContractSymbols))
    ReDim Context.CandidateUnstable(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "environment pointer candidate budget exceeded": Return 0
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
        If SymbolId = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        If Context.CandidatePhases(SymbolId) = 0 Then
            Context.CandidatePhases(SymbolId) = PhaseRow
        ElseIf Context.CandidatePhases(SymbolId) <> PhaseRow Then
            Context.CandidateUnstable(SymbolId) = 1
        End If
    Next NodeId
    If WorkLeft < 0 Then FailureText = "environment pointer candidate budget exceeded": Return 0
    Return -1
End Function

Private Sub EnvironmentPointerConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As EnvironmentPointerContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, ByRef ResultId As LongInt, _
    ByRef WorkLeft As LongInt)
    ConditionId = 0: TrueId = 0: FalseId = 0: ResultId = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.Heads) Then WorkLeft = -1: Exit Sub
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then _
            WorkLeft = -1: Exit Sub
        Select Case Schema27Value(EdgeRow, 4)
        Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        Case "result": ResultId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
End Sub

Private Function EnvironmentPointerExpressionState(ByVal NodeId As LongInt, _
    ByVal SourceCallId As LongInt, CandidateSlots() As LongInt, _
    State() As UByte, ByRef Context As EnvironmentPointerContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    If NodeId = SourceCallId Then Return ENVIRONMENT_POINTER_VALID
    Dim As LongInt PointerId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
    If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) Then
        Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
        If CandidateSlot > 0 AndAlso CandidateSlot <= UBound(State) Then _
            Return State(CandidateSlot)
    End If
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            Return EnvironmentPointerExpressionState(.LeftId, SourceCallId, _
                CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Return EnvironmentPointerExpressionState(.RightId, SourceCallId, _
                CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As LongInt ConditionId, TrueId, FalseId, ResultId
            EnvironmentPointerConditionalChildren NodeId, Context, ConditionId, _
                TrueId, FalseId, ResultId, WorkLeft
            If ResultId < 1 Then WorkLeft = -1: Return 0
            Return EnvironmentPointerExpressionState(ResultId, SourceCallId, _
                CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               (.DataTypeId And &H1E0) <> 0 AndAlso _
               (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
            If .LeftId > 0 AndAlso _
               (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then _
                Return EnvironmentPointerExpressionState(.LeftId, SourceCallId, _
                    CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
            If .OperatorText = "add" AndAlso .RightId > 0 AndAlso _
               (ContractNodes(.RightId).DataTypeId And &H1E0) <> 0 Then _
                Return EnvironmentPointerExpressionState(.RightId, SourceCallId, _
                    CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        End If
    End With
    Return ENVIRONMENT_POINTER_ABSENT
End Function

Private Sub EnvironmentPointerCopyState(Source() As UByte, Target() As UByte, _
    ByVal CandidateCount As LongInt, ByRef WorkLeft As LongInt)
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Target(CandidateSlot) = Source(CandidateSlot)
    Next CandidateSlot
End Sub

Private Function EnvironmentPointerArgumentCanReplace(ByVal ArgumentId As LongInt, _
    ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) OrElse _
       CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    Dim As String ModeText = ContractNodes(ArgumentId).ArgumentMode
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt Visits
    Do While ParameterIndex >= 0 AndAlso ParameterIndex < ContractParameterCount
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then _
            WorkLeft = -1: Return 0
        With ContractParameters(ParameterIndex)
            If .SymbolId = ContractNodes(ArgumentId).SymbolId Then _
                ModeText = .ModeText: Exit Do
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    If ModeText <> "byref" Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        LTrim(Str(ContractNodes(ArgumentId).SymbolId)), "value")
    Return (TypeRow > 0 AndAlso Schema27Number(TypeRow, 6) > 0)
End Function

Private Function EnvironmentPointerArgumentCall(ByVal ArgumentId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    Dim As LongInt CallId = ContractNodes(ArgumentId).ParentId
    Dim As Integer Depth
    Do While CallId > 0 AndAlso CallId <= UBound(ContractNodes) AndAlso _
             ContractNodes(CallId).ClassId = ENVIRONMENT_POINTER_NODE_CLASS_ARGUMENT
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        CallId = ContractNodes(CallId).ParentId
    Loop
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Return CallId
End Function

Private Function EnvironmentPointerReplacementVariable( _
    ByVal ArgumentId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    Dim As LongInt ValueId = ContractNodes(ArgumentId).LeftId
    Dim As LongInt PointerId = PointerLifetimeAliasVariable(ValueId, WorkLeft)
    If PointerId > 0 Then Return PointerId
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) OrElse _
       ContractNodes(ValueId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
        Return 0
    Return PointerLifetimeAliasVariable(ContractNodes(ValueId).LeftId, WorkLeft)
End Function

Private Sub EnvironmentPointerInvalidate(State() As UByte, _
    ByVal CandidateCount As LongInt, ByRef WorkLeft As LongInt)
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As UByte CandidateState = State(CandidateSlot)
        State(CandidateSlot) = CandidateState And ENVIRONMENT_POINTER_ABSENT
        If CandidateState And (ENVIRONMENT_POINTER_VALID Or _
           ENVIRONMENT_POINTER_INVALID) Then _
            State(CandidateSlot) Or= ENVIRONMENT_POINTER_INVALID
    Next CandidateSlot
End Sub

Sub EnvironmentPointerEvaluate(ByVal NodeId As LongInt, _
    ByVal SourceCallId As LongInt, ByVal SourceFamily As UByte, _
    CandidateSlots() As LongInt, ByVal CandidateCount As LongInt, _
    State() As UByte, Findings() As UByte, _
    ByRef Context As EnvironmentPointerContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Exit Sub
    If ContractNodes(NodeId).ClassId = _
       ENVIRONMENT_POINTER_NODE_CLASS_ARGUMENT Then
        Dim As LongInt ReplacementCallId = _
            EnvironmentPointerArgumentCall(NodeId, WorkLeft)
        If ReplacementCallId > 0 AndAlso _
           EnvironmentPointerArgumentCanReplace(NodeId, ReplacementCallId, _
               WorkLeft) Then
            Dim As LongInt ReplacementPointerId = _
                EnvironmentPointerReplacementVariable(NodeId, WorkLeft)
            If ReplacementPointerId > 0 AndAlso _
               ReplacementPointerId <= UBound(CandidateSlots) Then
                Dim As LongInt ReplacementSlot = _
                    CandidateSlots(ReplacementPointerId)
                If Publish AndAlso Context.ExternalCalls(ReplacementCallId) AndAlso _
                   ReplacementSlot > 0 AndAlso _
                   (State(ReplacementSlot) And ENVIRONMENT_POINTER_INVALID) Then _
                    Findings(NodeId) = 1
            End If
        End If
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId, ResultId
        EnvironmentPointerConditionalChildren NodeId, Context, ConditionId, _
            TrueId, FalseId, ResultId, WorkLeft
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then _
            WorkLeft = -1: Exit Sub
        EnvironmentPointerEvaluate ConditionId, SourceCallId, SourceFamily, _
            CandidateSlots(), CandidateCount, State(), Findings(), Context, _
            WorkLeft, Publish, Depth + 1
        Dim As UByte TrueState(), FalseState()
        ReDim TrueState(0 To CandidateCount): ReDim FalseState(0 To CandidateCount)
        EnvironmentPointerCopyState State(), TrueState(), CandidateCount, WorkLeft
        EnvironmentPointerCopyState State(), FalseState(), CandidateCount, WorkLeft
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue, ArmMask = 3
        If MemorySizeInteger(ConditionId, Magnitude, NegativeValue) Then _
            ArmMask = IIf(Magnitude = 0, 2, 1)
        If ArmMask And 1 Then _
            EnvironmentPointerEvaluate TrueId, SourceCallId, SourceFamily, _
                CandidateSlots(), CandidateCount, TrueState(), Findings(), _
                Context, WorkLeft, Publish, Depth + 1
        If ArmMask And 2 Then _
            EnvironmentPointerEvaluate FalseId, SourceCallId, SourceFamily, _
                CandidateSlots(), CandidateCount, FalseState(), Findings(), _
                Context, WorkLeft, Publish, Depth + 1
        For CandidateSlot As LongInt = 1 To CandidateCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            If ArmMask = 1 Then
                State(CandidateSlot) = TrueState(CandidateSlot)
            ElseIf ArmMask = 2 Then
                State(CandidateSlot) = FalseState(CandidateSlot)
            Else
                State(CandidateSlot) = TrueState(CandidateSlot) Or _
                    FalseState(CandidateSlot)
            End If
        Next CandidateSlot
        Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then _
            WorkLeft = -1: Exit Sub
        EnvironmentPointerEvaluate Schema27Number(EdgeRow, 2), SourceCallId, _
            SourceFamily, CandidateSlots(), CandidateCount, State(), Findings(), _
            Context, WorkLeft, Publish, Depth + 1
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    With ContractNodes(NodeId)
        Dim As UByte UseState
        If Context.Reads(NodeId) Then
            UseState = EnvironmentPointerExpressionState(NodeId, SourceCallId, _
                CandidateSlots(), State(), Context, WorkLeft)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
            UseState = EnvironmentPointerExpressionState(.LeftId, SourceCallId, _
                CandidateSlots(), State(), Context, WorkLeft)
        End If
        If Publish AndAlso (UseState And ENVIRONMENT_POINTER_INVALID) Then _
            Findings(NodeId) = 1
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt PointerId = _
                PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) Then
                Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
                If CandidateSlot > 0 Then _
                    State(CandidateSlot) = EnvironmentPointerExpressionState( _
                        .RightId, SourceCallId, CandidateSlots(), State(), _
                        Context, WorkLeft)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            Dim As LongInt PointerId = _
                PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) Then
                Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
                If CandidateSlot > 0 Then State(CandidateSlot) = ENVIRONMENT_POINTER_ABSENT
            End If
        ElseIf .ClassId = ENVIRONMENT_POINTER_NODE_CLASS_ARGUMENT Then
            Dim As LongInt CallId = EnvironmentPointerArgumentCall(NodeId, WorkLeft)
            If CallId > 0 Then
                Dim As UByte ArgumentState = _
                    EnvironmentPointerExpressionState(.LeftId, SourceCallId, _
                        CandidateSlots(), State(), Context, WorkLeft)
                If Publish AndAlso Context.ExternalCalls(CallId) AndAlso _
                   (ArgumentState And ENVIRONMENT_POINTER_INVALID) Then _
                    Findings(NodeId) = 1
                If EnvironmentPointerArgumentCanReplace(NodeId, CallId, WorkLeft) Then
                    Dim As LongInt PointerId = _
                        EnvironmentPointerReplacementVariable(NodeId, WorkLeft)
                    If PointerId > 0 AndAlso PointerId <= UBound(CandidateSlots) Then
                        Dim As LongInt CandidateSlot = CandidateSlots(PointerId)
                        If CandidateSlot > 0 Then _
                            State(CandidateSlot) = ENVIRONMENT_POINTER_ABSENT
                    End If
                End If
            End If
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
           (Context.InvalidationMasks(NodeId) And SourceFamily) Then _
            EnvironmentPointerInvalidate State(), CandidateCount, WorkLeft
    End With
End Sub

'' -------------------------------------------------------------------------
'' Bounded control-flow propagation
'' -------------------------------------------------------------------------

Private Function EnvironmentPointerPublishSource( _
    ByVal SourceCallId As LongInt, ByVal SourceFamily As UByte, _
    ByVal PhaseRow As LongInt, ByVal Stride As LongInt, _
    CandidateSlots() As LongInt, ByVal CandidateCount As LongInt, _
    BlockLocal() As LongInt, Incoming() As UByte, State() As UByte, _
    Seen() As UByte, _
    Findings() As UByte, ByRef Context As EnvironmentPointerContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then _
            FailureText = "environment pointer work budget exceeded": Return 0
        If Seen(Slot) Then
            Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
            For CandidateSlot As LongInt = 1 To CandidateCount
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit For
                State(CandidateSlot) = Incoming(IncomingBase + CandidateSlot)
            Next CandidateSlot
            If WorkLeft < 0 Then _
                FailureText = "environment pointer work budget exceeded": Return 0
            Dim As LongInt NodeId = _
                Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            EnvironmentPointerEvaluate NodeId, SourceCallId, SourceFamily, _
                CandidateSlots(), CandidateCount, State(), Findings(), Context, _
                WorkLeft, -1
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    If WorkLeft < 0 Then _
        FailureText = "environment pointer work budget exceeded": Return 0
    Return -1
End Function

Private Function EnvironmentPointerAnalyzeSource(ByVal SourceCallId As LongInt, _
    ByVal SourceFamily As UByte, ByVal BlockCount As LongInt, Findings() As UByte, _
    ByRef Context As EnvironmentPointerContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt PhaseRow = MemorySemanticPhase(SourceCallId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.UnknownPhases) OrElse _
       Context.UnknownPhases(PhaseRow) Then Return -1
    Dim As LongInt CandidateSlots()
    ReDim CandidateSlots(0 To UBound(Context.CandidatePhases))
    Dim As LongInt CandidateCount
    For SymbolId As LongInt = 1 To UBound(Context.CandidatePhases)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "environment pointer work budget exceeded": Return 0
        If Context.CandidatePhases(SymbolId) = PhaseRow AndAlso _
           Context.CandidateUnstable(SymbolId) = 0 Then
            CandidateCount += 1
            CandidateSlots(SymbolId) = CandidateCount
        End If
    Next SymbolId
    If CandidateCount = 0 Then Return -1
    Dim As LongInt BlockLocal(), PhaseBlockCount
    ReDim BlockLocal(0 To BlockCount)
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot > BlockCount Then _
            FailureText = "environment pointer block index is incomplete": Return 0
        PhaseBlockCount += 1
        BlockLocal(Slot) = PhaseBlockCount
        Slot = Context.NextBlocks(Slot)
    Loop
    If PhaseBlockCount = 0 Then Return -1
    Dim As LongInt Stride = CandidateCount + 1
    If Stride > ENVIRONMENT_POINTER_STATE_CELL_LIMIT \ (PhaseBlockCount + 1) Then
        FailureText = "environment pointer phase exceeds its state memory limit"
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
    If EntrySlot < 1 OrElse EntrySlot > BlockCount OrElse _
       BlockLocal(EntrySlot) = 0 Then
        FailureText = "environment pointer entry block is incomplete"
        Return 0
    End If
    If Context.Reachable(EntrySlot) = 0 Then Return -1
    Dim As LongInt EntryBase = BlockLocal(EntrySlot) * Stride
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "environment pointer work budget exceeded": Return 0
        Incoming(EntryBase + CandidateSlot) = ENVIRONMENT_POINTER_ABSENT
    Next CandidateSlot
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
        EnvironmentPointerEvaluate NodeId, SourceCallId, SourceFamily, _
            CandidateSlots(), CandidateCount, State(), Findings(), Context, _
            WorkLeft, 0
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
                    FailureText = "environment pointer successor block is incomplete": Return 0
                Dim As LongInt TargetBase = BlockLocal(TargetSlot) * Stride
                Dim As Integer Changed = (Seen(TargetSlot) = 0)
                For CandidateSlot As LongInt = 1 To CandidateCount
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit For
                    Dim As UByte Joined = Incoming(TargetBase + CandidateSlot) Or _
                        State(CandidateSlot)
                    If Joined <> Incoming(TargetBase + CandidateSlot) Then
                        Incoming(TargetBase + CandidateSlot) = Joined
                        Changed = -1
                    End If
                Next CandidateSlot
                If WorkLeft < 0 Then Exit Do
                Seen(TargetSlot) = 1
                If Changed AndAlso Queued(TargetSlot) = 0 Then
                    If QueueCount >= PhaseBlockCount Then _
                        FailureText = "environment pointer work queue overflow": Return 0
                    Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod (PhaseBlockCount + 1)
                    QueueCount += 1: Queued(TargetSlot) = 1
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then FailureText = "environment pointer work budget exceeded": Return 0
    Return EnvironmentPointerPublishSource(SourceCallId, SourceFamily, _
        PhaseRow, Stride, CandidateSlots(), CandidateCount, BlockLocal(), _
        Incoming(), State(), Seen(), Findings(), Context, WorkLeft, FailureText)
End Function

'' -------------------------------------------------------------------------
'' Product entry point
'' -------------------------------------------------------------------------

Private Function EnvironmentPointerCapabilitiesAvailable( _
    ByRef FailureText As String) As Integer
    Dim As String Required(0 To 7) = { _
        "parsed-pointer-dereferences", "parsed-pointer-indexes", _
        "selected-call-argument-inputs", "procedure-linkage", _
        "unevaluated-query-inputs", "bound-expression-symbols", _
        "parsed-expression-origins", "source-assignment-targets"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilityIndex As Integer = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               Required(CapabilityIndex)), 3) <> "available" Then
                FailureText = "environment pointer requires " + _
                    Required(CapabilityIndex)
                Return 0
            End If
        Next CapabilityIndex
    Next ModuleOrdinal
    Return -1
End Function

Sub RunEnvironmentPointerChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-PTR-041", "ptr") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    Dim As String FailureText
    If EnvironmentPointerCapabilitiesAvailable(FailureText) = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = ENVIRONMENT_POINTER_WORK_LIMIT
    Dim As LongInt MaxExpressionId
    Dim As UByte Unevaluated()
    Dim As LongInt OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), _
        OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: environment pointer expression budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As EnvironmentPointerContext Context
    If EnvironmentPointerIndexCalls(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    TraceLog "environment pointer sources=" + LTrim(Str(Context.SourceCount))
    If Context.SourceCount = 0 Then Exit Sub
    If EnvironmentPointerIndexReads(Unevaluated(), Context, WorkLeft, _
       FailureText) = 0 OrElse _
       EnvironmentPointerIndexCandidates(Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "environment pointer source index is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt BlockCount, FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, _
       FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If WorkLeft < 0 OrElse ApplyCompilerNoReturnCalls(Context.Blocks(), _
       BlockCount, Context.Reachable(), Context.UnknownPhases(), _
       NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure _
            "fb-linter: environment pointer reachability is incomplete for " + RootPath
        Exit Sub
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), BlockCount, Context.Heads(), _
        Tails(), Context.NextEdges(), Context.FirstBlocks(), _
        Context.NextBlocks(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: environment pointer execution order is incomplete for " + RootPath
        Exit Sub
    End If
    Dim As UByte Findings()
    ReDim Findings(0 To UBound(ContractNodes))
    For SourceCallId As LongInt = 1 To UBound(Context.CallFamilies)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "environment pointer work budget exceeded": Exit For
        Dim As UByte SourceFamily = Context.CallFamilies(SourceCallId)
        If SourceFamily = 0 Then Continue For
        If EnvironmentPointerAnalyzeSource(SourceCallId, SourceFamily, _
           BlockCount, Findings(), Context, WorkLeft, FailureText) = 0 Then Exit For
    Next SourceCallId
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "environment pointer work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As UByte ReportedStatements(), ReportNodes()
    ReDim ReportedStatements(0 To Schema27RowCount)
    ReDim ReportNodes(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(Findings)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Findings(NodeId) = 0 Then Continue For
        If Context.NodeSiteStates(NodeId) <> 1 Then
            TraceLog "environment pointer missing use site node=" + _
                LTrim(Str(NodeId)) + " class=" + _
                LTrim(Str(ContractNodes(NodeId).ClassId)) + " state=" + _
                LTrim(Str(Context.NodeSiteStates(NodeId)))
            FailureText = "environment pointer use site is unavailable or ambiguous"
            Exit For
        End If
        Dim As LongInt OwnerRow = _
            Schema27Find("OWN", "node", LTrim(Str(NodeId)))
        Dim As LongInt StatementRow = _
            Schema27Find("ST", Schema27Value(OwnerRow, 3))
        If StatementRow < 1 OrElse StatementRow > UBound(ReportedStatements) Then
            FailureText = "environment pointer statement ownership is incomplete"
            Exit For
        End If
        If ReportedStatements(StatementRow) = 0 Then
            ReportedStatements(StatementRow) = 1
            ReportNodes(NodeId) = 1
        End If
    Next NodeId
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "environment pointer reporting budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As String MessageText = _
        "compiler control flow permits this C library-owned pointer to be used after a later C library call may have invalidated its backing storage; copy the data or reacquire the pointer after that call."
    For NodeId As LongInt = 1 To UBound(ReportNodes)
        If ReportNodes(NodeId) Then _
            ConstantReportAt Context.NodeSitePaths(NodeId), _
                Context.NodeSiteLines(NodeId), Context.NodeSiteColumns(NodeId), _
                "FBL-PTR-041", MessageText, "ptr"
    Next NodeId
End Sub

#EndIf
'' end of fb_linter_environment_pointer_rules.bi
