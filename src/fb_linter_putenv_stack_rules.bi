''
'' Project: fb-linter semantic rules
'' ---------------------------------
''
'' File: fb_linter_putenv_stack_rules.bi
''
'' Purpose:
''
''     Detect compiler-proven automatic storage supplied to the retaining C
''     putenv interface.
''
'' Responsibilities:
''
''     * bind the exact bodyless C putenv declaration and ABI shape
''     * classify addresses, fixed storage, StrPtr buffers and local aliases
''     * propagate pointer provenance through compiler control flow
''     * summarize direct helper parameters that eventually reach putenv
''     * stage verified argument sites until the whole model is accepted
''
'' This file intentionally does NOT contain:
''
''     * source-text call matching or procedure-name guesses
''     * general pointer-escape, heap-lifetime or environment invalidation rules
''     * automatic storage promotion or source rewriting
''
'' Targets: Native FreeBASIC host build; lint subjects use shared target options.
'' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_PUTENV_STACK_RULES_BI
#Define FB_LINTER_PUTENV_STACK_RULES_BI

#Include Once "fb_linter_semantic_native_calls.bi"

'' -------------------------------------------------------------------------
'' Bounded state and retained evidence
'' -------------------------------------------------------------------------

Const PUTENV_STACK_VALUE_AUTOMATIC As UByte = 1
Const PUTENV_STACK_VALUE_NONAUTOMATIC As UByte = 2
Const PUTENV_STACK_VALUE_UNKNOWN As UByte = 4
Const PUTENV_STACK_VALUE_FORMAL As UByte = 8

'' FBC uses a sequence node when an expression needs setup and cleanup around
'' the value consumed by a call. The result-edge receipt identifies which arm
'' supplies that value without assuming a lowering order.
Const PUTENV_STACK_NODE_CLASS_SEQUENCE As LongInt = 15

#Ifdef FBLINT_PUTENV_STACK_TEST_STATE_CELL_LIMIT
#If FBLINT_PUTENV_STACK_TEST_STATE_CELL_LIMIT < 1
#Error FBLINT_PUTENV_STACK_TEST_STATE_CELL_LIMIT must be positive
#EndIf
Const PUTENV_STACK_STATE_CELL_LIMIT As LongInt = _
    FBLINT_PUTENV_STACK_TEST_STATE_CELL_LIMIT
#Else
Const PUTENV_STACK_STATE_CELL_LIMIT As LongInt = 262144
#EndIf

#Ifdef FBLINT_PUTENV_STACK_TEST_CALL_LIMIT
#If FBLINT_PUTENV_STACK_TEST_CALL_LIMIT < 1
#Error FBLINT_PUTENV_STACK_TEST_CALL_LIMIT must be positive
#EndIf
Const PUTENV_STACK_CALL_LIMIT As LongInt = _
    FBLINT_PUTENV_STACK_TEST_CALL_LIMIT
#Else
Const PUTENV_STACK_CALL_LIMIT As LongInt = 4096
#EndIf

#Ifdef FBLINT_PUTENV_STACK_TEST_EDGE_LIMIT
#If FBLINT_PUTENV_STACK_TEST_EDGE_LIMIT < 1
#Error FBLINT_PUTENV_STACK_TEST_EDGE_LIMIT must be positive
#EndIf
Const PUTENV_STACK_EDGE_LIMIT As LongInt = _
    FBLINT_PUTENV_STACK_TEST_EDGE_LIMIT
#Else
Const PUTENV_STACK_EDGE_LIMIT As LongInt = 16384
#EndIf

#Ifdef FBLINT_PUTENV_STACK_TEST_FINDING_LIMIT
#If FBLINT_PUTENV_STACK_TEST_FINDING_LIMIT < 1
#Error FBLINT_PUTENV_STACK_TEST_FINDING_LIMIT must be positive
#EndIf
Const PUTENV_STACK_FINDING_LIMIT As LongInt = _
    FBLINT_PUTENV_STACK_TEST_FINDING_LIMIT
#Else
Const PUTENV_STACK_FINDING_LIMIT As LongInt = 4096
#EndIf

#Ifdef FBLINT_PUTENV_STACK_TEST_WORK_LIMIT
#If FBLINT_PUTENV_STACK_TEST_WORK_LIMIT < 1
#Error FBLINT_PUTENV_STACK_TEST_WORK_LIMIT must be positive
#EndIf
Const PUTENV_STACK_WORK_LIMIT As LongInt = _
    FBLINT_PUTENV_STACK_TEST_WORK_LIMIT
#Else
Const PUTENV_STACK_WORK_LIMIT As LongInt = _
    96 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
#EndIf

Type PutenvStackFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    Generated As Integer
End Type

Type PutenvStackContext
    Calls As SemanticCallIndex
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    CallSlots(Any) As LongInt
    ExactCalls(Any) As UByte
    CandidatePhases(Any) As LongInt
    CandidateUnstable(Any) As UByte
    FormalProcedures(Any) As LongInt
    FormalOrdinals(Any) As LongInt
    FormalVariables(Any) As LongInt
    FormalModes(Any) As UByte
    VariableFormals(Any) As LongInt
    StringOwners(Any) As LongInt
    BaseSummaries(Any) As UByte
    ReachesPutenv(Any) As UByte
    EdgeFrom(Any) As LongInt
    EdgeTo(Any) As LongInt
    EdgeCount As LongInt
    Findings(Any) As PutenvStackFinding
    FindingCount As LongInt
    ExactCallCount As LongInt
End Type

Declare Sub PutenvStackExpressionState(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, CandidateSlots() As LongInt, _
    StateKinds() As UByte, StateFormals() As LongInt, _
    ByRef Context As PutenvStackContext, ByRef KindValue As UByte, _
    ByRef FormalId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0)

Declare Sub PutenvStackEvaluate(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, CandidateSlots() As LongInt, _
    ByVal CandidateCount As LongInt, StateKinds() As UByte, _
    StateFormals() As LongInt, ByRef Context As PutenvStackContext, _
    ByVal CollectMode As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0)

'' -------------------------------------------------------------------------
'' Exact imported C contract and body formals
'' -------------------------------------------------------------------------

Private Function PutenvStackFixedArity(ByVal ProcedureId As LongInt, _
    ByVal ParameterCount As LongInt) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Number(ProcedureRow, 4) <> ParameterCount OrElse _
       Schema27Number(ProcedureRow, 5) <> 0 Then Return 0
    For Ordinal As LongInt = 0 To ParameterCount - 1
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, _
            LTrim(Str(Ordinal)))
        If FormalRow = 0 OrElse Schema27Value(FormalRow, 4) = "vararg" OrElse _
           Schema27Number(FormalRow, 5) <> 0 Then Return 0
    Next Ordinal
    Return (Schema27Find("G", ProcedureText, _
        LTrim(Str(ParameterCount))) = 0)
End Function

Private Function PutenvStackIntegerResult(ByVal ProcedureId As LongInt) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        LTrim(Str(ProcedureId)), "value")
    If TypeRow = 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema27Number(TypeRow, 6) <> 0 OrElse _
       Schema27Number(TypeRow, 9) <> 4 Then Return 0
    Return Schema20Choice(Schema27Value(TypeRow, 4), _
        "|long|integer|")
End Function

