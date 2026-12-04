''
'' Project: fb-linter Unix API misuse rules
'' File: fb_linter_unix_api_misuse.bi
'' Purpose: Check selected open, line-input and pthread_once call contracts.
'' Responsibilities: Exact C identities, value flow, storage and buffer extent.
'' This file intentionally does NOT infer calls from spelling, parse call text,
'' model unknown pointees, or rewrite arguments and storage declarations.
''

#Ifndef FB_LINTER_UNIX_API_MISUSE_BI
#Define FB_LINTER_UNIX_API_MISUSE_BI

#Include Once "fb_linter_integral_value_flow.bi"

Const UNIX_MISUSE_OPEN_RULE As String = "FBL-IO-024"
Const UNIX_MISUSE_LINE_RULE As String = "FBL-API-042"
Const UNIX_MISUSE_ONCE_RULE As String = "FBL-THREAD-004"
Const UNIX_MISUSE_CATEGORY As String = ""

Const UNIX_MISUSE_WORK_LIMIT As LongInt = 32 * SCHEMA27_ROW_LIMIT
Const UNIX_MISUSE_FINDING_LIMIT As LongInt = 4096
Const UNIX_MISUSE_POINTER_NULL As Integer = -1
Const UNIX_MISUSE_POINTER_UNKNOWN As Integer = 0
Const UNIX_MISUSE_POINTER_NONNULL As Integer = 1

Type UnixMisuseFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    RuleId As String
    Category As String
    MessageText As String
End Type

Declare Function UnixMisusePointerKind(ByVal NodeId As LongInt, _
    ByVal CallNodeId As LongInt, ByRef Flow As IntegralValueFlow, _
    ByRef StorageSymbol As LongInt, ByRef StorageOffset As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer

'' -------------------------------------------------------------------------
'' Exact external identities and signatures
'' -------------------------------------------------------------------------

Private Function UnixMisuseIntegerResult(ByVal ProcedureId As LongInt) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        LTrim(Str(ProcedureId)), "value")
    If TypeRow = 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema27Number(TypeRow, 6) <> 0 OrElse _
       Schema27Number(TypeRow, 9) <> 4 Then Return 0
    Return Schema20Choice(Schema27Value(TypeRow, 4), "|long|integer|")
End Function

Private Function UnixMisuseFormalType(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt, ByRef PrimitiveText As String, _
    ByRef SubtypeId As LongInt, ByRef PointerDepth As LongInt, _
    ByRef StorageBytes As LongInt) As Integer

    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), _
        LTrim(Str(Ordinal)))
    If FormalRow = 0 OrElse Schema27Value(FormalRow, 4) <> "byval" Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        Schema27Value(FormalRow, 2), "value")
    If TypeRow = 0 Then Return 0
    PrimitiveText = Schema27Value(TypeRow, 4)
    SubtypeId = Schema27Number(TypeRow, 5)
    PointerDepth = Schema27Number(TypeRow, 6)
    StorageBytes = Schema27Number(TypeRow, 9)
    Return -1
End Function

Private Function UnixMisuseOpenSignature(ByVal ProcedureId As LongInt, _
    ByVal AliasText As String, ByRef FlagsOrdinal As Integer, _
    ByRef MaximumArguments As Integer) As Integer

    FlagsOrdinal = 1: MaximumArguments = 3
    If AliasText = "openat" Then FlagsOrdinal = 2: MaximumArguments = 4
    If AliasText <> "open" AndAlso AliasText <> "openat" Then Return 0
    If UnixMisuseIntegerResult(ProcedureId) = 0 OrElse _
       ContractSymbols(ProcedureId).ExplicitCount <> MaximumArguments OrElse _
       SemanticCallFormal(ProcedureId, FlagsOrdinal, "int") = 0 Then Return 0
    Dim As Integer PathOrdinal = IIf(AliasText = "open", 0, 1)
    If SemanticCallFormal(ProcedureId, PathOrdinal, "char") = 0 Then Return 0
    If AliasText = "openat" AndAlso _
       SemanticCallFormal(ProcedureId, 0, "int") = 0 Then Return 0
    Dim As LongInt VarargRow = Schema27Find("G", LTrim(Str(ProcedureId)), _
        LTrim(Str(MaximumArguments - 1)))
    Return (VarargRow > 0 AndAlso Schema27Value(VarargRow, 4) = "vararg")
End Function

Private Function UnixMisuseLineSignature(ByVal ProcedureId As LongInt, _
    ByVal AliasText As String) As Integer

    Dim As LongInt ParameterCount = IIf(AliasText = "getdelim", 4, 3)
    If AliasText <> "getline" AndAlso AliasText <> "getdelim" Then Return 0
    Dim As String KindText
    Dim As LongInt ActualCount, StreamSubtype
    If CStreamProcedureShape(ProcedureId, KindText, ActualCount) = 0 OrElse _
       KindText <> "function" OrElse ActualCount <> ParameterCount OrElse _
       CStreamResultIsSignedInteger(ProcedureId) = 0 OrElse _
       CStreamFormalCharacterAddress(ProcedureId, 0) = 0 OrElse _
       CStreamFormalSizeAddress(ProcedureId, 1) = 0 OrElse _
       (AliasText = "getdelim" AndAlso _
        CStreamFormalMatches(ProcedureId, 2, "int") = 0) OrElse _
       CStreamFormalPointer(ProcedureId, ParameterCount - 1, _
           StreamSubtype) = 0 Then Return 0
    Return -1
End Function

