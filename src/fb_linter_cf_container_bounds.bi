''
'' Project: fb-linter Core Foundation container bounds
'' File: fb_linter_cf_container_bounds.bi
'' Purpose: Diagnose proved out-of-range CFArrayGetValueAtIndex calls.
'' Responsibilities: Exact Darwin API identity, local aliases, count flow,
'' branch refinement, immutable escapes and atomic physical reporting.
'' This file intentionally does NOT infer mutable collection contents,
'' interprocedural effects, heap aliases or facts missing from the compiler.
''

#Ifndef FB_LINTER_CF_CONTAINER_BOUNDS_BI
#Define FB_LINTER_CF_CONTAINER_BOUNDS_BI

#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"
#Include Once "fb_linter_pointer_flow_rules.bi"

Const CF_BOUNDS_RULE As String = "FBL-API-048"
Const CF_BOUNDS_CATEGORY As String = "api"

Const CF_BOUNDS_CALL_CREATE As UByte = 1
Const CF_BOUNDS_CALL_COUNT As UByte = 2
Const CF_BOUNDS_CALL_VALUE As UByte = 3
Const CF_BOUNDS_CALL_EXTERNAL As UByte = 4

Const CF_BOUNDS_SYMBOL_LIMIT As LongInt = 63
Const CF_BOUNDS_PATH_LIMIT As LongInt = 96
Const CF_BOUNDS_CELL_LIMIT As LongInt = 262144
Const CF_BOUNDS_FINDING_LIMIT As LongInt = 4096
Const CF_BOUNDS_WORK_LIMIT As LongInt = 48 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
Const CF_BOUNDS_DATA_CONST As LongInt = &H400

Type CFBoundsState
    ArrayAliases As ULongInt
    SizeEquals As ULongInt
    NegativeValues As ULongInt
    HighValues As ULongInt
    SizeConstant As LongInt
    HasSizeConstant As UByte
End Type

Type CFBoundsCell
    Value As CFBoundsState
    BlockSlot As LongInt
    NextInBlock As LongInt
End Type

Type CFBoundsContext
    Calls As SemanticCallIndex
    Flow As SemanticFlowIndex
    CallKinds(Any) As UByte
    CallSlots(Any) As LongInt
    PointerSymbols(0 To CF_BOUNDS_SYMBOL_LIMIT - 1) As LongInt
    ScalarSymbols(0 To CF_BOUNDS_SYMBOL_LIMIT - 1) As LongInt
    Heads(Any) As LongInt
    Cells(Any) As CFBoundsCell
    Queue(Any) As LongInt
    Findings(Any) As UByte
    PointerCount As LongInt
    ScalarCount As LongInt
    CellCount As LongInt
    QueueRead As LongInt
    QueueWrite As LongInt
End Type

'' -------------------------------------------------------------------------
'' Exact Darwin C API contracts
'' -------------------------------------------------------------------------

Private Function CFBoundsDarwinModel() As Integer
    If Schema27Count("M") < 1 Then Return 0
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
        If TargetRow = 0 OrElse Left(LCase(Schema27Value(TargetRow, 2)), 6) <> _
           "darwin" Then Return 0
    Next ModuleOrdinal
    Return -1
End Function