Private Function PutenvStackExactProcedure(ByRef Context As PutenvStackContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
        CallSlot, WorkLeft, FailureText)
    If Len(FailureText) > 0 OrElse AliasText <> "putenv" Then Return 0
    Dim As LongInt ProcedureId = Schema27Number( _
        Context.Calls.Nodes(CallSlot).RowIndex, 9)
    Return (PutenvStackFixedArity(ProcedureId, 1) AndAlso _
        PutenvStackIntegerResult(ProcedureId) AndAlso _
        SemanticCallFormal(ProcedureId, 0, "char"))
End Function

Private Function PutenvStackEffectivePointerFormal( _
    ByVal ProcedureId As LongInt, ByVal FormalId As LongInt, _
    ByRef ModeText As String) As Integer
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt Visits
    Do While ParameterIndex >= 0 AndAlso _
             ParameterIndex < ContractParameterCount
        Visits += 1
        If Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then Return 0
        With ContractParameters(ParameterIndex)
            If .SymbolId = FormalId Then
                ModeText = .ModeText
                Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
                    LTrim(Str(FormalId)), "value")
                Dim As LongInt DepthValue = Schema27Number(TypeRow, 6)
                If ModeText = "byref" Then DepthValue += 1
                Return (TypeRow > 0 AndAlso DepthValue = 1)
            End If
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    Return 0
End Function

Private Function PutenvStackIndexFormals(ByRef Context As PutenvStackContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.FormalProcedures(0 To UBound(ContractSymbols))
    ReDim Context.FormalOrdinals(0 To UBound(ContractSymbols))
    ReDim Context.FormalVariables(0 To UBound(ContractSymbols))
    ReDim Context.FormalModes(0 To UBound(ContractSymbols))
    ReDim Context.VariableFormals(0 To UBound(ContractSymbols))
    ReDim Context.BaseSummaries(0 To UBound(ContractSymbols))
    ReDim Context.ReachesPutenv(0 To UBound(ContractSymbols))
    ReDim Context.EdgeFrom(0 To PUTENV_STACK_EDGE_LIMIT)
    ReDim Context.EdgeTo(0 To PUTENV_STACK_EDGE_LIMIT)

    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        If SemanticValueSpendWork(WorkLeft, _
           "putenv formal index budget exceeded", FailureText) = 0 Then _
            Return 0
        If ContractSymbols(ProcedureId).ClassId <> _
           FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Continue For
        Dim As LongInt ParameterIndex = _
            ContractSymbols(ProcedureId).FirstParameter - 1
        Dim As LongInt Visits
        Do While ParameterIndex >= 0 AndAlso _
                 ParameterIndex < ContractParameterCount
            If SemanticValueSpendWork(WorkLeft, _
               "putenv formal traversal budget exceeded", FailureText) = 0 Then _
                Return 0
            Visits += 1
            If Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
                FailureText = "putenv formal list exceeds its traversal limit"
                Return 0
            End If
            With ContractParameters(ParameterIndex)
                Dim As LongInt FormalId = .SymbolId
                Dim As LongInt VariableId = .VariableId
                If FormalId < 1 OrElse FormalId > UBound(ContractSymbols) Then
                    FailureText = "putenv formal identity is out of range"
                    Return 0
                End If
                If Context.FormalProcedures(FormalId) <> 0 AndAlso _
                   (Context.FormalProcedures(FormalId) <> ProcedureId OrElse _
                    Context.FormalOrdinals(FormalId) <> .Ordinal + 1) Then
                    FailureText = "putenv formal ownership is ambiguous"
                    Return 0
                End If
                Context.FormalProcedures(FormalId) = ProcedureId
                Context.FormalOrdinals(FormalId) = .Ordinal + 1
                Context.FormalVariables(FormalId) = VariableId
                If VariableId > 0 Then
                    If VariableId > UBound(Context.VariableFormals) OrElse _
                       (Context.VariableFormals(VariableId) <> 0 AndAlso _
                        Context.VariableFormals(VariableId) <> FormalId) Then
                        FailureText = "putenv body formal identity is ambiguous"
                        Return 0
                    End If
                    Context.VariableFormals(VariableId) = FormalId
                End If
                Dim As String ModeText
                If VariableId > 0 AndAlso _
                   PutenvStackEffectivePointerFormal(ProcedureId, FormalId, _
                       ModeText) Then
                    Select Case ModeText
                    Case "byval": Context.FormalModes(FormalId) = 1
                    Case "byref", "bydesc": Context.FormalModes(FormalId) = 2
                    End Select
                End If
                ParameterIndex = .NextParameter - 1
            End With
        Loop
    Next ProcedureId
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Storage and pointer provenance
'' -------------------------------------------------------------------------

Private Function PutenvStackOwnedByProcedure(ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As Integer Depth
    Do While SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols)
        If SemanticValueSpendWork(WorkLeft, _
           "putenv owner-chain budget exceeded", FailureText) = 0 Then _
            Return 0
        If SymbolId = ProcedureId Then Return -1
        SymbolId = ContractSymbols(SymbolId).OwnerId
        Depth += 1
        If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            FailureText = "putenv owner chain exceeds its traversal limit"
            Return 0
        End If
    Loop
    Return 0
End Function

Private Function PutenvStackModuleStorage(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .OriginText <> "source" Then Return 0
        Dim As LongInt OwnerId = .OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(OwnerId)
            '' Top-level executable statements are represented by a generated
            '' procedure, but their source variables still have process
            '' lifetime. Treating that lowering frame as an ordinary call
            '' frame would report a stack escape that cannot occur.
            Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
                .NameText = "{MODLEVEL}" AndAlso _
                .OriginText = "compiler" AndAlso .StorageText = "shared")
        End With
    End With
End Function

Private Function PutenvStackTemporaryString(ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "compiler" OrElse .StorageText <> "local" OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) = 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then _
            Return 0
        Select Case .DataTypeId And &H1FF
        Case 4, 7, 17, 18, 26
            Return PutenvStackOwnedByProcedure(SymbolId, ProcedureId, _
                WorkLeft, FailureText)
        End Select
    End With
    Return 0
End Function

Private Sub PutenvStackSymbolStorageState(ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As PutenvStackContext, _
    ByRef KindValue As UByte, ByRef FormalId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    KindValue = PUTENV_STACK_VALUE_UNKNOWN: FormalId = 0
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Exit Sub
    Dim As LongInt BodyFormal = Context.VariableFormals(SymbolId)
    If BodyFormal > 0 AndAlso Context.FormalModes(BodyFormal) = 2 Then
        KindValue = PUTENV_STACK_VALUE_FORMAL: FormalId = BodyFormal
        Exit Sub
    End If
    With ContractSymbols(SymbolId)
        If PutenvStackModuleStorage(SymbolId) Then
            KindValue = PUTENV_STACK_VALUE_NONAUTOMATIC
            Exit Sub
        End If
        If .StorageText = "static" OrElse .StorageText = "shared" OrElse _
           .StorageText = "global" OrElse .StorageText = "external" OrElse _
           .StorageText = "constant" Then
            KindValue = PUTENV_STACK_VALUE_NONAUTOMATIC
            Exit Sub
        End If
        Dim As LongInt RejectedAttributes = _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
           .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
           (.Attributes And RejectedAttributes) = 0 AndAlso _
           PutenvStackOwnedByProcedure(SymbolId, ProcedureId, WorkLeft, _
               FailureText) Then
            KindValue = PUTENV_STACK_VALUE_AUTOMATIC
        End If
    End With
End Sub

Private Sub PutenvStackStorageState(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, CandidateSlots() As LongInt, _
    StateKinds() As UByte, StateFormals() As LongInt, _
    ByRef Context As PutenvStackContext, ByRef KindValue As UByte, _
    ByRef FormalId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0)
    KindValue = PUTENV_STACK_VALUE_UNKNOWN: FormalId = 0
    If SemanticValueSpendWork(WorkLeft, _
       "putenv storage traversal budget exceeded", FailureText) = 0 Then _
        Exit Sub
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse NodeId < 1 OrElse _
       NodeId > UBound(ContractNodes) Then
        FailureText = "putenv storage tree is invalid or too deep"
        Exit Sub
    End If
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            PutenvStackSymbolStorageState .SymbolId, ProcedureId, Context, _
                KindValue, FormalId, WorkLeft, FailureText
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, 19
            PutenvStackStorageState .LeftId, ProcedureId, CandidateSlots(), _
                StateKinds(), StateFormals(), Context, KindValue, FormalId, _
                WorkLeft, FailureText, Depth + 1
        Case 18
            PutenvStackStorageState .RightId, ProcedureId, CandidateSlots(), _
                StateKinds(), StateFormals(), Context, KindValue, FormalId, _
                WorkLeft, FailureText, Depth + 1
        Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
            PutenvStackExpressionState .LeftId, ProcedureId, CandidateSlots(), _
                StateKinds(), StateFormals(), Context, KindValue, FormalId, _
                WorkLeft, FailureText, Depth + 1
        Case FBLINT_SEMANTIC_NODE_CLASS_OFFSET
            If .SymbolId > 0 Then
                PutenvStackSymbolStorageState .SymbolId, ProcedureId, Context, _
                    KindValue, FormalId, WorkLeft, FailureText
            ElseIf .LeftId > 0 Then
                PutenvStackStorageState .LeftId, ProcedureId, CandidateSlots(), _
                    StateKinds(), StateFormals(), Context, KindValue, FormalId, _
                    WorkLeft, FailureText, Depth + 1
            End If
        Case 25
            PutenvStackStorageState .LeftId, ProcedureId, CandidateSlots(), _
                StateKinds(), StateFormals(), Context, KindValue, FormalId, _
                WorkLeft, FailureText, Depth + 1
        End Select
    End With
End Sub

Private Sub PutenvStackConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As PutenvStackContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, _
    ByRef ResultId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String)
    ConditionId = 0: TrueId = 0: FalseId = 0: ResultId = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.Heads) Then
        FailureText = "putenv conditional identity is out of range"
        Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "putenv conditional-edge budget exceeded", FailureText) = 0 Then _
            Exit Sub
        If EdgeRow > UBound(Context.NextEdges) Then
            FailureText = "putenv conditional edge is out of range"
            Exit Sub
        End If
        Select Case Schema27Value(EdgeRow, 4)
        Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        Case "result": ResultId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