Private Function UnixMisuseOnceSignature(ByVal ProcedureId As LongInt) As Integer
    If UnixMisuseIntegerResult(ProcedureId) = 0 OrElse _
       ContractSymbols(ProcedureId).ExplicitCount <> 2 Then Return 0
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes
    If UnixMisuseFormalType(ProcedureId, 0, PrimitiveText, SubtypeId, _
       PointerDepth, StorageBytes) = 0 OrElse PrimitiveText <> "type" OrElse _
       SubtypeId < 1 OrElse PointerDepth <> 1 Then Return 0
    If UnixMisuseFormalType(ProcedureId, 1, PrimitiveText, SubtypeId, _
       PointerDepth, StorageBytes) = 0 Then Return 0
    Return (PrimitiveText = "function" AndAlso SubtypeId > 0 AndAlso _
        PointerDepth = 1)
End Function

'' -------------------------------------------------------------------------
'' Active O_CREAT definition and source-order variadic arguments
'' -------------------------------------------------------------------------

Private Function UnixMisuseIdentifier(ByRef TextValue As String) As Integer
    If Len(TextValue) = 0 Then Return 0
    Dim As String Character = Left(TextValue, 1)
    If ParserIsIdentStart(Character) = 0 Then Return 0
    For Position As Integer = 2 To Len(TextValue)
        Character = Mid(TextValue, Position, 1)
        If ParserIsIdentChar(Character) = 0 Then Return 0
    Next Position
    Return -1
End Function