Private Function CFBoundsFormal(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As LongInt

    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter
    Do While Slot > 0
        If Slot - 1 > UBound(ContractParameters) Then Return 0
        With ContractParameters(Slot - 1)
            If .Ordinal = Ordinal AndAlso .ModeText = "byval" Then Return .SymbolId
            Slot = .NextParameter
        End With
    Loop
    Return 0
End Function

Private Function CFBoundsPointerType(ByVal SymbolId As LongInt, _
    ByRef SubtypeId As LongInt, ByRef DataConst As Integer) As Integer

    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If (.DataTypeId And &H1E0) <> &H20 OrElse .SubTypeId < 1 Then Return 0
        SubtypeId = .SubTypeId
        DataConst = ((.DataTypeId And CF_BOUNDS_DATA_CONST) <> 0)
    End With
    Return -1
End Function

Private Function CFBoundsIntegerType(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If (.DataTypeId And &H1E0) <> 0 OrElse .SubTypeId <> 0 Then Return 0
        Select Case .DataTypeId And 31
        Case 2, 3, 5, 6, 8 To 14: Return -1
        End Select
    End With
    Return 0
End Function

Private Function CFBoundsExternalPrototype(ByVal ProcedureId As LongInt, _
    ByVal ExpectedCount As LongInt) As Integer

    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
            .OriginText = "source" AndAlso .CallingConvention = "cdecl" AndAlso _
            .ExplicitCount = ExpectedCount AndAlso .BodyStartLine = 0 AndAlso _
            .ProcedurePrototypeRowId > 0)
    End With
End Function

Private Function CFBoundsClassifyCall(ByRef Context As CFBoundsContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As UByte

    Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
        CallSlot, WorkLeft, FailureText, -1)
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Return 0
    If Len(AliasText) = 0 Then Return CF_BOUNDS_CALL_EXTERNAL
    Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Dim As LongInt SubtypeId, OtherSubtype
    Dim As Integer DataConst, OtherConst
    Select Case AliasText
    Case "CFArrayCreate"
        If CFBoundsExternalPrototype(ProcedureId, 4) = 0 OrElse _
           ContractSymbols(ProcedureId).ProcedureKind <> "function" OrElse _
           CFBoundsPointerType(ProcedureId, SubtypeId, DataConst) = 0 OrElse _
           DataConst = 0 OrElse CFBoundsIntegerType(CFBoundsFormal(ProcedureId, 2)) = 0 Then Return 0
        Return CF_BOUNDS_CALL_CREATE
    Case "CFArrayGetCount"
        If CFBoundsExternalPrototype(ProcedureId, 1) = 0 OrElse _
           ContractSymbols(ProcedureId).ProcedureKind <> "function" OrElse _
           CFBoundsIntegerType(ProcedureId) = 0 OrElse _
           CFBoundsPointerType(CFBoundsFormal(ProcedureId, 0), SubtypeId, DataConst) = 0 OrElse _
           DataConst = 0 Then Return 0
        Return CF_BOUNDS_CALL_COUNT
    Case "CFArrayGetValueAtIndex"
        If CFBoundsExternalPrototype(ProcedureId, 2) = 0 OrElse _
           ContractSymbols(ProcedureId).ProcedureKind <> "function" OrElse _
           (ContractSymbols(ProcedureId).DataTypeId And &H1E0) <> &H20 OrElse _
           CFBoundsPointerType(CFBoundsFormal(ProcedureId, 0), SubtypeId, DataConst) = 0 OrElse _
           DataConst = 0 OrElse CFBoundsIntegerType(CFBoundsFormal(ProcedureId, 1)) = 0 Then Return 0
        Return CF_BOUNDS_CALL_VALUE
    End Select
    Return CF_BOUNDS_CALL_EXTERNAL
End Function

Private Function CFBoundsIndexCalls(ByRef Context As CFBoundsContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ReDim Context.CallKinds(0 To UBound(ContractNodes))
    ReDim Context.CallSlots(0 To UBound(ContractNodes))
    ReDim Context.Findings(0 To UBound(ContractNodes))
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "CFArray call index budget exceeded": Return 0
        Dim As LongInt CallId = Schema27Number(Context.Calls.Nodes(CallSlot).RowIndex, 1)
        If CallId < 1 OrElse CallId > UBound(ContractNodes) Then
            FailureText = "CFArray call identity is out of range": Return 0
        End If
        Context.CallSlots(CallId) = CallSlot
        Context.CallKinds(CallId) = CFBoundsClassifyCall(Context, _
            CallSlot, WorkLeft, FailureText)
        If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Return 0
    Next CallSlot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Local storage identities and selected call arguments
'' -------------------------------------------------------------------------

Private Function CFBoundsLocalPointer(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt SymbolId = PointerFlowVariable(NodeId, WorkLeft)
    If SymbolId < 1 Then Return 0
    If ContractSymbols(SymbolId).OwnerId <> ProcedureId Then Return 0
    Return SymbolId
End Function

Private Function CFBoundsLocalScalar(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As LongInt

    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OwnerId <> ProcedureId OrElse _
           (.DataTypeId And &H1E0) <> 0 OrElse .SubTypeId <> 0 OrElse .ArrayRank <> 0 OrElse _
           (.Attributes And Rejected) <> 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) = 0 Then Return 0
    End With
    Return SymbolId
End Function

Private Function CFBoundsSymbolBit(Symbols() As LongInt, ByRef Count As LongInt, _
    ByVal SymbolId As LongInt, ByVal AddMissing As Integer, _
    ByRef FailureText As String) As ULongInt

    If SymbolId < 1 Then Return 0
    For Slot As LongInt = 0 To Count - 1
        If Symbols(Slot) = SymbolId Then Return CULngInt(1) Shl Slot
    Next Slot
    If AddMissing = 0 Then Return 0
    If Count >= CF_BOUNDS_SYMBOL_LIMIT Then
        FailureText = "CFArray local symbol limit exceeded": Return 0
    End If
    Symbols(Count) = SymbolId
    Dim As ULongInt Result = CULngInt(1) Shl Count
    Count += 1
    Return Result
End Function

Private Function CFBoundsPointerBit(ByRef Context As CFBoundsContext, _
    ByVal SymbolId As LongInt, ByVal AddMissing As Integer, _
    ByRef FailureText As String) As ULongInt
    Return CFBoundsSymbolBit(Context.PointerSymbols(), Context.PointerCount, _
        SymbolId, AddMissing, FailureText)
End Function

Private Function CFBoundsScalarBit(ByRef Context As CFBoundsContext, _
    ByVal SymbolId As LongInt, ByVal AddMissing As Integer, _
    ByRef FailureText As String) As ULongInt
    Return CFBoundsSymbolBit(Context.ScalarSymbols(), Context.ScalarCount, _
        SymbolId, AddMissing, FailureText)
End Function

Private Function CFBoundsArgumentNode(ByRef Context As CFBoundsContext, _
    ByVal CallId As LongInt, ByVal Ordinal As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt

    If CallId < 1 OrElse CallId > UBound(Context.CallSlots) Then Return 0
    Dim As LongInt ArgumentSlot
    If SemanticCallSelectedArgument(Context.Calls, Context.CallSlots(CallId), _
       Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt ValueSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Context.Calls.NodeCount Then
        FailureText = "CFArray selected argument is unavailable": Return 0
    End If
    Return Schema27Number(Context.Calls.Nodes(ValueSlot).RowIndex, 1)
End Function

Private Function CFBoundsResultSymbol(ByRef Context As CFBoundsContext, _
    ByVal CallId As LongInt, ByVal ProcedureId As LongInt, _
    ByVal PointerResult As Integer, ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt CallSlot = Context.CallSlots(CallId)
    If CallSlot < 1 Then Return 0
    Dim As LongInt ExpressionId = Context.Calls.Nodes(CallSlot).ExpressionId
    Dim As SemanticExpressionFact Fact
    Dim As SemanticSourceAssignment Assignment
    If ExpressionId < 1 OrElse SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
       SemanticExpressionSourceAssignment(Fact, Assignment) = 0 Then Return 0
    Dim As LongInt SymbolId = Assignment.NamedSymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt NodeId = ContractSymbols(SymbolId).InitializerNodeId
    If NodeId = 0 Then
        For Candidate As LongInt = 1 To UBound(ContractNodes)
            If ContractNodes(Candidate).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
               ContractNodes(Candidate).SymbolId = SymbolId Then NodeId = Candidate: Exit For
        Next Candidate
    End If
    If PointerResult Then Return CFBoundsLocalPointer(NodeId, ProcedureId, WorkLeft)
    Return CFBoundsLocalScalar(NodeId, ProcedureId, WorkLeft)
End Function

'' -------------------------------------------------------------------------
'' Size-relative integer facts
'' -------------------------------------------------------------------------

Private Function CFBoundsIntegerConstant(ByVal NodeId As LongInt, _
    ByRef Value As LongInt, ByRef WorkLeft As LongInt) As Integer

    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse WorkLeft < 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) = 0 Then Return 0
    If NegativeValue Then
        If Magnitude > CULngInt(&H8000000000000000) Then Return 0
        If Magnitude = CULngInt(&H8000000000000000) Then
            Value = &H8000000000000000
        Else
            Value = -CLngInt(Magnitude)
        End If
    Else
        If Magnitude > CULngInt(&H7FFFFFFFFFFFFFFF) Then Return 0
        Value = CLngInt(Magnitude)
    End If
    Return -1
End Function

Private Function CFBoundsRelative(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFBoundsState, _
    ByRef Context As CFBoundsContext, ByRef Offset As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse WorkLeft < 0 Then Return 0
    Dim As LongInt SymbolId = CFBoundsLocalScalar(NodeId, ProcedureId, WorkLeft)
    Dim As ULongInt BitValue = CFBoundsScalarBit(Context, SymbolId, 0, FailureText)
    If BitValue <> 0 AndAlso (State.SizeEquals And BitValue) <> 0 Then Offset = 0: Return -1
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
       Context.CallKinds(NodeId) = CF_BOUNDS_CALL_COUNT Then
        Dim As LongInt ArrayNode = CFBoundsArgumentNode(Context, NodeId, 0, WorkLeft, FailureText)
        Dim As LongInt ArraySymbol = CFBoundsLocalPointer(ArrayNode, ProcedureId, WorkLeft)
        BitValue = CFBoundsPointerBit(Context, ArraySymbol, 0, FailureText)
        If BitValue <> 0 AndAlso (State.ArrayAliases And BitValue) <> 0 Then Offset = 0: Return -1
    End If
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           (.OperatorText <> "add" AndAlso .OperatorText <> "subtract") Then Return 0
        Dim As LongInt BaseOffset, ConstantValue
        If CFBoundsRelative(.LeftId, ProcedureId, State, Context, BaseOffset, _
           WorkLeft, FailureText, Depth + 1) AndAlso _
           CFBoundsIntegerConstant(.RightId, ConstantValue, WorkLeft) Then
            If .OperatorText = "subtract" Then
                If ConstantValue = &H8000000000000000 Then Return 0
                ConstantValue = -ConstantValue
            End If
            If (ConstantValue > 0 AndAlso BaseOffset > &H7FFFFFFFFFFFFFFF - ConstantValue) OrElse _
               (ConstantValue < 0 AndAlso BaseOffset < &H8000000000000000 - ConstantValue) Then Return 0
            Offset = BaseOffset + ConstantValue
            Return -1
        End If
    End With
    Return 0
End Function

Private Function CFBoundsIndexNegative(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFBoundsState, _
    ByRef Context As CFBoundsContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt Value
    If CFBoundsIntegerConstant(NodeId, Value, WorkLeft) Then
        If Value < 0 Then Return -1
    End If
    Dim As LongInt SymbolId = CFBoundsLocalScalar(NodeId, ProcedureId, WorkLeft)
    Dim As ULongInt BitValue = CFBoundsScalarBit(Context, SymbolId, 0, FailureText)
    Return (BitValue <> 0 AndAlso (State.NegativeValues And BitValue) <> 0)
End Function

Private Function CFBoundsIndexHigh(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFBoundsState, _
    ByRef Context As CFBoundsContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt Value, Offset
    If CFBoundsIntegerConstant(NodeId, Value, WorkLeft) Then
        If Value >= 0 AndAlso State.HasSizeConstant AndAlso _
           Value >= State.SizeConstant Then Return -1
    End If
    Dim As LongInt SymbolId = CFBoundsLocalScalar(NodeId, ProcedureId, WorkLeft)
    Dim As ULongInt BitValue = CFBoundsScalarBit(Context, SymbolId, 0, FailureText)
    If BitValue <> 0 AndAlso (State.HighValues And BitValue) <> 0 Then Return -1
    If CFBoundsRelative(NodeId, ProcedureId, State, Context, Offset, _
       WorkLeft, FailureText) AndAlso Offset >= 0 Then Return -1
    Return 0
End Function

Private Function CFBoundsIndexOut(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFBoundsState, _
    ByRef Context As CFBoundsContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    If CFBoundsIndexNegative(NodeId, ProcedureId, State, Context, _
       WorkLeft, FailureText) Then Return -1
    Return CFBoundsIndexHigh(NodeId, ProcedureId, State, Context, _
        WorkLeft, FailureText)
End Function

'' -------------------------------------------------------------------------
'' Ordered effects, escapes and branch refinement
'' -------------------------------------------------------------------------

Private Function CFBoundsCallUsesArray(ByVal CallId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFBoundsState, _
    ByRef Context As CFBoundsContext, ByRef MutableUse As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    MutableUse = 0
    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
    Do While ArgumentId > 0 AndAlso ArgumentId <= UBound(ContractNodes)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt SymbolId = CFBoundsLocalPointer( _
            ContractNodes(ArgumentId).LeftId, ProcedureId, WorkLeft)
        Dim As ULongInt BitValue = CFBoundsPointerBit(Context, SymbolId, 0, FailureText)
        If BitValue <> 0 AndAlso (State.ArrayAliases And BitValue) <> 0 Then
            Dim As LongInt FormalId = ContractNodes(ArgumentId).SymbolId
            If FormalId < 1 OrElse FormalId > UBound(ContractSymbols) OrElse _
               (ContractSymbols(FormalId).DataTypeId And CF_BOUNDS_DATA_CONST) = 0 Then MutableUse = -1
            Return -1
        End If
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return 0
End Function

Private Sub CFBoundsApplyNode(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFBoundsState, _
    ByRef Context As CFBoundsContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0)

    If State.ArrayAliases = 0 OrElse WorkLeft < 0 OrElse Len(FailureText) > 0 Then Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       SemanticFlowChargeWork(WorkLeft) = 0 Then _
        FailureText = "CFArray statement budget exceeded": Exit Sub
    Dim As LongInt LeftId = ContractNodes(NodeId).LeftId
    Dim As LongInt RightId = ContractNodes(NodeId).RightId
    If LeftId > 0 Then CFBoundsApplyNode LeftId, ProcedureId, State, Context, _
        WorkLeft, FailureText, Depth + 1
    If RightId > 0 Then CFBoundsApplyNode RightId, ProcedureId, State, Context, _
        WorkLeft, FailureText, Depth + 1
    If State.ArrayAliases = 0 OrElse WorkLeft < 0 OrElse Len(FailureText) > 0 Then Exit Sub

    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt SourcePointer = CFBoundsLocalPointer(.RightId, ProcedureId, WorkLeft)
            Dim As LongInt TargetPointer = CFBoundsLocalPointer(.LeftId, ProcedureId, WorkLeft)
            Dim As ULongInt SourceBit = CFBoundsPointerBit(Context, SourcePointer, 0, FailureText)
            Dim As ULongInt TargetBit = CFBoundsPointerBit(Context, TargetPointer, 0, FailureText)
            If SourceBit <> 0 AndAlso (State.ArrayAliases And SourceBit) <> 0 Then
                If TargetPointer > 0 Then
                    State.ArrayAliases Or= CFBoundsPointerBit(Context, TargetPointer, -1, FailureText)
                Else
                    State.ArrayAliases = 0
                End If
            ElseIf TargetBit <> 0 Then
                State.ArrayAliases And= Not TargetBit
            End If

            Dim As LongInt TargetScalar = CFBoundsLocalScalar(.LeftId, ProcedureId, WorkLeft)
            If TargetScalar > 0 Then
                Dim As ULongInt ScalarBit = CFBoundsScalarBit(Context, TargetScalar, -1, FailureText)
                State.SizeEquals And= Not ScalarBit
                State.NegativeValues And= Not ScalarBit
                State.HighValues And= Not ScalarBit
                Dim As LongInt Offset
                If CFBoundsRelative(.RightId, ProcedureId, State, Context, Offset, _
                   WorkLeft, FailureText) AndAlso Offset = 0 Then State.SizeEquals Or= ScalarBit
                If CFBoundsIndexNegative(.RightId, ProcedureId, State, Context, _
                   WorkLeft, FailureText) Then State.NegativeValues Or= ScalarBit
                If CFBoundsIndexHigh(.RightId, ProcedureId, State, Context, _
                   WorkLeft, FailureText) Then State.HighValues Or= ScalarBit
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As UByte CallKind = Context.CallKinds(NodeId)
            If CallKind = CF_BOUNDS_CALL_VALUE Then
                Dim As LongInt ArrayNode = CFBoundsArgumentNode(Context, NodeId, 0, WorkLeft, FailureText)
                Dim As LongInt ArraySymbol = CFBoundsLocalPointer(ArrayNode, ProcedureId, WorkLeft)
                Dim As ULongInt ArrayBit = CFBoundsPointerBit(Context, ArraySymbol, 0, FailureText)
                If ArrayBit <> 0 AndAlso (State.ArrayAliases And ArrayBit) <> 0 Then
                    Dim As LongInt IndexNode = CFBoundsArgumentNode(Context, NodeId, 1, WorkLeft, FailureText)
                    If CFBoundsIndexOut(IndexNode, ProcedureId, State, Context, _
                       WorkLeft, FailureText) Then Context.Findings(NodeId) = 1
                End If
            ElseIf CallKind = CF_BOUNDS_CALL_COUNT Then
                Dim As LongInt ArrayNode = CFBoundsArgumentNode(Context, NodeId, 0, WorkLeft, FailureText)
                Dim As LongInt ArraySymbol = CFBoundsLocalPointer(ArrayNode, ProcedureId, WorkLeft)
                Dim As ULongInt ArrayBit = CFBoundsPointerBit(Context, ArraySymbol, 0, FailureText)
                If ArrayBit <> 0 AndAlso (State.ArrayAliases And ArrayBit) <> 0 Then
                    Dim As LongInt ResultSymbol = CFBoundsResultSymbol(Context, NodeId, _
                        ProcedureId, 0, WorkLeft)
                    Dim As ULongInt ScalarBit = CFBoundsScalarBit(Context, ResultSymbol, -1, FailureText)
                    If ScalarBit <> 0 Then
                        State.SizeEquals Or= ScalarBit
                        State.NegativeValues And= Not ScalarBit
                        State.HighValues And= Not ScalarBit
                    End If
                End If
            ElseIf CallKind = CF_BOUNDS_CALL_EXTERNAL Then
                Dim As Integer MutableUse
                If CFBoundsCallUsesArray(NodeId, ProcedureId, State, Context, _
                   MutableUse, WorkLeft, FailureText) AndAlso MutableUse Then State.ArrayAliases = 0
            End If
        End If
    End With
End Sub

Private Function CFBoundsRelation(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As CFBoundsState, _
    ByRef Context As CFBoundsContext, ByRef SymbolId As LongInt, _
    ByRef HighOnTrue As Integer, ByRef HighOnFalse As Integer, _
    ByRef NegativeOnTrue As Integer, ByRef NegativeOnFalse As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Return 0
        Dim As LongInt LeftScalar = CFBoundsLocalScalar(.LeftId, ProcedureId, WorkLeft)
        Dim As LongInt RightScalar = CFBoundsLocalScalar(.RightId, ProcedureId, WorkLeft)
        Dim As LongInt Offset, ZeroValue
        If LeftScalar > 0 AndAlso CFBoundsRelative(.RightId, ProcedureId, _
           State, Context, Offset, WorkLeft, FailureText) AndAlso Offset = 0 Then
            SymbolId = LeftScalar
            Select Case .OperatorText
            Case "greater-or-equal": HighOnTrue = 1: HighOnFalse = -1
            Case "greater-than": HighOnTrue = 1
            Case "less-than": HighOnTrue = -1: HighOnFalse = 1
            Case "less-or-equal": HighOnFalse = 1
            End Select
            Return -1
        End If
        If RightScalar > 0 AndAlso CFBoundsRelative(.LeftId, ProcedureId, _
           State, Context, Offset, WorkLeft, FailureText) AndAlso Offset = 0 Then
            SymbolId = RightScalar
            Select Case .OperatorText
            Case "less-or-equal": HighOnTrue = 1: HighOnFalse = -1
            Case "less-than": HighOnTrue = 1
            Case "greater-than": HighOnTrue = -1: HighOnFalse = 1
            Case "greater-or-equal": HighOnFalse = 1
            End Select
            Return -1
        End If
        If LeftScalar > 0 AndAlso CFBoundsIntegerConstant(.RightId, ZeroValue, _
           WorkLeft) AndAlso ZeroValue = 0 Then
            SymbolId = LeftScalar
            Select Case .OperatorText
            Case "less-than": NegativeOnTrue = 1: NegativeOnFalse = -1
            Case "greater-or-equal": NegativeOnTrue = -1: NegativeOnFalse = 1
            Case "less-or-equal": NegativeOnFalse = -1
            Case "greater-than": NegativeOnTrue = -1
            End Select
            Return -1
        End If
        If RightScalar > 0 AndAlso CFBoundsIntegerConstant(.LeftId, ZeroValue, _
           WorkLeft) AndAlso ZeroValue = 0 Then
            SymbolId = RightScalar
            Select Case .OperatorText
            Case "greater-than": NegativeOnTrue = 1: NegativeOnFalse = -1
            Case "less-or-equal": NegativeOnTrue = -1: NegativeOnFalse = 1
            Case "greater-or-equal": NegativeOnFalse = -1
            Case "less-than": NegativeOnTrue = -1
            End Select
            Return -1
        End If
    End With
    Return 0
End Function

Private Sub CFBoundsRefine(ByRef State As CFBoundsState, _
    ByVal ScalarBit As ULongInt, ByVal TruthBranch As Integer, _
    ByVal HighOnTrue As Integer, ByVal HighOnFalse As Integer, _
    ByVal NegativeOnTrue As Integer, ByVal NegativeOnFalse As Integer)

    If ScalarBit = 0 Then Exit Sub
    If TruthBranch Then
        If HighOnTrue > 0 Then State.HighValues Or= ScalarBit
        If HighOnTrue < 0 Then State.HighValues And= Not ScalarBit
        If NegativeOnTrue > 0 Then State.NegativeValues Or= ScalarBit
        If NegativeOnTrue < 0 Then State.NegativeValues And= Not ScalarBit
    Else
        If HighOnFalse > 0 Then State.HighValues Or= ScalarBit
        If HighOnFalse < 0 Then State.HighValues And= Not ScalarBit
        If NegativeOnFalse > 0 Then State.NegativeValues Or= ScalarBit
        If NegativeOnFalse < 0 Then State.NegativeValues And= Not ScalarBit
    End If
End Sub

'' -------------------------------------------------------------------------
'' Bounded path propagation from one trusted size observation
'' -------------------------------------------------------------------------

Private Function CFBoundsQueueState(ByVal BlockSlot As LongInt, _
    ByRef State As CFBoundsState, ByRef Context As CFBoundsContext, _
    ByRef FailureText As String) As Integer

    If State.ArrayAliases = 0 Then Return -1
    If BlockSlot < 1 OrElse BlockSlot > UBound(Context.Heads) Then
        FailureText = "CFArray flow target is outside its procedure": Return 0
    End If
    Dim As LongInt CellSlot = Context.Heads(BlockSlot), PathCount
    Do While CellSlot > 0
        PathCount += 1
        With Context.Cells(CellSlot).Value
            If .ArrayAliases = State.ArrayAliases AndAlso _
               .SizeEquals = State.SizeEquals AndAlso _
               .NegativeValues = State.NegativeValues AndAlso _
               .HighValues = State.HighValues AndAlso _
               .SizeConstant = State.SizeConstant AndAlso _
               .HasSizeConstant = State.HasSizeConstant Then Return -1
        End With
        CellSlot = Context.Cells(CellSlot).NextInBlock
    Loop
    If PathCount >= CF_BOUNDS_PATH_LIMIT OrElse Context.CellCount >= CF_BOUNDS_CELL_LIMIT Then
        FailureText = "CFArray path-state limit exceeded": Return 0
    End If
    Context.CellCount += 1
    With Context.Cells(Context.CellCount)
        .Value = State: .BlockSlot = BlockSlot
        .NextInBlock = Context.Heads(BlockSlot)
    End With
    Context.Heads(BlockSlot) = Context.CellCount
    Context.Queue(Context.QueueWrite) = Context.CellCount
    Context.QueueWrite += 1
    Return -1
End Function

Private Function CFBoundsAnalyzeOrigin(ByVal CallId As LongInt, _
    ByVal OriginKind As UByte, ByRef Context As CFBoundsContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
    If PhaseRow = 0 Then FailureText = "CFArray origin has no compiler phase": Return 0
    Dim As SemanticFlowGraph Graph
    If SemanticFlowGraphBuildReachability(Context.Flow, Schema27Number(PhaseRow, 1), _
       Graph, WorkLeft, FailureText) = 0 Then Return 0
    If Graph.HasUnknown Then Return -1
    Dim As LongInt OwnerStatement = Schema27Number(Schema27Find("OWN", _
        "node", LTrim(Str(CallId))), 3), OriginSlot
    For Slot As LongInt = 1 To Graph.NodeCount
        If Graph.Nodes(Slot).StatementIdentity = OwnerStatement Then OriginSlot = Slot: Exit For
    Next Slot
    If OriginSlot = 0 Then FailureText = "CFArray origin is absent from compiler flow": Return 0

    Context.PointerCount = 0: Context.ScalarCount = 0: Context.CellCount = 0
    Context.QueueRead = 0: Context.QueueWrite = 0
    ReDim Context.Heads(0 To Graph.NodeCount)
    ReDim Context.Cells(0 To CF_BOUNDS_CELL_LIMIT)
    ReDim Context.Queue(0 To CF_BOUNDS_CELL_LIMIT - 1)
    Dim As CFBoundsState InitialState
    Dim As LongInt ArraySymbol, SizeNode, SizeSymbol
    If OriginKind = CF_BOUNDS_CALL_CREATE Then
        ArraySymbol = CFBoundsResultSymbol(Context, CallId, Graph.ProcedureIdentity, -1, WorkLeft)
        SizeNode = CFBoundsArgumentNode(Context, CallId, 2, WorkLeft, FailureText)
        Dim As LongInt ConstantValue
        If CFBoundsIntegerConstant(SizeNode, ConstantValue, WorkLeft) Then
            If ConstantValue < 0 Then Return -1
            InitialState.SizeConstant = ConstantValue: InitialState.HasSizeConstant = 1
        Else
            SizeSymbol = CFBoundsLocalScalar(SizeNode, Graph.ProcedureIdentity, WorkLeft)
        End If
    ElseIf OriginKind = CF_BOUNDS_CALL_COUNT Then
        Dim As LongInt ArrayNode = CFBoundsArgumentNode(Context, CallId, 0, WorkLeft, FailureText)
        ArraySymbol = CFBoundsLocalPointer(ArrayNode, Graph.ProcedureIdentity, WorkLeft)
        SizeSymbol = CFBoundsResultSymbol(Context, CallId, Graph.ProcedureIdentity, 0, WorkLeft)
    Else
        FailureText = "CFArray origin kind is invalid": Return 0
    End If
    If ArraySymbol = 0 OrElse (InitialState.HasSizeConstant = 0 AndAlso SizeSymbol = 0) Then Return -1
    InitialState.ArrayAliases = CFBoundsPointerBit(Context, ArraySymbol, -1, FailureText)
    If SizeSymbol > 0 Then InitialState.SizeEquals = _
        CFBoundsScalarBit(Context, SizeSymbol, -1, FailureText)
    If Len(FailureText) > 0 Then Return 0

    Dim As LongInt EdgeSlot = Graph.Nodes(OriginSlot).FirstSuccessor
    Do While EdgeSlot > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "CFArray origin edge budget exceeded": Return 0
        With Graph.Edges(EdgeSlot)
            If .TargetSlot > 0 Then
                If CFBoundsQueueState(.TargetSlot, InitialState, Context, FailureText) = 0 Then Return 0
            End If
            EdgeSlot = .NextSuccessor
        End With
    Loop

    Do While Context.QueueRead < Context.QueueWrite
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "CFArray flow budget exceeded": Return 0
        Dim As LongInt CellSlot = Context.Queue(Context.QueueRead)
        Context.QueueRead += 1
        Dim As LongInt BlockSlot = Context.Cells(CellSlot).BlockSlot
        Dim As CFBoundsState State = Context.Cells(CellSlot).Value
        CFBoundsApplyNode Graph.Nodes(BlockSlot).RootIdentity, Graph.ProcedureIdentity, _
            State, Context, WorkLeft, FailureText
        If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Return 0
        If State.ArrayAliases = 0 Then Continue Do

        Dim As LongInt RelationSymbol
        Dim As Integer HighTrue, HighFalse, NegativeTrue, NegativeFalse
        Dim As Integer HasRelation = CFBoundsRelation(Graph.Nodes(BlockSlot).RootIdentity, _
            Graph.ProcedureIdentity, State, Context, RelationSymbol, HighTrue, _
            HighFalse, NegativeTrue, NegativeFalse, WorkLeft, FailureText)
        Dim As ULongInt RelationBit = CFBoundsScalarBit(Context, RelationSymbol, _
            HasRelation, FailureText)
        EdgeSlot = Graph.Nodes(BlockSlot).FirstSuccessor
        Do While EdgeSlot > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then _
                FailureText = "CFArray successor budget exceeded": Return 0
            Dim As CFBoundsState NextState = State
            With Graph.Edges(EdgeSlot)
                If HasRelation AndAlso (.TransferKind = SEMANTIC_FLOW_CONDITIONAL OrElse _
                   .TransferKind = SEMANTIC_FLOW_FALLTHROUGH) Then
                    CFBoundsRefine NextState, RelationBit, _
                        (.TransferKind = SEMANTIC_FLOW_CONDITIONAL), HighTrue, _
                        HighFalse, NegativeTrue, NegativeFalse
                End If
                If .TargetSlot > 0 Then
                    If CFBoundsQueueState(.TargetSlot, NextState, Context, FailureText) = 0 Then Return 0
                End If
                EdgeSlot = .NextSuccessor
            End With
        Loop
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Atomic collection and physical reporting
'' -------------------------------------------------------------------------

Sub RunCFContainerBoundsChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(CF_BOUNDS_RULE, CF_BOUNDS_CATEGORY) = 0 OrElse _
       CFBoundsDarwinModel() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: CFArray bounds requires complete compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As String Required(0 To 5) = { _
        "selected-call-argument-inputs", "source-assignment-targets", _
        "source-call-bindings", "statement-control-operations", _
        "procedure-linkage", "typed-source-expressions"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilityIndex As Integer = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               Required(CapabilityIndex)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: CFArray bounds requires " + _
                    Required(CapabilityIndex) + " for " + RootPath
                Exit Sub
            End If
        Next CapabilityIndex
    Next ModuleOrdinal

    Dim As CFBoundsContext Context
    Dim As LongInt WorkLeft = CF_BOUNDS_WORK_LIMIT
    Dim As String FailureText
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Context.Flow, WorkLeft, FailureText) = 0 OrElse _
       CFBoundsIndexCalls(Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "CFArray call model is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For CallId As LongInt = 1 To UBound(Context.CallKinds)
        Dim As UByte KindValue = Context.CallKinds(CallId)
        If KindValue <> CF_BOUNDS_CALL_CREATE AndAlso _
           KindValue <> CF_BOUNDS_CALL_COUNT Then Continue For
        If CFBoundsAnalyzeOrigin(CallId, KindValue, Context, WorkLeft, FailureText) = 0 Then Exit For
    Next CallId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "CFArray bounds work budget exceeded"
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt FindingCount
    For CallId As LongInt = 1 To UBound(Context.Findings)
        If Context.Findings(CallId) Then FindingCount += 1
    Next CallId
    If FindingCount > CF_BOUNDS_FINDING_LIMIT Then
        RecordAnalysisFailure "fb-linter: CFArray bounds finding limit exceeded for " + RootPath
        Exit Sub
    End If
    For CallId As LongInt = 1 To UBound(Context.Findings)
        If Context.Findings(CallId) = 0 Then Continue For
        Dim As LongInt LocationRow
        If SemanticCallMappedTargetLocation(Context.Calls, Context.CallSlots(CallId), _
           LocationRow, WorkLeft, FailureText) = 0 OrElse LocationRow = 0 OrElse _
           Schema27Value(LocationRow, 11) <> "mapped" Then
            FailureText = "CFArray access has no physical target site": Exit For
        End If
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If FileRow = 0 Then FailureText = "CFArray access source is unavailable": Exit For
        ConstantReportAt Schema27Value(FileRow, 2), Schema27Number(LocationRow, 5), _
            Schema27Number(LocationRow, 6) + 1, CF_BOUNDS_RULE, _
            "CFArray index is provably outside the half-open range [0, count).", _
            CF_BOUNDS_CATEGORY
    Next CallId
    If Len(FailureText) > 0 Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
End Sub

#EndIf
'' end of fb_linter_cf_container_bounds.bi