End Sub

Sub PutenvStackExpressionState(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, CandidateSlots() As LongInt, _
    StateKinds() As UByte, StateFormals() As LongInt, _
    ByRef Context As PutenvStackContext, ByRef KindValue As UByte, _
    ByRef FormalId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer)
    KindValue = PUTENV_STACK_VALUE_UNKNOWN: FormalId = 0
    If SemanticValueSpendWork(WorkLeft, _
       "putenv expression budget exceeded", FailureText) = 0 Then Exit Sub
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse NodeId < 1 OrElse _
       NodeId > UBound(ContractNodes) Then
        FailureText = "putenv pointer expression is invalid or too deep"
        Exit Sub
    End If

    Dim As LongInt BorrowOwner = _
        StringStorageBorrowBase(NodeId, Context.StringOwners(), WorkLeft)
    If WorkLeft < 0 Then FailureText = "putenv string-owner budget exceeded": Exit Sub
    If BorrowOwner = -1 Then
        KindValue = PUTENV_STACK_VALUE_AUTOMATIC
        Exit Sub
    ElseIf BorrowOwner > 0 Then
        If PutenvStackOwnedByProcedure(BorrowOwner, ProcedureId, WorkLeft, _
           FailureText) Then
            KindValue = PUTENV_STACK_VALUE_AUTOMATIC
        End If
        Exit Sub
    End If

    Dim As LongInt AliasId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
    If WorkLeft < 0 Then FailureText = "putenv pointer-alias budget exceeded": Exit Sub
    If AliasId > 0 AndAlso AliasId <= UBound(CandidateSlots) Then
        Dim As LongInt CandidateSlot = CandidateSlots(AliasId)
        If CandidateSlot > 0 AndAlso CandidateSlot <= UBound(StateKinds) Then
            KindValue = StateKinds(CandidateSlot)
            FormalId = StateFormals(CandidateSlot)
            Exit Sub
        End If
    End If

    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
       PutenvStackTemporaryString(ContractNodes(NodeId).SymbolId, _
           ProcedureId, WorkLeft, FailureText) Then
        KindValue = PUTENV_STACK_VALUE_AUTOMATIC
        Exit Sub
    End If
    If Len(FailureText) > 0 Then Exit Sub

    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            PutenvStackStorageState .LeftId, ProcedureId, CandidateSlots(), _
                StateKinds(), StateFormals(), Context, KindValue, FormalId, _
                WorkLeft, FailureText, Depth + 1
        Case FBLINT_SEMANTIC_NODE_CLASS_OFFSET
            PutenvStackStorageState NodeId, ProcedureId, CandidateSlots(), _
                StateKinds(), StateFormals(), Context, KindValue, FormalId, _
                WorkLeft, FailureText, Depth + 1
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            If .LeftId > 0 AndAlso _
               (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then _
                PutenvStackExpressionState .LeftId, ProcedureId, _
                    CandidateSlots(), StateKinds(), StateFormals(), Context, _
                    KindValue, FormalId, WorkLeft, FailureText, Depth + 1
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If (.DataTypeId And &H1E0) <> 0 AndAlso _
               (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
                If .LeftId > 0 AndAlso _
                   (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then
                    PutenvStackExpressionState .LeftId, ProcedureId, _
                        CandidateSlots(), StateKinds(), StateFormals(), _
                        Context, KindValue, FormalId, WorkLeft, FailureText, _
                        Depth + 1
                ElseIf .OperatorText = "add" AndAlso .RightId > 0 AndAlso _
                       (ContractNodes(.RightId).DataTypeId And &H1E0) <> 0 Then
                    PutenvStackExpressionState .RightId, ProcedureId, _
                        CandidateSlots(), StateKinds(), StateFormals(), _
                        Context, KindValue, FormalId, WorkLeft, FailureText, _
                        Depth + 1
                End If
            End If
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
            PutenvStackExpressionState .RightId, ProcedureId, CandidateSlots(), _
                StateKinds(), StateFormals(), Context, KindValue, FormalId, _
                WorkLeft, FailureText, Depth + 1
        Case PUTENV_STACK_NODE_CLASS_SEQUENCE
            Dim As LongInt ResultId
            Select Case .ResultEdge
            Case "left": ResultId = .LeftId
            Case "right": ResultId = .RightId
            End Select
            If ResultId > 0 Then _
                PutenvStackExpressionState ResultId, ProcedureId, _
                    CandidateSlots(), StateKinds(), StateFormals(), Context, _
                    KindValue, FormalId, WorkLeft, FailureText, Depth + 1
        Case FBLINT_SEMANTIC_NODE_CLASS_IIF
            Dim As LongInt ConditionId, TrueId, FalseId, ResultId
            PutenvStackConditionalChildren NodeId, Context, ConditionId, _
                TrueId, FalseId, ResultId, WorkLeft, FailureText
            If Len(FailureText) = 0 AndAlso ResultId > 0 Then _
                PutenvStackExpressionState ResultId, ProcedureId, _
                    CandidateSlots(), StateKinds(), StateFormals(), Context, _
                    KindValue, FormalId, WorkLeft, FailureText, Depth + 1
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            If MemorySemanticCall(NodeId) = 1 Then _
                KindValue = PUTENV_STACK_VALUE_NONAUTOMATIC
        Case 16
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If MemorySizeInteger(NodeId, Magnitude, NegativeValue) AndAlso _
               Magnitude = 0 Then KindValue = PUTENV_STACK_VALUE_NONAUTOMATIC
        End Select
    End With
End Sub

'' -------------------------------------------------------------------------
'' Calls, summaries and verified sites
'' -------------------------------------------------------------------------

Private Function PutenvStackCallArgument(ByRef Context As PutenvStackContext, _
    ByVal CallSlot As LongInt, ByVal Ordinal As LongInt, _
    ByRef ValueNode As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef Available As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Available = 0: ValueNode = 0
    Dim As LongInt ArgumentSlot
    If SemanticCallSelectedArgument(Context.Calls, CallSlot, Ordinal, _
       ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt ArgumentNode = Schema27Number( _
        Context.Calls.Nodes(ArgumentSlot).RowIndex, 1)
    If Schema27Property(LTrim(Str(ArgumentNode)), _
       "default-argument") = "1" Then Return -1
    If SemanticCallArgumentInput(ArgumentNode, Fact) = 0 Then
        FailureText = "putenv original call argument is unavailable"
        Return 0
    End If
    Dim As LongInt ValueSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Context.Calls.NodeCount Then
        FailureText = "putenv selected argument value is unavailable"
        Return 0
    End If
    ValueNode = Schema27Number(Context.Calls.Nodes(ValueSlot).RowIndex, 1)
    If ValueNode < 1 OrElse ValueNode > UBound(ContractNodes) Then
        FailureText = "putenv selected argument identity is out of range"
        Return 0
    End If
    Available = -1
    Return -1
End Function

Private Function PutenvStackStageFinding( _
    ByRef Context As PutenvStackContext, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 OrElse _
       Len(Origin.Path) = 0 OrElse Origin.LineNumber < 1 OrElse _
       Origin.ColumnNumber < 1 Then
        FailureText = "putenv argument has no verified reporting origin"
        Return 0
    End If
    For Slot As LongInt = 0 To Context.FindingCount - 1
        If SemanticValueSpendWork(WorkLeft, _
           "putenv finding deduplication budget exceeded", FailureText) = 0 Then _
            Return 0
        With Context.Findings(Slot)
            If .Path = Origin.Path AndAlso _
               .LineNumber = Origin.LineNumber AndAlso _
               .ColumnNumber = Origin.ColumnNumber Then Return -1
        End With
    Next Slot
    If Context.FindingCount >= PUTENV_STACK_FINDING_LIMIT Then
        FailureText = "putenv finding limit exceeded"
        Return 0
    End If
    If Context.FindingCount > UBound(Context.Findings) Then
        If (UBound(Context.Findings) + 1) * 2 > _
           PUTENV_STACK_FINDING_LIMIT Then
            ReDim Preserve Context.Findings( _
                0 To PUTENV_STACK_FINDING_LIMIT - 1)
        Else
            ReDim Preserve Context.Findings( _
                0 To ((UBound(Context.Findings) + 1) * 2) - 1)
        End If
    End If
    With Context.Findings(Context.FindingCount)
        .Path = Origin.Path
        .LineNumber = Origin.LineNumber
        .ColumnNumber = Origin.ColumnNumber
        .Generated = Origin.Generated
    End With
    Context.FindingCount += 1
    Return -1
End Function

Private Function PutenvStackAddEdge(ByRef Context As PutenvStackContext, _
    ByVal FromFormal As LongInt, ByVal ToFormal As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticValueSpendWork(WorkLeft, _
       "putenv summary-edge budget exceeded", FailureText) = 0 Then Return 0
    If FromFormal < 1 OrElse FromFormal > UBound(Context.FormalModes) OrElse _
       ToFormal < 1 OrElse ToFormal > UBound(Context.FormalModes) OrElse _
       Context.FormalModes(FromFormal) = 0 OrElse _
       Context.FormalModes(ToFormal) = 0 Then
        FailureText = "putenv summary edge has an invalid formal"
        Return 0
    End If
    For EdgeIndex As LongInt = 1 To Context.EdgeCount
        If SemanticValueSpendWork(WorkLeft, _
           "putenv summary-edge deduplication budget exceeded", _
           FailureText) = 0 Then Return 0
        If Context.EdgeFrom(EdgeIndex) = FromFormal AndAlso _
           Context.EdgeTo(EdgeIndex) = ToFormal Then Return -1
    Next EdgeIndex
    If Context.EdgeCount >= PUTENV_STACK_EDGE_LIMIT Then
        FailureText = "putenv summary edge limit exceeded"
        Return 0
    End If
    Context.EdgeCount += 1
    Context.EdgeFrom(Context.EdgeCount) = FromFormal
    Context.EdgeTo(Context.EdgeCount) = ToFormal
    Return -1
End Function

Private Function PutenvStackProcessArgument( _
    ByRef Context As PutenvStackContext, ByVal CallSlot As LongInt, _
    ByVal Ordinal As LongInt, ByVal ProcedureId As LongInt, _
    ByVal CalleeFormal As LongInt, ByVal DirectPutenv As Integer, _
    CandidateSlots() As LongInt, StateKinds() As UByte, _
    StateFormals() As LongInt, ByVal CollectMode As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ValueNode
    Dim As SemanticExpressionFact Fact
    Dim As Integer Available
    If PutenvStackCallArgument(Context, CallSlot, Ordinal, ValueNode, _
       Fact, Available, WorkLeft, FailureText) = 0 Then Return 0
    If Available = 0 Then Return -1
    Dim As UByte KindValue
    Dim As LongInt FormalId
    PutenvStackExpressionState ValueNode, ProcedureId, CandidateSlots(), _
        StateKinds(), StateFormals(), Context, KindValue, FormalId, _
        WorkLeft, FailureText
    If Len(FailureText) > 0 Then Return 0
    If CollectMode = 1 Then
        If KindValue = PUTENV_STACK_VALUE_FORMAL AndAlso _
           FormalId > 0 AndAlso _
           Context.FormalProcedures(FormalId) = ProcedureId Then
            If DirectPutenv Then
                Context.BaseSummaries(FormalId) = 1
            ElseIf PutenvStackAddEdge(Context, FormalId, CalleeFormal, _
                    WorkLeft, FailureText) = 0 Then
                Return 0
            End If
        End If
    ElseIf CollectMode = 2 AndAlso _
           KindValue = PUTENV_STACK_VALUE_AUTOMATIC Then
        If PutenvStackStageFinding(Context, Fact, WorkLeft, FailureText) = 0 Then _
            Return 0
    End If
    Return -1
End Function

Private Function PutenvStackProcessCall(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, CandidateSlots() As LongInt, _
    StateKinds() As UByte, StateFormals() As LongInt, _
    ByRef Context As PutenvStackContext, ByVal CollectMode As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If NodeId < 1 OrElse NodeId > UBound(Context.CallSlots) Then Return -1
    Dim As LongInt CallSlot = Context.CallSlots(NodeId)
    If CallSlot = 0 Then Return -1
    If Context.Calls.Nodes(CallSlot).SourceAmbiguous Then
        FailureText = "selected putenv call has ambiguous source observations"
        Return 0
    End If
    If Context.ExactCalls(NodeId) Then
        Return PutenvStackProcessArgument(Context, CallSlot, 0, _
            ProcedureId, 0, -1, CandidateSlots(), StateKinds(), _
            StateFormals(), CollectMode, WorkLeft, FailureText)
    End If

    Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
    If Schema27Property(Schema27Value(CallRow, 1), _
       "call-kind") <> "direct" Then Return -1
    Dim As LongInt CalleeId = Schema27Number(CallRow, 9)
    If CalleeId < 1 OrElse CalleeId > UBound(ContractSymbols) OrElse _
       ContractSymbols(CalleeId).ClassId <> _
           FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       Len(ContractSymbols(CalleeId).BodySourcePath) = 0 Then Return -1
    Dim As LongInt ParameterIndex = _
        ContractSymbols(CalleeId).FirstParameter - 1
    Dim As LongInt Visits
    Do While ParameterIndex >= 0 AndAlso _
             ParameterIndex < ContractParameterCount
        If SemanticValueSpendWork(WorkLeft, _
           "putenv helper-argument budget exceeded", FailureText) = 0 Then _
            Return 0
        Visits += 1
        If Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            FailureText = "putenv helper formal list exceeds its limit"
            Return 0
        End If
        With ContractParameters(ParameterIndex)
            Dim As LongInt CalleeFormal = .SymbolId
            Dim As Integer Relevant = _
                (CalleeFormal > 0 AndAlso _
                 CalleeFormal <= UBound(Context.FormalModes) AndAlso _
                 Context.FormalModes(CalleeFormal) <> 0)
            If CollectMode = 2 AndAlso Relevant Then _
                Relevant = (Context.ReachesPutenv(CalleeFormal) <> 0)
            If Relevant Then
                If PutenvStackProcessArgument(Context, CallSlot, .Ordinal, _
                   ProcedureId, CalleeFormal, 0, CandidateSlots(), _
                   StateKinds(), StateFormals(), CollectMode, WorkLeft, _
                   FailureText) = 0 Then Return 0
            End If
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    Return -1
End Function

Private Function PutenvStackArgumentVariable( _
    ByRef Context As PutenvStackContext, ByVal ArgumentSlot As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If ArgumentSlot < 1 OrElse ArgumentSlot > Context.Calls.NodeCount Then _
        Return 0
    Dim As LongInt ArgumentNode = Schema27Number( _
        Context.Calls.Nodes(ArgumentSlot).RowIndex, 1)
    Dim As LongInt ValueSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Context.Calls.NodeCount Then Return 0
    Dim As LongInt ValueNode = Schema27Number( _
        Context.Calls.Nodes(ValueSlot).RowIndex, 1)
    ValueNode = MemorySemanticUnwrap(ValueNode, WorkLeft)
    If ValueNode > 0 AndAlso _
       ContractNodes(ValueNode).ClassId = _
           FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
        ValueNode = ContractNodes(ValueNode).LeftId
    Return PointerLifetimeAliasVariable(ValueNode, WorkLeft)
End Function

Private Function PutenvStackArgumentMayWrite( _
    ByVal ArgumentNode As LongInt, ByVal CallNode As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If ArgumentNode < 1 OrElse ArgumentNode > UBound(ContractNodes) OrElse _
       CallNode < 1 OrElse CallNode > UBound(ContractNodes) Then Return 0
    Dim As LongInt ProcedureId = ContractNodes(CallNode).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt FormalId = ContractNodes(ArgumentNode).SymbolId
    Dim As LongInt ParameterIndex = _
        ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt Visits
    Do While ParameterIndex >= 0 AndAlso _
             ParameterIndex < ContractParameterCount
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse _
           Visits > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            WorkLeft = -1
            Return 0
        End If
        With ContractParameters(ParameterIndex)
            If .SymbolId = FormalId Then _
                Return (.ModeText = "byref" OrElse .ModeText = "bydesc")
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    Return 0
End Function

Private Sub PutenvStackInvalidateCall(ByVal NodeId As LongInt, _
    CandidateSlots() As LongInt, StateKinds() As UByte, _
    StateFormals() As LongInt, ByRef Context As PutenvStackContext, _
    ByRef WorkLeft As LongInt)
    If NodeId < 1 OrElse NodeId > UBound(Context.CallSlots) Then Exit Sub
    Dim As LongInt CallSlot = Context.CallSlots(NodeId)
    If CallSlot = 0 Then Exit Sub
    Dim As LongInt ArgumentSlot = Context.Calls.Nodes(CallSlot).RightSlot
    Do While ArgumentSlot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt ArgumentNode = Schema27Number( _
            Context.Calls.Nodes(ArgumentSlot).RowIndex, 1)
        If PutenvStackArgumentMayWrite(ArgumentNode, NodeId, WorkLeft) = 0 Then
            ArgumentSlot = Context.Calls.Nodes(ArgumentSlot).RightSlot
            Continue Do
        End If
        Dim As LongInt SymbolId = PutenvStackArgumentVariable( _
            Context, ArgumentSlot, WorkLeft)
        If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
            Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
            If CandidateSlot > 0 Then
                StateKinds(CandidateSlot) = PUTENV_STACK_VALUE_UNKNOWN
                StateFormals(CandidateSlot) = 0
            End If
        End If
        ArgumentSlot = Context.Calls.Nodes(ArgumentSlot).RightSlot
    Loop
End Sub

'' -------------------------------------------------------------------------
'' Path-sensitive transfer and graph propagation
'' -------------------------------------------------------------------------

Private Sub PutenvStackCopyState(SourceKinds() As UByte, _
    SourceFormals() As LongInt, TargetKinds() As UByte, _
    TargetFormals() As LongInt, ByVal CandidateCount As LongInt, _
    ByRef WorkLeft As LongInt)
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        TargetKinds(CandidateSlot) = SourceKinds(CandidateSlot)
        TargetFormals(CandidateSlot) = SourceFormals(CandidateSlot)
    Next CandidateSlot
End Sub

Private Sub PutenvStackJoinValue(ByVal SourceKind As UByte, _
    ByVal SourceFormal As LongInt, ByRef TargetKind As UByte, _
    ByRef TargetFormal As LongInt, ByRef Changed As Integer)
    If SourceKind = 0 Then Exit Sub
    If TargetKind = 0 Then
        TargetKind = SourceKind: TargetFormal = SourceFormal: Changed = -1
        Exit Sub
    End If
    Dim As UByte JoinedKind = TargetKind Or SourceKind
    Dim As LongInt JoinedFormal = TargetFormal
    If (SourceKind And PUTENV_STACK_VALUE_FORMAL) Then
        If (TargetKind And PUTENV_STACK_VALUE_FORMAL) = 0 Then
            JoinedFormal = SourceFormal
        ElseIf TargetFormal = 0 OrElse SourceFormal = 0 OrElse _
               TargetFormal <> SourceFormal Then
            JoinedFormal = 0
        End If
    End If
    If JoinedKind <> TargetKind OrElse JoinedFormal <> TargetFormal Then
        TargetKind = JoinedKind: TargetFormal = JoinedFormal: Changed = -1
    End If
End Sub

Sub PutenvStackEvaluate(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, CandidateSlots() As LongInt, _
    ByVal CandidateCount As LongInt, StateKinds() As UByte, _
    StateFormals() As LongInt, ByRef Context As PutenvStackContext, _
    ByVal CollectMode As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer)
    If SemanticValueSpendWork(WorkLeft, _
       "putenv evaluation budget exceeded", FailureText) = 0 Then Exit Sub
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse NodeId < 1 OrElse _
       NodeId > UBound(ContractNodes) Then
        FailureText = "putenv evaluation tree is invalid or too deep"
        Exit Sub
    End If
    If ContractNodes(NodeId).ClassId = _
       FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId, ResultId
        PutenvStackConditionalChildren NodeId, Context, ConditionId, TrueId, _
            FalseId, ResultId, WorkLeft, FailureText
        If Len(FailureText) > 0 Then Exit Sub
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then
            FailureText = "putenv conditional evaluation is incomplete"
            Exit Sub
        End If
        PutenvStackEvaluate ConditionId, ProcedureId, CandidateSlots(), _
            CandidateCount, StateKinds(), StateFormals(), Context, _
            CollectMode, WorkLeft, FailureText, Depth + 1
        If Len(FailureText) > 0 Then Exit Sub
        Dim As UByte TrueKinds(), FalseKinds()
        Dim As LongInt TrueFormals(), FalseFormals()
        ReDim TrueKinds(0 To CandidateCount)
        ReDim FalseKinds(0 To CandidateCount)
        ReDim TrueFormals(0 To CandidateCount)
        ReDim FalseFormals(0 To CandidateCount)
        PutenvStackCopyState StateKinds(), StateFormals(), TrueKinds(), _
            TrueFormals(), CandidateCount, WorkLeft
        PutenvStackCopyState StateKinds(), StateFormals(), FalseKinds(), _
            FalseFormals(), CandidateCount, WorkLeft
        If WorkLeft < 0 Then FailureText = "putenv state-copy budget exceeded": Exit Sub
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue, ArmMask = 3
        If MemorySizeInteger(ConditionId, Magnitude, NegativeValue) Then _
            ArmMask = IIf(Magnitude = 0, 2, 1)
        If ArmMask And 1 Then _
            PutenvStackEvaluate TrueId, ProcedureId, CandidateSlots(), _
                CandidateCount, TrueKinds(), TrueFormals(), Context, _
                CollectMode, WorkLeft, FailureText, Depth + 1
        If Len(FailureText) > 0 Then Exit Sub
        If ArmMask And 2 Then _
            PutenvStackEvaluate FalseId, ProcedureId, CandidateSlots(), _
                CandidateCount, FalseKinds(), FalseFormals(), Context, _
                CollectMode, WorkLeft, FailureText, Depth + 1
        If Len(FailureText) > 0 Then Exit Sub
        For CandidateSlot As LongInt = 1 To CandidateCount
            If SemanticValueSpendWork(WorkLeft, _
               "putenv state-join budget exceeded", FailureText) = 0 Then _
                Exit Sub
            If ArmMask = 1 Then
                StateKinds(CandidateSlot) = TrueKinds(CandidateSlot)
                StateFormals(CandidateSlot) = TrueFormals(CandidateSlot)
            ElseIf ArmMask = 2 Then
                StateKinds(CandidateSlot) = FalseKinds(CandidateSlot)
                StateFormals(CandidateSlot) = FalseFormals(CandidateSlot)
            Else
                StateKinds(CandidateSlot) = 0
                StateFormals(CandidateSlot) = 0
                Dim As Integer Changed
                PutenvStackJoinValue TrueKinds(CandidateSlot), _
                    TrueFormals(CandidateSlot), StateKinds(CandidateSlot), _
                    StateFormals(CandidateSlot), Changed
                PutenvStackJoinValue FalseKinds(CandidateSlot), _
                    FalseFormals(CandidateSlot), StateKinds(CandidateSlot), _
                    StateFormals(CandidateSlot), Changed
            End If
        Next CandidateSlot
        Exit Sub
    End If

    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "putenv evaluation-edge budget exceeded", FailureText) = 0 Then _
            Exit Sub
        If EdgeRow > UBound(Context.NextEdges) Then
            FailureText = "putenv evaluation edge is out of range"
            Exit Sub
        End If
        PutenvStackEvaluate Schema27Number(EdgeRow, 2), ProcedureId, _
            CandidateSlots(), CandidateCount, StateKinds(), StateFormals(), _
            Context, CollectMode, WorkLeft, FailureText, Depth + 1
        If Len(FailureText) > 0 Then Exit Sub
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop

    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt SymbolId = _
                PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
                Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
                If CandidateSlot > 0 Then
                    PutenvStackExpressionState .RightId, ProcedureId, _
                        CandidateSlots(), StateKinds(), StateFormals(), _
                        Context, StateKinds(CandidateSlot), _
                        StateFormals(CandidateSlot), WorkLeft, FailureText
                End If
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            If CollectMode > 0 AndAlso _
               PutenvStackProcessCall(NodeId, ProcedureId, CandidateSlots(), _
                   StateKinds(), StateFormals(), Context, CollectMode, _
                   WorkLeft, FailureText) = 0 Then Exit Sub
            PutenvStackInvalidateCall NodeId, CandidateSlots(), StateKinds(), _
                StateFormals(), Context, WorkLeft
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If DestinationId > 0 AndAlso _
               ContractNodes(DestinationId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                Dim As LongInt SymbolId = PointerLifetimeAliasVariable( _
                    ContractNodes(DestinationId).LeftId, WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
                    Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
                    If CandidateSlot > 0 Then
                        StateKinds(CandidateSlot) = PUTENV_STACK_VALUE_UNKNOWN
                        StateFormals(CandidateSlot) = 0
                    End If
                End If
            End If
        End If
    End With
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "putenv evaluation budget exceeded"
End Sub

Private Function PutenvStackIndexCandidates( _
    ByRef Context As PutenvStackContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.CandidatePhases(0 To UBound(ContractSymbols))
    ReDim Context.CandidateUnstable(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "putenv candidate budget exceeded", FailureText) = 0 Then Return 0
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = _
            PointerLifetimeAliasVariable(NodeId, WorkLeft)
        If WorkLeft < 0 Then FailureText = "putenv candidate budget exceeded": Return 0
        If SymbolId = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then _
            Continue For
        If Context.CandidatePhases(SymbolId) = 0 Then
            Context.CandidatePhases(SymbolId) = PhaseRow
        ElseIf Context.CandidatePhases(SymbolId) <> PhaseRow Then
            Context.CandidateUnstable(SymbolId) = 1
        End If
    Next NodeId
    Return -1
End Function

Private Function PutenvStackAnalyzePhase(ByVal PhaseRow As LongInt, _
    ByVal CollectMode As Integer, ByRef Context As PutenvStackContext, _
    ByVal BlockCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       PhaseRow > UBound(Context.UnknownPhases) Then
        FailureText = "putenv procedure phase is out of range"
        Return 0
    End If
    If Context.UnknownPhases(PhaseRow) Then Return -1
    Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
        FailureText = "putenv procedure phase has no valid owner"
        Return 0
    End If

    Dim As LongInt CandidateSlots()
    ReDim CandidateSlots(0 To UBound(Context.CandidatePhases))
    Dim As LongInt CandidateCount
    For SymbolId As LongInt = 1 To UBound(Context.CandidatePhases)
        If SemanticValueSpendWork(WorkLeft, _
           "putenv phase-candidate budget exceeded", FailureText) = 0 Then _
            Return 0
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
        If SemanticValueSpendWork(WorkLeft, _
           "putenv phase-block budget exceeded", FailureText) = 0 Then _
            Return 0
        If Slot > BlockCount Then
            FailureText = "putenv phase block is out of range"
            Return 0
        End If
        PhaseBlockCount += 1
        BlockLocal(Slot) = PhaseBlockCount
        Slot = Context.NextBlocks(Slot)
    Loop
    If PhaseBlockCount = 0 Then Return -1
    Dim As LongInt Stride = CandidateCount + 1
    If Stride > PUTENV_STACK_STATE_CELL_LIMIT \ (PhaseBlockCount + 1) Then
        FailureText = "putenv phase exceeds its state memory limit"
        Return 0
    End If
    Dim As LongInt CellCount = Stride * (PhaseBlockCount + 1)
    Dim As UByte IncomingKinds(), StateKinds(), Seen(), Queued()
    Dim As LongInt IncomingFormals(), StateFormals(), Queue()
    ReDim IncomingKinds(0 To CellCount - 1)
    ReDim IncomingFormals(0 To CellCount - 1)
    ReDim StateKinds(0 To CandidateCount)
    ReDim StateFormals(0 To CandidateCount)
    ReDim Seen(0 To BlockCount)
    ReDim Queued(0 To BlockCount)
    ReDim Queue(0 To PhaseBlockCount)

    Dim As LongInt EntryRow = Schema27Alias(Schema27Key( _
        "block-ordinal", Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > BlockCount OrElse _
       BlockLocal(EntrySlot) = 0 Then
        FailureText = "putenv procedure entry block is incomplete"
        Return 0
    End If
    If Context.Reachable(EntrySlot) = 0 Then Return -1
    Dim As LongInt EntryBase = BlockLocal(EntrySlot) * Stride
    For SymbolId As LongInt = 1 To UBound(CandidateSlots)
        Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
        If CandidateSlot = 0 Then Continue For
        If SemanticValueSpendWork(WorkLeft, _
           "putenv entry-state budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt FormalId = Context.VariableFormals(SymbolId)
        If FormalId > 0 AndAlso Context.FormalModes(FormalId) <> 0 Then
            IncomingKinds(EntryBase + CandidateSlot) = _
                PUTENV_STACK_VALUE_FORMAL
            IncomingFormals(EntryBase + CandidateSlot) = FormalId
        Else
            IncomingKinds(EntryBase + CandidateSlot) = _
                PUTENV_STACK_VALUE_UNKNOWN
        End If
    Next SymbolId

    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Queue(0) = EntrySlot: Queued(EntrySlot) = 1: Seen(EntrySlot) = 1
    Do While QueueCount > 0
        Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (PhaseBlockCount + 1)
        QueueCount -= 1: Queued(Slot) = 0
        Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
        For CandidateSlot As LongInt = 1 To CandidateCount
            If SemanticValueSpendWork(WorkLeft, _
               "putenv state-load budget exceeded", FailureText) = 0 Then _
                Return 0
            StateKinds(CandidateSlot) = _
                IncomingKinds(IncomingBase + CandidateSlot)
            StateFormals(CandidateSlot) = _
                IncomingFormals(IncomingBase + CandidateSlot)
        Next CandidateSlot
        Dim As LongInt NodeId = _
            Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        PutenvStackEvaluate NodeId, ProcedureId, CandidateSlots(), _
            CandidateCount, StateKinds(), StateFormals(), Context, 0, _
            WorkLeft, FailureText
        If Len(FailureText) > 0 Then Return 0
        If Context.Blocks(Slot).Terminates Then Continue Do
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            If SemanticValueSpendWork(WorkLeft, _
               "putenv control-edge budget exceeded", FailureText) = 0 Then _
                Return 0
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso TargetSlot <= BlockCount AndAlso _
               Context.Blocks(TargetSlot).PhaseRow = PhaseRow AndAlso _
               Context.Reachable(TargetSlot) <> 0 Then
                If BlockLocal(TargetSlot) = 0 Then
                    FailureText = "putenv successor block is incomplete"
                    Return 0
                End If
                Dim As LongInt TargetBase = BlockLocal(TargetSlot) * Stride
                Dim As Integer Changed = (Seen(TargetSlot) = 0)
                For CandidateSlot As LongInt = 1 To CandidateCount
                    If SemanticValueSpendWork(WorkLeft, _
                       "putenv state-propagation budget exceeded", _
                       FailureText) = 0 Then Return 0
                    PutenvStackJoinValue StateKinds(CandidateSlot), _
                        StateFormals(CandidateSlot), _
                        IncomingKinds(TargetBase + CandidateSlot), _
                        IncomingFormals(TargetBase + CandidateSlot), Changed
                Next CandidateSlot
                Seen(TargetSlot) = 1
                If Changed AndAlso Queued(TargetSlot) = 0 Then
                    If QueueCount >= PhaseBlockCount Then
                        FailureText = "putenv work queue overflow"
                        Return 0
                    End If
                    Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod (PhaseBlockCount + 1)
                    QueueCount += 1: Queued(TargetSlot) = 1
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop

    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        If SemanticValueSpendWork(WorkLeft, _
           "putenv collection budget exceeded", FailureText) = 0 Then Return 0
        If Seen(Slot) Then
            Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
            For CandidateSlot As LongInt = 1 To CandidateCount
                StateKinds(CandidateSlot) = _
                    IncomingKinds(IncomingBase + CandidateSlot)
                StateFormals(CandidateSlot) = _
                    IncomingFormals(IncomingBase + CandidateSlot)
            Next CandidateSlot
            Dim As LongInt NodeId = _
                Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            PutenvStackEvaluate NodeId, ProcedureId, CandidateSlots(), _
                CandidateCount, StateKinds(), StateFormals(), Context, _
                CollectMode, WorkLeft, FailureText
            If Len(FailureText) > 0 Then Return 0
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    Return -1
End Function

Private Function PutenvStackCloseSummaries( _
    ByRef Context As PutenvStackContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt Heads(), NextEdges(), Queue()
    Dim As UByte Queued()
    ReDim Heads(0 To UBound(Context.FormalModes))
    ReDim NextEdges(0 To Context.EdgeCount)
    ReDim Queue(0 To UBound(Context.FormalModes))
    ReDim Queued(0 To UBound(Context.FormalModes))
    For EdgeIndex As LongInt = 1 To Context.EdgeCount
        If SemanticValueSpendWork(WorkLeft, _
           "putenv summary-index budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt ToFormal = Context.EdgeTo(EdgeIndex)
        NextEdges(EdgeIndex) = Heads(ToFormal)
        Heads(ToFormal) = EdgeIndex
    Next EdgeIndex
    Dim As LongInt ReadIndex, WriteIndex, QueueCount
    For FormalId As LongInt = 1 To UBound(Context.FormalModes)
        If Context.BaseSummaries(FormalId) Then
            Context.ReachesPutenv(FormalId) = 1
            Queue(WriteIndex) = FormalId
            WriteIndex = (WriteIndex + 1) Mod (UBound(Queue) + 1)
            QueueCount += 1: Queued(FormalId) = 1
        End If
    Next FormalId
    Do While QueueCount > 0
        Dim As LongInt ToFormal = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Queue) + 1)
        QueueCount -= 1: Queued(ToFormal) = 0
        Dim As LongInt EdgeIndex = Heads(ToFormal)
        Do While EdgeIndex > 0
            If SemanticValueSpendWork(WorkLeft, _
               "putenv summary-closure budget exceeded", FailureText) = 0 Then _
                Return 0
            Dim As LongInt FromFormal = Context.EdgeFrom(EdgeIndex)
            If Context.ReachesPutenv(FromFormal) = 0 Then
                Context.ReachesPutenv(FromFormal) = 1
                If QueueCount >= UBound(Queue) + 1 Then
                    FailureText = "putenv summary work queue overflow"
                    Return 0
                End If
                Queue(WriteIndex) = FromFormal
                WriteIndex = (WriteIndex + 1) Mod (UBound(Queue) + 1)
                QueueCount += 1: Queued(FromFormal) = 1
            End If
            EdgeIndex = NextEdges(EdgeIndex)
        Loop
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Product entry point
'' -------------------------------------------------------------------------

Private Function PutenvStackCapabilitiesAvailable( _
    ByRef FailureText As String) As Integer
    Dim As String Required(0 To 8) = { _
        "typed-source-expressions", "lowered-ast", _
        "selected-call-argument-inputs", "procedure-linkage", _
        "parsed-pointer-addresses", "parsed-expression-origins", _
        "bound-expression-symbols", "unevaluated-query-inputs", _
        "source-assignment-targets"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        For CapabilityIndex As LongInt = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", ModuleText, _
               Required(CapabilityIndex)), 3) <> "available" Then
                FailureText = "putenv stack analysis requires " + _
                    Required(CapabilityIndex)
                Return 0
            End If
        Next CapabilityIndex
    Next ModuleOrdinal
    Return -1
End Function

Private Function PutenvStackIndexCalls(ByRef Context As PutenvStackContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then _
        Return 0
    ReDim Context.CallSlots(0 To UBound(ContractNodes))
    ReDim Context.ExactCalls(0 To UBound(ContractNodes))
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "putenv call-index budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> _
           FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt NodeId = Schema27Number(CallRow, 1)
        If NodeId < 1 OrElse NodeId > UBound(Context.CallSlots) OrElse _
           Context.CallSlots(NodeId) <> 0 Then
            FailureText = "putenv call identity is invalid or duplicated"
            Return 0
        End If
        Context.CallSlots(NodeId) = CallSlot
        If PutenvStackExactProcedure(Context, CallSlot, WorkLeft, _
           FailureText) Then
            Context.ExactCalls(NodeId) = 1
            Context.ExactCallCount += 1
            If Context.ExactCallCount > PUTENV_STACK_CALL_LIMIT Then
                FailureText = "putenv call limit exceeded"
                Return 0
            End If
        ElseIf Len(FailureText) > 0 Then
            Return 0
        End If
    Next CallSlot
    Return -1
End Function

Private Function PutenvStackBuildFlow(ByRef Context As PutenvStackContext, _
    ByRef BlockCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, _
       FailureText) = 0 Then Return 0
    WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
    If WorkLeft < 0 Then FailureText = "putenv control-flow budget exceeded": Return 0
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If WorkLeft < 0 OrElse ApplyCompilerNoReturnCalls(Context.Blocks(), _
       BlockCount, Context.Reachable(), Context.UnknownPhases(), _
       NoReturnProcedures(), WorkLeft) = 0 Then
        FailureText = "putenv reachability is incomplete"
        Return 0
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
        FailureText = "putenv evaluation order is incomplete"
        Return 0
    End If
    Return -1
End Function

Private Function PutenvStackAnalyzeAllPhases(ByVal CollectMode As Integer, _
    ByRef Context As PutenvStackContext, ByVal BlockCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "putenv phase inventory budget exceeded", FailureText) = 0 Then _
            Return 0
        If Schema27Value(PhaseRow, 3) = "pre-load" AndAlso _
           Schema27Number(PhaseRow, 4) = 1 AndAlso _
           Context.FirstBlocks(PhaseRow) > 0 Then
            If PutenvStackAnalyzePhase(PhaseRow, CollectMode, Context, _
               BlockCount, WorkLeft, FailureText) = 0 Then Return 0
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    Return -1
End Function

Sub RunPutenvStackChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-PTR-043", "ptr") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    Dim As String FailureText
    If PutenvStackCapabilitiesAvailable(FailureText) = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + _
                " for " + RootPath
        Exit Sub
    End If
    Dim As PutenvStackContext Context
    Dim As LongInt WorkLeft = PUTENV_STACK_WORK_LIMIT
    If PutenvStackIndexCalls(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    TraceLog "putenv exact calls=" + LTrim(Str(Context.ExactCallCount))
    If Context.ExactCallCount = 0 Then Exit Sub
    If PutenvStackIndexFormals(Context, WorkLeft, FailureText) = 0 OrElse _
       PutenvStackIndexCandidates(Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "putenv declaration index is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    Dim As UByte Unevaluated()
    StringStorageBorrowIndex Context.StringOwners(), Unevaluated(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: putenv string-storage index budget exceeded for " + _
            RootPath
        Exit Sub
    End If
    Dim As LongInt BlockCount
    If PutenvStackBuildFlow(Context, BlockCount, WorkLeft, FailureText) = 0 OrElse _
       PutenvStackAnalyzeAllPhases(1, Context, BlockCount, WorkLeft, _
           FailureText) = 0 OrElse _
       PutenvStackCloseSummaries(Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "putenv summary analysis is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    ReDim Context.Findings(0 To 31)
    If PutenvStackAnalyzeAllPhases(2, Context, BlockCount, WorkLeft, _
       FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "putenv diagnostic analysis is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If

    Dim As String MessageText = _
        "putenv retains this pointer after the call, but compiler control flow proves that it refers to automatic or temporary storage whose lifetime is too short; use storage that remains valid for every later environment access."
    For Slot As LongInt = 0 To Context.FindingCount - 1
        With Context.Findings(Slot)
            Dim As String FindingMessage = MessageText
            If .Generated Then FindingMessage = _
                "Macro expansion at this invocation: " + FindingMessage
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                "FBL-PTR-043", FindingMessage, "ptr"
        End With
    Next Slot
End Sub

#EndIf
'' end of fb_linter_putenv_stack_rules.bi
