'' Project: fb-linter
'' File: fb_linter_c_stream_rules.bi
'' Purpose: Check local C FILE stream state through compiler-owned control flow.
'' Responsibilities: C ABI identity, aliases, null/close/error state and leaks.
'' This file intentionally does NOT contain: BASIC file-number policy, source-name
'' guessing, interprocedural ownership inference or automatic edits.
'' Targets: Native FreeBASIC host build; lint subjects use shared target options.
'' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_C_STREAM_RULES_BI
#Define FB_LINTER_C_STREAM_RULES_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"

'' LLVM's unix.Stream checker follows one symbolic FILE object through aliases.
'' The local implementation keeps the same relationship explicitly instead of
'' merging pointer variables and resource state into unrelated bitsets.
Const C_STREAM_ACTION_ACQUIRE As UByte = 1
Const C_STREAM_ACTION_REOPEN As UByte = 2
Const C_STREAM_ACTION_CLOSE As UByte = 3
Const C_STREAM_ACTION_READ_CHAR As UByte = 4
Const C_STREAM_ACTION_READ_BUFFER As UByte = 5
Const C_STREAM_ACTION_READ_COUNT As UByte = 6
Const C_STREAM_ACTION_WRITE_CHAR As UByte = 7
Const C_STREAM_ACTION_WRITE As UByte = 8
Const C_STREAM_ACTION_UNGET As UByte = 9
Const C_STREAM_ACTION_SEEK As UByte = 10
Const C_STREAM_ACTION_POSITION As UByte = 11
Const C_STREAM_ACTION_RESET As UByte = 12
Const C_STREAM_ACTION_CLEAR As UByte = 13
Const C_STREAM_ACTION_QUERY_EOF As UByte = 14
Const C_STREAM_ACTION_QUERY_ERROR As UByte = 15
Const C_STREAM_ACTION_FLUSH As UByte = 16
Const C_STREAM_ACTION_FILENO As UByte = 17
Const C_STREAM_ACTION_READ_LINE As UByte = 18

Const C_STREAM_RESOURCE_CLEAR As UByte = 1
Const C_STREAM_RESOURCE_EOF As UByte = 2
Const C_STREAM_RESOURCE_INDETERMINATE As UByte = 3
Const C_STREAM_RESOURCE_OPEN_FAILED As UByte = 4
Const C_STREAM_RESOURCE_CLOSED As UByte = 5
Const C_STREAM_RESOURCE_ESCAPED As UByte = 6

'' An indeterminate position can coexist with either no indicator or FERROR.
'' EOF is represented by its own resource state because LLVM's checker treats
'' EOF plus an indeterminate position as the ordinary EOF state.
Const C_STREAM_ERROR_NONE As UByte = 1
Const C_STREAM_ERROR_FERROR As UByte = 2

Const C_STREAM_RESULT_ZERO As UByte = 1
Const C_STREAM_RESULT_POSITIVE As UByte = 2
Const C_STREAM_RESULT_NEGATIVE As UByte = 4
Const C_STREAM_RESULT_NULL As UByte = 8
Const C_STREAM_RESULT_NONNULL As UByte = 16
Const C_STREAM_RESULT_NUMERIC As UByte = _
    C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE Or C_STREAM_RESULT_NEGATIVE
Const C_STREAM_RESULT_NONZERO As UByte = _
    C_STREAM_RESULT_POSITIVE Or C_STREAM_RESULT_NEGATIVE
Const C_STREAM_RESULT_POINTER As UByte = _
    C_STREAM_RESULT_NULL Or C_STREAM_RESULT_NONNULL

Const C_STREAM_FIND_NULL As UByte = 1
Const C_STREAM_FIND_CLOSED As UByte = 2
Const C_STREAM_FIND_OPEN_FAILED As UByte = 4
Const C_STREAM_FIND_EOF As UByte = 8
Const C_STREAM_FIND_INDETERMINATE As UByte = 16
Const C_STREAM_FIND_WHENCE As UByte = 32
Const C_STREAM_FIND_LEAK As UByte = 64

Const C_STREAM_PATH_LIMIT As LongInt = 64
Const C_STREAM_ALIAS_LIMIT As LongInt = 63
Const C_STREAM_ACQUISITION_LIMIT As LongInt = 4096
Const C_STREAM_FINDING_LIMIT As LongInt = 4096
Const C_STREAM_STATE_CELL_LIMIT As LongInt = 262144
Const C_STREAM_WORK_LIMIT As LongInt = _
    48 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

Type CStreamAction
    Kind As UByte
    CallSlot As LongInt
    CallNode As LongInt
    StreamNode As LongInt
    AuxiliaryNode As LongInt
    SecondaryNode As LongInt
    ExpressionRow As LongInt
    LocationRow As LongInt
    BlockSlot As LongInt
    PhaseRow As LongInt
    ProcedureId As LongInt
    StreamSubtype As LongInt
    SuccessValues As UByte
    FailureValues As UByte
End Type

Type CStreamAcquisition
    CallNode As LongInt
    AssignmentNode As LongInt
    TargetSymbol As LongInt
    StreamSubtype As LongInt
    BlockSlot As LongInt
    PhaseRow As LongInt
End Type

Type CStreamState
    Aliases As ULongInt
    KnownNull As ULongInt
    KnownNonNull As ULongInt
    ResourceState As UByte
    IndeterminateErrors As UByte
    ResultValues As UByte
    ResultNode As LongInt
    ResultSymbol As LongInt
End Type

Type CStreamStateSet
    Count As LongInt
    Values(0 To C_STREAM_PATH_LIMIT - 1) As CStreamState
End Type

Type CStreamStateCell
    Value As CStreamState
    NextInBlock As LongInt
    BlockSlot As LongInt
End Type