Private Function UnixMisuseDefineValue(ByVal ModuleOrdinal As LongInt, _
    ByRef DefineName As String, ByRef ValueOut As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer

    If Depth > 8 Then Return -1
    Dim As LongInt MatchSymbol, RowIndex = Schema27First("T")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API define lookup budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal AndAlso _
           Schema27Find("T", LTrim(Str(SymbolId))) = RowIndex AndAlso _
           Schema27Value(RowIndex, 3) = "define" AndAlso _
           UCase(Schema27Value(RowIndex, 2)) = UCase(DefineName) Then
            If MatchSymbol <> 0 AndAlso MatchSymbol <> SymbolId Then Return -1
            MatchSymbol = SymbolId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If MatchSymbol = 0 Then Return -1
    Dim As String SymbolText = LTrim(Str(MatchSymbol))
    If Schema27Value(Schema27Find("K", "symbol", SymbolText, _
       "macro-kind"), 4) <> "text" OrElse _
       Schema27Value(Schema27Find("K", "symbol", SymbolText, _
       "macro-argument-count"), 4) <> "0" Then Return -1
    Dim As LongInt ReplacementRow, CandidateRow = Schema27First("Z")
    Do While CandidateRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API define replacement budget exceeded", FailureText) = 0 Then _
            Return 0
        If Schema27Rows(CandidateRow).ModuleOrdinal = ModuleOrdinal AndAlso _
           Schema27Value(CandidateRow, 1) = SymbolText AndAlso _
           Schema27Value(CandidateRow, 2) = "0" Then
            If Schema27Value(CandidateRow, 3) <> "text" Then Return -1
            If ReplacementRow > 0 AndAlso _
               Schema27Value(ReplacementRow, 4) <> _
                   Schema27Value(CandidateRow, 4) Then
                FailureText = "Unix API define replacements conflict"
                Return 0
            End If
            ReplacementRow = CandidateRow
        End If
        CandidateRow = Schema27Rows(CandidateRow).NextTag
    Loop
    If ReplacementRow = 0 Then Return -1
    Dim As String Replacement = Trim(Schema27Value(ReplacementRow, 4), _
        Any Chr(9, 10, 12, 13, 32))
    Dim As CompNumIntegerValue Parsed
    If CompNumParseIntegerValueLiteral(Replacement, 1, Len(Replacement) + 1, _
       Parsed) Then
        If Parsed.IsNegative OrElse Parsed.Magnitude = 0 Then Return -1
        ValueOut = Parsed.Magnitude
        Return 1
    End If
    If UnixMisuseIdentifier(Replacement) = 0 OrElse _
       UCase(Replacement) = UCase(DefineName) Then Return -1
    Return UnixMisuseDefineValue(ModuleOrdinal, Replacement, ValueOut, _
        WorkLeft, FailureText, Depth + 1)
End Function

Private Function UnixMisuseCreateFlag(ByVal ModuleOrdinal As LongInt, _
    ByRef ValueOut As ULongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As String DefineName = "O_CREAT"
    Dim As Integer Result = UnixMisuseDefineValue(ModuleOrdinal, DefineName, _
        ValueOut, WorkLeft, FailureText)
    If Result >= 0 Then Return Result
    Dim As String TargetText = LCase(Schema27Value(Schema27Find("Q", _
        LTrim(Str(ModuleOrdinal))), 2))
    If Left(TargetText, 6) = "darwin" Then ValueOut = &H200: Return 1
    Return -1
End Function

Private Function UnixMisuseArgumentCount(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByRef CountOut As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt CountRow = Schema27Find("K", "node", _
        Schema27Value(CallRow, 1), "argument-count")
    CountOut = Schema27Number(CountRow, 4)
    If CountRow = 0 OrElse CountOut < 0 OrElse _
       CountOut > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
        FailureText = "Unix API argument count is unavailable"
        Return 0
    End If
    Return -1
End Function

Private Function UnixMisuseSourceArgument(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByVal Ordinal As LongInt, _
    ByRef ArgumentSlot As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    ArgumentSlot = 0
    Dim As LongInt Count
    If UnixMisuseArgumentCount(Calls, CallSlot, Count, FailureText) = 0 Then Return 0
    If Ordinal < 0 OrElse Ordinal >= Count Then Return -1
    Dim As LongInt Current = Calls.Nodes(CallSlot).RightSlot, Visits
    Do While Current > 0
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API argument traversal budget exceeded", FailureText) = 0 Then _
            Return 0
        If Visits >= Count OrElse Schema27Number( _
           Calls.Nodes(Current).RowIndex, 4) <> 22 Then
            FailureText = "Unix API argument chain is invalid"
            Return 0
        End If
        If Count - Visits - 1 = Ordinal Then ArgumentSlot = Current
        Visits += 1
        Current = Calls.Nodes(Current).RightSlot
    Loop
    If Visits <> Count OrElse ArgumentSlot = 0 OrElse _
       Calls.Nodes(ArgumentSlot).LeftSlot = 0 Then
        FailureText = "Unix API argument chain is incomplete"
        Return 0
    End If
    Dim As LongInt ArgumentNodeId = Schema27Number( _
        Calls.Nodes(ArgumentSlot).RowIndex, 1)
    If SemanticCallArgumentInput(ArgumentNodeId, Fact) = 0 Then
        FailureText = "Unix API original argument is unavailable"
        Return 0
    End If
    Return -1
End Function

Private Function UnixMisuseIntegerExpression(ByRef Fact As SemanticExpressionFact) As Integer
    If SemanticExpressionLive(Fact) = 0 OrElse Fact.PointerDepth <> 0 OrElse _
       Fact.SubtypeId <> 0 Then Return 0
    Return Schema20Choice(Fact.Primitive, _
        "|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|")
End Function

'' -------------------------------------------------------------------------
'' Dominating pointer storage and scalar values
'' -------------------------------------------------------------------------

Private Function UnixMisuseLocalVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
           .ByteOffset <> 0 Then Return 0
        Dim As LongInt SymbolId = .SymbolId
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) <> 0 Then _
                Return 0
        End With
        Return SymbolId
    End With
End Function

Private Function UnixMisuseGraphSlot(ByRef Graph As SemanticFlowGraph, _
    ByVal RootId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt

    If SemanticFlowGraphLive(Graph) = 0 Then _
        FailureText = "Unix API flow snapshot is stale": Return 0
    For Slot As LongInt = 1 To Graph.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API flow lookup budget exceeded", FailureText) = 0 Then Return 0
        If Graph.Nodes(Slot).RootIdentity = RootId Then Return Slot
    Next Slot
    FailureText = "Unix API executable root is absent from control flow"
    Return 0
End Function

Private Function UnixMisuseDirectStorage(ByVal NodeId As LongInt, _
    ByRef StorageSymbol As LongInt, ByRef StorageOffset As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    StorageSymbol = 0: StorageOffset = 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If WorkLeft < 0 OrElse NodeId < 1 OrElse _
       NodeId > UBound(ContractNodes) Then Return 0
    Dim As Integer Addressed
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
        Addressed = -1
        NodeId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
        If WorkLeft < 0 OrElse NodeId < 1 OrElse _
           NodeId > UBound(ContractNodes) Then Return 0
    End If
    With ContractNodes(NodeId)
        If Addressed AndAlso .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            StorageSymbol = .SymbolId
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET Then
            StorageSymbol = .SymbolId
            StorageOffset = .ByteOffset
            If StorageOffset < 0 Then StorageSymbol = 0
        End If
    End With
    Return (StorageSymbol > 0 AndAlso StorageSymbol <= UBound(ContractSymbols))
End Function

Private Function UnixMisuseUniqueAddressUse(ByVal SymbolId As LongInt, _
    ByVal CallNodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    If CallNodeId < 1 OrElse CallNodeId > UBound(ContractNodes) Then Return -1
    Dim As LongInt CallPhase = Schema27Number(MemorySemanticPhase(CallNodeId), 2)
    Dim As LongInt AddressCount
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API address-use budget exceeded", FailureText) = 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF OrElse _
               Schema27Number(MemorySemanticPhase(NodeId), 2) <> CallPhase OrElse _
               UnixMisuseLocalVariable(.LeftId, WorkLeft) <> SymbolId Then _
                Continue For
            If .RootId <> ContractNodes(CallNodeId).RootId Then Return -1
            AddressCount += 1
        End With
    Next NodeId
    If WorkLeft < 0 Then Return 0
    Return IIf(AddressCount = 1, 1, -1)
End Function

Private Function UnixMisuseNoAddressUse(ByVal SymbolId As LongInt, _
    ByVal CallNodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    If CallNodeId < 1 OrElse CallNodeId > UBound(ContractNodes) Then Return -1
    Dim As LongInt CallPhase = Schema27Number(MemorySemanticPhase(CallNodeId), 2)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API address-use budget exceeded", FailureText) = 0 Then Return 0
        With ContractNodes(NodeId)
            If Schema27Number(MemorySemanticPhase(NodeId), 2) <> CallPhase Then _
                Continue For
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                If UnixMisuseLocalVariable(.LeftId, WorkLeft) = SymbolId Then _
                    Return -1
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET AndAlso _
                   .SymbolId = SymbolId Then
                Return -1
            End If
        End With
    Next NodeId
    If WorkLeft < 0 Then Return 0
    Return 1
End Function

Private Function UnixMisuseSingleAssignment(ByVal SymbolId As LongInt, _
    ByVal CallNodeId As LongInt, ByRef Flow As IntegralValueFlow, _
    ByRef ValueNodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    ValueNodeId = 0
    If CallNodeId < 1 OrElse CallNodeId > UBound(ContractNodes) Then _
        FailureText = "Unix API call identity is invalid": Return 0
    Dim As LongInt CallPhase = Schema27Number(MemorySemanticPhase(CallNodeId), 2)
    Dim As LongInt CallBlock = UnixMisuseGraphSlot(Flow.Graph, _
        ContractNodes(CallNodeId).RootId, WorkLeft, FailureText)
    If CallBlock = 0 Then Return 0
    Dim As LongInt AssignmentRoot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API assignment scan budget exceeded", FailureText) = 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
               Schema27Number(MemorySemanticPhase(NodeId), 2) <> CallPhase OrElse _
               UnixMisuseLocalVariable(.LeftId, WorkLeft) <> SymbolId Then _
                Continue For
            If ValueNodeId <> 0 Then Return -1
            ValueNodeId = .RightId
            AssignmentRoot = .RootId
        End With
    Next NodeId
    If WorkLeft < 0 Then Return 0
    If ValueNodeId = 0 Then Return -1
    Dim As LongInt AssignmentBlock = UnixMisuseGraphSlot(Flow.Graph, _
        AssignmentRoot, WorkLeft, FailureText)
    If AssignmentBlock = 0 Then Return 0
    If SemanticFlowDominates(Flow.Graph, AssignmentBlock, CallBlock, _
       WorkLeft) <> 1 Then ValueNodeId = 0
    Return -1
End Function

Private Function UnixMisuseNodeBits(ByRef Calls As SemanticCallIndex, _
    ByVal NodeId As LongInt, ByRef Value As SemanticKnownBits, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
    Dim As LongInt NodeSlot
    If NodeRow > 0 AndAlso NodeRow <= UBound(Calls.RowToNode) Then _
        NodeSlot = Calls.RowToNode(NodeRow)
    If NodeSlot = 0 Then Return -1
    If SemanticNativeKnownBits(Calls, NodeSlot, Value, _
       WorkLeft, FailureText) = 0 Then Return 0
    Return IIf(Value.Bits > 0, 1, -1)
End Function

Function UnixMisusePointerKind(ByVal NodeId As LongInt, _
    ByVal CallNodeId As LongInt, ByRef Flow As IntegralValueFlow, _
    ByRef StorageSymbol As LongInt, ByRef StorageOffset As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer) As Integer

    StorageSymbol = 0: StorageOffset = 0
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return UNIX_MISUSE_POINTER_UNKNOWN
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If WorkLeft < 0 Then FailureText = "Unix API pointer traversal budget exceeded": _
        Return UNIX_MISUSE_POINTER_UNKNOWN
    If PointerFlowZero(NodeId, WorkLeft) Then Return UNIX_MISUSE_POINTER_NULL
    If UnixMisuseDirectStorage(NodeId, StorageSymbol, StorageOffset, _
       WorkLeft) Then Return UNIX_MISUSE_POINTER_NONNULL
    Dim As LongInt SymbolId = PointerFlowVariable(NodeId, WorkLeft)
    If SymbolId = 0 Then Return UNIX_MISUSE_POINTER_UNKNOWN
    Dim As LongInt ValueNodeId
    If UnixMisuseSingleAssignment(SymbolId, CallNodeId, Flow, _
       ValueNodeId, WorkLeft, FailureText) = 0 OrElse Len(FailureText) Then _
        Return UNIX_MISUSE_POINTER_UNKNOWN
    If ValueNodeId = 0 Then Return UNIX_MISUSE_POINTER_UNKNOWN
    Return UnixMisusePointerKind(ValueNodeId, CallNodeId, Flow, _
        StorageSymbol, StorageOffset, WorkLeft, FailureText, Depth + 1)
End Function

Private Function UnixMisuseScalarAtCall(ByRef Calls As SemanticCallIndex, _
    ByVal SymbolId As LongInt, ByVal CallNodeId As LongInt, _
    ByRef Flow As IntegralValueFlow, _
    ByRef Value As SemanticKnownBits, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt ValueNodeId
    Dim As Integer AddressState = UnixMisuseUniqueAddressUse( _
        SymbolId, CallNodeId, WorkLeft, FailureText)
    If AddressState = 0 Then Return 0
    If Len(FailureText) Then Return 0
    If AddressState = 1 Then
        If UnixMisuseSingleAssignment(SymbolId, CallNodeId, Flow, _
           ValueNodeId, WorkLeft, FailureText) = 0 Then Return 0
        If Len(FailureText) Then Return 0
        If ValueNodeId > 0 Then
            Dim As Integer ValueState = UnixMisuseNodeBits(Calls, _
                ValueNodeId, Value, WorkLeft, FailureText)
            If ValueState = 0 Then Return 0
            If ValueState = 1 Then Return 1
        End If
    End If
    If Flow.Ready = 0 Then Return -1
    Dim As LongInt VariableSlot = IntegralFlowVariable(Flow, SymbolId)
    If VariableSlot = 0 OrElse Flow.UnsafeVariables(VariableSlot) Then Return -1
    Dim As LongInt BlockSlot = UnixMisuseGraphSlot(Flow.Graph, _
        ContractNodes(CallNodeId).RootId, WorkLeft, FailureText)
    If BlockSlot = 0 Then Return 0
    If Flow.Seen(BlockSlot) = 0 Then Return -1
    Value = Flow.Incoming(BlockSlot * (Flow.VariableCount + 1) + VariableSlot)
    Return 1
End Function

Private Function UnixMisuseArgumentBits(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByVal ArgumentSlot As LongInt, _
    ByRef Flow As IntegralValueFlow, ByRef Value As SemanticKnownBits, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt ValueSlot = Calls.Nodes(ArgumentSlot).LeftSlot
    If IntegralFlowCallArgument(Calls, Flow, CallSlot, ValueSlot, Value, _
       WorkLeft, FailureText) = 0 Then Return 0
    If Value.Bits > 0 AndAlso (Value.OneBits Or Value.ZeroBits) <> 0 Then Return 1
    Dim As LongInt ValueNodeId = Schema27Number( _
        Calls.Nodes(ValueSlot).RowIndex, 1)
    Dim As LongInt SymbolId = UnixMisuseLocalVariable(ValueNodeId, WorkLeft)
    If SymbolId = 0 Then Return -1
    Dim As LongInt CallNodeId = Schema27Number( _
        Calls.Nodes(CallSlot).RowIndex, 1)
    Dim As Integer AddressState = UnixMisuseNoAddressUse( _
        SymbolId, CallNodeId, WorkLeft, FailureText)
    If AddressState = 0 Then Return 0
    If AddressState < 0 Then Return -1
    Dim As LongInt AssignedNodeId
    If UnixMisuseSingleAssignment(SymbolId, CallNodeId, Flow, _
       AssignedNodeId, WorkLeft, FailureText) = 0 Then Return 0
    If AssignedNodeId = 0 Then Return -1
    Return UnixMisuseNodeBits(Calls, AssignedNodeId, Value, _
        WorkLeft, FailureText)
End Function

Private Function UnixMisuseBufferExtent(ByVal SymbolId As LongInt, _
    ByVal ByteOffset As LongInt, ByRef AvailableBytes As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    AvailableBytes = 0
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       ByteOffset < 0 Then Return -1
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .ArrayRank <> 1 OrElse _
           .ArrayIsRuntime OrElse .ElementBytes < 1 Then Return -1
    End With
    Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(SymbolId)))
    If SymbolRow = 0 Then Return -1
    Dim As LongInt ModuleOrdinal = Schema27Rows(SymbolRow).ModuleOrdinal
    If ModuleOrdinal < 1 Then Return -1
    Dim As LongInt BoundsRow, CandidateRow = Schema27First("A")
    Do While CandidateRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API array-bound budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Rows(CandidateRow).ModuleOrdinal = ModuleOrdinal AndAlso _
           Schema27Value(CandidateRow, 1) = LTrim(Str(SymbolId)) AndAlso _
           Schema27Value(CandidateRow, 2) = "1" Then
            If BoundsRow > 0 AndAlso _
               (Schema27Value(BoundsRow, 4) <> Schema27Value(CandidateRow, 4) OrElse _
                Schema27Value(BoundsRow, 5) <> Schema27Value(CandidateRow, 5) OrElse _
                Schema27Value(BoundsRow, 6) <> Schema27Value(CandidateRow, 6)) Then
                FailureText = "Unix API array bounds conflict"
                Return 0
            End If
            BoundsRow = CandidateRow
        End If
        CandidateRow = Schema27Rows(CandidateRow).NextTag
    Loop
    If BoundsRow = 0 OrElse Schema27Value(BoundsRow, 4) <> "fixed" Then Return -1
    Dim As LongInt LowerBound = Schema27Number(BoundsRow, 5)
    Dim As LongInt UpperBound = Schema27Number(BoundsRow, 6)
    If UpperBound < LowerBound Then _
        FailureText = "Unix API fixed buffer bounds are inconsistent": Return 0
    Dim As ULongInt Elements = CULngInt(UpperBound - LowerBound) + 1
    Dim As ULongInt ElementBytes = CULngInt(ContractSymbols(SymbolId).ElementBytes)
    If Elements > CULngInt(&H7FFFFFFF) \ ElementBytes Then Return -1
    Dim As ULongInt TotalBytes = Elements * ElementBytes
    If CULngInt(ByteOffset) > TotalBytes Then Return -1
    AvailableBytes = TotalBytes - CULngInt(ByteOffset)
    Return 1
End Function

Private Function UnixMisuseAutomaticStorage(ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt) As Integer

    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
            .OwnerId = ProcedureId AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
            (.Attributes And Rejected) = 0)
    End With
End Function

'' -------------------------------------------------------------------------
'' Finding staging and source ordering
'' -------------------------------------------------------------------------

Private Function UnixMisuseStage(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, Pending() As UnixMisuseFinding, _
    ByRef PendingCount As LongInt, ByRef RuleId As String, _
    ByRef Category As String, ByRef MessageText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If PendingCount >= UNIX_MISUSE_FINDING_LIMIT Then _
        FailureText = "Unix API finding limit exceeded": Return 0
    Dim As SemanticExpressionFact Fact
    Dim As SemanticExpressionOrigin Origin
    Dim As LongInt NodeRow = Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt NodeId = Schema27Number(NodeRow, 1)
    Dim As Integer Located
    If SemanticCallArgumentInput(NodeId, Fact) Then _
        Located = SemanticExpressionGetOrigin(Fact, Origin, WorkLeft)
    If Located = 0 Then
        Dim As LongInt ExpressionId = Calls.Nodes(CallSlot).ExpressionId
        If ExpressionId > 0 AndAlso SemanticExpressionRead(ExpressionId, Fact) Then _
            Located = SemanticExpressionGetOrigin(Fact, Origin, WorkLeft)
    End If
    If Located = 0 OrElse Len(Origin.Path) = 0 OrElse _
       Origin.LineNumber < 1 OrElse Origin.ColumnNumber < 1 Then
        FailureText = "Unix API call source location is unavailable"
        Return 0
    End If
    If PendingCount > UBound(Pending) Then _
        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    With Pending(PendingCount)
        .Path = Origin.Path
        .LineNumber = Origin.LineNumber
        .ColumnNumber = Origin.ColumnNumber
        .RuleId = RuleId
        .Category = Category
        .MessageText = MessageText
    End With
    PendingCount += 1
    Return -1
End Function

Private Function UnixMisuseFindingAfter(ByRef LeftFinding As UnixMisuseFinding, _
    ByRef RightFinding As UnixMisuseFinding) As Integer

    Dim As String LeftPath = LCase(LeftFinding.Path)
    Dim As String RightPath = LCase(RightFinding.Path)
    If LeftPath <> RightPath Then Return (LeftPath > RightPath)
    If LeftFinding.LineNumber <> RightFinding.LineNumber Then _
        Return (LeftFinding.LineNumber > RightFinding.LineNumber)
    If LeftFinding.ColumnNumber <> RightFinding.ColumnNumber Then _
        Return (LeftFinding.ColumnNumber > RightFinding.ColumnNumber)
    Return (LeftFinding.RuleId > RightFinding.RuleId)
End Function

Private Function UnixMisuseSort(Pending() As UnixMisuseFinding, _
    ByVal PendingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt Gap = PendingCount \ 2
    Do While Gap > 0
        For FindingIndex As LongInt = Gap To PendingCount - 1
            Dim As UnixMisuseFinding Saved = Pending(FindingIndex)
            Dim As LongInt Position = FindingIndex
            Do While Position >= Gap
                If SemanticValueSpendWork(WorkLeft, _
                   "Unix API ordering budget exceeded", FailureText) = 0 Then _
                    Return 0
                If UnixMisuseFindingAfter(Pending(Position - Gap), Saved) = 0 Then _
                    Exit Do
                Pending(Position) = Pending(Position - Gap)
                Position -= Gap
            Loop
            Pending(Position) = Saved
        Next FindingIndex
        Gap \= 2
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Checker-specific predicates
'' -------------------------------------------------------------------------

Private Function UnixMisuseOpenCall(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByRef Flow As IntegralValueFlow, _
    Pending() As UnixMisuseFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Dim As String AliasText = LCase(SemanticCallExternalAlias(Calls, _
        CallSlot, WorkLeft, FailureText))
    If Len(FailureText) Then Return 0
    Dim As Integer FlagsOrdinal, MaximumArguments
    If UnixMisuseOpenSignature(ProcedureId, AliasText, FlagsOrdinal, _
       MaximumArguments) = 0 Then Return -1
    Dim As LongInt ArgumentCount
    If UnixMisuseArgumentCount(Calls, CallSlot, ArgumentCount, _
       FailureText) = 0 Then Return 0
    If ArgumentCount < FlagsOrdinal + 1 Then Return -1
    Dim As String RuleId = UNIX_MISUSE_OPEN_RULE
    Dim As String Category = IIf(Len(UNIX_MISUSE_CATEGORY), _
        UNIX_MISUSE_CATEGORY, "io")
    Dim As String MessageText
    If ArgumentCount > MaximumArguments Then
        Dim As LongInt ExcessSlot
        Dim As SemanticExpressionFact ExcessFact
        If UnixMisuseSourceArgument(Calls, CallSlot, MaximumArguments, _
           ExcessSlot, ExcessFact, WorkLeft, FailureText) = 0 Then Return 0
        MessageText = "Call to compiler-selected '" + AliasText + _
            "' supplies more than " + LTrim(Str(MaximumArguments)) + _
            " arguments; the Unix variadic contract permits at most one mode " + _
            "argument. No automatic rewrite."
        Return UnixMisuseStage(Calls, ExcessSlot, Pending(), PendingCount, _
            RuleId, Category, MessageText, WorkLeft, FailureText)
    End If
    If ArgumentCount = MaximumArguments Then
        Dim As LongInt ModeSlot
        Dim As SemanticExpressionFact ModeFact
        If UnixMisuseSourceArgument(Calls, CallSlot, MaximumArguments - 1, _
           ModeSlot, ModeFact, WorkLeft, FailureText) = 0 Then Return 0
        If UnixMisuseIntegerExpression(ModeFact) = 0 Then
            MessageText = "The mode argument to compiler-selected '" + _
                AliasText + "' is not an integer value accepted by mode_t. " + _
                "Pass an integral permission mode; no automatic rewrite."
            Return UnixMisuseStage(Calls, ModeSlot, Pending(), PendingCount, _
                RuleId, Category, MessageText, WorkLeft, FailureText)
        End If
        Return -1
    End If
    Dim As ULongInt CreateFlag
    Dim As Integer FlagState = UnixMisuseCreateFlag( _
        Schema27Rows(CallRow).ModuleOrdinal, CreateFlag, WorkLeft, FailureText)
    If FlagState = 0 Then Return 0
    If FlagState < 0 Then Return -1
    Dim As LongInt FlagsSlot
    If SemanticCallSelectedArgument(Calls, CallSlot, FlagsOrdinal, _
       FlagsSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As SemanticKnownBits FlagsValue
    If UnixMisuseArgumentBits(Calls, CallSlot, FlagsSlot, Flow, _
       FlagsValue, WorkLeft, FailureText) = 0 Then Return 0
    If FlagsValue.Bits = 0 OrElse _
       (FlagsValue.OneBits And CreateFlag) <> CreateFlag Then Return -1
    MessageText = "Call to compiler-selected '" + AliasText + _
        "' has a proven O_CREAT flag but omits the required permission mode " + _
        "argument. Supply an integral mode; no automatic rewrite."
    Return UnixMisuseStage(Calls, FlagsSlot, Pending(), PendingCount, _
        RuleId, Category, MessageText, WorkLeft, FailureText)
End Function

Private Function UnixMisuseLineCall(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByRef Flow As IntegralValueFlow, _
    Pending() As UnixMisuseFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt CallNodeId = Schema27Number(CallRow, 1)
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Dim As String AliasText = LCase(SemanticCallExternalAlias(Calls, _
        CallSlot, WorkLeft, FailureText))
    If Len(FailureText) Then Return 0
    If UnixMisuseLineSignature(ProcedureId, AliasText) = 0 Then Return -1
    Dim As LongInt LineArgument, SizeArgument
    If SemanticCallSelectedArgument(Calls, CallSlot, 0, LineArgument, _
       WorkLeft, FailureText) = 0 OrElse _
       SemanticCallSelectedArgument(Calls, CallSlot, 1, SizeArgument, _
       WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt LineSymbol, LineOffset, SizeSymbol, SizeOffset
    Dim As Integer SizeKind = UnixMisusePointerKind( _
        Schema27Number(Calls.Nodes(Calls.Nodes( _
            SizeArgument).LeftSlot).RowIndex, 1), _
        CallNodeId, Flow, SizeSymbol, SizeOffset, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    Dim As String RuleId = UNIX_MISUSE_LINE_RULE
    Dim As String Category = IIf(Len(UNIX_MISUSE_CATEGORY), _
        UNIX_MISUSE_CATEGORY, "api")
    Dim As String MessageText
    If SizeKind = UNIX_MISUSE_POINTER_NULL Then
        MessageText = "Call to compiler-selected '" + AliasText + _
            "' passes a proven null size pointer. The API writes through this " + _
            "pointer; supply valid size storage. No automatic rewrite."
        Return UnixMisuseStage(Calls, SizeArgument, Pending(), PendingCount, _
            RuleId, Category, MessageText, WorkLeft, FailureText)
    End If
    Dim As Integer LineKind = UnixMisusePointerKind( _
        Schema27Number(Calls.Nodes(Calls.Nodes( _
            LineArgument).LeftSlot).RowIndex, 1), _
        CallNodeId, Flow, LineSymbol, LineOffset, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If LineKind = UNIX_MISUSE_POINTER_NULL Then
        MessageText = "Call to compiler-selected '" + AliasText + _
            "' passes a proven null line-pointer address. The API writes " + _
            "through this pointer; supply valid pointer storage. No automatic rewrite."
        Return UnixMisuseStage(Calls, LineArgument, Pending(), PendingCount, _
            RuleId, Category, MessageText, WorkLeft, FailureText)
    End If
    If SizeKind <> UNIX_MISUSE_POINTER_NONNULL OrElse _
       LineKind <> UNIX_MISUSE_POINTER_NONNULL OrElse _
       SizeSymbol < 1 OrElse LineSymbol < 1 Then Return -1
    Dim As LongInt BufferSymbol, BufferOffset
    Dim As LongInt PointerValue
    If UnixMisuseSingleAssignment(LineSymbol, CallNodeId, Flow, _
       PointerValue, WorkLeft, FailureText) = 0 Then Return 0
    If PointerValue = 0 Then Return -1
    Dim As Integer BufferKind = UnixMisusePointerKind(PointerValue, _
        CallNodeId, Flow, BufferSymbol, BufferOffset, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If BufferKind = UNIX_MISUSE_POINTER_NULL Then Return -1
    If BufferKind <> UNIX_MISUSE_POINTER_NONNULL Then Return -1
    Dim As ULongInt AvailableBytes
    Dim As Integer ExtentState = UnixMisuseBufferExtent(BufferSymbol, _
        BufferOffset, AvailableBytes, WorkLeft, FailureText)
    If ExtentState = 0 Then Return 0
    If ExtentState < 0 Then Return -1
    Dim As SemanticKnownBits SizeValue
    Dim As Integer SizeState = UnixMisuseScalarAtCall(Calls, SizeSymbol, _
        CallNodeId, Flow, SizeValue, WorkLeft, FailureText)
    If SizeState = 0 Then Return 0
    If SizeState < 0 OrElse SizeValue.Bits = 0 OrElse _
       (SizeValue.OneBits Or SizeValue.ZeroBits) <> _
           SemanticKnownBitsMask(SizeValue.Bits) OrElse _
       SizeValue.OneBits <= AvailableBytes Then Return -1
    MessageText = "Call to compiler-selected '" + AliasText + _
        "' supplies a size of " + LTrim(Str(SizeValue.OneBits)) + _
        " bytes for a proven " + LTrim(Str(AvailableBytes)) + _
        "-byte buffer. The size must not exceed the buffer extent; no automatic rewrite."
    Return UnixMisuseStage(Calls, SizeArgument, Pending(), PendingCount, _
        RuleId, Category, MessageText, WorkLeft, FailureText)
End Function

Private Function UnixMisuseOnceCall(ByRef Calls As SemanticCallIndex, _
    ByVal CallSlot As LongInt, ByRef Flow As IntegralValueFlow, _
    Pending() As UnixMisuseFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt CallNodeId = Schema27Number(CallRow, 1)
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Dim As String AliasText = LCase(SemanticCallExternalAlias(Calls, _
        CallSlot, WorkLeft, FailureText))
    If Len(FailureText) Then Return 0
    If AliasText <> "pthread_once" OrElse _
       UnixMisuseOnceSignature(ProcedureId) = 0 Then Return -1
    Dim As LongInt ControlArgument
    If SemanticCallSelectedArgument(Calls, CallSlot, 0, ControlArgument, _
       WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt StorageSymbol, StorageOffset
    Dim As Integer PointerKind = UnixMisusePointerKind( _
        Schema27Number(Calls.Nodes(Calls.Nodes( _
            ControlArgument).LeftSlot).RowIndex, 1), _
        CallNodeId, Flow, StorageSymbol, StorageOffset, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If PointerKind <> UNIX_MISUSE_POINTER_NONNULL OrElse StorageOffset <> 0 OrElse _
       UnixMisuseAutomaticStorage(StorageSymbol, _
           ContractNodes(CallNodeId).OwnerId) = 0 Then Return -1
    Dim As String RuleId = UNIX_MISUSE_ONCE_RULE
    Dim As String Category = IIf(Len(UNIX_MISUSE_CATEGORY), _
        UNIX_MISUSE_CATEGORY, "thread")
    Dim As String NameText = ContractSymbols(StorageSymbol).NameText
    Dim As String MessageText = "Call to compiler-selected 'pthread_once' uses " + _
        "automatic local control storage"
    If Len(NameText) Then MessageText += " '" + NameText + "'"
    MessageText += ". The control object must outlive every participating " + _
        "thread; use static-duration storage. No automatic rewrite."
    Return UnixMisuseStage(Calls, ControlArgument, Pending(), PendingCount, _
        RuleId, Category, MessageText, WorkLeft, FailureText)
End Function

'' -------------------------------------------------------------------------
'' Atomic model transaction and publication
'' -------------------------------------------------------------------------

Sub RunUnixApiMisuseChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    Dim As Integer CheckOpen = RuleIsEnabled(UNIX_MISUSE_OPEN_RULE, _
        IIf(Len(UNIX_MISUSE_CATEGORY), UNIX_MISUSE_CATEGORY, "io"))
    Dim As Integer CheckLine = RuleIsEnabled(UNIX_MISUSE_LINE_RULE, _
        IIf(Len(UNIX_MISUSE_CATEGORY), UNIX_MISUSE_CATEGORY, "api"))
    Dim As Integer CheckOnce = RuleIsEnabled(UNIX_MISUSE_ONCE_RULE, _
        IIf(Len(UNIX_MISUSE_CATEGORY), UNIX_MISUSE_CATEGORY, "thread"))
    If CheckOpen = 0 AndAlso CheckLine = 0 AndAlso CheckOnce = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: Unix API misuse facts are unavailable for " + _
            RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim Required(0 To 4) As String = {"lowered-ast", _
            "selected-call-argument-inputs", "parsed-expression-origins", _
            "procedure-linkage", "array-storage-inputs"}
        For Requirement As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Requirement)) = 0 Then
                RecordAnalysisFailure "fb-linter: Unix API misuse analysis requires " + _
                    Required(Requirement) + " for " + RootPath
                Exit Sub
            End If
        Next Requirement
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = UNIX_MISUSE_WORK_LIMIT
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex FlowIndex
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(FlowIndex, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As UnixMisuseFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, CurrentPhase
    Dim As IntegralValueFlow Flow
    For CallSlot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "Unix API call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        If Calls.Nodes(CallSlot).SourceAmbiguous Then _
            FailureText = "Unix API selected call source is ambiguous": Exit For
        Dim As LongInt PhaseRow = Schema27Find("NP", Schema27Value(CallRow, 1))
        Dim As LongInt PhaseId = Schema27Number(PhaseRow, 2)
        If PhaseRow = 0 OrElse PhaseId < 1 Then _
            FailureText = "Unix API call phase is missing": Exit For
        If PhaseId <> CurrentPhase Then
            If IntegralFlowBuild(Calls, FlowIndex, PhaseId, Flow, _
               WorkLeft, FailureText) = 0 Then Exit For
            If Flow.Graph.HasUnknown = 0 AndAlso Flow.Graph.NodeCount > 0 Then
                If SemanticFlowBuildDominators(Flow.Graph, WorkLeft) = 0 Then
                    FailureText = "Unix API dominance analysis budget exceeded"
                    Exit For
                End If
            End If
            CurrentPhase = PhaseId
        End If
        If Len(FailureText) Then Exit For
        If Flow.Graph.HasUnknown Then Continue For
        If CheckOpen Then
            If UnixMisuseOpenCall(Calls, CallSlot, Flow, Pending(), _
               PendingCount, WorkLeft, FailureText) = 0 Then Exit For
        End If
        If CheckLine Then
            If UnixMisuseLineCall(Calls, CallSlot, Flow, Pending(), _
               PendingCount, WorkLeft, FailureText) = 0 Then Exit For
        End If
        If CheckOnce Then
            If UnixMisuseOnceCall(Calls, CallSlot, Flow, Pending(), _
               PendingCount, WorkLeft, FailureText) = 0 Then Exit For
        End If
    Next CallSlot
    If Len(FailureText) OrElse WorkLeft < 0 Then
        If Len(FailureText) = 0 Then FailureText = "Unix API analysis budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If UnixMisuseSort(Pending(), PendingCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    BeginFindingPublicationPlan WorkLeft
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next FindingIndex
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: Unix API publication budget exceeded for " + _
            RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, .RuleId, _
                .MessageText, .Category, SEVERITY_WARNING
        End With
    Next FindingIndex
End Sub

#EndIf
'' end of fb_linter_unix_api_misuse.bi