Type CStreamContext
    Blocks(Any) As CompilerControlBlock
    BlockSlots(Any) As LongInt
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    Calls As SemanticCallIndex
    Actions(Any) As CStreamAction
    Acquisitions(Any) As CStreamAcquisition
    CandidateSlots(Any) As LongInt
    CandidateSymbols(0 To C_STREAM_ALIAS_LIMIT - 1) As LongInt
    IncomingHeads(Any) As LongInt
    Cells(Any) As CStreamStateCell
    Queue(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    FindingBits(Any) As UByte
    LeakBits(Any) As UByte
    BlockCount As LongInt
    AcquisitionCount As LongInt
    CandidateCount As LongInt
    CellCount As LongInt
    QueueRead As LongInt
    QueueWrite As LongInt
    QueueCount As LongInt
End Type

Declare Function CStreamEvaluateNode(ByVal NodeId As LongInt, _
    ByRef States As CStreamStateSet, ByRef Context As CStreamContext, _
    ByVal AcquisitionNode As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
Declare Sub CStreamConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As CStreamContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, _
    ByRef WorkLeft As LongInt)

'' -------------------------------------------------------------------------
'' Exact imported C signatures
'' -------------------------------------------------------------------------

Private Function CStreamProcedureRow(ByVal ProcedureId As LongInt) As LongInt
    If ProcedureId < 1 Then Return 0
    Return Schema27Find("F", LTrim(Str(ProcedureId)))
End Function

Private Function CStreamProcedureShape(ByVal ProcedureId As LongInt, _
    ByRef KindText As String, ByRef ParameterCount As LongInt) As Integer
    Dim As LongInt RowIndex = CStreamProcedureRow(ProcedureId)
    If RowIndex = 0 OrElse Schema27Value(RowIndex, 3) <> "cdecl" Then Return 0
    KindText = Schema27Value(RowIndex, 2)
    ParameterCount = Schema27Number(RowIndex, 4)
    Return (KindText = "function" OrElse KindText = "sub")
End Function

Private Function CStreamExternalAlias(ByRef Context As CStreamContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String
    Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
        CallSlot, WorkLeft, FailureText, -1)
    If Len(AliasText) > 0 OrElse WorkLeft < 0 Then Return AliasText
    If SemanticCallIndexLive(Context.Calls) = 0 OrElse CallSlot < 1 OrElse _
       CallSlot > Context.Calls.NodeCount Then Return ""

    '' fprintf and fscanf are the two variadic functions in the upstream
    '' stream contract. The shared native-call query intentionally accepts
    '' only fixed signatures, so validate this narrow C ABI exception here.
    Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
    Dim As String IdentityText = Schema27Value(CallRow, 1)
    Dim As String SymbolText = Schema27Value(CallRow, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
    Dim As LongInt ProcedureRow = Schema27Find("F", SymbolText)
    AliasText = LCase(Schema27Value(SymbolRow, 15))
    If AliasText <> "fprintf" AndAlso AliasText <> "fscanf" Then Return ""
    If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       Schema27Property(IdentityText, "call-kind") <> "direct" OrElse _
       Context.Calls.Nodes(CallSlot).LeftSlot <> 0 OrElse _
       Schema27Value(SymbolRow, 3) <> "procedure" OrElse _
       Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Value(ProcedureRow, 3) <> "cdecl" OrElse _
       Schema27Find("G", SymbolText, "-1") = 0 OrElse _
       Schema27Number(ProcedureRow, 6) <> 0 Then Return ""
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C stream procedure-body budget exceeded", FailureText) = 0 Then _
            Return ""
        If Schema27Value(BodyRow, 1) = SymbolText Then Return ""
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Dim As String LinkageText = Schema27Value(Schema27Find( _
        "K", "symbol", SymbolText, "procedure-linkage"), 4)
    If LinkageText <> "c" AndAlso LinkageText <> "basic" Then Return ""
    Return AliasText
End Function

Private Function CStreamType(ByVal SymbolId As LongInt, ByRef PrimitiveText As String, _
    ByRef SubtypeId As LongInt, ByRef PointerDepth As LongInt, _
    ByRef StorageBytes As LongInt) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", LTrim(Str(SymbolId)), "value")
    If TypeRow = 0 Then Return 0
    PrimitiveText = Schema27Value(TypeRow, 4)
    SubtypeId = Schema27Number(TypeRow, 5)
    PointerDepth = Schema27Number(TypeRow, 6)
    StorageBytes = Schema27Number(TypeRow, 9)
    Return -1
End Function

Private Function CStreamPointerType(ByVal SymbolId As LongInt, _
    ByRef SubtypeId As LongInt) As Integer
    Dim As String PrimitiveText
    Dim As LongInt PointerDepth, StorageBytes
    If CStreamType(SymbolId, PrimitiveText, SubtypeId, PointerDepth, StorageBytes) = 0 Then Return 0
    '' Several Unix CRT headers intentionally expose FILE through a forward
    '' declaration. The compiler preserves that distinction as fwdref while
    '' Windows exports the completed UDT as type; both are one typed pointer
    '' and the shared subtype identity still proves all arguments agree.
    If (PrimitiveText <> "type" AndAlso PrimitiveText <> "fwdref") OrElse _
       SubtypeId < 1 OrElse PointerDepth <> 1 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(Schema27Find("NT", "symbol", _
        LTrim(Str(SymbolId)), "value")).ModuleOrdinal
    Return (StorageBytes = Schema27Number(Schema27Find("Q", _
        LTrim(Str(ModuleOrdinal))), 6))
End Function

Private Function CStreamReturnPointer(ByVal ProcedureId As LongInt, _
    ByRef SubtypeId As LongInt) As Integer
    Return CStreamPointerType(ProcedureId, SubtypeId)
End Function

Private Function CStreamFormalSymbol(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As LongInt
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    If FormalRow = 0 OrElse Schema27Value(FormalRow, 4) <> "byval" Then Return 0
    Return Schema27Number(FormalRow, 2)
End Function

Private Function CStreamFormalPointer(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt, ByRef SubtypeId As LongInt) As Integer
    Dim As LongInt SymbolId = CStreamFormalSymbol(ProcedureId, Ordinal)
    If SymbolId = 0 Then Return 0
    Return CStreamPointerType(SymbolId, SubtypeId)
End Function

Private Function CStreamFormalMatches(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt, ByVal KindText As String) As Integer
    Return SemanticCallFormal(ProcedureId, Ordinal, KindText)
End Function

Private Function CStreamFormalIsVararg(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As Integer
    Dim As LongInt FormalRow = _
        Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    If FormalRow = 0 Then Return 0
    '' The compiler represents C's trailing ellipsis as a real formal row.
    '' Requiring that row keeps a fixed two-argument lookalike from acquiring
    '' the permissive call matching needed by fprintf and fscanf.
    Return (Schema27Value(FormalRow, 4) = "vararg")
End Function

Private Function CStreamFormalEffectiveType(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt, ByRef PrimitiveText As String, _
    ByRef SubtypeId As LongInt, ByRef PointerDepth As LongInt, _
    ByRef StorageBytes As LongInt, ByRef TypeRow As LongInt) As Integer
    Dim As LongInt FormalRow = _
        Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    If FormalRow = 0 Then Return 0
    Dim As String PassingMode = Schema27Value(FormalRow, 4)
    If PassingMode <> "byval" AndAlso PassingMode <> "byref" Then Return 0
    TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If TypeRow = 0 Then Return 0
    PrimitiveText = Schema27Value(TypeRow, 4)
    SubtypeId = Schema27Number(TypeRow, 5)
    PointerDepth = Schema27Number(TypeRow, 6)
    StorageBytes = Schema27Number(TypeRow, 9)
    If PassingMode = "byref" Then PointerDepth += 1
    Return -1
End Function

Private Function CStreamFormalSignedInteger(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As Integer
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes, TypeRow
    If CStreamFormalEffectiveType(ProcedureId, Ordinal, PrimitiveText, _
       SubtypeId, PointerDepth, StorageBytes, TypeRow) = 0 Then Return 0
    Return (PointerDepth = 0 AndAlso SubtypeId = 0 AndAlso _
        StorageBytes >= 1 AndAlso StorageBytes <= 8 AndAlso _
        Schema20Choice(PrimitiveText, _
            "|byte|short|long|integer|longint|") <> 0)
End Function

Private Function CStreamFormalCharacterAddress(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As Integer
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes, TypeRow
    If CStreamFormalEffectiveType(ProcedureId, Ordinal, PrimitiveText, _
       SubtypeId, PointerDepth, StorageBytes, TypeRow) = 0 Then Return 0
    Return (PointerDepth = 2 AndAlso SubtypeId = 0 AndAlso _
        Schema20Choice(PrimitiveText, "|zstring|byte|ubyte|") <> 0)
End Function

Private Function CStreamFormalSizeAddress(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As Integer
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes, TypeRow
    If CStreamFormalEffectiveType(ProcedureId, Ordinal, PrimitiveText, _
       SubtypeId, PointerDepth, StorageBytes, TypeRow) = 0 Then Return 0
    Dim As LongInt TargetRow = Schema27Find("Q", _
        LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)))
    Return (PointerDepth = 1 AndAlso SubtypeId = 0 AndAlso _
        StorageBytes = Schema27Number(TargetRow, 6) AndAlso _
        Schema20Choice(PrimitiveText, _
            "|ubyte|ushort|ulong|uinteger|ulongint|") <> 0)
End Function

Private Function CStreamResultIsInteger(ByVal ProcedureId As LongInt) As Integer
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes
    If CStreamType(ProcedureId, PrimitiveText, SubtypeId, PointerDepth, StorageBytes) = 0 Then Return 0
    Return (PointerDepth = 0 AndAlso SubtypeId = 0 AndAlso StorageBytes = 4 AndAlso _
        (PrimitiveText = "long" OrElse PrimitiveText = "integer"))
End Function

Private Function CStreamResultIsSignedInteger( _
    ByVal ProcedureId As LongInt) As Integer
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes
    If CStreamType(ProcedureId, PrimitiveText, SubtypeId, _
       PointerDepth, StorageBytes) = 0 Then Return 0
    Return (PointerDepth = 0 AndAlso SubtypeId = 0 AndAlso _
        StorageBytes >= 1 AndAlso StorageBytes <= 8 AndAlso _
        Schema20Choice(PrimitiveText, _
            "|byte|short|long|integer|longint|") <> 0)
End Function

Private Function CStreamResultIsSize(ByVal ProcedureId As LongInt) As Integer
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes
    If CStreamType(ProcedureId, PrimitiveText, SubtypeId, PointerDepth, StorageBytes) = 0 Then Return 0
    If PointerDepth <> 0 OrElse SubtypeId <> 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", LTrim(Str(ProcedureId)), "value")
    Dim As LongInt TargetRow = Schema27Find("Q", _
        LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)))
    Return (StorageBytes = Schema27Number(TargetRow, 6) AndAlso _
        Schema20Choice(PrimitiveText, "|ubyte|ushort|ulong|uinteger|ulongint|") <> 0)
End Function

Private Function CStreamResultIsCharacterPointer(ByVal ProcedureId As LongInt) As Integer
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes
    If CStreamType(ProcedureId, PrimitiveText, SubtypeId, PointerDepth, StorageBytes) = 0 Then Return 0
    Return (PointerDepth = 1 AndAlso SubtypeId = 0 AndAlso _
        Schema20Choice(PrimitiveText, "|zstring|byte|ubyte|") <> 0)
End Function

Private Function CStreamSignature(ByVal ProcedureId As LongInt, _
    ByRef AliasText As String, ByRef ActionKind As UByte, _
    ByRef StreamOrdinal As LongInt, ByRef StreamSubtype As LongInt) As Integer
    Dim As String ProcedureKind
    Dim As LongInt ParameterCount, ReturnSubtype, FormalSubtype
    If CStreamProcedureShape(ProcedureId, ProcedureKind, ParameterCount) = 0 Then Return 0
    AliasText = LCase(AliasText)
    StreamOrdinal = -1: ActionKind = 0: StreamSubtype = 0
    Select Case AliasText
    Case "fopen", "fopen64"
        If ProcedureKind <> "function" OrElse ParameterCount <> 2 OrElse _
           CStreamReturnPointer(ProcedureId, ReturnSubtype) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 0, "char") = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 1, "char") = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_ACQUIRE: StreamSubtype = ReturnSubtype
    Case "fdopen"
        If ProcedureKind <> "function" OrElse ParameterCount <> 2 OrElse _
           CStreamReturnPointer(ProcedureId, ReturnSubtype) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 0, "int") = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 1, "char") = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_ACQUIRE: StreamSubtype = ReturnSubtype
    Case "tmpfile"
        If ProcedureKind <> "function" OrElse ParameterCount <> 0 OrElse _
           CStreamReturnPointer(ProcedureId, ReturnSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_ACQUIRE: StreamSubtype = ReturnSubtype
    Case "freopen", "freopen64"
        If ProcedureKind <> "function" OrElse ParameterCount <> 3 OrElse _
           CStreamReturnPointer(ProcedureId, ReturnSubtype) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 0, "char") = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 1, "char") = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 2, FormalSubtype) = 0 OrElse _
           FormalSubtype <> ReturnSubtype Then Return 0
        ActionKind = C_STREAM_ACTION_REOPEN: StreamOrdinal = 2
        StreamSubtype = ReturnSubtype
    Case "fclose"
        If ProcedureKind <> "function" OrElse ParameterCount <> 1 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_CLOSE: StreamOrdinal = 0
        StreamSubtype = FormalSubtype
    Case "fread", "fwrite"
        If ProcedureKind <> "function" OrElse ParameterCount <> 4 OrElse _
           CStreamResultIsSize(ProcedureId) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 0, "ptr") = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 1, "size") = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 2, "size") = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 3, FormalSubtype) = 0 Then Return 0
        ActionKind = IIf(AliasText = "fread", C_STREAM_ACTION_READ_COUNT, _
            C_STREAM_ACTION_WRITE)
        StreamOrdinal = 3: StreamSubtype = FormalSubtype
    Case "fgetc", "getc"
        If ProcedureKind <> "function" OrElse ParameterCount <> 1 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_READ_CHAR: StreamOrdinal = 0
        StreamSubtype = FormalSubtype
    Case "fgets"
        If ProcedureKind <> "function" OrElse ParameterCount <> 3 OrElse _
           CStreamResultIsCharacterPointer(ProcedureId) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 0, "char") = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 1, "int") = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 2, FormalSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_READ_BUFFER: StreamOrdinal = 2
        StreamSubtype = FormalSubtype
    Case "fputc", "putc"
        If ProcedureKind <> "function" OrElse ParameterCount <> 2 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 0, "int") = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 1, FormalSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_WRITE_CHAR: StreamOrdinal = 1
        StreamSubtype = FormalSubtype
    Case "fputs"
        If ProcedureKind <> "function" OrElse ParameterCount <> 2 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 0, "char") = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 1, FormalSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_WRITE: StreamOrdinal = 1
        StreamSubtype = FormalSubtype
    Case "fprintf", "fscanf"
        If ProcedureKind <> "function" OrElse ParameterCount <> 3 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 1, "char") = 0 OrElse _
           CStreamFormalIsVararg(ProcedureId, 2) = 0 Then Return 0
        ActionKind = IIf(AliasText = "fscanf", C_STREAM_ACTION_READ_COUNT, _
            C_STREAM_ACTION_WRITE)
        StreamOrdinal = 0: StreamSubtype = FormalSubtype
    Case "vfprintf", "vfscanf"
        If ProcedureKind <> "function" OrElse ParameterCount <> 3 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 1, "char") = 0 Then Return 0
        ActionKind = IIf(AliasText = "vfscanf", C_STREAM_ACTION_READ_COUNT, _
            C_STREAM_ACTION_WRITE)
        StreamOrdinal = 0: StreamSubtype = FormalSubtype
    Case "ungetc"
        If ProcedureKind <> "function" OrElse ParameterCount <> 2 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 0, "int") = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 1, FormalSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_UNGET: StreamOrdinal = 1
        StreamSubtype = FormalSubtype
    Case "getdelim", "getline"
        Dim As LongInt ExpectedParameters = IIf(AliasText = "getdelim", 4, 3)
        Dim As LongInt ExpectedStream = ExpectedParameters - 1
        If ProcedureKind <> "function" OrElse _
           ParameterCount <> ExpectedParameters OrElse _
           CStreamResultIsSignedInteger(ProcedureId) = 0 OrElse _
           CStreamFormalCharacterAddress(ProcedureId, 0) = 0 OrElse _
           CStreamFormalSizeAddress(ProcedureId, 1) = 0 OrElse _
           (AliasText = "getdelim" AndAlso _
            CStreamFormalMatches(ProcedureId, 2, "int") = 0) OrElse _
           CStreamFormalPointer(ProcedureId, ExpectedStream, FormalSubtype) = 0 Then _
            Return 0
        ActionKind = C_STREAM_ACTION_READ_LINE
        StreamOrdinal = ExpectedStream: StreamSubtype = FormalSubtype
    Case "fseek", "fseeko"
        If ProcedureKind <> "function" OrElse ParameterCount <> 3 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 OrElse _
           CStreamFormalSignedInteger(ProcedureId, 1) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 2, "int") = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_SEEK: StreamOrdinal = 0
        StreamSubtype = FormalSubtype
    Case "ftell", "ftello", "fgetpos"
        If ProcedureKind <> "function" OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 Then Return 0
        If AliasText = "fgetpos" Then
            If ParameterCount <> 2 OrElse _
               CStreamResultIsInteger(ProcedureId) = 0 OrElse _
               CStreamFormalMatches(ProcedureId, 1, "ptr") = 0 Then Return 0
        ElseIf ParameterCount <> 1 OrElse _
               CStreamResultIsSignedInteger(ProcedureId) = 0 Then
            Return 0
        End If
        ActionKind = C_STREAM_ACTION_POSITION: StreamOrdinal = 0
        StreamSubtype = FormalSubtype
    Case "fsetpos"
        If ProcedureKind <> "function" OrElse ParameterCount <> 2 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 OrElse _
           CStreamFormalMatches(ProcedureId, 1, "ptr") = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_RESET: StreamOrdinal = 0
        StreamSubtype = FormalSubtype
    Case "rewind"
        If ProcedureKind <> "sub" OrElse ParameterCount <> 1 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_RESET: StreamOrdinal = 0
        StreamSubtype = FormalSubtype
    Case "clearerr"
        If ProcedureKind <> "sub" OrElse ParameterCount <> 1 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 Then Return 0
        ActionKind = C_STREAM_ACTION_CLEAR: StreamOrdinal = 0
        StreamSubtype = FormalSubtype
    Case "feof", "ferror", "fileno", "fflush"
        If ProcedureKind <> "function" OrElse ParameterCount <> 1 OrElse _
           CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           CStreamFormalPointer(ProcedureId, 0, FormalSubtype) = 0 Then Return 0
        Select Case AliasText
        Case "feof": ActionKind = C_STREAM_ACTION_QUERY_EOF
        Case "ferror": ActionKind = C_STREAM_ACTION_QUERY_ERROR
        Case "fileno": ActionKind = C_STREAM_ACTION_FILENO
        Case Else: ActionKind = C_STREAM_ACTION_FLUSH
        End Select
        StreamOrdinal = 0: StreamSubtype = FormalSubtype
    End Select
    Return (ActionKind <> 0)
End Function

'' -------------------------------------------------------------------------
'' Selected call and acquisition index
'' -------------------------------------------------------------------------

Private Function CStreamContainsNode(ByVal AncestorId As LongInt, _
    ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        If NodeId = AncestorId Then Return -1
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Depth += 1
        If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        NodeId = ContractNodes(NodeId).ParentId
    Loop
    Return 0
End Function

Private Function CStreamAssignmentForCall(ByVal CallNode As LongInt, _
    ByRef TargetSymbol As LongInt, ByRef WorkLeft As LongInt) As LongInt
    TargetSymbol = 0
    If CallNode < 1 OrElse CallNode > UBound(ContractNodes) Then Return 0
    '' RootId names the whole statement tree. Acquisitions normally sit under
    '' its assignment child, so locate that direct value owner through only
    '' the built-in conversion wrappers that preserve pointer identity.
    Dim As LongInt AssignmentNode = ContractNodes(CallNode).ParentId
    Dim As LongInt ValueNode = CallNode, Depth
    Do While AssignmentNode > 0 AndAlso _
             AssignmentNode <= UBound(ContractNodes) AndAlso _
             ContractNodes(AssignmentNode).ClassId = _
                 FBLINT_SEMANTIC_NODE_CLASS_CONV
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Depth += 1
        If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
           ContractNodes(AssignmentNode).LeftId <> ValueNode Then
            WorkLeft = -1
            Return 0
        End If
        ValueNode = AssignmentNode
        AssignmentNode = ContractNodes(AssignmentNode).ParentId
    Loop
    If AssignmentNode < 1 OrElse AssignmentNode > UBound(ContractNodes) OrElse _
       ContractNodes(AssignmentNode).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
       ContractNodes(AssignmentNode).RightId <> ValueNode Then Return 0
    TargetSymbol = PointerLifetimeAliasVariable( _
        ContractNodes(AssignmentNode).LeftId, WorkLeft)
    If TargetSymbol < 1 Then Return 0
    Return AssignmentNode
End Function

Private Function CStreamCandidateProcedure(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    Dim As Integer Depth
    Do While Depth <= MEMORY_SEMANTIC_DEPTH_LIMIT
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C stream lexical-owner budget exceeded"
            Return 0
        End If
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(OwnerId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
            '' FBC gives block-local declarations a chain of scope symbols
            '' rather than making the procedure their immediate owner.
            If .ClassId <> 15 Then Return 0
            OwnerId = .OwnerId
        End With
        Depth += 1
    Loop
    WorkLeft = -1
    FailureText = "C stream lexical-owner depth exceeded"
    Return 0
End Function

Private Function CStreamCandidateType(ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt, ByVal StreamSubtype As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       ProcedureId < 1 OrElse StreamSubtype < 1 Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .SubTypeId <> StreamSubtype OrElse _
           .ArrayRank <> 0 OrElse .StorageText <> "local" Then Return 0
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Rejected) <> 0 Then Return 0
        Dim As LongInt BaseTypeCode
        Dim As Integer PointerDepth
        If FblintSemanticCompilerPointerTypeInfo(.DataTypeId, _
           BaseTypeCode, PointerDepth) = 0 Then Return 0
        If PointerDepth <> 1 Then Return 0
    End With
    Return (CStreamCandidateProcedure(SymbolId, WorkLeft, FailureText) = _
        ProcedureId)
End Function

Private Function CStreamBuildCandidates(ByRef Context As CStreamContext, _
    ByVal ProcedureId As LongInt, ByVal StreamSubtype As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.CandidateSlots(0 To UBound(ContractSymbols))
    Context.CandidateCount = 0
    For Index As LongInt = 0 To C_STREAM_ALIAS_LIMIT - 1
        Context.CandidateSymbols(Index) = 0
    Next Index
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "C stream candidate budget exceeded": Return 0
        If CStreamCandidateType(SymbolId, ProcedureId, StreamSubtype, _
           WorkLeft, FailureText) = 0 Then
            If WorkLeft < 0 Then Return 0
            Continue For
        End If
        If Context.CandidateCount >= C_STREAM_ALIAS_LIMIT Then
            FailureText = "C stream local alias limit exceeded"
            Return 0
        End If
        Context.CandidateSymbols(Context.CandidateCount) = SymbolId
        Context.CandidateCount += 1
        Context.CandidateSlots(SymbolId) = Context.CandidateCount
    Next SymbolId
    Return -1
End Function

Private Function CStreamIndexBlockSlots(ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.BlockSlots(0 To UBound(ContractNodes))
    For Slot As LongInt = 1 To Context.BlockCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C stream block-index budget exceeded"
            Return 0
        End If
        Dim As LongInt NodeId = _
            Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        If NodeId < 1 OrElse NodeId > UBound(Context.BlockSlots) OrElse _
           Context.BlockSlots(NodeId) <> 0 Then
            FailureText = "C stream control-block identity is invalid"
            Return 0
        End If
        Context.BlockSlots(NodeId) = Slot
    Next Slot
    Return -1
End Function

Private Function CStreamArgumentNode(ByRef Context As CStreamContext, _
    ByVal CallSlot As LongInt, ByVal Ordinal As LongInt, _
    ByRef NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    NodeId = 0
    Dim As LongInt ArgumentSlot
    Dim As SemanticExpressionFact Fact
    If SemanticCallArgument(Context.Calls, CallSlot, Ordinal, ArgumentSlot, _
       Fact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt ValueSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Context.Calls.NodeCount Then
        FailureText = "C stream argument has no selected value"
        Return 0
    End If
    NodeId = Schema27Number(Context.Calls.Nodes(ValueSlot).RowIndex, 1)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        FailureText = "C stream argument node is out of range"
        Return 0
    End If
    Return -1
End Function

Private Function CStreamCallLocation(ByRef Context As CStreamContext, _
    ByVal CallSlot As LongInt, ByVal CallNode As LongInt, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticCallMappedTargetLocation(Context.Calls, CallSlot, LocationRow, _
       WorkLeft, FailureText) = 0 Then Return 0
    If LocationRow > 0 Then Return -1
    If Context.Calls.Nodes(CallSlot).ExpressionId > 0 Then Return -1

    '' A discarded function result is represented as a statement-root CALL.
    '' Such a node deliberately has no E/source-expression row, but its exact
    '' referenced procedure still owns a B/LOC range inside the source
    '' statement. Recover that compiler-owned range without guessing from text.
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(CallNode)))
    Dim As String StatementText = Schema27Value(OwnerRow, 3)
    If Len(StatementText) = 0 Then Return -1
    Dim As LongInt StatementLocation = _
        Schema27Find("LOC", "statement", StatementText, "range")
    If Schema27Value(StatementLocation, 11) <> "mapped" Then
        '' Macro-expanded statement roots have no direct physical LOC. Walk
        '' their accepted expansion chain to the outermost physical invocation
        '' just as the shared expression reporter does.
        Dim As LongInt OriginRow = _
            Schema27Find("MR", "statement", StatementText, "start")
        Dim As LongInt MacroRow = _
            Schema27Find("MI", Schema27Value(OriginRow, 3))
        Dim As LongInt StepsLeft = Schema27Count("MI")
        Do While MacroRow > 0 AndAlso StepsLeft > 0
            If SemanticValueSpendWork(WorkLeft, _
               "C stream macro-site budget exceeded", FailureText) = 0 Then _
                Return 0
            StepsLeft -= 1
            If Schema27Number(MacroRow, 9) = 1 Then
                LocationRow = MacroRow
                Return -1
            End If
            MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
        Loop
        Return -1
    End If

    Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
    Dim As String ProcedureText = Schema27Value(CallRow, 9)
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C stream call-site budget exceeded", FailureText) = 0 Then Return 0
        BindingOrdinal += 1
        If Schema27Rows(RowIndex).ModuleOrdinal = _
           Schema27Rows(CallRow).ModuleOrdinal AndAlso _
           Schema27Value(RowIndex, 1) = ProcedureText AndAlso _
           Schema27Value(RowIndex, 2) = "reference" Then
            Dim As String BindingText = LTrim(Str(BindingOrdinal))
            If Schema27Value(Schema27Find("OWN", "binding", BindingText), 3) = _
               StatementText Then
                Dim As LongInt BindingLocation = _
                    Schema27Find("LOC", "binding", BindingText, "range")
                If Schema27Value(BindingLocation, 11) = "mapped" AndAlso _
                   Schema27Value(BindingLocation, 4) = _
                       Schema27Value(StatementLocation, 4) AndAlso _
                   Schema27Number(BindingLocation, 9) >= _
                       Schema27Number(StatementLocation, 9) AndAlso _
                   Schema27Number(BindingLocation, 10) <= _
                       Schema27Number(StatementLocation, 10) Then
                    If LocationRow > 0 Then
                        FailureText = _
                            "C stream statement call has ambiguous target locations"
                        Return 0
                    End If
                    LocationRow = BindingLocation
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CStreamLocationSite(ByVal LocationRow As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt) As Integer
    SitePath = "": SiteLine = 0: SiteColumn = 0
    If LocationRow < 1 Then Return 0
    If Schema27Value(LocationRow, 0) = "MI" Then
        If Schema27Number(LocationRow, 9) <> 1 Then Return 0
        SitePath = Schema27Value(LocationRow, 10)
        SiteLine = Schema27Number(LocationRow, 11)
        SiteColumn = Schema27Number(LocationRow, 12) + 1
        If Len(SitePath) = 0 OrElse SiteLine < 1 OrElse _
           SiteLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
           SiteColumn < 1 OrElse _
           SiteColumn > CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
        Return -1
    End If
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = _
        Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = _
        Schema27Find("FILE", Schema27Value(SourceRow, 3))
    SiteLine = Schema27Number(LocationRow, 5)
    SiteColumn = Schema27Number(LocationRow, 6) + 1
    If SourceRow = 0 OrElse FileRow = 0 OrElse _
       SiteLine < 1 OrElse SiteLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       SiteColumn < 1 OrElse SiteColumn > CONSTRUCT_METRIC_POSITION_LIMIT Then _
        Return 0
    SitePath = Schema27Value(FileRow, 2)
    Return (Len(SitePath) > 0)
End Function

Private Function CStreamIndexActionOperands(ByRef Context As CStreamContext, _
    ByVal CallSlot As LongInt, ByVal ActionKind As UByte, _
    ByVal StreamOrdinal As LongInt, ByRef AliasText As String, _
    ByRef StreamNode As LongInt, ByRef AuxiliaryNode As LongInt, _
    ByRef SecondaryNode As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If StreamOrdinal >= 0 AndAlso CStreamArgumentNode(Context, CallSlot, _
       StreamOrdinal, StreamNode, WorkLeft, FailureText) = 0 Then Return 0
    Select Case ActionKind
    Case C_STREAM_ACTION_SEEK
        Return CStreamArgumentNode(Context, CallSlot, 2, AuxiliaryNode, _
            WorkLeft, FailureText)
    Case C_STREAM_ACTION_UNGET
        Return CStreamArgumentNode(Context, CallSlot, 0, AuxiliaryNode, _
            WorkLeft, FailureText)
    Case C_STREAM_ACTION_READ_COUNT
        If LCase(AliasText) <> "fread" Then Return -1
    Case C_STREAM_ACTION_WRITE
        If LCase(AliasText) <> "fwrite" Then Return -1
    Case Else
        Return -1
    End Select
    If CStreamArgumentNode(Context, CallSlot, 1, AuxiliaryNode, _
       WorkLeft, FailureText) = 0 Then Return 0
    Return CStreamArgumentNode(Context, CallSlot, 2, SecondaryNode, _
        WorkLeft, FailureText)
End Function

Private Sub CStreamActionResultClasses(ByVal ActionKind As UByte, _
    ByRef AliasText As String, ByRef SuccessValues As UByte, _
    ByRef FailureValues As UByte)
    SuccessValues = 0: FailureValues = 0
    Select Case ActionKind
    Case C_STREAM_ACTION_ACQUIRE, C_STREAM_ACTION_REOPEN, _
         C_STREAM_ACTION_READ_BUFFER
        SuccessValues = C_STREAM_RESULT_NONNULL
        FailureValues = C_STREAM_RESULT_NULL
    Case C_STREAM_ACTION_READ_LINE, C_STREAM_ACTION_READ_CHAR, _
         C_STREAM_ACTION_UNGET
        SuccessValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
        FailureValues = C_STREAM_RESULT_NEGATIVE
    Case C_STREAM_ACTION_CLOSE, C_STREAM_ACTION_SEEK, _
         C_STREAM_ACTION_FLUSH
        SuccessValues = C_STREAM_RESULT_ZERO
        FailureValues = C_STREAM_RESULT_NEGATIVE
    Case C_STREAM_ACTION_READ_COUNT
        SuccessValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
        If LCase(AliasText) = "fscanf" OrElse LCase(AliasText) = "vfscanf" Then
            FailureValues = C_STREAM_RESULT_NEGATIVE
        Else
            FailureValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
        End If
    Case C_STREAM_ACTION_WRITE_CHAR, C_STREAM_ACTION_WRITE, _
         C_STREAM_ACTION_FILENO
        SuccessValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
        FailureValues = C_STREAM_RESULT_NEGATIVE
    Case C_STREAM_ACTION_POSITION
        If LCase(AliasText) = "fgetpos" Then
            '' ISO C specifies zero on success and nonzero on failure.
            '' Unlike ftell, the failure value is not restricted to -1.
            SuccessValues = C_STREAM_RESULT_ZERO
            FailureValues = C_STREAM_RESULT_NONZERO
        Else
            SuccessValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
            FailureValues = C_STREAM_RESULT_NEGATIVE
        End If
    End Select
End Sub

Private Function CStreamIndexActions(ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then Return 0
    ReDim Context.Actions(0 To UBound(ContractNodes))
    ReDim Context.Acquisitions(0 To C_STREAM_ACQUISITION_LIMIT)
    ReDim Context.FindingBits(0 To UBound(ContractNodes))
    ReDim Context.LeakBits(0 To UBound(ContractNodes))
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "C stream call budget exceeded": Return 0
        Dim As LongInt RowIndex = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(RowIndex, 4) <> 9 Then Continue For
        Dim As String AliasText = CStreamExternalAlias(Context, _
            CallSlot, WorkLeft, FailureText)
        If WorkLeft < 0 Then Return 0
        If Len(AliasText) = 0 Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 9)
        Dim As UByte ActionKind
        Dim As LongInt StreamOrdinal, StreamSubtype
        If CStreamSignature(ProcedureId, AliasText, ActionKind, _
           StreamOrdinal, StreamSubtype) = 0 Then Continue For
        If Context.Calls.Nodes(CallSlot).SourceAmbiguous Then
            FailureText = "selected C stream call has ambiguous source observations"
            Return 0
        End If
        Dim As LongInt CallNode = Schema27Number(RowIndex, 1)
        If CallNode < 1 OrElse CallNode > UBound(Context.Actions) OrElse _
           Context.Actions(CallNode).Kind <> 0 Then
            FailureText = "C stream call identity is duplicated or out of range"
            Return 0
        End If
        Dim As LongInt ActionRootNode = ContractNodes(CallNode).RootId
        Dim As LongInt ActionBlockSlot, ActionPhaseRow
        If ActionRootNode > 0 AndAlso _
           ActionRootNode <= UBound(Context.BlockSlots) Then _
            ActionBlockSlot = Context.BlockSlots(ActionRootNode)
        If ActionBlockSlot > 0 Then _
            ActionPhaseRow = Context.Blocks(ActionBlockSlot).PhaseRow
        Dim As Integer ActionAnalyzable
        If ActionBlockSlot > 0 AndAlso _
           Context.Reachable(ActionBlockSlot) <> 0 AndAlso _
           ActionPhaseRow > 0 AndAlso _
           ActionPhaseRow <= UBound(Context.UnknownPhases) AndAlso _
           Context.UnknownPhases(ActionPhaseRow) = 0 Then _
            ActionAnalyzable = -1
        Dim As LongInt ExpressionRow = Schema27Find("E", _
            LTrim(Str(Context.Calls.Nodes(CallSlot).ExpressionId)))
        Dim As LongInt LocationRow
        If CStreamCallLocation(Context, CallSlot, CallNode, LocationRow, _
           WorkLeft, FailureText) = 0 Then Return 0
        If ExpressionRow = 0 Then
            Dim As String SitePath
            Dim As LongInt SiteLine, SiteColumn
            If CStreamLocationSite(LocationRow, SitePath, SiteLine, SiteColumn) = 0 Then
                FailureText = "C stream statement call has no physical target location"
                Return 0
            End If
        End If
        Dim As LongInt StreamNode, AuxiliaryNode, SecondaryNode
        If CStreamIndexActionOperands(Context, CallSlot, ActionKind, _
           StreamOrdinal, AliasText, StreamNode, AuxiliaryNode, _
           SecondaryNode, WorkLeft, FailureText) = 0 Then Return 0
        Dim As UByte SuccessValues, FailureValues
        CStreamActionResultClasses ActionKind, AliasText, SuccessValues, _
            FailureValues
        With Context.Actions(CallNode)
            .Kind = ActionKind: .CallSlot = CallSlot: .CallNode = CallNode
            .StreamNode = StreamNode: .AuxiliaryNode = AuxiliaryNode
            .SecondaryNode = SecondaryNode: .ExpressionRow = ExpressionRow
            .LocationRow = LocationRow
            .BlockSlot = ActionBlockSlot: .PhaseRow = ActionPhaseRow
            .ProcedureId = ProcedureId: .StreamSubtype = StreamSubtype
            .SuccessValues = SuccessValues: .FailureValues = FailureValues
        End With
        If ActionAnalyzable AndAlso _
           ActionKind <> C_STREAM_ACTION_FLUSH AndAlso StreamNode > 0 AndAlso _
           PointerFlowZero(StreamNode, WorkLeft) Then _
            Context.FindingBits(CallNode) Or= C_STREAM_FIND_NULL
        If ActionAnalyzable AndAlso ActionKind = C_STREAM_ACTION_SEEK Then
            Dim As ULongInt WhenceMagnitude
            Dim As Integer WhenceNegative
            If MemorySizeInteger(AuxiliaryNode, WhenceMagnitude, WhenceNegative) AndAlso _
               (WhenceNegative OrElse WhenceMagnitude > 2) Then _
                Context.FindingBits(CallNode) Or= C_STREAM_FIND_WHENCE
        End If
        If ActionKind <> C_STREAM_ACTION_ACQUIRE Then Continue For
        Dim As LongInt TargetSymbol
        Dim As LongInt AssignmentNode = _
            CStreamAssignmentForCall(CallNode, TargetSymbol, WorkLeft)
        If WorkLeft < 0 Then FailureText = "C stream acquisition ownership budget exceeded": Return 0
        If AssignmentNode = 0 Then
            '' A discarded open result cannot be closed. Calls nested inside an
            '' unmodelled consumer are left to escape handling instead.
            If ActionAnalyzable AndAlso _
               ContractNodes(CallNode).RootId = CallNode Then _
                Context.LeakBits(CallNode) = C_STREAM_FIND_LEAK
            Continue For
        End If
        If ActionAnalyzable = 0 Then Continue For
        Dim As LongInt ProcedureOwner = ContractNodes(AssignmentNode).OwnerId
        If CStreamCandidateType(TargetSymbol, ProcedureOwner, StreamSubtype, _
           WorkLeft, FailureText) = 0 Then
            If WorkLeft < 0 Then Return 0
            Continue For
        End If
        '' Schema row work fields are shared by bounded readers. The native-call
        '' index has already used them, so retain the owned CFG snapshot instead.
        Dim As LongInt BlockSlot = ActionBlockSlot
        If BlockSlot < 1 OrElse BlockSlot > Context.BlockCount Then
            FailureText = "C stream acquisition has no executable control block"
            Return 0
        End If
        Context.AcquisitionCount += 1
        If Context.AcquisitionCount > C_STREAM_ACQUISITION_LIMIT Then
            FailureText = "C stream acquisition limit exceeded"
            Return 0
        End If
        With Context.Acquisitions(Context.AcquisitionCount)
            .CallNode = CallNode: .AssignmentNode = AssignmentNode
            .TargetSymbol = TargetSymbol: .StreamSubtype = StreamSubtype
            .BlockSlot = BlockSlot: .PhaseRow = Context.Blocks(BlockSlot).PhaseRow
        End With
    Next CallSlot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Bounded relational state sets
'' -------------------------------------------------------------------------

Private Function CStreamStateEqual(ByRef LeftValue As CStreamState, _
    ByRef RightValue As CStreamState) As Integer
    Return (LeftValue.Aliases = RightValue.Aliases AndAlso _
        LeftValue.KnownNull = RightValue.KnownNull AndAlso _
        LeftValue.KnownNonNull = RightValue.KnownNonNull AndAlso _
        LeftValue.ResourceState = RightValue.ResourceState AndAlso _
        LeftValue.IndeterminateErrors = RightValue.IndeterminateErrors AndAlso _
        LeftValue.ResultValues = RightValue.ResultValues AndAlso _
        LeftValue.ResultNode = RightValue.ResultNode AndAlso _
        LeftValue.ResultSymbol = RightValue.ResultSymbol)
End Function

Private Sub CStreamSetClear(ByRef Values As CStreamStateSet)
    Values.Count = 0
End Sub

Private Function CStreamSetAppend(ByRef Values As CStreamStateSet, _
    ByRef Value As CStreamState, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 Then
        FailureText = "C stream path-state budget exceeded"
        Return 0
    End If
    For Index As LongInt = 0 To Values.Count - 1
        If CStreamStateEqual(Values.Values(Index), Value) Then Return -1
    Next Index
    If Values.Count >= C_STREAM_PATH_LIMIT Then
        FailureText = "C stream path-state limit exceeded"
        Return 0
    End If
    Values.Values(Values.Count) = Value
    Values.Count += 1
    Return -1
End Function

Private Function CStreamCandidateSlot(ByVal SymbolId As LongInt, _
    ByRef Context As CStreamContext) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(Context.CandidateSlots) Then Return 0
    Return Context.CandidateSlots(SymbolId)
End Function

Private Function CStreamCandidateBit(ByVal Slot As LongInt) As ULongInt
    If Slot < 1 OrElse Slot > C_STREAM_ALIAS_LIMIT Then Return 0
    Return 1ull Shl (Slot - 1)
End Function

Private Function CStreamDirectCandidate(ByVal NodeId As LongInt, _
    ByRef Context As CStreamContext, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt SymbolId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
    If SymbolId < 1 Then Return 0
    Return CStreamCandidateSlot(SymbolId, Context)
End Function

Private Function CStreamExpressionValues(ByVal NodeId As LongInt, _
    ByRef Value As CStreamState, ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt) As UByte
    If NodeId = Value.ResultNode AndAlso Value.ResultValues <> 0 Then _
        Return Value.ResultValues
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If NodeId = Value.ResultNode AndAlso Value.ResultValues <> 0 Then _
        Return Value.ResultValues
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
        If SymbolId = Value.ResultSymbol AndAlso Value.ResultValues <> 0 Then _
            Return Value.ResultValues
        Dim As LongInt Slot = CStreamCandidateSlot(SymbolId, Context)
        Dim As ULongInt BitValue = CStreamCandidateBit(Slot)
        If BitValue <> 0 Then
            Dim As UByte Result
            If Value.KnownNull And BitValue Then Result Or= C_STREAM_RESULT_NULL
            If Value.KnownNonNull And BitValue Then Result Or= C_STREAM_RESULT_NONNULL
            If Result = 0 Then Result = C_STREAM_RESULT_POINTER
            Return Result
        End If
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then Return C_STREAM_RESULT_ZERO
        If NegativeValue Then Return C_STREAM_RESULT_NEGATIVE
        Return C_STREAM_RESULT_POSITIVE
    End If
    Return 0
End Function

Private Function CStreamComparisonLiteral(ByVal NodeId As LongInt, _
    ByRef LiteralClass As UByte, ByRef WorkLeft As LongInt) As Integer
    LiteralClass = 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NodeId < 1 OrElse _
       MemorySizeInteger(NodeId, Magnitude, NegativeValue) = 0 Then Return 0
    If Magnitude = 0 Then
        LiteralClass = C_STREAM_RESULT_ZERO
        Return -1
    End If
    '' The tracked C APIs use EOF, conventionally -1, for their negative
    '' failure result. Other negative constants cannot safely refine that path.
    If NegativeValue AndAlso Magnitude = 1 Then
        LiteralClass = C_STREAM_RESULT_NEGATIVE
        Return -1
    End If
    Return 0
End Function

Private Function CStreamComparisonMask(ByVal NodeId As LongInt, _
    ByRef Value As CStreamState, ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt) As UByte
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 3
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Return 3
        Dim As String OperationText = .OperatorText
        If Schema20Choice(OperationText, _
           "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|") = 0 Then _
            Return 3
        Dim As UByte LiteralClass, SubjectValues
        If CStreamComparisonLiteral(.RightId, LiteralClass, WorkLeft) Then
            SubjectValues = _
                CStreamExpressionValues(.LeftId, Value, Context, WorkLeft)
        ElseIf CStreamComparisonLiteral(.LeftId, LiteralClass, WorkLeft) Then
            SubjectValues = _
                CStreamExpressionValues(.RightId, Value, Context, WorkLeft)
            Select Case OperationText
            Case "less-than": OperationText = "greater-than"
            Case "less-or-equal": OperationText = "greater-or-equal"
            Case "greater-than": OperationText = "less-than"
            Case "greater-or-equal": OperationText = "less-or-equal"
            End Select
        Else
            Return 3
        End If
        If SubjectValues = 0 Then Return 3
        '' Only equality gives a portable null test for a FILE pointer. A
        '' relational pointer comparison can be accepted by some FB targets,
        '' but its ordering is not evidence that either operand is null.
        If (SubjectValues And C_STREAM_RESULT_POINTER) <> 0 AndAlso _
           OperationText <> "equal" AndAlso OperationText <> "not-equal" Then _
            Return 3
        Dim As UByte TrueValues, FalseValues
        If LiteralClass = C_STREAM_RESULT_ZERO Then
            Select Case OperationText
            Case "equal"
                TrueValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_NULL
                FalseValues = C_STREAM_RESULT_POSITIVE Or _
                    C_STREAM_RESULT_NEGATIVE Or C_STREAM_RESULT_NONNULL
            Case "not-equal"
                TrueValues = C_STREAM_RESULT_POSITIVE Or _
                    C_STREAM_RESULT_NEGATIVE Or C_STREAM_RESULT_NONNULL
                FalseValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_NULL
            Case "less-than"
                TrueValues = C_STREAM_RESULT_NEGATIVE
                FalseValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
            Case "less-or-equal"
                TrueValues = C_STREAM_RESULT_NEGATIVE Or C_STREAM_RESULT_ZERO
                FalseValues = C_STREAM_RESULT_POSITIVE
            Case "greater-than"
                TrueValues = C_STREAM_RESULT_POSITIVE
                FalseValues = C_STREAM_RESULT_NEGATIVE Or C_STREAM_RESULT_ZERO
            Case "greater-or-equal"
                TrueValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
                FalseValues = C_STREAM_RESULT_NEGATIVE
            End Select
        Else
            Select Case OperationText
            Case "equal"
                TrueValues = C_STREAM_RESULT_NEGATIVE
                FalseValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
            Case "not-equal"
                TrueValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
                FalseValues = C_STREAM_RESULT_NEGATIVE
            Case "less-than"
                FalseValues = C_STREAM_RESULT_NEGATIVE Or _
                    C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
            Case "less-or-equal"
                TrueValues = C_STREAM_RESULT_NEGATIVE
                FalseValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
            Case "greater-than"
                TrueValues = C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
                FalseValues = C_STREAM_RESULT_NEGATIVE
            Case "greater-or-equal"
                TrueValues = C_STREAM_RESULT_NEGATIVE Or _
                    C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_POSITIVE
            End Select
        End If
        Return IIf((SubjectValues And TrueValues) <> 0, 1, 0) Or _
            IIf((SubjectValues And FalseValues) <> 0, 2, 0)
    End With
End Function

Private Function CStreamConditionMask(ByVal NodeId As LongInt, _
    ByRef Value As CStreamState, ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt) As UByte
    Dim As UByte Comparison = CStreamComparisonMask(NodeId, Value, Context, WorkLeft)
    If Comparison <> 3 Then Return Comparison
    Dim As UByte Values = CStreamExpressionValues(NodeId, Value, Context, WorkLeft)
    If Values = 0 Then Return 3
    Dim As UByte Result
    If Values And (C_STREAM_RESULT_POSITIVE Or C_STREAM_RESULT_NEGATIVE Or _
       C_STREAM_RESULT_NONNULL) Then Result Or= 1
    If Values And (C_STREAM_RESULT_ZERO Or C_STREAM_RESULT_NULL) Then Result Or= 2
    If Result = 0 Then Return 3
    Return Result
End Function

'' -------------------------------------------------------------------------
'' Stream operation transfers
'' -------------------------------------------------------------------------

Private Sub CStreamSetCopy(ByRef SourceValues As CStreamStateSet, _
    ByRef TargetValues As CStreamStateSet)
    TargetValues.Count = SourceValues.Count
    For Index As LongInt = 0 To SourceValues.Count - 1
        TargetValues.Values(Index) = SourceValues.Values(Index)
    Next Index
End Sub

Private Sub CStreamRememberFinding(ByRef Context As CStreamContext, _
    ByVal NodeId As LongInt, ByVal Finding As UByte)
    If NodeId < 1 OrElse NodeId > UBound(Context.FindingBits) Then Exit Sub
    Context.FindingBits(NodeId) Or= Finding
End Sub

Private Function CStreamIsOpen(ByVal ResourceState As UByte) As Integer
    Return (ResourceState = C_STREAM_RESOURCE_CLEAR OrElse _
        ResourceState = C_STREAM_RESOURCE_EOF OrElse _
        ResourceState = C_STREAM_RESOURCE_INDETERMINATE)
End Function

Private Sub CStreamRememberLeak(ByRef Context As CStreamContext, _
    ByVal AcquisitionNode As LongInt)
    If AcquisitionNode < 1 OrElse AcquisitionNode > UBound(Context.LeakBits) Then Exit Sub
    Context.LeakBits(AcquisitionNode) = C_STREAM_FIND_LEAK
End Sub

Private Sub CStreamSetCallResult(ByRef Value As CStreamState, _
    ByRef Action As CStreamAction, ByVal ResultValues As UByte)
    Value.ResultNode = Action.CallNode
    Value.ResultSymbol = 0
    Value.ResultValues = ResultValues
End Sub

Private Function CStreamAppendActionState(ByRef OutputValues As CStreamStateSet, _
    ByRef InputValue As CStreamState, ByRef Action As CStreamAction, _
    ByVal ResourceState As UByte, ByVal ResultValues As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal IndeterminateErrors As UByte = 0) As Integer
    Dim As CStreamState Value = InputValue
    Value.ResourceState = ResourceState
    If ResourceState = C_STREAM_RESOURCE_INDETERMINATE Then
        If IndeterminateErrors <> 0 Then
            Value.IndeterminateErrors = IndeterminateErrors
        ElseIf InputValue.ResourceState <> C_STREAM_RESOURCE_INDETERMINATE OrElse _
               InputValue.IndeterminateErrors = 0 Then
            Value.IndeterminateErrors = C_STREAM_ERROR_FERROR
        End If
    Else
        Value.IndeterminateErrors = 0
    End If
    If ResultValues <> 0 Then CStreamSetCallResult Value, Action, ResultValues
    Return CStreamSetAppend(OutputValues, Value, WorkLeft, FailureText)
End Function

Private Function CStreamActionNeedsPosition(ByVal ActionKind As UByte) As Integer
    Select Case ActionKind
    Case C_STREAM_ACTION_READ_CHAR, C_STREAM_ACTION_READ_BUFFER, _
         C_STREAM_ACTION_READ_COUNT, C_STREAM_ACTION_READ_LINE, _
         C_STREAM_ACTION_WRITE_CHAR, _
         C_STREAM_ACTION_WRITE, C_STREAM_ACTION_UNGET, _
         C_STREAM_ACTION_POSITION
        Return -1
    End Select
    Return 0
End Function

Private Function CStreamApplyAcquisition(ByRef Action As CStreamAction, _
    ByRef Value As CStreamState, ByRef OutputValues As CStreamStateSet, _
    ByVal AcquisitionNode As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    '' A loop can execute the same acquisition site more than once. Its fresh
    '' result is independent of the preceding iteration. Other acquisition
    '' sites act only as overwrites while this pass follows one resource.
    If Action.CallNode <> AcquisitionNode Then _
        Return CStreamSetAppend(OutputValues, Value, WorkLeft, FailureText)
    Dim As CStreamState SuccessValue = Value
    CStreamSetCallResult SuccessValue, Action, C_STREAM_RESULT_NONNULL
    If CStreamSetAppend(OutputValues, SuccessValue, _
       WorkLeft, FailureText) = 0 Then Return 0
    Dim As CStreamState FailureValue = Value
    CStreamSetCallResult FailureValue, Action, C_STREAM_RESULT_NULL
    Return CStreamSetAppend(OutputValues, FailureValue, WorkLeft, FailureText)
End Function

Private Function CStreamPrepareAction(ByRef Action As CStreamAction, _
    ByRef Value As CStreamState, ByRef OutputValues As CStreamStateSet, _
    ByRef Context As CStreamContext, ByRef EmptyTransfer As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If (Value.ResourceState = C_STREAM_RESOURCE_INDETERMINATE AndAlso _
        Value.IndeterminateErrors = 0) OrElse _
       (Value.ResourceState <> C_STREAM_RESOURCE_INDETERMINATE AndAlso _
        Value.IndeterminateErrors <> 0) Then
        FailureText = "C stream indicator state is inconsistent"
        Return 0
    End If
    If Value.ResourceState = C_STREAM_RESOURCE_ESCAPED Then
        If CStreamSetAppend(OutputValues, Value, WorkLeft, FailureText) = 0 Then Return 0
        Return 1
    End If
    Dim As LongInt StreamSlot = _
        CStreamDirectCandidate(Action.StreamNode, Context, WorkLeft)
    Dim As ULongInt StreamBit = CStreamCandidateBit(StreamSlot)
    Dim As Integer FlushAll = (Action.Kind = C_STREAM_ACTION_FLUSH AndAlso _
        PointerFlowZero(Action.StreamNode, WorkLeft))
    '' fflush treats a null value as a request to flush every output stream,
    '' including when an earlier branch established the null value.
    If Action.Kind = C_STREAM_ACTION_FLUSH AndAlso StreamBit <> 0 AndAlso _
       (Value.KnownNull And StreamBit) <> 0 Then FlushAll = -1
    If WorkLeft < 0 Then
        FailureText = "C stream operand budget exceeded"
        Return 0
    End If
    If FlushAll = 0 Then
        If StreamBit = 0 Then
            If PointerFlowZero(Action.StreamNode, WorkLeft) Then
                CStreamRememberFinding Context, Action.CallNode, C_STREAM_FIND_NULL
            ElseIf CStreamSetAppend(OutputValues, Value, _
                   WorkLeft, FailureText) = 0 Then
                Return 0
            End If
            Return 1
        End If
        If Value.KnownNull And StreamBit Then
            CStreamRememberFinding Context, Action.CallNode, C_STREAM_FIND_NULL
            Return 1
        End If
        If (Value.Aliases And StreamBit) = 0 Then
            If CStreamSetAppend(OutputValues, Value, WorkLeft, FailureText) = 0 Then Return 0
            Return 1
        End If
        If Value.ResourceState = C_STREAM_RESOURCE_CLOSED AndAlso _
           Action.Kind <> C_STREAM_ACTION_REOPEN Then
            CStreamRememberFinding Context, Action.CallNode, C_STREAM_FIND_CLOSED
            Return 1
        End If
        If Value.ResourceState = C_STREAM_RESOURCE_OPEN_FAILED AndAlso _
           Action.Kind <> C_STREAM_ACTION_REOPEN Then
            CStreamRememberFinding Context, Action.CallNode, C_STREAM_FIND_OPEN_FAILED
            Return 1
        End If
    ElseIf Value.ResourceState = C_STREAM_RESOURCE_CLOSED OrElse _
           Value.ResourceState = C_STREAM_RESOURCE_OPEN_FAILED Then
        If CStreamAppendActionState(OutputValues, Value, Action, _
           Value.ResourceState, C_STREAM_RESULT_ZERO, WorkLeft, _
           FailureText) = 0 OrElse _
           CStreamAppendActionState(OutputValues, Value, Action, _
           Value.ResourceState, C_STREAM_RESULT_NEGATIVE, WorkLeft, _
           FailureText) = 0 Then Return 0
        Return 1
    End If
    '' ISO C leaves both the buffer and stream unchanged when either transfer
    '' extent is zero. Test that before rejecting an indeterminate position.
    EmptyTransfer = 0
    If (Action.Kind = C_STREAM_ACTION_READ_COUNT OrElse _
        Action.Kind = C_STREAM_ACTION_WRITE) AndAlso _
       Action.AuxiliaryNode > 0 Then
        EmptyTransfer = PointerFlowZero(Action.AuxiliaryNode, WorkLeft)
        If EmptyTransfer = 0 AndAlso Action.SecondaryNode > 0 Then _
            EmptyTransfer = PointerFlowZero(Action.SecondaryNode, WorkLeft)
        If WorkLeft < 0 Then
            FailureText = "C stream transfer extent budget exceeded"
            Return 0
        End If
    End If
    If Value.ResourceState = C_STREAM_RESOURCE_INDETERMINATE AndAlso _
       EmptyTransfer = 0 AndAlso CStreamActionNeedsPosition(Action.Kind) Then
        CStreamRememberFinding Context, Action.CallNode, C_STREAM_FIND_INDETERMINATE
        Return 1
    End If
    Return -1
End Function

Private Function CStreamApplyRead(ByRef Action As CStreamAction, _
    ByRef Value As CStreamState, ByRef OutputValues As CStreamStateSet, _
    ByRef Context As CStreamContext, ByVal EmptyTransfer As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If EmptyTransfer Then
        Dim As CStreamState EmptyValue = Value
        CStreamSetCallResult EmptyValue, Action, C_STREAM_RESULT_ZERO
        Return CStreamSetAppend(OutputValues, EmptyValue, WorkLeft, FailureText)
    End If
    If Value.ResourceState = C_STREAM_RESOURCE_EOF Then
        CStreamRememberFinding Context, Action.CallNode, C_STREAM_FIND_EOF
        Dim As UByte EofValues = Action.FailureValues
        '' An fread attempted after EOF is already set transfers no elements.
        If Action.Kind = C_STREAM_ACTION_READ_COUNT AndAlso _
           (Action.FailureValues And C_STREAM_RESULT_ZERO) AndAlso _
           (Action.FailureValues And C_STREAM_RESULT_POSITIVE) Then _
            EofValues = C_STREAM_RESULT_ZERO
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            C_STREAM_RESOURCE_EOF, EofValues, WorkLeft, FailureText)
    End If
    Dim As UByte FailureErrors = C_STREAM_ERROR_FERROR
    '' fscanf/vfscanf may fail without setting either stream indicator. Its
    '' position is still unsafe, so retain that alternative for ferror.
    If Action.Kind = C_STREAM_ACTION_READ_COUNT AndAlso _
       Action.FailureValues = C_STREAM_RESULT_NEGATIVE Then _
        FailureErrors Or= C_STREAM_ERROR_NONE
    If CStreamAppendActionState(OutputValues, Value, Action, _
       C_STREAM_RESOURCE_CLEAR, Action.SuccessValues, WorkLeft, _
       FailureText) = 0 OrElse _
       CStreamAppendActionState(OutputValues, Value, Action, _
       C_STREAM_RESOURCE_EOF, Action.FailureValues, WorkLeft, _
       FailureText) = 0 Then Return 0
    Return CStreamAppendActionState(OutputValues, Value, Action, _
        C_STREAM_RESOURCE_INDETERMINATE, Action.FailureValues, WorkLeft, _
        FailureText, FailureErrors)
End Function

Private Function CStreamApplyUnget(ByRef Action As CStreamAction, _
    ByRef Value As CStreamState, ByRef OutputValues As CStreamStateSet, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    '' ISO C clears EOF only when ungetc succeeds. Failure leaves the stream
    '' unchanged, and passing EOF is a guaranteed failure.
    Dim As ULongInt CharacterMagnitude
    Dim As Integer CharacterNegative
    Dim As Integer CharacterIsEof = _
        MemorySizeInteger(Action.AuxiliaryNode, CharacterMagnitude, _
            CharacterNegative) AndAlso CharacterNegative AndAlso _
            CharacterMagnitude = 1
    If CharacterIsEof = 0 Then
        If CStreamAppendActionState(OutputValues, Value, Action, _
           C_STREAM_RESOURCE_CLEAR, Action.SuccessValues, WorkLeft, _
           FailureText) = 0 Then Return 0
    End If
    Return CStreamAppendActionState(OutputValues, Value, Action, _
        Value.ResourceState, Action.FailureValues, WorkLeft, FailureText)
End Function

'' Return 1 when a later state-transfer helper owns the action.
Private Function CStreamApplyIoTransfer(ByRef Action As CStreamAction, _
    ByRef Value As CStreamState, ByRef OutputValues As CStreamStateSet, _
    ByRef Context As CStreamContext, ByVal EmptyTransfer As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Select Case Action.Kind
    Case C_STREAM_ACTION_REOPEN
        If CStreamAppendActionState(OutputValues, Value, Action, _
           C_STREAM_RESOURCE_CLEAR, Action.SuccessValues, WorkLeft, _
           FailureText) = 0 Then Return 0
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            C_STREAM_RESOURCE_OPEN_FAILED, Action.FailureValues, WorkLeft, _
            FailureText)
    Case C_STREAM_ACTION_CLOSE
        If CStreamAppendActionState(OutputValues, Value, Action, _
           C_STREAM_RESOURCE_CLOSED, Action.SuccessValues, WorkLeft, _
           FailureText) = 0 Then Return 0
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            C_STREAM_RESOURCE_CLOSED, Action.FailureValues, WorkLeft, FailureText)
    Case C_STREAM_ACTION_READ_CHAR, C_STREAM_ACTION_READ_BUFFER, _
         C_STREAM_ACTION_READ_COUNT, C_STREAM_ACTION_READ_LINE
        Return CStreamApplyRead(Action, Value, OutputValues, Context, _
            EmptyTransfer, WorkLeft, FailureText)
    Case C_STREAM_ACTION_WRITE_CHAR, C_STREAM_ACTION_WRITE
        If EmptyTransfer Then
            Dim As CStreamState EmptyValue = Value
            CStreamSetCallResult EmptyValue, Action, C_STREAM_RESULT_ZERO
            Return CStreamSetAppend(OutputValues, EmptyValue, WorkLeft, FailureText)
        End If
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            C_STREAM_RESOURCE_CLEAR, Action.SuccessValues, WorkLeft, FailureText)
    Case C_STREAM_ACTION_UNGET
        Return CStreamApplyUnget(Action, Value, OutputValues, WorkLeft, FailureText)
    Case C_STREAM_ACTION_SEEK
        If Context.FindingBits(Action.CallNode) And C_STREAM_FIND_WHENCE Then Return -1
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            C_STREAM_RESOURCE_CLEAR, C_STREAM_RESULT_ZERO, WorkLeft, FailureText)
    Case C_STREAM_ACTION_POSITION
        If CStreamAppendActionState(OutputValues, Value, Action, _
           Value.ResourceState, Action.SuccessValues, WorkLeft, _
           FailureText) = 0 Then Return 0
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            Value.ResourceState, Action.FailureValues, WorkLeft, FailureText)
    End Select
    Return 1
End Function

Private Function CStreamApplyStateTransfer(ByRef Action As CStreamAction, _
    ByRef Value As CStreamState, ByRef OutputValues As CStreamStateSet, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Select Case Action.Kind
    Case C_STREAM_ACTION_RESET
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            C_STREAM_RESOURCE_CLEAR, C_STREAM_RESULT_ZERO, WorkLeft, FailureText)
    Case C_STREAM_ACTION_CLEAR
        Dim As UByte ClearedState = C_STREAM_RESOURCE_CLEAR
        If Value.ResourceState = C_STREAM_RESOURCE_INDETERMINATE Then _
            ClearedState = C_STREAM_RESOURCE_INDETERMINATE
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            ClearedState, 0, WorkLeft, FailureText, C_STREAM_ERROR_NONE)
    Case C_STREAM_ACTION_QUERY_EOF
        '' ISO C promises only nonzero for true; its sign is unspecified.
        Dim As UByte EofResult = C_STREAM_RESULT_ZERO
        If Value.ResourceState = C_STREAM_RESOURCE_EOF Then _
            EofResult = C_STREAM_RESULT_NONZERO
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            Value.ResourceState, EofResult, WorkLeft, FailureText)
    Case C_STREAM_ACTION_QUERY_ERROR
        If Value.ResourceState <> C_STREAM_RESOURCE_INDETERMINATE Then _
            Return CStreamAppendActionState(OutputValues, Value, Action, _
                Value.ResourceState, C_STREAM_RESULT_ZERO, WorkLeft, FailureText)
        If Value.IndeterminateErrors And C_STREAM_ERROR_FERROR Then
            If CStreamAppendActionState(OutputValues, Value, Action, _
               C_STREAM_RESOURCE_INDETERMINATE, C_STREAM_RESULT_NONZERO, _
               WorkLeft, FailureText, C_STREAM_ERROR_FERROR) = 0 Then Return 0
        End If
        If Value.IndeterminateErrors And C_STREAM_ERROR_NONE Then _
            Return CStreamAppendActionState(OutputValues, Value, Action, _
                C_STREAM_RESOURCE_INDETERMINATE, C_STREAM_RESULT_ZERO, _
                WorkLeft, FailureText, C_STREAM_ERROR_NONE)
        Return -1
    Case C_STREAM_ACTION_FLUSH
        If Value.ResourceState = C_STREAM_RESOURCE_INDETERMINATE Then
            '' A successful flush repairs only a path with FERROR set.
            If Value.IndeterminateErrors And C_STREAM_ERROR_FERROR Then
                If CStreamAppendActionState(OutputValues, Value, Action, _
                   C_STREAM_RESOURCE_CLEAR, C_STREAM_RESULT_ZERO, WorkLeft, _
                   FailureText) = 0 Then Return 0
            ElseIf CStreamAppendActionState(OutputValues, Value, Action, _
               C_STREAM_RESOURCE_INDETERMINATE, C_STREAM_RESULT_ZERO, _
               WorkLeft, FailureText) = 0 Then
                Return 0
            End If
        ElseIf CStreamAppendActionState(OutputValues, Value, Action, _
           Value.ResourceState, C_STREAM_RESULT_ZERO, WorkLeft, _
           FailureText) = 0 Then
            Return 0
        End If
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            Value.ResourceState, C_STREAM_RESULT_NEGATIVE, WorkLeft, FailureText)
    Case C_STREAM_ACTION_FILENO
        Return CStreamAppendActionState(OutputValues, Value, Action, _
            Value.ResourceState, Action.SuccessValues, WorkLeft, FailureText)
    End Select
    Return CStreamSetAppend(OutputValues, Value, WorkLeft, FailureText)
End Function

Private Function CStreamApplyAction(ByRef Action As CStreamAction, _
    ByRef States As CStreamStateSet, ByRef Context As CStreamContext, _
    ByVal AcquisitionNode As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As CStreamStateSet OutputValues
    For Index As LongInt = 0 To States.Count - 1
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "C stream operation budget exceeded": Return 0
        Dim As CStreamState Value = States.Values(Index)
        If Action.Kind = C_STREAM_ACTION_ACQUIRE Then
            If CStreamApplyAcquisition(Action, Value, OutputValues, _
               AcquisitionNode, WorkLeft, FailureText) = 0 Then Return 0
            Continue For
        End If
        Dim As Integer EmptyTransfer
        Dim As Integer Preparation = CStreamPrepareAction(Action, Value, _
            OutputValues, Context, EmptyTransfer, WorkLeft, FailureText)
        If Preparation = 0 Then Return 0
        If Preparation = 1 Then Continue For
        Dim As Integer Transfer = CStreamApplyIoTransfer(Action, Value, _
            OutputValues, Context, EmptyTransfer, WorkLeft, FailureText)
        If Transfer = 0 Then Return 0
        If Transfer = 1 AndAlso _
           CStreamApplyStateTransfer(Action, Value, OutputValues, _
               WorkLeft, FailureText) = 0 Then Return 0
    Next Index
    CStreamSetCopy OutputValues, States
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Assignments, pointer escape and expression evaluation
'' -------------------------------------------------------------------------

Private Function CStreamPlainVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return SymbolId
End Function

Private Function CStreamResultInside(ByVal ExpressionNode As LongInt, _
    ByRef Value As CStreamState, ByRef WorkLeft As LongInt) As Integer
    If Value.ResultNode < 1 OrElse Value.ResultValues = 0 Then Return 0
    Return CStreamContainsNode(ExpressionNode, Value.ResultNode, WorkLeft)
End Function

Private Function CStreamApplyAssignment(ByVal NodeId As LongInt, _
    ByRef States As CStreamStateSet, ByRef Context As CStreamContext, _
    ByVal AcquisitionNode As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Return -1
    Dim As LongInt TargetSymbol = _
        CStreamPlainVariable(ContractNodes(NodeId).LeftId, WorkLeft)
    Dim As LongInt TargetSlot = CStreamCandidateSlot(TargetSymbol, Context)
    Dim As ULongInt TargetBit = CStreamCandidateBit(TargetSlot)
    Dim As LongInt SourceSlot = _
        CStreamDirectCandidate(ContractNodes(NodeId).RightId, Context, WorkLeft)
    Dim As ULongInt SourceBit = CStreamCandidateBit(SourceSlot)
    For Index As LongInt = 0 To States.Count - 1
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "C stream assignment budget exceeded": Return 0
        With States.Values(Index)
            Dim As Integer HasResult = CStreamResultInside( _
                ContractNodes(NodeId).RightId, States.Values(Index), WorkLeft)
            Dim As Integer ReacquiresTrackedSite = _
                (HasResult AndAlso .ResultNode = AcquisitionNode)
            Dim As ULongInt SourceAliases = .Aliases And SourceBit
            Dim As ULongInt SourceNull = .KnownNull And SourceBit
            Dim As ULongInt SourceNonNull = .KnownNonNull And SourceBit
            If TargetSymbol = .ResultSymbol AndAlso HasResult = 0 Then
                .ResultSymbol = 0: .ResultValues = 0: .ResultNode = 0
            End If
            If TargetBit = 0 Then
                If SourceBit <> 0 AndAlso (.Aliases And SourceBit) Then
                    .ResourceState = C_STREAM_RESOURCE_ESCAPED
                    .IndeterminateErrors = 0
                ElseIf HasResult Then
                    .ResultSymbol = TargetSymbol
                End If
                Continue For
            End If
            .Aliases And= Not TargetBit
            .KnownNull And= Not TargetBit
            .KnownNonNull And= Not TargetBit
            If ReacquiresTrackedSite Then
                '' Reaching the selected call again replaces the target with
                '' a new dynamic stream. If no other alias retained the old
                '' stream, an open old instance is leaked at this site. When
                '' another alias survives, the state would contain two stream
                '' instances; mark that uncommon case escaped instead of
                '' merging their lifetimes and manufacturing diagnostics.
                If .Aliases = 0 Then
                    If CStreamIsOpen(.ResourceState) Then _
                        CStreamRememberLeak Context, AcquisitionNode
                    If .ResultValues And C_STREAM_RESULT_NONNULL Then
                        .Aliases Or= TargetBit
                        .KnownNonNull Or= TargetBit
                        .ResourceState = C_STREAM_RESOURCE_CLEAR
                        .IndeterminateErrors = 0
                    ElseIf .ResultValues And C_STREAM_RESULT_NULL Then
                        .KnownNull Or= TargetBit
                        .ResourceState = C_STREAM_RESOURCE_OPEN_FAILED
                        .IndeterminateErrors = 0
                    Else
                        FailureText = _
                            "C stream repeated acquisition result is incomplete"
                        Return 0
                    End If
                Else
                    .ResourceState = C_STREAM_RESOURCE_ESCAPED
                    .IndeterminateErrors = 0
                End If
                .ResultSymbol = TargetSymbol
                Continue For
            End If
            If HasResult AndAlso (.ResultValues And C_STREAM_RESULT_POINTER) Then
                If .ResultValues And C_STREAM_RESULT_NONNULL Then
                    .Aliases Or= TargetBit: .KnownNonNull Or= TargetBit
                ElseIf .ResultValues And C_STREAM_RESULT_NULL Then
                    .KnownNull Or= TargetBit
                End If
            ElseIf SourceBit <> 0 Then
                If SourceAliases Then .Aliases Or= TargetBit
                If SourceNull Then .KnownNull Or= TargetBit
                If SourceNonNull Then .KnownNonNull Or= TargetBit
            ElseIf PointerFlowZero(ContractNodes(NodeId).RightId, WorkLeft) Then
                .KnownNull Or= TargetBit
            End If
            If HasResult Then .ResultSymbol = TargetSymbol
            If .Aliases = 0 AndAlso CStreamIsOpen(.ResourceState) Then
                CStreamRememberLeak Context, AcquisitionNode
                .ResourceState = C_STREAM_RESOURCE_ESCAPED
                .IndeterminateErrors = 0
            End If
        End With
    Next Index
    If WorkLeft < 0 Then FailureText = "C stream assignment value budget exceeded": Return 0
    Return -1
End Function

Private Function CStreamPointerExpressionAliases(ByVal NodeId As LongInt, _
    ByRef Context As CStreamContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As ULongInt
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
       Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse NodeId < 1 OrElse _
       NodeId > UBound(ContractNodes) Then
        FailureText = "C stream escape expression is incomplete"
        WorkLeft = -1
        Return 0
    End If
    Dim As LongInt DirectSlot = _
        CStreamDirectCandidate(NodeId, Context, WorkLeft)
    If DirectSlot > 0 Then Return CStreamCandidateBit(DirectSlot)
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If WorkLeft < 0 Then
        FailureText = "C stream escape expression unwrap budget exceeded"
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt BaseTypeCode
    Dim As Integer PointerDepth
    If FblintSemanticCompilerPointerTypeInfo( _
       ContractNodes(NodeId).DataTypeId, BaseTypeCode, PointerDepth) = 0 OrElse _
       PointerDepth < 1 Then Return 0
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        CStreamConditionalChildren NodeId, Context, ConditionId, TrueId, _
            FalseId, WorkLeft
        If TrueId < 1 OrElse FalseId < 1 Then
            FailureText = "C stream conditional escape is incomplete"
            WorkLeft = -1
            Return 0
        End If
        Return CStreamPointerExpressionAliases(TrueId, Context, WorkLeft, _
            FailureText, Depth + 1) Or _
            CStreamPointerExpressionAliases(FalseId, Context, WorkLeft, _
            FailureText, Depth + 1)
    End If
    Dim As ULongInt Result
    If ContractNodes(NodeId).LeftId > 0 Then _
        Result Or= CStreamPointerExpressionAliases( _
            ContractNodes(NodeId).LeftId, Context, WorkLeft, _
            FailureText, Depth + 1)
    If WorkLeft < 0 Then Return 0
    If ContractNodes(NodeId).RightId > 0 Then _
        Result Or= CStreamPointerExpressionAliases( _
            ContractNodes(NodeId).RightId, Context, WorkLeft, _
            FailureText, Depth + 1)
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "C stream escape expression is incomplete"
    Return Result
End Function

Private Function CStreamUnknownCallEscape(ByVal NodeId As LongInt, _
    ByRef States As CStreamStateSet, ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> 9 Then Return -1
    Dim As ULongInt PassedAliases
    Dim As LongInt ArgumentId = ContractNodes(NodeId).RightId
    Do While ArgumentId > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           ArgumentId > UBound(ContractNodes) OrElse _
           ContractNodes(ArgumentId).ClassId <> 22 Then
            FailureText = "C stream unmodelled call arguments are incomplete"
            Return 0
        End If
        PassedAliases Or= CStreamPointerExpressionAliases( _
            ContractNodes(ArgumentId).LeftId, Context, WorkLeft, FailureText)
        If WorkLeft < 0 Then Return 0
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    If PassedAliases = 0 Then Return -1
    For Index As LongInt = 0 To States.Count - 1
        If States.Values(Index).Aliases And PassedAliases Then
            States.Values(Index).ResourceState = C_STREAM_RESOURCE_ESCAPED
            States.Values(Index).IndeterminateErrors = 0
        End If
    Next Index
    Return -1
End Function

Sub CStreamConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As CStreamContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, _
    ByRef WorkLeft As LongInt)
    ConditionId = 0: TrueId = 0: FalseId = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.Heads) Then WorkLeft = -1: Exit Sub
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           EdgeRow > UBound(Context.NextEdges) Then WorkLeft = -1: Exit Sub
        Select Case Schema27Value(EdgeRow, 4)
        Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
End Sub

Function CStreamEvaluateNode(ByVal NodeId As LongInt, _
    ByRef States As CStreamStateSet, ByRef Context As CStreamContext, _
    ByVal AcquisitionNode As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
       Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse NodeId < 1 OrElse _
       NodeId > UBound(ContractNodes) Then
        FailureText = "C stream expression evaluation is incomplete"
        Return 0
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        CStreamConditionalChildren NodeId, Context, ConditionId, TrueId, _
            FalseId, WorkLeft
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then
            FailureText = "C stream conditional expression is incomplete"
            Return 0
        End If
        If CStreamEvaluateNode(ConditionId, States, Context, AcquisitionNode, _
           WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        Dim As CStreamStateSet TrueValues, FalseValues
        For Index As LongInt = 0 To States.Count - 1
            Dim As UByte Mask = CStreamConditionMask(ConditionId, _
                States.Values(Index), Context, WorkLeft)
            If Mask And 1 Then
                If CStreamSetAppend(TrueValues, States.Values(Index), _
                   WorkLeft, FailureText) = 0 Then Return 0
            End If
            If Mask And 2 Then
                If CStreamSetAppend(FalseValues, States.Values(Index), _
                   WorkLeft, FailureText) = 0 Then Return 0
            End If
        Next Index
        If TrueValues.Count > 0 AndAlso _
           CStreamEvaluateNode(TrueId, TrueValues, Context, AcquisitionNode, _
           WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        If FalseValues.Count > 0 AndAlso _
           CStreamEvaluateNode(FalseId, FalseValues, Context, AcquisitionNode, _
           WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        CStreamSetClear States
        For Index As LongInt = 0 To TrueValues.Count - 1
            If CStreamSetAppend(States, TrueValues.Values(Index), _
               WorkLeft, FailureText) = 0 Then Return 0
        Next Index
        For Index As LongInt = 0 To FalseValues.Count - 1
            If CStreamSetAppend(States, FalseValues.Values(Index), _
               WorkLeft, FailureText) = 0 Then Return 0
        Next Index
        Return -1
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           EdgeRow > UBound(Context.NextEdges) Then
            FailureText = "C stream evaluation order is incomplete"
            Return 0
        End If
        If CStreamEvaluateNode(Schema27Number(EdgeRow, 2), States, Context, _
           AcquisitionNode, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    If Context.Actions(NodeId).Kind <> 0 Then
        Return CStreamApplyAction(Context.Actions(NodeId), States, Context, _
            AcquisitionNode, WorkLeft, FailureText)
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
        Return CStreamApplyAssignment(NodeId, States, Context, _
            AcquisitionNode, WorkLeft, FailureText)
    End If
    If ContractNodes(NodeId).ClassId = 9 Then _
        Return CStreamUnknownCallEscape(NodeId, States, Context, _
            WorkLeft, FailureText)
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Sparse control-flow worklist
'' -------------------------------------------------------------------------

Private Sub CStreamResetWorklist(ByRef Context As CStreamContext)
    For Slot As LongInt = 0 To Context.BlockCount
        Context.IncomingHeads(Slot) = 0
    Next Slot
    Context.CellCount = 0
    Context.QueueRead = 0: Context.QueueWrite = 0: Context.QueueCount = 0
End Sub

Private Function CStreamQueueState(ByVal BlockSlot As LongInt, _
    ByRef Value As CStreamState, ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse BlockSlot < 1 OrElse _
       BlockSlot > Context.BlockCount Then
        FailureText = "C stream worklist target is invalid"
        Return 0
    End If
    Dim As LongInt CellIndex = Context.IncomingHeads(BlockSlot)
    Do While CellIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           CellIndex > Context.CellCount Then
            FailureText = "C stream worklist chain is invalid"
            Return 0
        End If
        If CStreamStateEqual(Context.Cells(CellIndex).Value, Value) Then Return -1
        CellIndex = Context.Cells(CellIndex).NextInBlock
    Loop
    If Context.CellCount >= C_STREAM_STATE_CELL_LIMIT OrElse _
       Context.QueueCount >= C_STREAM_STATE_CELL_LIMIT Then
        FailureText = "C stream state-cell limit exceeded"
        Return 0
    End If
    Context.CellCount += 1: CellIndex = Context.CellCount
    With Context.Cells(CellIndex)
        .Value = Value: .BlockSlot = BlockSlot
        .NextInBlock = Context.IncomingHeads(BlockSlot)
    End With
    Context.IncomingHeads(BlockSlot) = CellIndex
    Context.Queue(Context.QueueWrite) = CellIndex
    Context.QueueWrite = (Context.QueueWrite + 1) Mod C_STREAM_STATE_CELL_LIMIT
    Context.QueueCount += 1
    Return -1
End Function

Private Function CStreamFollowEdges(ByVal Slot As LongInt, _
    ByVal OpenSlot As LongInt, ByRef States As CStreamStateSet, _
    ByRef Context As CStreamContext, ByVal AcquisitionNode As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Slot < 1 OrElse Slot > Context.BlockCount OrElse _
       OpenSlot < 1 OrElse OpenSlot > Context.BlockCount Then
        FailureText = "C stream control block is out of range"
        Return 0
    End If
    If Context.Blocks(Slot).Terminates Then Return -1
    If Context.Blocks(Slot).HasOpaqueFlow OrElse _
       Context.Blocks(Slot).HasEmbeddedAssembly Then
        For Index As LongInt = 0 To States.Count - 1
            States.Values(Index).ResourceState = C_STREAM_RESOURCE_ESCAPED
            States.Values(Index).IndeterminateErrors = 0
        Next Index
    End If
    Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    If RootId < 1 OrElse RootId > UBound(ContractNodes) Then
        FailureText = "C stream block root is out of range"
        Return 0
    End If
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           EdgeRow > Schema27RowCount Then
            FailureText = "C stream control edge is out of range"
            Return 0
        End If
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        If Schema20Choice(KindText, _
           "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") Then
            Return -1
        End If
        For Index As LongInt = 0 To States.Count - 1
            If SemanticFlowChargeWork(WorkLeft) = 0 Then _
                FailureText = "C stream edge-state budget exceeded": Return 0
            Dim As CStreamState Value = States.Values(Index)
            Dim As Integer FollowEdge = -1
            If ContractNodes(RootId).BranchTargetId > 0 Then
                Dim As UByte Mask = CStreamConditionMask(RootId, Value, _
                    Context, WorkLeft)
                If KindText = "conditional-label" AndAlso (Mask And 1) = 0 Then _
                    FollowEdge = 0
                If KindText = "fallthrough" AndAlso (Mask And 2) = 0 Then _
                    FollowEdge = 0
            End If
            If FollowEdge = 0 Then Continue For
            If KindText = "procedure-exit" Then
                If CStreamIsOpen(Value.ResourceState) Then _
                    CStreamRememberLeak Context, AcquisitionNode
            ElseIf Schema20Choice(KindText, _
                   "|label|conditional-label|fallthrough|case-label|default-label|") Then
                Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                If TargetSlot < 1 OrElse TargetSlot > Context.BlockCount OrElse _
                   Context.Blocks(TargetSlot).PhaseRow <> _
                   Context.Blocks(Slot).PhaseRow Then
                    FailureText = "C stream edge target is outside its phase"
                    Return 0
                End If
                If TargetSlot = OpenSlot Then
                    If CStreamIsOpen(Value.ResourceState) Then _
                        CStreamRememberLeak Context, AcquisitionNode
                ElseIf CStreamQueueState(TargetSlot, Value, Context, _
                       WorkLeft, FailureText) = 0 Then
                    Return 0
                End If
            End If
        Next Index
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
    Return -1
End Function

Private Function CStreamAnalyzeAcquisition(ByRef Acquisition As CStreamAcquisition, _
    ByRef Context As CStreamContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If Acquisition.BlockSlot < 1 OrElse _
       Acquisition.BlockSlot > Context.BlockCount Then Return -1
    If Context.Reachable(Acquisition.BlockSlot) = 0 Then Return -1
    If Acquisition.PhaseRow < 1 OrElse _
       Acquisition.PhaseRow > UBound(Context.UnknownPhases) Then
        FailureText = "C stream acquisition phase is out of range"
        Return 0
    End If
    If Context.UnknownPhases(Acquisition.PhaseRow) Then Return -1
    Dim As LongInt ProcedureId = _
        ContractNodes(Acquisition.AssignmentNode).OwnerId
    If CStreamBuildCandidates(Context, ProcedureId, _
       Acquisition.StreamSubtype, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt TargetSlot = _
        CStreamCandidateSlot(Acquisition.TargetSymbol, Context)
    Dim As ULongInt TargetBit = CStreamCandidateBit(TargetSlot)
    If TargetBit = 0 Then
        FailureText = "C stream acquisition target is not a local alias"
        Return 0
    End If
    CStreamResetWorklist Context
    Dim As CStreamStateSet StartValues
    Dim As CStreamState SuccessValue
    SuccessValue.Aliases = TargetBit
    SuccessValue.KnownNonNull = TargetBit
    SuccessValue.ResourceState = C_STREAM_RESOURCE_CLEAR
    SuccessValue.ResultValues = C_STREAM_RESULT_NONNULL
    SuccessValue.ResultNode = Acquisition.CallNode
    SuccessValue.ResultSymbol = Acquisition.TargetSymbol
    If CStreamSetAppend(StartValues, SuccessValue, WorkLeft, FailureText) = 0 Then Return 0
    Dim As CStreamState FailureValue
    FailureValue.KnownNull = TargetBit
    FailureValue.ResourceState = C_STREAM_RESOURCE_OPEN_FAILED
    FailureValue.ResultValues = C_STREAM_RESULT_NULL
    FailureValue.ResultNode = Acquisition.CallNode
    FailureValue.ResultSymbol = Acquisition.TargetSymbol
    If CStreamSetAppend(StartValues, FailureValue, WorkLeft, FailureText) = 0 Then Return 0
    If CStreamFollowEdges(Acquisition.BlockSlot, Acquisition.BlockSlot, _
       StartValues, Context, Acquisition.CallNode, WorkLeft, FailureText) = 0 Then Return 0
    Do While Context.QueueCount > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "C stream traversal budget exceeded": Return 0
        Dim As LongInt CellIndex = Context.Queue(Context.QueueRead)
        Context.QueueRead = (Context.QueueRead + 1) Mod C_STREAM_STATE_CELL_LIMIT
        Context.QueueCount -= 1
        If CellIndex < 1 OrElse CellIndex > Context.CellCount Then
            FailureText = "C stream queued state is out of range"
            Return 0
        End If
        Dim As LongInt Slot = Context.Cells(CellIndex).BlockSlot
        If Slot < 1 OrElse Slot > Context.BlockCount Then
            FailureText = "C stream queued block is out of range"
            Return 0
        End If
        Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As CStreamStateSet OutputValues
        If CStreamSetAppend(OutputValues, Context.Cells(CellIndex).Value, _
           WorkLeft, FailureText) = 0 Then Return 0
        If CStreamEvaluateNode(RootId, OutputValues, Context, _
           Acquisition.CallNode, WorkLeft, FailureText) = 0 Then Return 0
        If OutputValues.Count > 0 AndAlso _
           CStreamFollowEdges(Slot, Acquisition.BlockSlot, OutputValues, _
           Context, Acquisition.CallNode, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Complete collection and atomic publication
'' -------------------------------------------------------------------------

Private Function CStreamBuildEvaluationIndex(ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "C stream evaluation-index budget exceeded": Return 0
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(Context.Heads) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then
            FailureText = "C stream evaluation identity is out of range"
            Return 0
        End If
        If Context.Heads(ParentId) = 0 Then
            Context.Heads(ParentId) = RowIndex
        Else
            Context.NextEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CStreamFindingCount(ByRef Context As CStreamContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt Count
    For NodeId As LongInt = 1 To UBound(Context.FindingBits)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "C stream finding count budget exceeded": Return -1
        Dim As UByte Bits = Context.FindingBits(NodeId) Or Context.LeakBits(NodeId)
        For BitNumber As Integer = 0 To 6
            If Bits And (1 Shl BitNumber) Then Count += 1
        Next BitNumber
        If Count > C_STREAM_FINDING_LIMIT Then
            FailureText = "C stream finding staging limit exceeded"
            Return -1
        End If
    Next NodeId
    Return Count
End Function

Private Function CollectCStreamChecks(ByRef Context As CStreamContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then Return 0
    WorkLeft = C_STREAM_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    If WorkLeft < 1 Then FailureText = "C stream control-flow budget exceeded": Return 0
    If CStreamIndexBlockSlots(Context, WorkLeft, FailureText) = 0 Then Return 0
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        FailureText = "C stream reachability is incomplete"
        Return 0
    End If
    ReDim Context.IncomingHeads(0 To Context.BlockCount)
    ReDim Context.Cells(0 To C_STREAM_STATE_CELL_LIMIT)
    ReDim Context.Queue(0 To C_STREAM_STATE_CELL_LIMIT - 1)
    If CStreamBuildEvaluationIndex(Context, WorkLeft, FailureText) = 0 OrElse _
       CStreamIndexActions(Context, WorkLeft, FailureText) = 0 Then Return 0
    For AcquisitionIndex As LongInt = 1 To Context.AcquisitionCount
        If CStreamAnalyzeAcquisition(Context.Acquisitions(AcquisitionIndex), _
           Context, WorkLeft, FailureText) = 0 Then Return 0
    Next AcquisitionIndex
    Dim As LongInt Count = CStreamFindingCount(Context, WorkLeft, FailureText)
    If Count < 0 Then Return 0
    If SemanticFlowChargeWork(WorkLeft, Count) = 0 Then
        FailureText = "C stream finding publication budget exceeded"
        Return 0
    End If
    Return -1
End Function

Private Sub CStreamReport(ByRef RootPath As String, ByRef Action As CStreamAction, _
    ByVal Finding As UByte)
    Dim As String MessageText
    Select Case Finding
    Case C_STREAM_FIND_NULL
        MessageText = "compiler-bound C stream operation can receive a null FILE pointer on this path."
    Case C_STREAM_FIND_CLOSED
        MessageText = "compiler-bound C stream operation can use a FILE pointer after fclose."
    Case C_STREAM_FIND_OPEN_FAILED
        MessageText = "compiler-bound C stream operation can use a FILE pointer after freopen failed."
    Case C_STREAM_FIND_EOF
        MessageText = "C stream read can run after the end-of-file indicator is already set; check or reset the stream first."
    Case C_STREAM_FIND_INDETERMINATE
        MessageText = "C stream operation can use an indeterminate file position after a failed operation."
    Case C_STREAM_FIND_WHENCE
        MessageText = "compiler-valued fseek origin is not SEEK_SET, SEEK_CUR or SEEK_END."
    Case C_STREAM_FIND_LEAK
        MessageText = "compiler-owned local C stream can reach scope exit or lose its last alias without fclose."
    Case Else
        Exit Sub
    End Select
    '' The compiler-selected call binding is the most precise physical site.
    '' In particular, an expression beneath #Line has a logical E path while
    '' its binding LOC still names the real source byte range. Fall back to the
    '' shared expression reporter only for producers without that binding.
    Dim As String SitePath
    Dim As LongInt SiteLine, SiteColumn
    If CStreamLocationSite(Action.LocationRow, SitePath, SiteLine, _
       SiteColumn) Then
        ConstantReportAt SitePath, SiteLine, SiteColumn, _
            "FBL-IO-023", MessageText, "io"
    ElseIf Action.ExpressionRow > 0 Then
        NumericSemanticReport RootPath, Action.ExpressionRow, 0, _
            "FBL-IO-023", MessageText, "io"
    End If
End Sub

Sub RunCStreamChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-IO-023", "io") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    Dim As CStreamContext Context
    Dim As LongInt WorkLeft
    Dim As String FailureText
    If CollectCStreamChecks(Context, RootPath, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "C stream model is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For NodeId As LongInt = 1 To UBound(Context.Actions)
        Dim As UByte Bits = Context.FindingBits(NodeId) Or Context.LeakBits(NodeId)
        If Bits = 0 Then Continue For
        For BitNumber As Integer = 0 To 6
            Dim As UByte Finding = 1 Shl BitNumber
            If Bits And Finding Then _
                CStreamReport RootPath, Context.Actions(NodeId), Finding
        Next BitNumber
    Next NodeId
End Sub

#EndIf
'' end of fb_linter_c_stream_rules.bi
