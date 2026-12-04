'' Project: fb-linter C errno analysis
'' File: fb_linter_c_errno_rules.bi
'' Purpose: Check path-sensitive use of the C library errno value.
'' Responsibilities: Exact C identities, errno aliases, result paths and overwrites.
'' This file intentionally does NOT contain: FreeBASIC Err policy, text-name
'' guessing, interprocedural user-code effects or automatic source edits.
'' Targets: Native FreeBASIC host build; lint subjects use shared target options.
'' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_C_ERRNO_RULES_BI
#Define FB_LINTER_C_ERRNO_RULES_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"

'' LLVM's unix.Errno checker distinguishes an errno value that must be read
'' from one that must not be trusted after a successful library call. Keeping
'' those states separate is essential: a simple "errno used after call" rule
'' would diagnose ordinary failure handling and miss overwritten failures.
Const C_ERRNO_MODE_IRRELEVANT As UByte = 1
Const C_ERRNO_MODE_MUST_CHECK As UByte = 2
Const C_ERRNO_MODE_MUST_NOT_CHECK As UByte = 3

Const C_ERRNO_RESULT_ZERO As UByte = 1
Const C_ERRNO_RESULT_POSITIVE As UByte = 2
Const C_ERRNO_RESULT_NEGATIVE As UByte = 4
Const C_ERRNO_RESULT_NULL As UByte = 8
Const C_ERRNO_RESULT_NONNULL As UByte = 16
Const C_ERRNO_RESULT_NUMERIC As UByte = C_ERRNO_RESULT_ZERO Or _
    C_ERRNO_RESULT_POSITIVE Or C_ERRNO_RESULT_NEGATIVE
Const C_ERRNO_RESULT_NONNEGATIVE As UByte = C_ERRNO_RESULT_ZERO Or _
    C_ERRNO_RESULT_POSITIVE
Const C_ERRNO_RESULT_POINTER As UByte = C_ERRNO_RESULT_NULL Or _
    C_ERRNO_RESULT_NONNULL

Const C_ERRNO_RETURN_VOID As UByte = 1
Const C_ERRNO_RETURN_SIGNED As UByte = 2
Const C_ERRNO_RETURN_UNSIGNED As UByte = 3
Const C_ERRNO_RETURN_POINTER As UByte = 4

Const C_ERRNO_EFFECT_SPLIT As UByte = 1
Const C_ERRNO_EFFECT_PRESERVE_SUCCESS As UByte = 2
Const C_ERRNO_EFFECT_MUST_CHECK As UByte = 3
Const C_ERRNO_EFFECT_COUNT_RELATION As UByte = 4
Const C_ERRNO_EFFECT_ZERO_BOUNDARY As UByte = 5

Const C_ERRNO_ACTION_ACCESSOR As UByte = 1
Const C_ERRNO_ACTION_GENERIC_CALL As UByte = 2
Const C_ERRNO_ACTION_CONTRACT_CALL As UByte = 3

Const C_ERRNO_RELATION_NONE As UByte = 0
Const C_ERRNO_RELATION_EQUAL As UByte = 1
Const C_ERRNO_RELATION_LESS As UByte = 2

Const C_ERRNO_FIND_INVALID_READ As UByte = 1
Const C_ERRNO_FIND_DIRECT_OVERWRITE As UByte = 2
Const C_ERRNO_FIND_CALL_OVERWRITE As UByte = 4

Const C_ERRNO_ACCESS_READ As UByte = 1
Const C_ERRNO_ACCESS_WRITE As UByte = 2
Const C_ERRNO_ACCESS_EXPOSE As UByte = 4

Const C_ERRNO_CONTRACT_LIMIT As LongInt = 192
Const C_ERRNO_ALIAS_BUCKETS As LongInt = 257
Const C_ERRNO_PATH_LIMIT As LongInt = 64
Const C_ERRNO_LOCAL_ALIAS_LIMIT As LongInt = 63
Const C_ERRNO_FINDING_LIMIT As LongInt = 4096
Const C_ERRNO_STATE_CELL_LIMIT As LongInt = 262144
Const C_ERRNO_WORK_LIMIT As LongInt = _
    64 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

Type CErrnoContract
    AliasText As String
    ReturnKind As UByte
    ParameterCount As UByte
    HasVararg As UByte
    EffectKind As UByte
    SuccessValues As UByte
    FailureValues As UByte
    BoundaryOrdinal As Byte
    ZeroOrdinal As Byte
    NextContract As LongInt
End Type

Type CErrnoAction
    Kind As UByte
    ContractSlot As LongInt
    CallSlot As LongInt
    CallNode As LongInt
    ExpressionId As LongInt
    LocationRow As LongInt
    BlockSlot As LongInt
    PhaseRow As LongInt
    BoundaryNode As LongInt
    ZeroNode As LongInt
    AliasText As String
End Type

Type CErrnoState
    Mode As UByte
    ResultValues As UByte
    BoundaryValues As UByte
    Relation As UByte
    ResultNode As LongInt
    ResultSymbol As LongInt
    BoundaryNode As LongInt
    BoundarySymbol As LongInt
    ErrnoAliases As ULongInt
End Type

Type CErrnoStateSet
    Count As LongInt
    Values(0 To C_ERRNO_PATH_LIMIT - 1) As CErrnoState
End Type

Type CErrnoStateCell
    Value As CErrnoState
    NextInBlock As LongInt
    BlockSlot As LongInt
End Type

Type CErrnoFinding
    Path As String
    MessageText As String
    LineNumber As LongInt
    ColumnNumber As LongInt
End Type

Type CErrnoContext
    Blocks(Any) As CompilerControlBlock
    BlockSlots(Any) As LongInt
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    Calls As SemanticCallIndex
    Contracts(0 To C_ERRNO_CONTRACT_LIMIT - 1) As CErrnoContract
    ContractHeads(0 To C_ERRNO_ALIAS_BUCKETS - 1) As LongInt
    Actions(Any) As CErrnoAction
    ExpressionNodes(Any) As LongInt
    SourceExpressions(Any) As LongInt
    AccessExpressions(Any) As LongInt
    AccessBindings(Any) As LongInt
    AccessStatements(Any) As LongInt
    AccessRoles(Any) As UByte
    AccessAmbiguous(Any) As UByte
    GlobalErrnoSymbols(Any) As UByte
    RelevantPhases(Any) As UByte
    UnsafePhases(Any) As UByte
    CandidateSlots(Any) As LongInt
    CandidateSymbols(0 To C_ERRNO_LOCAL_ALIAS_LIMIT - 1) As LongInt
    IncomingHeads(Any) As LongInt
    Cells(Any) As CErrnoStateCell
    Queue(Any) As LongInt
    FindingBits(Any) As UByte
    BlockCount As LongInt
    ContractCount As LongInt
    CandidateCount As LongInt
    CellCount As LongInt
    QueueRead As LongInt
    QueueWrite As LongInt
    QueueCount As LongInt
End Type

Declare Function CErrnoEvaluateNode(ByVal NodeId As LongInt, _
    ByRef States As CErrnoStateSet, ByRef Context As CErrnoContext, _
    ByVal ConditionContext As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
Declare Sub CErrnoConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As CErrnoContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, _
    ByRef WorkLeft As LongInt)

'' -------------------------------------------------------------------------
'' Pinned portable result contracts
'' -------------------------------------------------------------------------

Private Function CErrnoAliasHash(ByRef AliasText As String) As Integer
    Dim As ULong HashValue = 2166136261UL
    For Position As Integer = 1 To Len(AliasText)
        HashValue Xor= CULng(Asc(Mid(AliasText, Position, 1)))
        HashValue *= 16777619UL
    Next Position
    Return CInt(HashValue Mod C_ERRNO_ALIAS_BUCKETS)
End Function

Private Function CErrnoAddContract(ByRef Context As CErrnoContext, _
    ByRef AliasText As String, ByVal ReturnKind As UByte, _
    ByVal ParameterCount As Integer, ByVal HasVararg As Integer, _
    ByVal EffectKind As UByte, ByVal SuccessValues As UByte, _
    ByVal FailureValues As UByte, ByVal BoundaryOrdinal As Integer, _
    ByVal ZeroOrdinal As Integer, ByRef FailureText As String) As Integer

    '' External C aliases are case-sensitive even though FreeBASIC source
    '' identifiers are not. Keep the linker spelling intact so OPEN and open
    '' cannot share a standard-library contract accidentally.
    AliasText = Trim(AliasText)
    If Context.ContractCount >= C_ERRNO_CONTRACT_LIMIT OrElse _
       Len(AliasText) = 0 OrElse ParameterCount < 0 OrElse _
       ParameterCount > 255 OrElse BoundaryOrdinal < -1 OrElse _
       BoundaryOrdinal >= ParameterCount OrElse ZeroOrdinal < -1 OrElse _
       ZeroOrdinal >= ParameterCount OrElse _
       ReturnKind < C_ERRNO_RETURN_VOID OrElse _
       ReturnKind > C_ERRNO_RETURN_POINTER OrElse _
       EffectKind < C_ERRNO_EFFECT_SPLIT OrElse _
       EffectKind > C_ERRNO_EFFECT_ZERO_BOUNDARY Then
        FailureText = "C errno contract table is invalid or exceeds its limit"
        Return 0
    End If
    If EffectKind = C_ERRNO_EFFECT_MUST_CHECK Then
        If ReturnKind <> C_ERRNO_RETURN_VOID OrElse SuccessValues <> 0 OrElse _
           FailureValues <> 0 Then
            FailureText = "C errno must-check contract is invalid"
            Return 0
        End If
    ElseIf SuccessValues = 0 OrElse FailureValues = 0 OrElse _
           (EffectKind <> C_ERRNO_EFFECT_COUNT_RELATION AndAlso _
            (SuccessValues And FailureValues) <> 0) Then
        FailureText = "C errno result contract does not partition outcomes"
        Return 0
    End If
    If EffectKind = C_ERRNO_EFFECT_COUNT_RELATION AndAlso _
       (BoundaryOrdinal < 0 OrElse ZeroOrdinal < 0) Then
        FailureText = "C errno count contract has no size operands"
        Return 0
    End If
    If EffectKind = C_ERRNO_EFFECT_ZERO_BOUNDARY AndAlso _
       BoundaryOrdinal < 0 Then
        FailureText = "C errno zero-boundary contract has no size operand"
        Return 0
    End If
    For Slot As LongInt = 0 To Context.ContractCount - 1
        If Context.Contracts(Slot).AliasText = AliasText Then
            FailureText = "C errno contract alias is duplicated"
            Return 0
        End If
    Next Slot
    With Context.Contracts(Context.ContractCount)
        .AliasText = AliasText
        .ReturnKind = ReturnKind
        .ParameterCount = ParameterCount
        .HasVararg = IIf(HasVararg, 1, 0)
        .EffectKind = EffectKind
        .SuccessValues = SuccessValues
        .FailureValues = FailureValues
        .BoundaryOrdinal = BoundaryOrdinal
        .ZeroOrdinal = ZeroOrdinal
    End With
    Context.ContractCount += 1
    Return -1
End Function

Private Function CErrnoAddContractList(ByRef Context As CErrnoContext, _
    ByRef AliasesText As String, ByVal ReturnKind As UByte, _
    ByVal ParameterCount As Integer, ByVal HasVararg As Integer, _
    ByVal EffectKind As UByte, ByVal SuccessValues As UByte, _
    ByVal FailureValues As UByte, ByVal BoundaryOrdinal As Integer, _
    ByVal ZeroOrdinal As Integer, ByRef FailureText As String) As Integer

    Dim As Integer ItemStart = 1
    Do
        Dim As Integer Separator = InStr(ItemStart, AliasesText, "|")
        Dim As String AliasText
        If Separator = 0 Then
            AliasText = Mid(AliasesText, ItemStart)
        Else
            AliasText = Mid(AliasesText, ItemStart, Separator - ItemStart)
        End If
        If CErrnoAddContract(Context, AliasText, ReturnKind, ParameterCount, _
           HasVararg, EffectKind, SuccessValues, FailureValues, _
           BoundaryOrdinal, ZeroOrdinal, FailureText) = 0 Then Return 0
        If Separator = 0 Then Exit Do
        ItemStart = Separator + 1
    Loop
    Return -1
End Function

Private Function CErrnoBuildContracts(ByRef Context As CErrnoContext, _
    ByRef FailureText As String) As Integer

    '' These summaries are the errno-relevant portable cases in LLVM
    '' StdLibraryFunctionsChecker.cpp at commit 35a10827d093. Argument types
    '' deliberately remain ABI-flexible because FreeBASIC CRT declarations use
    '' target typedefs; exact alias, linkage, return family and arity are still
    '' required before a summary can apply.
    Dim As UByte Split = C_ERRNO_EFFECT_SPLIT
    Dim As UByte PreserveEffect = C_ERRNO_EFFECT_PRESERVE_SUCCESS
    Dim As UByte Nonnegative = C_ERRNO_RESULT_NONNEGATIVE
    Dim As UByte Negative = C_ERRNO_RESULT_NEGATIVE
    Dim As UByte NonNull = C_ERRNO_RESULT_NONNULL
    Dim As UByte NullValue = C_ERRNO_RESULT_NULL

    If CErrnoAddContractList(Context, "fopen|fdopen|popen", _
       C_ERRNO_RETURN_POINTER, 2, 0, Split, NonNull, NullValue, -1, -1, _
       FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "tmpfile", C_ERRNO_RETURN_POINTER, 0, _
       0, Split, NonNull, NullValue, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "freopen|fgets", _
       C_ERRNO_RETURN_POINTER, 3, 0, Split, NonNull, NullValue, -1, -1, _
       FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "mkdtemp|opendir|fdopendir", _
       C_ERRNO_RETURN_POINTER, 1, 0, Split, NonNull, NullValue, -1, -1, _
       FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "getcwd|realpath", _
       C_ERRNO_RETURN_POINTER, 2, 0, Split, NonNull, NullValue, -1, -1, _
       FailureText) = 0 Then Return 0

    If CErrnoAddContractList(Context, "pclose", C_ERRNO_RETURN_SIGNED, 1, _
       0, Split, Nonnegative, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "getc|fgetc", C_ERRNO_RETURN_SIGNED, 1, _
       0, Split, Nonnegative, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "putc|fputc|fputs|ungetc", _
       C_ERRNO_RETURN_SIGNED, 2, 0, Split, Nonnegative, Negative, -1, -1, _
       FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "dup|dirfd|mkstemp", _
       C_ERRNO_RETURN_SIGNED, 1, 0, Split, Nonnegative, Negative, -1, -1, _
       FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "dup2|creat", C_ERRNO_RETURN_SIGNED, 2, _
       0, Split, Nonnegative, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "socket", C_ERRNO_RETURN_SIGNED, 3, 0, _
       Split, Nonnegative, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "accept", _
       C_ERRNO_RETURN_SIGNED, 3, 0, Split, Nonnegative, Negative, -1, -1, _
       FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "recvmsg|sendmsg", _
       C_ERRNO_RETURN_SIGNED, 3, 0, Split, C_ERRNO_RESULT_POSITIVE, _
       Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "readlink", C_ERRNO_RETURN_SIGNED, 3, _
       0, C_ERRNO_EFFECT_ZERO_BOUNDARY, C_ERRNO_RESULT_POSITIVE, Negative, _
       2, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "recv|send", C_ERRNO_RETURN_SIGNED, 4, _
       0, C_ERRNO_EFFECT_ZERO_BOUNDARY, C_ERRNO_RESULT_POSITIVE, Negative, _
       2, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "readlinkat", C_ERRNO_RETURN_SIGNED, 4, _
       0, C_ERRNO_EFFECT_ZERO_BOUNDARY, C_ERRNO_RESULT_POSITIVE, Negative, _
       3, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "recvfrom|sendto", _
       C_ERRNO_RETURN_SIGNED, 6, 0, C_ERRNO_EFFECT_ZERO_BOUNDARY, _
       C_ERRNO_RESULT_POSITIVE, Negative, 2, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "open", C_ERRNO_RETURN_SIGNED, 3, -1, _
       Split, Nonnegative, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "openat", C_ERRNO_RETURN_SIGNED, 4, -1, _
       Split, Nonnegative, Negative, -1, -1, FailureText) = 0 Then Return 0

    If CErrnoAddContractList(Context, _
       "fclose|fflush|fdatasync|fsync|closedir|close", _
       C_ERRNO_RETURN_SIGNED, 1, 0, Split, C_ERRNO_RESULT_ZERO, Negative, _
       -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, _
       "pipe|rmdir|chdir|unlink", C_ERRNO_RETURN_SIGNED, 1, 0, _
       Split, C_ERRNO_RESULT_ZERO, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, _
       "fseek|fseeko|symlinkat|lockf|mkdirat|mknod|unlinkat|bind|" + _
       "getpeername|getsockname|connect|chown|lchown|fchown", _
       C_ERRNO_RETURN_SIGNED, 3, 0, Split, C_ERRNO_RESULT_ZERO, Negative, _
       -1, -1, FailureText) = 0 Then Return 0

    If CErrnoAddContractList(Context, _
       "access|truncate|symlink|mkdir|chmod|fchmod|link|stat|lstat|" + _
       "fstat|listen|shutdown|utime|futimens|utimes|nanosleep|" + _
       "clock_gettime|getitimer", C_ERRNO_RETURN_SIGNED, 2, 0, Split, _
       C_ERRNO_RESULT_ZERO, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, _
       "faccessat|mknodat|fchmodat|fstatat|renameat|socketpair|utimensat", _
       C_ERRNO_RETURN_SIGNED, 4, 0, Split, C_ERRNO_RESULT_ZERO, Negative, _
       -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "fchownat|linkat|setsockopt|getsockopt", _
       C_ERRNO_RETURN_SIGNED, 5, 0, Split, C_ERRNO_RESULT_ZERO, Negative, _
       -1, -1, FailureText) = 0 Then Return 0

    If CErrnoAddContractList(Context, "fgetpos|fsetpos", _
       C_ERRNO_RETURN_SIGNED, 2, 0, PreserveEffect, C_ERRNO_RESULT_ZERO, _
       C_ERRNO_RESULT_POSITIVE Or Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "ftell", C_ERRNO_RETURN_SIGNED, 1, 0, _
       PreserveEffect, Nonnegative, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "fileno", C_ERRNO_RETURN_SIGNED, 1, 0, _
       PreserveEffect, Nonnegative, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "ftello", C_ERRNO_RETURN_SIGNED, 1, 0, _
       Split, Nonnegative, Negative, -1, -1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "fread|fwrite", _
       C_ERRNO_RETURN_UNSIGNED, 4, 0, C_ERRNO_EFFECT_COUNT_RELATION, _
       Nonnegative, Nonnegative, 2, 1, FailureText) = 0 OrElse _
       CErrnoAddContractList(Context, "rewind", C_ERRNO_RETURN_VOID, 1, 0, _
       C_ERRNO_EFFECT_MUST_CHECK, 0, 0, -1, -1, FailureText) = 0 Then Return 0

    For Slot As LongInt = Context.ContractCount - 1 To 0 Step -1
        Dim As Integer Bucket = _
            CErrnoAliasHash(Context.Contracts(Slot).AliasText)
        Context.Contracts(Slot).NextContract = Context.ContractHeads(Bucket)
        Context.ContractHeads(Bucket) = Slot + 1
    Next Slot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Exact bodyless C identities and ABI shape
'' -------------------------------------------------------------------------

Private Function CErrnoEffectiveType(ByVal SymbolId As LongInt, _
    ByRef PrimitiveText As String, ByRef SubtypeId As LongInt, _
    ByRef PointerDepth As LongInt, ByRef StorageBytes As LongInt, _
    ByRef TypeRow As LongInt) As Integer
    TypeRow = Schema27Find("NT", "symbol", LTrim(Str(SymbolId)), "value")
    If TypeRow = 0 Then Return 0
    PrimitiveText = Schema27Value(TypeRow, 4)
    SubtypeId = Schema27Number(TypeRow, 5)
    PointerDepth = Schema27Number(TypeRow, 6)
    StorageBytes = Schema27Number(TypeRow, 9)
    Return -1
End Function

Private Function CErrnoReturnMatches(ByVal ProcedureId As LongInt, _
    ByVal ReturnKind As UByte) As Integer
    Dim As LongInt ProcedureRow = _
        Schema27Find("F", LTrim(Str(ProcedureId)))
    If ProcedureRow = 0 Then Return 0
    If ReturnKind = C_ERRNO_RETURN_VOID Then _
        Return (Schema27Value(ProcedureRow, 2) = "sub")
    If Schema27Value(ProcedureRow, 2) <> "function" Then Return 0
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes, TypeRow
    If CErrnoEffectiveType(ProcedureId, PrimitiveText, SubtypeId, _
       PointerDepth, StorageBytes, TypeRow) = 0 Then Return 0
    If ReturnKind = C_ERRNO_RETURN_POINTER Then Return (PointerDepth >= 1)
    If PointerDepth <> 0 OrElse SubtypeId <> 0 OrElse _
       StorageBytes < 1 OrElse StorageBytes > 8 Then Return 0
    If ReturnKind = C_ERRNO_RETURN_SIGNED Then Return _
        (Schema20Choice(PrimitiveText, _
         "|byte|short|long|integer|longint|") <> 0)
    If ReturnKind = C_ERRNO_RETURN_UNSIGNED Then Return _
        (Schema20Choice(PrimitiveText, _
         "|ubyte|ushort|ulong|uinteger|ulongint|") <> 0)
    Return 0
End Function

Private Function CErrnoContractMatches(ByVal ProcedureId As LongInt, _
    ByRef ContractValue As CErrnoContract) As Integer
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If ProcedureRow = 0 OrElse _
       Schema27Number(ProcedureRow, 4) <> ContractValue.ParameterCount OrElse _
       CErrnoReturnMatches(ProcedureId, ContractValue.ReturnKind) = 0 Then _
        Return 0
    Dim As LongInt VarargCount
    For Ordinal As Integer = 0 To ContractValue.ParameterCount - 1
        Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), _
            LTrim(Str(Ordinal)))
        If FormalRow = 0 Then Return 0
        If Schema27Value(FormalRow, 4) = "vararg" Then
            VarargCount += 1
            If Ordinal <> ContractValue.ParameterCount - 1 Then Return 0
        End If
    Next Ordinal
    Return (VarargCount = IIf(ContractValue.HasVararg, 1, 0))
End Function

Private Function CErrnoExternalAlias(ByRef Context As CErrnoContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String
    If SemanticCallIndexLive(Context.Calls) = 0 OrElse CallSlot < 1 OrElse _
       CallSlot > Context.Calls.NodeCount Then Return ""
    Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
    Dim As String IdentityText = Schema27Value(CallRow, 1)
    Dim As String SymbolText = Schema27Value(CallRow, 9)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
    Dim As LongInt ProcedureRow = Schema27Find("F", SymbolText)
    If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       Schema27Property(IdentityText, "call-kind") <> "direct" OrElse _
       Context.Calls.Nodes(CallSlot).LeftSlot <> 0 OrElse _
       Schema27Value(SymbolRow, 3) <> "procedure" OrElse _
       (Schema27Value(ProcedureRow, 2) <> "function" AndAlso _
        Schema27Value(ProcedureRow, 2) <> "sub") OrElse _
       Schema27Number(ProcedureRow, 6) <> 0 Then Return ""
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C errno procedure-body budget exceeded", FailureText) = 0 Then _
            Return ""
        If Schema27Value(BodyRow, 1) = SymbolText Then Return ""
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Dim As String ConventionText = Schema27Value(ProcedureRow, 3)
    If ConventionText <> "cdecl" Then
        Dim As LongInt TargetRow = Schema27Find("Q", _
            LTrim(Str(Schema27Rows(ProcedureRow).ModuleOrdinal)))
        If ConventionText <> "stdcall" OrElse _
           Schema27Value(TargetRow, 2) <> "win64" OrElse _
           Schema27Number(TargetRow, 6) <> 8 Then Return ""
    End If
    Dim As String LinkageText = Schema27Value(Schema27Find( _
        "K", "symbol", SymbolText, "procedure-linkage"), 4)
    If LinkageText <> "c" AndAlso LinkageText <> "basic" Then Return ""
    Return Schema27Value(SymbolRow, 15)
End Function

Private Function CErrnoAccessorSignature(ByVal ProcedureId As LongInt, _
    ByRef AliasText As String) As Integer
    If Schema20Choice(AliasText, _
       "|__errno_location|___errno|__errno|_errno|__error|_errnop|" + _
       "__stdc_geterrnoptr|") = 0 Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Number(ProcedureRow, 4) <> 0 Then Return 0
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes, TypeRow
    If CErrnoEffectiveType(ProcedureId, PrimitiveText, SubtypeId, _
       PointerDepth, StorageBytes, TypeRow) = 0 Then Return 0
    Return (PointerDepth = 1 AndAlso SubtypeId = 0 AndAlso _
        Schema20Choice(PrimitiveText, "|long|integer|") <> 0)
End Function

'' -------------------------------------------------------------------------
'' Source sites, selected operands and compiler graph indexes
'' -------------------------------------------------------------------------

Private Function CErrnoExpressionSite(ByVal ExpressionId As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt, ByRef Generated As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Fact
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
       SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then Return 0
    SitePath = Origin.Path
    SiteLine = Origin.LineNumber
    SiteColumn = Origin.ColumnNumber
    Generated = Origin.Generated
    Return (Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso SiteColumn > 0)
End Function

Private Function CErrnoLocationSite(ByVal LocationRow As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt) As Integer
    SitePath = "": SiteLine = 0: SiteColumn = 0
    If LocationRow < 1 Then Return 0
    If Schema27Value(LocationRow, 0) = "MI" Then
        If Schema27Number(LocationRow, 9) <> 1 Then Return 0
        SitePath = Schema27Value(LocationRow, 10)
        SiteLine = Schema27Number(LocationRow, 11)
        SiteColumn = Schema27Number(LocationRow, 12) + 1
        Return (Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso _
            SiteColumn > 0)
    End If
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = _
        Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = _
        Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If SourceRow = 0 OrElse FileRow = 0 Then Return 0
    SitePath = Schema27Value(FileRow, 2)
    SiteLine = Schema27Number(LocationRow, 5)
    SiteColumn = Schema27Number(LocationRow, 6) + 1
    Return (Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso _
        SiteColumn > 0)
End Function

Private Function CErrnoStatementMacroSite(ByVal StatementId As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt, ByRef Generated As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    SitePath = "": SiteLine = 0: SiteColumn = 0: Generated = 0
    If StatementId < 1 Then Return 0
    Dim As String StatementText = LTrim(Str(StatementId))
    Dim As LongInt StatementLocation = _
        Schema27Find("LOC", "statement", StatementText, "range")
    If StatementLocation > 0 AndAlso _
       Schema27Value(StatementLocation, 11) = "mapped" Then Return 0
    Dim As LongInt OriginRow = _
        Schema27Find("MR", "statement", StatementText, "start")
    Dim As LongInt MacroRow = _
        Schema27Find("MI", Schema27Value(OriginRow, 3))
    Dim As LongInt StepsLeft = Schema27Count("MI")
    Do While MacroRow > 0 AndAlso StepsLeft > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C errno macro-site budget exceeded", FailureText) = 0 Then Return 0
        StepsLeft -= 1
        If Schema27Number(MacroRow, 9) = 1 Then
            If CErrnoLocationSite(MacroRow, SitePath, SiteLine, SiteColumn) = 0 _
                Then Return 0
            Generated = -1
            Return -1
        End If
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Loop
    Return 0
End Function

Private Function CErrnoBindingSite(ByVal BindingId As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt, ByRef Generated As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    SitePath = "": SiteLine = 0: SiteColumn = 0: Generated = 0
    If BindingId < 1 Then Return 0
    Dim As String BindingText = LTrim(Str(BindingId))
    Dim As LongInt LocationRow = _
        Schema27Find("LOC", "binding", BindingText, "range")
    If CErrnoLocationSite(LocationRow, SitePath, SiteLine, SiteColumn) Then _
        Return -1

    '' A binding selected from macro-generated text has no physical token of
    '' its own. Its owning statement carries the expansion chain back to the
    '' root invocation, which is the only honest source location to publish.
    Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", BindingText)
    Dim As String StatementText = Schema27Value(OwnerRow, 3)
    If Len(StatementText) = 0 Then Return 0
    Return CErrnoStatementMacroSite(CLng(Val(StatementText)), SitePath, _
        SiteLine, SiteColumn, Generated, WorkLeft, FailureText)
End Function

Private Function CErrnoCallLocation(ByRef Context As CErrnoContext, _
    ByVal CallSlot As LongInt, ByVal CallNode As LongInt, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticCallMappedTargetLocation(Context.Calls, CallSlot, LocationRow, _
       WorkLeft, FailureText) = 0 Then Return 0
    If LocationRow > 0 OrElse _
       Context.Calls.Nodes(CallSlot).ExpressionId > 0 Then Return -1

    '' Statement-root Subs and discarded Functions have no E record. Their
    '' compiler-selected binding still provides the physical token range.
    Dim As LongInt OwnerRow = _
        Schema27Find("OWN", "node", LTrim(Str(CallNode)))
    Dim As String StatementText = Schema27Value(OwnerRow, 3)
    If Len(StatementText) = 0 Then Return -1
    Dim As LongInt StatementLocation = _
        Schema27Find("LOC", "statement", StatementText, "range")
    If Schema27Value(StatementLocation, 11) <> "mapped" Then
        Dim As LongInt OriginRow = _
            Schema27Find("MR", "statement", StatementText, "start")
        Dim As LongInt MacroRow = _
            Schema27Find("MI", Schema27Value(OriginRow, 3))
        Dim As LongInt StepsLeft = Schema27Count("MI")
        Do While MacroRow > 0 AndAlso StepsLeft > 0
            If SemanticValueSpendWork(WorkLeft, _
               "C errno macro-site budget exceeded", FailureText) = 0 Then _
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
           "C errno call-site budget exceeded", FailureText) = 0 Then Return 0
        BindingOrdinal += 1
        If Schema27Rows(RowIndex).ModuleOrdinal = _
           Schema27Rows(CallRow).ModuleOrdinal AndAlso _
           Schema27Value(RowIndex, 1) = ProcedureText AndAlso _
           Schema27Value(RowIndex, 2) = "reference" Then
            Dim As String BindingText = LTrim(Str(BindingOrdinal))
            If Schema27Value(Schema27Find( _
               "OWN", "binding", BindingText), 3) = StatementText Then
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
                            "C errno statement call has ambiguous target locations"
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

Private Function CErrnoArgumentNode(ByRef Context As CErrnoContext, _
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
        FailureText = "C errno argument has no selected value"
        Return 0
    End If
    NodeId = Schema27Number(Context.Calls.Nodes(ValueSlot).RowIndex, 1)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        FailureText = "C errno argument node is out of range"
        Return 0
    End If
    Return -1
End Function

Private Function CErrnoIndexBlockSlots(ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.BlockSlots(0 To UBound(ContractNodes))
    For Slot As LongInt = 1 To Context.BlockCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno block-index budget exceeded"
            Return 0
        End If
        Dim As LongInt NodeId = _
            Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        If NodeId < 1 OrElse NodeId > UBound(Context.BlockSlots) OrElse _
           Context.BlockSlots(NodeId) <> 0 Then
            FailureText = "C errno control-block identity is invalid"
            Return 0
        End If
        Context.BlockSlots(NodeId) = Slot
    Next Slot
    Return -1
End Function

Private Function CErrnoBuildEvaluationIndex(ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno evaluation-index budget exceeded"
            Return 0
        End If
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(Context.Heads) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then
            FailureText = "C errno evaluation identity is out of range"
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

Private Function CErrnoPhaseForNode(ByVal NodeId As LongInt, _
    ByRef Context As CErrnoContext, ByRef BlockSlot As LongInt) As LongInt
    BlockSlot = 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt RootId = ContractNodes(NodeId).RootId
    If RootId < 1 OrElse RootId > UBound(Context.BlockSlots) Then Return 0
    BlockSlot = Context.BlockSlots(RootId)
    If BlockSlot < 1 OrElse BlockSlot > Context.BlockCount Then Return 0
    Return Context.Blocks(BlockSlot).PhaseRow
End Function

'' -------------------------------------------------------------------------
'' Errno access and call inventory
'' -------------------------------------------------------------------------

Private Function CErrnoIndexGlobalSymbols(ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.GlobalErrnoSymbols(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno global-symbol budget exceeded"
            Return 0
        End If
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               .AliasText <> "errno" OrElse _
               (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN) = 0 OrElse _
               .ArrayRank <> 0 Then Continue For
        End With
        Dim As String PrimitiveText
        Dim As LongInt SubtypeId, PointerDepth, StorageBytes, TypeRow
        If CErrnoEffectiveType(SymbolId, PrimitiveText, SubtypeId, _
           PointerDepth, StorageBytes, TypeRow) AndAlso PointerDepth = 0 AndAlso _
           SubtypeId = 0 AndAlso StorageBytes = 4 AndAlso _
           Schema20Choice(PrimitiveText, "|long|integer|") <> 0 Then _
            Context.GlobalErrnoSymbols(SymbolId) = 1
    Next SymbolId
    Return -1
End Function

Private Function CErrnoAccessRoleCode(ByRef RoleText As String) As UByte
    Select Case RoleText
    Case "read": Return C_ERRNO_ACCESS_READ
    Case "write": Return C_ERRNO_ACCESS_WRITE
    Case "read-write"
        Return C_ERRNO_ACCESS_READ Or C_ERRNO_ACCESS_WRITE
    Case "address", "byref"
        Return C_ERRNO_ACCESS_EXPOSE
    End Select
    Return 0
End Function

Private Function CErrnoIndexBindingInventory(ByRef Context As CErrnoContext, _
    GlobalBindings() As UByte, BindingRoles() As UByte, _
    ByRef BindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    BindingCount = Schema27Count("B")
    ReDim GlobalBindings(0 To BindingCount)
    ReDim BindingRoles(0 To BindingCount)
    Dim As LongInt BindingOrdinal, RowIndex = Schema27First("B")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno binding-index budget exceeded"
            Return 0
        End If
        BindingOrdinal += 1
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If Schema27Value(RowIndex, 2) = "reference" AndAlso SymbolId > 0 _
           AndAlso SymbolId <= UBound(Context.GlobalErrnoSymbols) AndAlso _
           Context.GlobalErrnoSymbols(SymbolId) Then _
            GlobalBindings(BindingOrdinal) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingOrdinal <> BindingCount Then
        FailureText = "C errno binding inventory is incomplete"
        Return 0
    End If

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno access-role index budget exceeded"
            Return 0
        End If
        Dim As LongInt BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then
            FailureText = "C errno access-role binding is invalid"
            Return 0
        End If
        ' ACC also describes ordinary calls through procedure pointers.
        ' The schema reader validates those generic roles. Only a proved
        ' global errno binding needs this rule's read/write/expose contract.
        If GlobalBindings(BindingId) = 0 Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        Dim As UByte RoleCode = _
            CErrnoAccessRoleCode(Schema27Value(RowIndex, 2))
        If RoleCode = 0 Then
            FailureText = "C errno access role is invalid"
            Return 0
        End If
        If BindingRoles(BindingId) = 0 Then
            BindingRoles(BindingId) = RoleCode
        ElseIf BindingRoles(BindingId) <> RoleCode Then
            FailureText = "C errno binding has conflicting access roles"
            Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CErrnoIndexSourceLinks(ByRef Context As CErrnoContext, _
    GlobalBindings() As UByte, BindingRoles() As UByte, _
    ByVal BindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As UByte BindingMapped()
    ReDim BindingMapped(0 To BindingCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno expression-link budget exceeded"
            Return 0
        End If
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If ExpressionId > 0 AndAlso _
               ExpressionId <= UBound(Context.ExpressionNodes) _
               AndAlso NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
                Dim As LongInt ExpressionRow = _
                    Schema27Find("E", LTrim(Str(ExpressionId)))
                If Schema27Number(ExpressionRow, 8) = _
                   ContractNodes(NodeId).ClassId Then
                    Context.ExpressionNodes(ExpressionId) = NodeId
                    If Context.SourceExpressions(NodeId) = 0 Then _
                        Context.SourceExpressions(NodeId) = ExpressionId
                End If
            End If
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso _
               Schema27Value(RowIndex, 3) = "binding" AndAlso _
               Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
               ContractNodes(NodeId).ClassId = _
                    FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
                If SymbolId > 0 AndAlso _
                   SymbolId <= UBound(Context.GlobalErrnoSymbols) AndAlso _
                   Context.GlobalErrnoSymbols(SymbolId) Then
                    Dim As String BindingText = LTrim(Str(BindingId))
                    Dim As LongInt NodeRow = _
                        Schema27Find("N", LTrim(Str(NodeId)))
                    Dim As LongInt BindingRow = _
                        Schema27Subject("binding", BindingText)
                    Dim As UByte RoleCode
                    If BindingId > 0 AndAlso BindingId <= BindingCount Then _
                        RoleCode = BindingRoles(BindingId)
                    If BindingId < 1 OrElse BindingId > BindingCount OrElse _
                       GlobalBindings(BindingId) = 0 OrElse NodeRow = 0 OrElse _
                       BindingRow = 0 OrElse _
                       Schema27Value(BindingRow, 2) <> "reference" OrElse _
                       Schema27Number(BindingRow, 1) <> SymbolId OrElse _
                       Schema27Rows(BindingRow).ModuleOrdinal <> _
                            Schema27Rows(NodeRow).ModuleOrdinal OrElse _
                       Schema27Rows(RowIndex).ModuleOrdinal <> _
                            Schema27Rows(NodeRow).ModuleOrdinal OrElse _
                       RoleCode = 0 Then
                        FailureText = _
                            "C errno global binding or access role is incomplete"
                        Return 0
                    End If
                    If Context.AccessBindings(NodeId) = 0 Then
                        Context.AccessBindings(NodeId) = BindingId
                        Context.AccessRoles(NodeId) = RoleCode
                        BindingMapped(BindingId) = 1
                    ElseIf Context.AccessBindings(NodeId) <> BindingId OrElse _
                           Context.AccessRoles(NodeId) <> RoleCode Then
                        Context.AccessAmbiguous(NodeId) = 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For BindingId As LongInt = 1 To BindingCount
        If GlobalBindings(BindingId) AndAlso _
           (BindingRoles(BindingId) = 0 OrElse BindingMapped(BindingId) = 0) Then
            FailureText = _
                "C errno global access has no complete source binding"
            Return 0
        End If
    Next BindingId
    Return -1
End Function

Private Function CErrnoIndexMacroAccesses(ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    '' Generated variable references have no physical B or E record. Index the
    '' exact symbol receipts by expansion so a node is accepted only when its
    '' owning statement and the same macro expansion both name external errno.
    Dim As LongInt MacroHeads(0 To C_ERRNO_ALIAS_BUCKETS - 1)
    Dim As LongInt NextMacroRows()
    ReDim NextMacroRows(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno macro-receipt budget exceeded"
            Return 0
        End If
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            Dim As LongInt MacroId = Schema27Number(RowIndex, 3)
            If SymbolId > 0 AndAlso MacroId > 0 Then
                Dim As String MacroKey = _
                    LTrim(Str(SymbolId)) + ":" + LTrim(Str(MacroId))
                Dim As Integer Bucket = CErrnoAliasHash(MacroKey)
                NextMacroRows(RowIndex) = MacroHeads(Bucket)
                MacroHeads(Bucket) = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno generated-access budget exceeded"
            Return 0
        End If
        If Context.AccessExpressions(NodeId) <> 0 OrElse _
           Context.AccessBindings(NodeId) <> 0 OrElse _
           ContractNodes(NodeId).ClassId <> _
                FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
        If SymbolId < 1 OrElse _
           SymbolId > UBound(Context.GlobalErrnoSymbols) OrElse _
           Context.GlobalErrnoSymbols(SymbolId) = 0 Then Continue For
        Dim As LongInt OwnerRow = _
            Schema27Find("OWN", "node", LTrim(Str(NodeId)))
        Dim As LongInt StatementId = Schema27Number(OwnerRow, 3)
        Dim As String StatementText = LTrim(Str(StatementId))
        Dim As LongInt OriginRow = _
            Schema27Find("MR", "statement", StatementText, "start")
        Dim As LongInt MacroId = Schema27Number(OriginRow, 3)
        If OwnerRow = 0 OrElse StatementId < 1 OrElse OriginRow = 0 OrElse _
           MacroId < 1 Then Continue For
        Dim As String MacroKey = _
            LTrim(Str(SymbolId)) + ":" + LTrim(Str(MacroId))
        Dim As Integer Bucket = CErrnoAliasHash(MacroKey)
        Dim As LongInt ReceiptRow = MacroHeads(Bucket)
        Do While ReceiptRow > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then
                FailureText = "C errno generated-symbol budget exceeded"
                Return 0
            End If
            If Schema27Number(ReceiptRow, 2) = SymbolId AndAlso _
               Schema27Number(ReceiptRow, 3) = MacroId AndAlso _
               Schema27Rows(ReceiptRow).ModuleOrdinal = _
                    Schema27Rows(OwnerRow).ModuleOrdinal Then
                Context.AccessStatements(NodeId) = StatementId
                Exit Do
            End If
            ReceiptRow = NextMacroRows(ReceiptRow)
        Loop
    Next NodeId

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno generated-access validation budget exceeded"
            Return 0
        End If
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
        If SymbolId < 1 OrElse _
           SymbolId > UBound(Context.GlobalErrnoSymbols) OrElse _
           Context.GlobalErrnoSymbols(SymbolId) = 0 OrElse _
           Context.AccessExpressions(NodeId) <> 0 OrElse _
           Context.AccessBindings(NodeId) <> 0 OrElse _
           Context.AccessStatements(NodeId) <> 0 Then Continue For
        Dim As LongInt OwnerRow = _
            Schema27Find("OWN", "node", LTrim(Str(NodeId)))
        Dim As String StatementText = Schema27Value(OwnerRow, 3)
        If Schema27Find("MR", "statement", StatementText, "start") > 0 Then
            FailureText = _
                "C errno generated access has no exact symbol receipt"
            Return 0
        End If
    Next NodeId
    Return -1
End Function

Private Function CErrnoIndexDereferenceAccesses( _
    ByRef Context As CErrnoContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno dereference-index budget exceeded"
            Return 0
        End If
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "pointer-dereference-operand" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            Dim As LongInt NodeId
            If ExpressionId > 0 AndAlso _
               ExpressionId <= UBound(Context.ExpressionNodes) Then _
                NodeId = Context.ExpressionNodes(ExpressionId)
            If NodeId > 0 Then
                If Context.AccessExpressions(NodeId) = 0 Then
                    Context.AccessExpressions(NodeId) = ExpressionId
                ElseIf Context.AccessExpressions(NodeId) <> ExpressionId Then
                    Context.AccessAmbiguous(NodeId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    '' A few C libraries expose errno as an external variable instead of an
    '' accessor macro. Its exact external alias and signed int type were proven
    '' above, so the source variable node is the access itself.
    For ExpressionId As LongInt = 1 To UBound(Context.ExpressionNodes)
        Dim As LongInt NodeId = Context.ExpressionNodes(ExpressionId)
        If NodeId < 1 OrElse _
           ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then _
            Continue For
        Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
        If SymbolId < 1 OrElse SymbolId > UBound(Context.GlobalErrnoSymbols) _
            Then Continue For
        If Context.GlobalErrnoSymbols(SymbolId) Then
            If Context.AccessExpressions(NodeId) = 0 Then
                Context.AccessExpressions(NodeId) = ExpressionId
            ElseIf Context.AccessExpressions(NodeId) <> ExpressionId Then
                Context.AccessAmbiguous(NodeId) = 1
            End If
        End If
    Next ExpressionId
    Return -1
End Function

Private Function CErrnoIndexAccessExpressions(ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.SourceExpressions(0 To UBound(ContractNodes))
    ReDim Context.AccessExpressions(0 To UBound(ContractNodes))
    ReDim Context.AccessBindings(0 To UBound(ContractNodes))
    ReDim Context.AccessStatements(0 To UBound(ContractNodes))
    ReDim Context.AccessRoles(0 To UBound(ContractNodes))
    ReDim Context.AccessAmbiguous(0 To UBound(ContractNodes))
    ReDim Context.ExpressionNodes(0 To Schema27RowCount)
    Dim As UByte GlobalBindings(), BindingRoles()
    Dim As LongInt BindingCount
    If CErrnoIndexBindingInventory(Context, GlobalBindings(), BindingRoles(), _
       BindingCount, WorkLeft, FailureText) = 0 OrElse _
       CErrnoIndexSourceLinks(Context, GlobalBindings(), BindingRoles(), _
       BindingCount, WorkLeft, FailureText) = 0 OrElse _
       CErrnoIndexMacroAccesses(Context, WorkLeft, FailureText) = 0 OrElse _
       CErrnoIndexDereferenceAccesses(Context, WorkLeft, FailureText) = 0 Then _
        Return 0
    Return -1
End Function

Private Function CErrnoContractSlot(ByRef Context As CErrnoContext, _
    ByRef AliasText As String, ByVal ProcedureId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As Integer Bucket = CErrnoAliasHash(AliasText)
    Dim As LongInt LinkValue = Context.ContractHeads(Bucket)
    Do While LinkValue > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno contract lookup budget exceeded"
            Return 0
        End If
        Dim As LongInt Slot = LinkValue - 1
        If Slot < 0 OrElse Slot >= Context.ContractCount Then
            FailureText = "C errno contract hash is invalid"
            Return 0
        End If
        If Context.Contracts(Slot).AliasText = AliasText AndAlso _
           CErrnoContractMatches(ProcedureId, Context.Contracts(Slot)) Then _
            Return Slot + 1
        LinkValue = Context.Contracts(Slot).NextContract
    Loop
    Return 0
End Function

Private Function CErrnoIndexCalls(ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then _
        Return 0
    ReDim Context.Actions(0 To UBound(ContractNodes))
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno call-index budget exceeded"
            Return 0
        End If
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        Dim As String AliasText = CErrnoExternalAlias(Context, CallSlot, _
            WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Len(AliasText) = 0 Then Continue For
        Dim As LongInt CallNode = Schema27Number(CallRow, 1)
        If CallNode < 1 OrElse CallNode > UBound(Context.Actions) OrElse _
           Context.Actions(CallNode).Kind <> 0 Then
            FailureText = "C errno call identity is duplicated or out of range"
            Return 0
        End If
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
        Dim As UByte ActionKind = C_ERRNO_ACTION_GENERIC_CALL
        Dim As LongInt ContractSlot
        If CErrnoAccessorSignature(ProcedureId, AliasText) Then
            ActionKind = C_ERRNO_ACTION_ACCESSOR
        Else
            ContractSlot = CErrnoContractSlot(Context, AliasText, ProcedureId, _
                WorkLeft, FailureText)
            If Len(FailureText) Then Return 0
            If ContractSlot > 0 Then ActionKind = C_ERRNO_ACTION_CONTRACT_CALL
        End If
        Dim As LongInt BlockSlot
        Dim As LongInt PhaseRow = _
            CErrnoPhaseForNode(CallNode, Context, BlockSlot)
        If PhaseRow = 0 Then
            FailureText = "C errno external call has no executable phase"
            Return 0
        End If
        With Context.Actions(CallNode)
            .Kind = ActionKind
            .ContractSlot = ContractSlot
            .CallSlot = CallSlot
            .CallNode = CallNode
            .ExpressionId = Context.Calls.Nodes(CallSlot).ExpressionId
            .BlockSlot = BlockSlot
            .PhaseRow = PhaseRow
            .AliasText = AliasText
        End With
        If ActionKind <> C_ERRNO_ACTION_GENERIC_CALL Then _
            Context.RelevantPhases(PhaseRow) = 1
        If ActionKind = C_ERRNO_ACTION_CONTRACT_CALL AndAlso _
           (Context.Contracts(ContractSlot - 1).EffectKind = _
                C_ERRNO_EFFECT_COUNT_RELATION OrElse _
            Context.Contracts(ContractSlot - 1).EffectKind = _
                C_ERRNO_EFFECT_ZERO_BOUNDARY) Then
            With Context.Actions(CallNode)
                If CErrnoArgumentNode(Context, CallSlot, _
                   Context.Contracts(ContractSlot - 1).BoundaryOrdinal, _
                   .BoundaryNode, WorkLeft, FailureText) = 0 Then Return 0
                If Context.Contracts(ContractSlot - 1).EffectKind = _
                   C_ERRNO_EFFECT_COUNT_RELATION Then
                    If CErrnoArgumentNode(Context, CallSlot, _
                       Context.Contracts(ContractSlot - 1).ZeroOrdinal, _
                       .ZeroNode, WorkLeft, FailureText) = 0 Then Return 0
                End If
            End With
        End If
    Next CallSlot
    Return -1
End Function

Private Function CErrnoMarkRelevantAccesses(ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For NodeId As LongInt = 1 To UBound(Context.AccessExpressions)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno access-phase budget exceeded"
            Return 0
        End If
        If Context.AccessExpressions(NodeId) = 0 AndAlso _
           Context.AccessBindings(NodeId) = 0 AndAlso _
           Context.AccessStatements(NodeId) = 0 Then Continue For
        Dim As Integer IsPotentialAccess
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
            If SymbolId > 0 AndAlso _
               SymbolId <= UBound(Context.GlobalErrnoSymbols) AndAlso _
               Context.GlobalErrnoSymbols(SymbolId) Then IsPotentialAccess = -1
        End If
        If IsPotentialAccess = 0 Then Continue For
        Dim As LongInt BlockSlot
        Dim As LongInt PhaseRow = _
            CErrnoPhaseForNode(NodeId, Context, BlockSlot)
        If PhaseRow = 0 Then
            FailureText = "C errno access has no executable phase"
            Return 0
        End If
        Context.RelevantPhases(PhaseRow) = 1
    Next NodeId
    Return -1
End Function

Private Function CErrnoValidatePhases(ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For Slot As LongInt = 1 To Context.BlockCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno phase-validation budget exceeded"
            Return 0
        End If
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.RelevantPhases) Then
            FailureText = "C errno control-flow phase is invalid"
            Return 0
        End If
        If Context.RelevantPhases(PhaseRow) = 0 Then Continue For
        If Context.Blocks(Slot).HasEmbeddedAssembly OrElse _
           (Context.Blocks(Slot).HasOpaqueFlow AndAlso _
            Context.Blocks(Slot).EmbeddedBound = 0) Then _
            Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then
                FailureText = "C errno edge-validation budget exceeded"
                Return 0
            End If
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|" + _
               "subroutine-return|") <> 0 Then Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    For PhaseRow As LongInt = 1 To UBound(Context.RelevantPhases)
        If Context.RelevantPhases(PhaseRow) = 0 Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
        If ProcedureId > 0 AndAlso ProcedureId <= UBound(ContractSymbols) _
           AndAlso ContractSymbols(ProcedureId).BodyHasOpaqueCode Then _
            Context.UnsafePhases(PhaseRow) = 1
    Next PhaseRow
    Return -1
End Function

Private Function CErrnoCapabilitiesAvailable(ByRef FailureText As String) As Integer
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, _
           "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-pointer-addresses") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-pointer-dereferences") = 0 Then
            FailureText = "C errno checks require linkage, original arguments, " + _
                "origins, pointer-address and pointer-dereference facts"
            Return 0
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Local errno-pointer aliases
'' -------------------------------------------------------------------------

Private Function CErrnoCandidateProcedure(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    Dim As Integer Depth
    Do While Depth <= MEMORY_SEMANTIC_DEPTH_LIMIT
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno lexical-owner budget exceeded"
            Return 0
        End If
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(OwnerId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
            If .ClassId <> 15 Then Return 0
            OwnerId = .OwnerId
        End With
        Depth += 1
    Loop
    WorkLeft = -1
    FailureText = "C errno lexical-owner depth exceeded"
    Return 0
End Function

Private Function CErrnoCandidateType(ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       ProcedureId < 1 Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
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
    End With
    Dim As String PrimitiveText
    Dim As LongInt SubtypeId, PointerDepth, StorageBytes, TypeRow
    If CErrnoEffectiveType(SymbolId, PrimitiveText, SubtypeId, _
       PointerDepth, StorageBytes, TypeRow) = 0 OrElse PointerDepth <> 1 OrElse _
       SubtypeId <> 0 OrElse _
       Schema20Choice(PrimitiveText, "|long|integer|") = 0 Then Return 0
    Return (CErrnoCandidateProcedure(SymbolId, WorkLeft, FailureText) = _
        ProcedureId)
End Function

Private Function CErrnoBuildCandidates(ByRef Context As CErrnoContext, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.CandidateSlots(0 To UBound(ContractSymbols))
    Context.CandidateCount = 0
    For Index As LongInt = 0 To C_ERRNO_LOCAL_ALIAS_LIMIT - 1
        Context.CandidateSymbols(Index) = 0
    Next Index
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno local-alias budget exceeded"
            Return 0
        End If
        If CErrnoCandidateType(SymbolId, ProcedureId, WorkLeft, _
           FailureText) = 0 Then
            If WorkLeft < 0 Then Return 0
            Continue For
        End If
        If Context.CandidateCount >= C_ERRNO_LOCAL_ALIAS_LIMIT Then
            FailureText = "C errno local-alias limit exceeded"
            Return 0
        End If
        Context.CandidateSymbols(Context.CandidateCount) = SymbolId
        Context.CandidateCount += 1
        Context.CandidateSlots(SymbolId) = Context.CandidateCount
    Next SymbolId
    Return -1
End Function

Private Function CErrnoCandidateSlot(ByVal SymbolId As LongInt, _
    ByRef Context As CErrnoContext) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(Context.CandidateSlots) Then Return 0
    Return Context.CandidateSlots(SymbolId)
End Function

Private Function CErrnoCandidateBit(ByVal Slot As LongInt) As ULongInt
    If Slot < 1 OrElse Slot > C_ERRNO_LOCAL_ALIAS_LIMIT Then Return 0
    Return 1ull Shl (Slot - 1)
End Function

Private Function CErrnoPlainVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return SymbolId
End Function

Private Function CErrnoContainsNode(ByVal AncestorId As LongInt, _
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

Private Function CErrnoPointerIsExact(ByVal NodeId As LongInt, _
    ByRef Value As CErrnoState, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       SemanticFlowChargeWork(WorkLeft) = 0 Then WorkLeft = -1: Return 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If Context.Actions(NodeId).Kind = C_ERRNO_ACTION_ACCESSOR Then Return -1
    Dim As LongInt SymbolId = CErrnoPlainVariable(NodeId, WorkLeft)
    Dim As ULongInt BitValue = _
        CErrnoCandidateBit(CErrnoCandidateSlot(SymbolId, Context))
    If BitValue <> 0 Then Return ((Value.ErrnoAliases And BitValue) <> 0)
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        CErrnoConditionalChildren NodeId, Context, ConditionId, TrueId, _
            FalseId, WorkLeft
        If TrueId < 1 OrElse FalseId < 1 Then Return 0
        Return (CErrnoPointerIsExact(TrueId, Value, Context, WorkLeft, _
                    Depth + 1) AndAlso _
                CErrnoPointerIsExact(FalseId, Value, Context, WorkLeft, _
                    Depth + 1))
    End If
    Return 0
End Function

Private Function CErrnoPointerAliases(ByVal NodeId As LongInt, _
    ByRef Context As CErrnoContext, ByRef DirectErrno As Integer, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As ULongInt
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       SemanticFlowChargeWork(WorkLeft) = 0 Then WorkLeft = -1: Return 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If Context.Actions(NodeId).Kind = C_ERRNO_ACTION_ACCESSOR Then
        DirectErrno = -1
        Return 0
    End If
    Dim As LongInt SymbolId = CErrnoPlainVariable(NodeId, WorkLeft)
    If SymbolId > 0 AndAlso _
       SymbolId <= UBound(Context.GlobalErrnoSymbols) AndAlso _
       Context.GlobalErrnoSymbols(SymbolId) AndAlso _
       NodeId <= UBound(Context.AccessRoles) AndAlso _
       Context.AccessRoles(NodeId) = C_ERRNO_ACCESS_EXPOSE Then
        DirectErrno = -1
        Return 0
    End If
    Dim As ULongInt Result = _
        CErrnoCandidateBit(CErrnoCandidateSlot(SymbolId, Context))
    If Result <> 0 Then Return Result
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        CErrnoConditionalChildren NodeId, Context, ConditionId, TrueId, _
            FalseId, WorkLeft
        If TrueId < 1 OrElse FalseId < 1 Then Return 0
        Result Or= CErrnoPointerAliases(TrueId, Context, DirectErrno, _
            WorkLeft, Depth + 1)
        Result Or= CErrnoPointerAliases(FalseId, Context, DirectErrno, _
            WorkLeft, Depth + 1)
        Return Result
    End If
    If ContractNodes(NodeId).LeftId > 0 Then Result Or= _
        CErrnoPointerAliases(ContractNodes(NodeId).LeftId, Context, _
            DirectErrno, WorkLeft, Depth + 1)
    If ContractNodes(NodeId).RightId > 0 Then Result Or= _
        CErrnoPointerAliases(ContractNodes(NodeId).RightId, Context, _
            DirectErrno, WorkLeft, Depth + 1)
    Return Result
End Function

'' -------------------------------------------------------------------------
'' Bounded relational state sets and result conditions
'' -------------------------------------------------------------------------

Private Function CErrnoStateEqual(ByRef LeftValue As CErrnoState, _
    ByRef RightValue As CErrnoState) As Integer
    Return (LeftValue.Mode = RightValue.Mode AndAlso _
        LeftValue.ResultValues = RightValue.ResultValues AndAlso _
        LeftValue.BoundaryValues = RightValue.BoundaryValues AndAlso _
        LeftValue.Relation = RightValue.Relation AndAlso _
        LeftValue.ResultNode = RightValue.ResultNode AndAlso _
        LeftValue.ResultSymbol = RightValue.ResultSymbol AndAlso _
        LeftValue.BoundaryNode = RightValue.BoundaryNode AndAlso _
        LeftValue.BoundarySymbol = RightValue.BoundarySymbol AndAlso _
        LeftValue.ErrnoAliases = RightValue.ErrnoAliases)
End Function

Private Sub CErrnoSetClear(ByRef Values As CErrnoStateSet)
    Values.Count = 0
End Sub

Private Function CErrnoSetAppend(ByRef Values As CErrnoStateSet, _
    ByRef Value As CErrnoState, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 Then
        FailureText = "C errno path-state budget exceeded"
        Return 0
    End If
    For Index As LongInt = 0 To Values.Count - 1
        If CErrnoStateEqual(Values.Values(Index), Value) Then Return -1
    Next Index
    If Values.Count >= C_ERRNO_PATH_LIMIT Then
        FailureText = "C errno path-state limit exceeded"
        Return 0
    End If
    Values.Values(Values.Count) = Value
    Values.Count += 1
    Return -1
End Function

Private Function CErrnoResultInside(ByVal ExpressionNode As LongInt, _
    ByRef Value As CErrnoState, ByRef WorkLeft As LongInt) As Integer
    If Value.ResultNode < 1 OrElse Value.ResultValues = 0 Then Return 0
    Return CErrnoContainsNode(ExpressionNode, Value.ResultNode, WorkLeft)
End Function

Private Function CErrnoExpressionValues(ByVal NodeId As LongInt, _
    ByRef Value As CErrnoState, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt) As UByte
    If NodeId = Value.ResultNode AndAlso Value.ResultValues <> 0 Then _
        Return Value.ResultValues
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If NodeId = Value.ResultNode AndAlso Value.ResultValues <> 0 Then _
        Return Value.ResultValues
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
       ContractNodes(NodeId).SymbolId = Value.ResultSymbol AndAlso _
       Value.ResultValues <> 0 Then Return Value.ResultValues
    If NodeId = Value.BoundaryNode AndAlso Value.BoundaryValues <> 0 Then _
        Return Value.BoundaryValues
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
       ContractNodes(NodeId).SymbolId = Value.BoundarySymbol AndAlso _
       Value.BoundaryValues <> 0 Then Return Value.BoundaryValues
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then Return C_ERRNO_RESULT_ZERO
        If NegativeValue Then Return C_ERRNO_RESULT_NEGATIVE
        Return C_ERRNO_RESULT_POSITIVE
    End If
    Return 0
End Function

Private Function CErrnoIsResultExpression(ByVal NodeId As LongInt, _
    ByRef Value As CErrnoState, ByRef WorkLeft As LongInt) As Integer
    If NodeId = Value.ResultNode AndAlso Value.ResultNode > 0 Then Return -1
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId = Value.ResultNode AndAlso Value.ResultNode > 0 Then Return -1
    Return (NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
        ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
        ContractNodes(NodeId).SymbolId = Value.ResultSymbol AndAlso _
        Value.ResultSymbol > 0)
End Function

Private Function CErrnoIsBoundaryExpression(ByVal NodeId As LongInt, _
    ByRef Value As CErrnoState, ByRef WorkLeft As LongInt) As Integer
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If Value.BoundarySymbol > 0 AndAlso _
       ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
       ContractNodes(NodeId).SymbolId = Value.BoundarySymbol Then Return -1
    Dim As ULongInt LeftMagnitude, RightMagnitude
    Dim As Integer LeftNegative, RightNegative
    If Value.BoundaryNode < 1 OrElse _
       MemorySizeInteger(NodeId, LeftMagnitude, LeftNegative) = 0 OrElse _
       MemorySizeInteger(Value.BoundaryNode, RightMagnitude, RightNegative) = 0 _
        Then Return 0
    Return (LeftMagnitude = RightMagnitude AndAlso _
        LeftNegative = RightNegative)
End Function

Private Sub CErrnoReverseComparison(ByRef OperationText As String)
    Select Case OperationText
    Case "less-than": OperationText = "greater-than"
    Case "less-or-equal": OperationText = "greater-or-equal"
    Case "greater-than": OperationText = "less-than"
    Case "greater-or-equal": OperationText = "less-or-equal"
    End Select
End Sub

Private Function CErrnoOperationText(ByVal NodeId As LongInt, _
    ByRef Context As CErrnoContext, ByVal UseSourceOperation As Integer = 0) _
    As String
    If UseSourceOperation AndAlso NodeId > 0 AndAlso _
       NodeId <= UBound(Context.SourceExpressions) Then
        Dim As LongInt ExpressionId = Context.SourceExpressions(NodeId)
        If ExpressionId > 0 Then
            Dim As LongInt ExpressionRow = _
                Schema27Find("E", LTrim(Str(ExpressionId)))
            Dim As String SourceOperation = Schema27Value(ExpressionRow, 10)
            If Schema20Choice(SourceOperation, _
               "|equal|not-equal|less-than|less-or-equal|greater-than|" + _
               "greater-or-equal|logical-and|logical-or|") Then _
                Return SourceOperation
        End If
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    Return ContractNodes(NodeId).OperatorText
End Function

Private Function CErrnoRelationMask(ByVal NodeId As LongInt, _
    ByRef Value As CErrnoState, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByVal UseSourceOperation As Integer = 0, _
    ByVal OverrideOperation As String = "") As UByte
    If Value.Relation = C_ERRNO_RELATION_NONE OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then _
        Return 3
    Dim As String OperationText = _
        CErrnoOperationText(NodeId, Context, UseSourceOperation)
    If Len(OverrideOperation) Then OperationText = OverrideOperation
    If Schema20Choice(OperationText, _
       "|equal|not-equal|less-than|less-or-equal|greater-than|" + _
       "greater-or-equal|") = 0 Then Return 3
    Dim As Integer Matches
    If CErrnoIsResultExpression(ContractNodes(NodeId).LeftId, Value, WorkLeft) _
       AndAlso CErrnoIsBoundaryExpression( _
           ContractNodes(NodeId).RightId, Value, WorkLeft) Then
        Matches = -1
    ElseIf CErrnoIsResultExpression(ContractNodes(NodeId).RightId, Value, _
       WorkLeft) AndAlso CErrnoIsBoundaryExpression( _
           ContractNodes(NodeId).LeftId, Value, WorkLeft) Then
        CErrnoReverseComparison OperationText
        Matches = -1
    End If
    If Matches = 0 Then Return 3
    If Value.Relation = C_ERRNO_RELATION_EQUAL Then
        Select Case OperationText
        Case "equal", "less-or-equal", "greater-or-equal": Return 1
        Case Else: Return 2
        End Select
    End If
    If Value.Relation = C_ERRNO_RELATION_LESS Then
        Select Case OperationText
        Case "not-equal", "less-than", "less-or-equal": Return 1
        Case Else: Return 2
        End Select
    End If
    Return 3
End Function

Private Function CErrnoComparisonLiteral(ByVal NodeId As LongInt, _
    ByRef LiteralClass As UByte, ByRef WorkLeft As LongInt) As Integer
    LiteralClass = 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NodeId < 1 OrElse _
       MemorySizeInteger(NodeId, Magnitude, NegativeValue) = 0 Then Return 0
    If Magnitude = 0 Then LiteralClass = C_ERRNO_RESULT_ZERO: Return -1
    If NegativeValue AndAlso Magnitude = 1 Then _
        LiteralClass = C_ERRNO_RESULT_NEGATIVE: Return -1
    Return 0
End Function

Private Function CErrnoComparisonMask(ByVal NodeId As LongInt, _
    ByRef Value As CErrnoState, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByVal UseSourceOperation As Integer = 0, _
    ByVal OverrideOperation As String = "") As UByte
    Dim As UByte RelationMask = _
        CErrnoRelationMask(NodeId, Value, Context, WorkLeft, _
            UseSourceOperation, OverrideOperation)
    If RelationMask <> 3 Then Return RelationMask
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then _
        Return 3
    Dim As String OperationText = _
        CErrnoOperationText(NodeId, Context, UseSourceOperation)
    If Len(OverrideOperation) Then OperationText = OverrideOperation
    If Schema20Choice(OperationText, _
       "|equal|not-equal|less-than|less-or-equal|greater-than|" + _
       "greater-or-equal|") = 0 Then Return 3
    Dim As UByte LiteralClass, SubjectValues
    If CErrnoComparisonLiteral(ContractNodes(NodeId).RightId, LiteralClass, _
       WorkLeft) Then
        SubjectValues = CErrnoExpressionValues( _
            ContractNodes(NodeId).LeftId, Value, Context, WorkLeft)
    ElseIf CErrnoComparisonLiteral(ContractNodes(NodeId).LeftId, LiteralClass, _
       WorkLeft) Then
        SubjectValues = CErrnoExpressionValues( _
            ContractNodes(NodeId).RightId, Value, Context, WorkLeft)
        CErrnoReverseComparison OperationText
    Else
        Return 3
    End If
    If SubjectValues = 0 Then Return 3
    If (SubjectValues And C_ERRNO_RESULT_POINTER) <> 0 AndAlso _
       OperationText <> "equal" AndAlso OperationText <> "not-equal" Then _
        Return 3
    Dim As UByte TrueValues, FalseValues
    If LiteralClass = C_ERRNO_RESULT_ZERO Then
        Select Case OperationText
        Case "equal"
            TrueValues = C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_NULL
            FalseValues = C_ERRNO_RESULT_POSITIVE Or C_ERRNO_RESULT_NEGATIVE _
                Or C_ERRNO_RESULT_NONNULL
        Case "not-equal"
            TrueValues = C_ERRNO_RESULT_POSITIVE Or C_ERRNO_RESULT_NEGATIVE _
                Or C_ERRNO_RESULT_NONNULL
            FalseValues = C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_NULL
        Case "less-than"
            TrueValues = C_ERRNO_RESULT_NEGATIVE
            FalseValues = C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_POSITIVE
        Case "less-or-equal"
            TrueValues = C_ERRNO_RESULT_NEGATIVE Or C_ERRNO_RESULT_ZERO
            FalseValues = C_ERRNO_RESULT_POSITIVE
        Case "greater-than"
            TrueValues = C_ERRNO_RESULT_POSITIVE
            FalseValues = C_ERRNO_RESULT_NEGATIVE Or C_ERRNO_RESULT_ZERO
        Case "greater-or-equal"
            TrueValues = C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_POSITIVE
            FalseValues = C_ERRNO_RESULT_NEGATIVE
        End Select
    Else
        Select Case OperationText
        Case "equal"
            TrueValues = C_ERRNO_RESULT_NEGATIVE
            FalseValues = C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_POSITIVE
        Case "not-equal"
            TrueValues = C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_POSITIVE
            FalseValues = C_ERRNO_RESULT_NEGATIVE
        Case "less-than"
            FalseValues = C_ERRNO_RESULT_NUMERIC
        Case "less-or-equal"
            TrueValues = C_ERRNO_RESULT_NEGATIVE
            FalseValues = C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_POSITIVE
        Case "greater-than"
            TrueValues = C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_POSITIVE
            FalseValues = C_ERRNO_RESULT_NEGATIVE
        Case "greater-or-equal"
            TrueValues = C_ERRNO_RESULT_NUMERIC
        End Select
    End If
    Return IIf((SubjectValues And TrueValues) <> 0, 1, 0) Or _
        IIf((SubjectValues And FalseValues) <> 0, 2, 0)
End Function

Private Function CErrnoSourceExpressionMask(ByVal ExpressionId As LongInt, _
    ByRef Value As CErrnoState, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
       Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse ExpressionId < 1 Then _
        Return 3
    Dim As LongInt ExpressionRow = _
        Schema27Find("E", LTrim(Str(ExpressionId)))
    If ExpressionRow = 0 Then Return 3
    Dim As String OperationText = Schema27Value(ExpressionRow, 10)
    Dim As LongInt OperationRow = _
        Schema27Find("EX", LTrim(Str(ExpressionId)))
    If OperationRow > 0 AndAlso _
       (OperationText = "logical-and" OrElse _
        OperationText = "logical-or") Then
        Dim As UByte LeftMask = CErrnoSourceExpressionMask( _
            Schema27Number(OperationRow, 4), Value, Context, WorkLeft, _
            Depth + 1)
        Dim As UByte RightMask = CErrnoSourceExpressionMask( _
            Schema27Number(OperationRow, 5), Value, Context, WorkLeft, _
            Depth + 1)
        Dim As UByte CombinedMask
        If OperationText = "logical-and" Then
            If (LeftMask And 1) AndAlso (RightMask And 1) Then _
                CombinedMask Or= 1
            If (LeftMask And 2) OrElse _
               ((LeftMask And 1) AndAlso (RightMask And 2)) Then _
                CombinedMask Or= 2
        Else
            If (LeftMask And 1) OrElse _
               ((LeftMask And 2) AndAlso (RightMask And 1)) Then _
                CombinedMask Or= 1
            If (LeftMask And 2) AndAlso (RightMask And 2) Then _
                CombinedMask Or= 2
        End If
        If CombinedMask <> 0 Then Return CombinedMask
        Return 3
    End If
    If OperationRow > 0 AndAlso OperationText = "not" Then
        Dim As UByte ChildMask = CErrnoSourceExpressionMask( _
            Schema27Number(OperationRow, 4), Value, Context, WorkLeft, _
            Depth + 1)
        Return IIf(ChildMask And 2, 1, 0) Or IIf(ChildMask And 1, 2, 0)
    End If
    If ExpressionId > UBound(Context.ExpressionNodes) Then Return 3
    Dim As LongInt NodeId = Context.ExpressionNodes(ExpressionId)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 3
    If Schema20Choice(OperationText, _
       "|equal|not-equal|less-than|less-or-equal|greater-than|" + _
       "greater-or-equal|") Then Return CErrnoComparisonMask( _
        NodeId, Value, Context, WorkLeft, -1, OperationText)
    Dim As UByte Values = _
        CErrnoExpressionValues(NodeId, Value, Context, WorkLeft)
    If Values = 0 Then Return 3
    Dim As UByte Result
    If Values And (C_ERRNO_RESULT_POSITIVE Or C_ERRNO_RESULT_NEGATIVE Or _
       C_ERRNO_RESULT_NONNULL) Then Result Or= 1
    If Values And (C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_NULL) Then _
        Result Or= 2
    Return IIf(Result = 0, 3, Result)
End Function

Private Function CErrnoLogicalIifExpression(ByVal NodeId As LongInt, _
    ByRef Context As CErrnoContext, ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_IIF OrElse _
       NodeId > UBound(Context.SourceExpressions) Then Return 0
    Dim As LongInt ExpressionId = Context.SourceExpressions(NodeId)
    Dim As LongInt ExpressionRow = _
        Schema27Find("E", LTrim(Str(ExpressionId)))
    If Schema20Choice(Schema27Value(ExpressionRow, 10), _
       "|logical-and|logical-or|") = 0 Then Return 0
    Return ExpressionId
End Function

Private Function CErrnoConditionMask(ByVal NodeId As LongInt, _
    ByRef Value As CErrnoState, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByVal UseSourceOperation As Integer = 0) As UByte
    If UseSourceOperation = 0 AndAlso NodeId > 0 AndAlso _
       NodeId <= UBound(ContractNodes) AndAlso _
       ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP Then
        Dim As LongInt LogicalExpression = CErrnoLogicalIifExpression( _
            ContractNodes(NodeId).LeftId, Context, WorkLeft)
        If LogicalExpression = 0 Then LogicalExpression = _
            CErrnoLogicalIifExpression( _
                ContractNodes(NodeId).RightId, Context, WorkLeft)
        If LogicalExpression > 0 Then
            Dim As UByte SourceMask = CErrnoSourceExpressionMask( _
                LogicalExpression, Value, Context, WorkLeft)
            '' The compiler branches to conditional-label when its lowered
            '' boolean temporary is false. Swap source truth here; the IIf EV
            '' true/false arms themselves still use unswapped source truth.
            Return IIf(SourceMask And 2, 1, 0) Or _
                IIf(SourceMask And 1, 2, 0)
        End If
    End If
    If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
       ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_UOP AndAlso _
       ContractNodes(NodeId).OperatorText = "not" Then
        Dim As UByte ChildMask = CErrnoConditionMask( _
            ContractNodes(NodeId).LeftId, Value, Context, WorkLeft, _
            UseSourceOperation)
        Return IIf(ChildMask And 2, 1, 0) Or IIf(ChildMask And 1, 2, 0)
    End If
    If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
       ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP Then
        Dim As String LogicalOperation = _
            CErrnoOperationText(NodeId, Context, UseSourceOperation)
        If LogicalOperation = "logical-and" OrElse _
           LogicalOperation = "logical-or" Then
            Dim As UByte LeftMask = CErrnoConditionMask( _
                ContractNodes(NodeId).LeftId, Value, Context, WorkLeft, _
                UseSourceOperation)
            Dim As UByte RightMask = CErrnoConditionMask( _
                ContractNodes(NodeId).RightId, Value, Context, WorkLeft, _
                UseSourceOperation)
            Dim As UByte CombinedMask
            If LogicalOperation = "logical-and" Then
                If (LeftMask And 1) AndAlso (RightMask And 1) Then _
                    CombinedMask Or= 1
                If (LeftMask And 2) OrElse _
                   ((LeftMask And 1) AndAlso (RightMask And 2)) Then _
                    CombinedMask Or= 2
            Else
                If (LeftMask And 1) OrElse _
                   ((LeftMask And 2) AndAlso (RightMask And 1)) Then _
                    CombinedMask Or= 1
                If (LeftMask And 2) AndAlso (RightMask And 2) Then _
                    CombinedMask Or= 2
            End If
            If CombinedMask <> 0 Then Return CombinedMask
        End If
    End If
    Dim As UByte Comparison = _
        CErrnoComparisonMask(NodeId, Value, Context, WorkLeft, _
            UseSourceOperation)
    If Comparison <> 3 Then Return Comparison
    Dim As UByte Values = _
        CErrnoExpressionValues(NodeId, Value, Context, WorkLeft)
    If Values = 0 Then Return 3
    Dim As UByte Result
    If Values And (C_ERRNO_RESULT_POSITIVE Or C_ERRNO_RESULT_NEGATIVE Or _
       C_ERRNO_RESULT_NONNULL) Then Result Or= 1
    If Values And (C_ERRNO_RESULT_ZERO Or C_ERRNO_RESULT_NULL) Then Result Or= 2
    If Result = 0 Then Return 3
    Return Result
End Function

'' -------------------------------------------------------------------------
'' Call, access and assignment transfers
'' -------------------------------------------------------------------------

Private Sub CErrnoRememberFinding(ByRef Context As CErrnoContext, _
    ByVal NodeId As LongInt, ByVal FindingBit As UByte)
    If NodeId > 0 AndAlso NodeId <= UBound(Context.FindingBits) Then _
        Context.FindingBits(NodeId) Or= FindingBit
End Sub

Private Sub CErrnoClearResult(ByRef Value As CErrnoState)
    Value.ResultValues = 0
    Value.BoundaryValues = 0
    Value.Relation = C_ERRNO_RELATION_NONE
    Value.ResultNode = 0
    Value.ResultSymbol = 0
    Value.BoundaryNode = 0
    Value.BoundarySymbol = 0
End Sub

Private Sub CErrnoSetResult(ByRef Value As CErrnoState, _
    ByRef Action As CErrnoAction, ByVal ResultValues As UByte, _
    ByVal Relation As UByte, ByRef WorkLeft As LongInt)
    Value.ResultValues = ResultValues
    Value.BoundaryValues = 0
    Value.Relation = Relation
    Value.ResultNode = Action.CallNode
    Value.ResultSymbol = 0
    Value.BoundaryNode = Action.BoundaryNode
    Value.BoundarySymbol = CErrnoPlainVariable(Action.BoundaryNode, WorkLeft)
End Sub

Private Function CErrnoKnownNumericValues(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As UByte
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) = 0 Then _
        Return C_ERRNO_RESULT_NUMERIC
    If Magnitude = 0 Then Return C_ERRNO_RESULT_ZERO
    If NegativeValue Then Return C_ERRNO_RESULT_NEGATIVE
    Return C_ERRNO_RESULT_POSITIVE
End Function

Private Function CErrnoApplyCall(ByRef Action As CErrnoAction, _
    ByRef States As CErrnoStateSet, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Action.Kind = C_ERRNO_ACTION_ACCESSOR Then Return -1
    Dim As CErrnoStateSet OutputValues
    For Index As LongInt = 0 To States.Count - 1
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno call-transfer budget exceeded"
            Return 0
        End If
        Dim As CErrnoState BaseValue = States.Values(Index)
        If BaseValue.Mode = C_ERRNO_MODE_MUST_CHECK Then
            CErrnoRememberFinding Context, Action.CallNode, _
                C_ERRNO_FIND_CALL_OVERWRITE
            BaseValue.Mode = C_ERRNO_MODE_IRRELEVANT
        End If
        If Action.Kind = C_ERRNO_ACTION_GENERIC_CALL Then
            '' An unknown bodyless C call may invalidate the C library's errno
            '' storage. Must-not-check carries no diagnostic at the call itself.
            BaseValue.Mode = C_ERRNO_MODE_IRRELEVANT
            If CErrnoSetAppend(OutputValues, BaseValue, WorkLeft, _
               FailureText) = 0 Then Return 0
            Continue For
        End If
        If Action.ContractSlot < 1 OrElse _
           Action.ContractSlot > Context.ContractCount Then
            FailureText = "C errno call contract is out of range"
            Return 0
        End If
        With Context.Contracts(Action.ContractSlot - 1)
            Select Case .EffectKind
            Case C_ERRNO_EFFECT_MUST_CHECK
                CErrnoClearResult BaseValue
                BaseValue.Mode = C_ERRNO_MODE_MUST_CHECK
                If CErrnoSetAppend(OutputValues, BaseValue, WorkLeft, _
                   FailureText) = 0 Then Return 0
            Case C_ERRNO_EFFECT_SPLIT, C_ERRNO_EFFECT_PRESERVE_SUCCESS
                Dim As CErrnoState SuccessValue = BaseValue
                Dim As CErrnoState FailureValue = BaseValue
                If .EffectKind = C_ERRNO_EFFECT_SPLIT Then _
                    SuccessValue.Mode = C_ERRNO_MODE_MUST_NOT_CHECK
                FailureValue.Mode = C_ERRNO_MODE_IRRELEVANT
                CErrnoSetResult SuccessValue, Action, .SuccessValues, _
                    C_ERRNO_RELATION_NONE, WorkLeft
                CErrnoSetResult FailureValue, Action, .FailureValues, _
                    C_ERRNO_RELATION_NONE, WorkLeft
                If CErrnoSetAppend(OutputValues, SuccessValue, WorkLeft, _
                   FailureText) = 0 OrElse _
                   CErrnoSetAppend(OutputValues, FailureValue, WorkLeft, _
                   FailureText) = 0 Then Return 0
            Case C_ERRNO_EFFECT_COUNT_RELATION
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue, ZeroSized
                If MemorySizeInteger(Action.ZeroNode, Magnitude, NegativeValue) _
                   AndAlso Magnitude = 0 Then ZeroSized = -1
                If MemorySizeInteger(Action.BoundaryNode, Magnitude, _
                   NegativeValue) AndAlso Magnitude = 0 Then ZeroSized = -1
                Dim As CErrnoState SuccessValue = BaseValue
                SuccessValue.Mode = C_ERRNO_MODE_MUST_NOT_CHECK
                CErrnoSetResult SuccessValue, Action, .SuccessValues, _
                    C_ERRNO_RELATION_EQUAL, WorkLeft
                If ZeroSized Then SuccessValue.ResultValues = _
                    C_ERRNO_RESULT_ZERO
                If CErrnoSetAppend(OutputValues, SuccessValue, WorkLeft, _
                   FailureText) = 0 Then Return 0
                If ZeroSized = 0 Then
                    Dim As CErrnoState FailureValue = BaseValue
                    FailureValue.Mode = C_ERRNO_MODE_IRRELEVANT
                    CErrnoSetResult FailureValue, Action, .FailureValues, _
                        C_ERRNO_RELATION_LESS, WorkLeft
                    If CErrnoSetAppend(OutputValues, FailureValue, WorkLeft, _
                       FailureText) = 0 Then Return 0
                End If
            Case C_ERRNO_EFFECT_ZERO_BOUNDARY
                '' LLVM models a zero return from these byte-count APIs only
                '' when the requested size is also zero. Keep that dependency
                '' so a known positive size cannot create an undefined-errno
                '' warning on an impossible zero-success path.
                Dim As UByte BoundaryValues = CErrnoKnownNumericValues( _
                    Action.BoundaryNode, WorkLeft)
                Dim As CErrnoState PositiveValue = BaseValue
                PositiveValue.Mode = C_ERRNO_MODE_MUST_NOT_CHECK
                CErrnoSetResult PositiveValue, Action, .SuccessValues, _
                    C_ERRNO_RELATION_NONE, WorkLeft
                PositiveValue.BoundaryValues = C_ERRNO_RESULT_POSITIVE
                If (BoundaryValues And C_ERRNO_RESULT_POSITIVE) <> 0 Then
                    If CErrnoSetAppend(OutputValues, PositiveValue, WorkLeft, _
                       FailureText) = 0 Then Return 0
                End If
                If (BoundaryValues And C_ERRNO_RESULT_ZERO) <> 0 Then
                    Dim As CErrnoState ZeroValue = BaseValue
                    ZeroValue.Mode = C_ERRNO_MODE_MUST_NOT_CHECK
                    CErrnoSetResult ZeroValue, Action, C_ERRNO_RESULT_ZERO, _
                        C_ERRNO_RELATION_EQUAL, WorkLeft
                    ZeroValue.BoundaryValues = C_ERRNO_RESULT_ZERO
                    If CErrnoSetAppend(OutputValues, ZeroValue, WorkLeft, _
                       FailureText) = 0 Then Return 0
                End If
                Dim As CErrnoState FailureValue = BaseValue
                FailureValue.Mode = C_ERRNO_MODE_IRRELEVANT
                CErrnoSetResult FailureValue, Action, .FailureValues, _
                    C_ERRNO_RELATION_NONE, WorkLeft
                FailureValue.BoundaryValues = BoundaryValues
                If CErrnoSetAppend(OutputValues, FailureValue, WorkLeft, _
                   FailureText) = 0 Then Return 0
            Case Else
                FailureText = "C errno call effect is invalid"
                Return 0
            End Select
        End With
    Next Index
    States = OutputValues
    Return -1
End Function

Private Function CErrnoAccessIsWrite(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    Dim As Integer Depth
    Do While ParentId > 0 AndAlso ParentId <= UBound(ContractNodes)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Depth += 1
        If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        If ContractNodes(ParentId).ClassId = _
           FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt TargetNode = _
                MemorySemanticUnwrap(ContractNodes(ParentId).LeftId, WorkLeft)
            Return (TargetNode = NodeId)
        End If
        If ContractNodes(ParentId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_CONV Then Return 0
        ParentId = ContractNodes(ParentId).ParentId
    Loop
    Return 0
End Function

Private Function CErrnoStateAccess(ByVal NodeId As LongInt, _
    ByRef Value As CErrnoState, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
        Return (SymbolId > 0 AndAlso _
            SymbolId <= UBound(Context.GlobalErrnoSymbols) AndAlso _
            Context.GlobalErrnoSymbols(SymbolId) <> 0)
    End If
    If ContractNodes(NodeId).ClassId <> _
       FBLINT_SEMANTIC_NODE_CLASS_DEREF Then Return 0
    Dim As LongInt PointerNode = _
        MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
    If PointerNode < 1 OrElse PointerNode > UBound(ContractNodes) Then Return 0
    If Context.Actions(PointerNode).Kind = C_ERRNO_ACTION_ACCESSOR Then Return -1
    Dim As LongInt SymbolId = CErrnoPlainVariable(PointerNode, WorkLeft)
    Dim As ULongInt BitValue = _
        CErrnoCandidateBit(CErrnoCandidateSlot(SymbolId, Context))
    Return (BitValue <> 0 AndAlso (Value.ErrnoAliases And BitValue) <> 0)
End Function

Private Function CErrnoApplyAccess(ByVal NodeId As LongInt, _
    ByRef States As CErrnoStateSet, ByRef Context As CErrnoContext, _
    ByVal ConditionContext As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If NodeId < 1 OrElse NodeId > UBound(Context.AccessExpressions) OrElse _
       (Context.AccessExpressions(NodeId) = 0 AndAlso _
        Context.AccessBindings(NodeId) = 0 AndAlso _
        Context.AccessStatements(NodeId) = 0) Then Return -1
    Dim As UByte AccessRole
    If Context.AccessBindings(NodeId) > 0 Then
        AccessRole = Context.AccessRoles(NodeId)
    ElseIf CErrnoAccessIsWrite(NodeId, WorkLeft) Then
        AccessRole = C_ERRNO_ACCESS_WRITE
    Else
        AccessRole = C_ERRNO_ACCESS_READ
    End If
    If WorkLeft < 0 Then
        FailureText = "C errno access-role budget exceeded"
        Return 0
    End If
    If AccessRole = C_ERRNO_ACCESS_EXPOSE Then Return -1
    If (AccessRole And (C_ERRNO_ACCESS_READ Or C_ERRNO_ACCESS_WRITE)) = 0 Then
        FailureText = "C errno access role is invalid"
        Return 0
    End If
    For Index As LongInt = 0 To States.Count - 1
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno access-transfer budget exceeded"
            Return 0
        End If
        If CErrnoStateAccess(NodeId, States.Values(Index), Context, _
           WorkLeft) = 0 Then Continue For
        With States.Values(Index)
            If (AccessRole And C_ERRNO_ACCESS_READ) <> 0 Then
                If .Mode = C_ERRNO_MODE_MUST_CHECK Then
                    .Mode = C_ERRNO_MODE_IRRELEVANT
                ElseIf .Mode = C_ERRNO_MODE_MUST_NOT_CHECK AndAlso _
                       ConditionContext Then
                    CErrnoRememberFinding Context, NodeId, _
                        C_ERRNO_FIND_INVALID_READ
                    '' Clang ends the invalid-read path. Clearing the local errno
                    '' state prevents a less precise downstream cascade while
                    '' retaining other exact paths in this bounded state set.
                    .Mode = C_ERRNO_MODE_IRRELEVANT
                End If
            End If
            If (AccessRole And C_ERRNO_ACCESS_WRITE) <> 0 Then
                If .Mode = C_ERRNO_MODE_MUST_CHECK Then _
                    CErrnoRememberFinding Context, NodeId, _
                        C_ERRNO_FIND_DIRECT_OVERWRITE
                .Mode = C_ERRNO_MODE_IRRELEVANT
            End If
        End With
    Next Index
    Return -1
End Function

Private Function CErrnoApplyAssignment(ByVal NodeId As LongInt, _
    ByRef States As CErrnoStateSet, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return -1
    Dim As LongInt TargetSymbol = _
        CErrnoPlainVariable(ContractNodes(NodeId).LeftId, WorkLeft)
    Dim As ULongInt TargetBit = CErrnoCandidateBit( _
        CErrnoCandidateSlot(TargetSymbol, Context))
    For Index As LongInt = 0 To States.Count - 1
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno assignment-transfer budget exceeded"
            Return 0
        End If
        With States.Values(Index)
            Dim As Integer HasResult = CErrnoResultInside( _
                ContractNodes(NodeId).RightId, States.Values(Index), WorkLeft)
            If TargetSymbol = .ResultSymbol AndAlso HasResult = 0 Then _
                CErrnoClearResult States.Values(Index)
            If TargetSymbol = .BoundarySymbol AndAlso HasResult = 0 Then
                .Relation = C_ERRNO_RELATION_NONE
                .BoundaryValues = 0
                .BoundaryNode = 0
                .BoundarySymbol = 0
            End If
            If HasResult Then .ResultSymbol = TargetSymbol

            Dim As Integer ExactErrno = CErrnoPointerIsExact( _
                ContractNodes(NodeId).RightId, States.Values(Index), _
                Context, WorkLeft)
            If TargetBit <> 0 Then
                .ErrnoAliases And= Not TargetBit
                If ExactErrno Then .ErrnoAliases Or= TargetBit
            ElseIf ExactErrno Then
                '' The pointer escaped into storage whose later reads cannot be
                '' tied back to this local state. Its unknown mutation makes the
                '' current errno obligation irrelevant, but never diagnostic.
                .Mode = C_ERRNO_MODE_IRRELEVANT
            End If
        End With
    Next Index
    If WorkLeft < 0 Then
        FailureText = "C errno assignment value budget exceeded"
        Return 0
    End If
    Return -1
End Function

Private Function CErrnoUnknownCallEscape(ByVal NodeId As LongInt, _
    ByRef States As CErrnoStateSet, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
        Return -1
    Dim As ULongInt PassedAliases
    Dim As Integer DirectErrno
    Dim As LongInt ArgumentId = ContractNodes(NodeId).RightId
    Do While ArgumentId > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           ArgumentId > UBound(ContractNodes) OrElse _
           ContractNodes(ArgumentId).ClassId <> 22 Then
            FailureText = "C errno unknown-call arguments are incomplete"
            Return 0
        End If
        PassedAliases Or= CErrnoPointerAliases( _
            ContractNodes(ArgumentId).LeftId, Context, DirectErrno, _
            WorkLeft)
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    If WorkLeft < 0 Then
        FailureText = "C errno unknown-call alias budget exceeded"
        Return 0
    End If
    If DirectErrno = 0 AndAlso PassedAliases = 0 Then Return -1
    For Index As LongInt = 0 To States.Count - 1
        If DirectErrno OrElse _
           (States.Values(Index).ErrnoAliases And PassedAliases) <> 0 Then _
            States.Values(Index).Mode = C_ERRNO_MODE_IRRELEVANT
    Next Index
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Compiler evaluation order
'' -------------------------------------------------------------------------

Sub CErrnoConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As CErrnoContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, _
    ByRef WorkLeft As LongInt)
    ConditionId = 0: TrueId = 0: FalseId = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.Heads) Then _
        WorkLeft = -1: Exit Sub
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

Function CErrnoEvaluateNode(ByVal NodeId As LongInt, _
    ByRef States As CErrnoStateSet, ByRef Context As CErrnoContext, _
    ByVal ConditionContext As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
       Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse NodeId < 1 OrElse _
       NodeId > UBound(ContractNodes) Then
        FailureText = "C errno expression evaluation is incomplete"
        Return 0
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        CErrnoConditionalChildren NodeId, Context, ConditionId, TrueId, _
            FalseId, WorkLeft
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then
            FailureText = "C errno conditional expression is incomplete"
            Return 0
        End If
        If CErrnoEvaluateNode(ConditionId, States, Context, -1, WorkLeft, _
           FailureText, Depth + 1) = 0 Then Return 0
        Dim As CErrnoStateSet TrueValues, FalseValues
        For Index As LongInt = 0 To States.Count - 1
            Dim As UByte Mask = CErrnoConditionMask(ConditionId, _
                States.Values(Index), Context, WorkLeft, -1)
            If Mask And 1 Then
                If CErrnoSetAppend(TrueValues, States.Values(Index), _
                   WorkLeft, FailureText) = 0 Then Return 0
            End If
            If Mask And 2 Then
                If CErrnoSetAppend(FalseValues, States.Values(Index), _
                   WorkLeft, FailureText) = 0 Then Return 0
            End If
        Next Index
        If TrueValues.Count > 0 AndAlso _
           CErrnoEvaluateNode(TrueId, TrueValues, Context, ConditionContext, _
           WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        If FalseValues.Count > 0 AndAlso _
           CErrnoEvaluateNode(FalseId, FalseValues, Context, ConditionContext, _
           WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        CErrnoSetClear States
        For Index As LongInt = 0 To TrueValues.Count - 1
            If CErrnoSetAppend(States, TrueValues.Values(Index), WorkLeft, _
               FailureText) = 0 Then Return 0
        Next Index
        For Index As LongInt = 0 To FalseValues.Count - 1
            If CErrnoSetAppend(States, FalseValues.Values(Index), WorkLeft, _
               FailureText) = 0 Then Return 0
        Next Index
        Return -1
    End If

    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           EdgeRow > UBound(Context.NextEdges) Then
            FailureText = "C errno evaluation order is incomplete"
            Return 0
        End If
        Dim As Integer ChildCondition = ConditionContext
        If ContractNodes(NodeId).ClassId = _
           FBLINT_SEMANTIC_NODE_CLASS_CALL Then ChildCondition = 0
        If CErrnoEvaluateNode(Schema27Number(EdgeRow, 2), States, Context, _
           ChildCondition, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    If Context.Actions(NodeId).Kind <> 0 Then _
        Return CErrnoApplyCall(Context.Actions(NodeId), States, Context, _
            WorkLeft, FailureText)
    If CErrnoApplyAccess(NodeId, States, Context, ConditionContext, WorkLeft, _
       FailureText) = 0 Then Return 0
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return CErrnoApplyAssignment(NodeId, States, Context, WorkLeft, _
            FailureText)
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
        Return CErrnoUnknownCallEscape(NodeId, States, Context, WorkLeft, _
            FailureText)
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Sparse control-flow worklist
'' -------------------------------------------------------------------------

Private Sub CErrnoResetWorklist(ByRef Context As CErrnoContext)
    For Slot As LongInt = 0 To Context.BlockCount
        Context.IncomingHeads(Slot) = 0
    Next Slot
    Context.CellCount = 0
    Context.QueueRead = 0
    Context.QueueWrite = 0
    Context.QueueCount = 0
End Sub

Private Function CErrnoQueueState(ByVal BlockSlot As LongInt, _
    ByRef Value As CErrnoState, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticFlowChargeWork(WorkLeft) = 0 OrElse BlockSlot < 1 OrElse _
       BlockSlot > Context.BlockCount Then
        FailureText = "C errno worklist target is invalid"
        Return 0
    End If
    Dim As LongInt CellIndex = Context.IncomingHeads(BlockSlot)
    Do While CellIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           CellIndex > Context.CellCount Then
            FailureText = "C errno worklist chain is invalid"
            Return 0
        End If
        If CErrnoStateEqual(Context.Cells(CellIndex).Value, Value) Then Return -1
        CellIndex = Context.Cells(CellIndex).NextInBlock
    Loop
    If Context.CellCount >= C_ERRNO_STATE_CELL_LIMIT OrElse _
       Context.QueueCount >= C_ERRNO_STATE_CELL_LIMIT Then
        FailureText = "C errno state-cell limit exceeded"
        Return 0
    End If
    Context.CellCount += 1
    CellIndex = Context.CellCount
    With Context.Cells(CellIndex)
        .Value = Value
        .BlockSlot = BlockSlot
        .NextInBlock = Context.IncomingHeads(BlockSlot)
    End With
    Context.IncomingHeads(BlockSlot) = CellIndex
    Context.Queue(Context.QueueWrite) = CellIndex
    Context.QueueWrite = _
        (Context.QueueWrite + 1) Mod C_ERRNO_STATE_CELL_LIMIT
    Context.QueueCount += 1
    Return -1
End Function

Private Function CErrnoFollowEdges(ByVal Slot As LongInt, _
    ByRef States As CErrnoStateSet, ByRef Context As CErrnoContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Slot < 1 OrElse Slot > Context.BlockCount Then
        FailureText = "C errno control block is out of range"
        Return 0
    End If
    If Context.Blocks(Slot).Terminates Then Return -1
    If Context.Blocks(Slot).HasOpaqueFlow OrElse _
       Context.Blocks(Slot).HasEmbeddedAssembly Then
        For Index As LongInt = 0 To States.Count - 1
            States.Values(Index).Mode = C_ERRNO_MODE_IRRELEVANT
            CErrnoClearResult States.Values(Index)
        Next Index
    End If
    Dim As LongInt RootId = _
        Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    If RootId < 1 OrElse RootId > UBound(ContractNodes) Then
        FailureText = "C errno block root is out of range"
        Return 0
    End If
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 OrElse _
           EdgeRow > Schema27RowCount Then
            FailureText = "C errno control edge is out of range"
            Return 0
        End If
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        If Schema20Choice(KindText, _
           "|unknown-indirect|unknown-assembly|subroutine-call|" + _
           "subroutine-return|") Then Return -1
        For Index As LongInt = 0 To States.Count - 1
            If SemanticFlowChargeWork(WorkLeft) = 0 Then
                FailureText = "C errno edge-state budget exceeded"
                Return 0
            End If
            Dim As CErrnoState Value = States.Values(Index)
            Dim As Integer FollowEdge = -1
            If ContractNodes(RootId).BranchTargetId > 0 Then
                Dim As UByte Mask = _
                    CErrnoConditionMask(RootId, Value, Context, WorkLeft)
                If KindText = "conditional-label" AndAlso _
                   (Mask And 1) = 0 Then FollowEdge = 0
                If KindText = "fallthrough" AndAlso _
                   (Mask And 2) = 0 Then FollowEdge = 0
            End If
            If FollowEdge = 0 Then Continue For
            If KindText = "procedure-exit" Then
                '' unix.Errno does not diagnose a pending value merely because
                '' the current function returns; only a read, write or later
                '' external system call consumes that obligation.
            ElseIf Schema20Choice(KindText, _
               "|label|conditional-label|fallthrough|case-label|" + _
               "default-label|") Then
                If (KindText = "case-label" OrElse _
                    KindText = "default-label") AndAlso _
                   Value.Mode = C_ERRNO_MODE_MUST_NOT_CHECK Then
                    '' SELECT dispatch does not yet export a value-to-case
                    '' relation for arbitrary expressions. Drop only the
                    '' undefined-success state before following every case;
                    '' this loses a warning rather than creating one.
                    Value.Mode = C_ERRNO_MODE_IRRELEVANT
                End If
                Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                If TargetSlot < 1 OrElse TargetSlot > Context.BlockCount OrElse _
                   Context.Blocks(TargetSlot).PhaseRow <> _
                       Context.Blocks(Slot).PhaseRow Then
                    FailureText = "C errno edge target is outside its phase"
                    Return 0
                End If
                If CErrnoQueueState(TargetSlot, Value, Context, WorkLeft, _
                   FailureText) = 0 Then Return 0
            End If
        Next Index
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
    Return -1
End Function

Private Function CErrnoAnalyzePhase(ByVal PhaseRow As LongInt, _
    ByRef Context As CErrnoContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then Return 0
    Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
    If CErrnoBuildCandidates(Context, ProcedureId, WorkLeft, _
       FailureText) = 0 Then Return 0
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount OrElse _
       Context.Blocks(EntrySlot).PhaseRow <> PhaseRow Then
        FailureText = "C errno procedure entry block is incomplete"
        Return 0
    End If
    CErrnoResetWorklist Context
    Dim As CErrnoState StartValue
    StartValue.Mode = C_ERRNO_MODE_IRRELEVANT
    If CErrnoQueueState(EntrySlot, StartValue, Context, WorkLeft, _
       FailureText) = 0 Then Return 0
    Do While Context.QueueCount > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno traversal budget exceeded"
            Return 0
        End If
        Dim As LongInt CellIndex = Context.Queue(Context.QueueRead)
        Context.QueueRead = _
            (Context.QueueRead + 1) Mod C_ERRNO_STATE_CELL_LIMIT
        Context.QueueCount -= 1
        If CellIndex < 1 OrElse CellIndex > Context.CellCount Then
            FailureText = "C errno queued state is out of range"
            Return 0
        End If
        Dim As LongInt Slot = Context.Cells(CellIndex).BlockSlot
        If Slot < 1 OrElse Slot > Context.BlockCount OrElse _
           Context.Blocks(Slot).PhaseRow <> PhaseRow Then
            FailureText = "C errno queued block is outside its phase"
            Return 0
        End If
        Dim As LongInt RootId = _
            Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As CErrnoStateSet OutputValues
        If CErrnoSetAppend(OutputValues, Context.Cells(CellIndex).Value, _
           WorkLeft, FailureText) = 0 Then Return 0
        Dim As Integer ConditionContext = _
            IIf(ContractNodes(RootId).BranchTargetId > 0, -1, 0)
        If CErrnoEvaluateNode(RootId, OutputValues, Context, _
           ConditionContext, WorkLeft, FailureText) = 0 Then Return 0
        If OutputValues.Count > 0 AndAlso _
           CErrnoFollowEdges(Slot, OutputValues, Context, WorkLeft, _
           FailureText) = 0 Then Return 0
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Atomic collection and publication
'' -------------------------------------------------------------------------

Private Function CErrnoAppendFinding(Findings() As CErrnoFinding, _
    ByRef FindingCount As LongInt, ByRef SitePath As String, _
    ByVal SiteLine As LongInt, ByVal SiteColumn As LongInt, _
    ByRef MessageText As String, ByRef FailureText As String) As Integer
    If FindingCount >= C_ERRNO_FINDING_LIMIT OrElse Len(SitePath) = 0 OrElse _
       Len(MessageText) = 0 OrElse SiteLine < 1 OrElse SiteColumn < 1 Then
        FailureText = "C errno finding limit or physical site is invalid"
        Return 0
    End If
    If FindingCount > UBound(Findings) Then
        If UBound(Findings) + 1 > C_ERRNO_FINDING_LIMIT \ 2 Then
            ReDim Preserve Findings(0 To C_ERRNO_FINDING_LIMIT - 1)
        Else
            ReDim Preserve Findings( _
                0 To ((UBound(Findings) + 1) * 2) - 1)
        End If
    End If
    With Findings(FindingCount)
        .Path = SitePath
        .LineNumber = SiteLine
        .ColumnNumber = SiteColumn
        .MessageText = MessageText
    End With
    FindingCount += 1
    Return -1
End Function

Private Function CErrnoCollectFindings(ByRef Context As CErrnoContext, _
    Findings() As CErrnoFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For NodeId As LongInt = 1 To UBound(Context.FindingBits)
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno finding collection budget exceeded"
            Return 0
        End If
        Dim As UByte Bits = Context.FindingBits(NodeId)
        If Bits = 0 Then Continue For
        If Context.AccessAmbiguous(NodeId) Then
            FailureText = "C errno access has ambiguous source observations"
            Return 0
        End If
        For BitNumber As Integer = 0 To 2
            Dim As UByte FindingBit = 1 Shl BitNumber
            If (Bits And FindingBit) = 0 Then Continue For
            Dim As String SitePath, MessageText
            Dim As LongInt SiteLine, SiteColumn
            Dim As Integer Generated
            Select Case FindingBit
            Case C_ERRNO_FIND_INVALID_READ
                MessageText = "An undefined value may be read from 'errno'."
                If Context.AccessExpressions(NodeId) > 0 Then
                    If CErrnoExpressionSite(Context.AccessExpressions(NodeId), _
                       SitePath, SiteLine, SiteColumn, Generated, _
                       WorkLeft) = 0 Then
                        FailureText = _
                            "C errno read has no verified reporting origin"
                        Return 0
                    End If
                ElseIf Context.AccessBindings(NodeId) > 0 Then
                    If CErrnoBindingSite(Context.AccessBindings(NodeId), _
                       SitePath, SiteLine, SiteColumn, Generated, WorkLeft, _
                       FailureText) = 0 Then
                        If Len(FailureText) = 0 Then FailureText = _
                            "C errno read has no verified reporting origin"
                        Return 0
                    End If
                ElseIf Context.AccessStatements(NodeId) > 0 Then
                    If CErrnoStatementMacroSite( _
                       Context.AccessStatements(NodeId), SitePath, SiteLine, _
                       SiteColumn, Generated, WorkLeft, FailureText) = 0 Then
                        If Len(FailureText) = 0 Then FailureText = _
                            "C errno read has no verified reporting origin"
                        Return 0
                    End If
                Else
                    FailureText = _
                        "C errno read has no verified reporting origin"
                    Return 0
                End If
            Case C_ERRNO_FIND_DIRECT_OVERWRITE
                MessageText = _
                    "Value of 'errno' was not checked and is overwritten here."
                If Context.AccessBindings(NodeId) > 0 Then
                    If CErrnoBindingSite(Context.AccessBindings(NodeId), _
                       SitePath, SiteLine, SiteColumn, Generated, WorkLeft, _
                       FailureText) = 0 Then
                        If Len(FailureText) = 0 Then FailureText = _
                            "C errno overwrite has no verified reporting origin"
                        Return 0
                    End If
                ElseIf Context.AccessStatements(NodeId) > 0 Then
                    If CErrnoStatementMacroSite( _
                       Context.AccessStatements(NodeId), SitePath, SiteLine, _
                       SiteColumn, Generated, WorkLeft, FailureText) = 0 Then
                        If Len(FailureText) = 0 Then FailureText = _
                            "C errno overwrite has no verified reporting origin"
                        Return 0
                    End If
                ElseIf CErrnoExpressionSite(Context.AccessExpressions(NodeId), _
                   SitePath, SiteLine, SiteColumn, Generated, WorkLeft) = 0 Then
                    FailureText = _
                        "C errno overwrite has no verified reporting origin"
                    Return 0
                End If
            Case C_ERRNO_FIND_CALL_OVERWRITE
                If Context.Actions(NodeId).Kind = 0 Then
                    FailureText = "C errno call finding has no exact action"
                    Return 0
                End If
                With Context.Actions(NodeId)
                    If Context.Calls.Nodes(.CallSlot).SourceAmbiguous Then
                        FailureText = _
                            "C errno call has ambiguous source observations"
                        Return 0
                    End If
                    MessageText = "Value of 'errno' was not checked and may " + _
                        "be overwritten by function '" + .AliasText + "'."
                    If .ExpressionId > 0 Then
                        If CErrnoExpressionSite(.ExpressionId, SitePath, _
                           SiteLine, SiteColumn, Generated, WorkLeft) = 0 Then
                            FailureText = _
                                "C errno call has no verified expression origin"
                            Return 0
                        End If
                    Else
                        If CErrnoCallLocation(Context, .CallSlot, .CallNode, _
                           .LocationRow, WorkLeft, FailureText) = 0 Then Return 0
                        If CErrnoLocationSite(.LocationRow, SitePath, SiteLine, _
                           SiteColumn) = 0 Then
                            FailureText = _
                                "C errno statement call has no physical target"
                            Return 0
                        End If
                    End If
                End With
            End Select
            If Generated Then MessageText = _
                "Macro expansion at this invocation: " + MessageText
            If CErrnoAppendFinding(Findings(), FindingCount, SitePath, _
               SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
        Next BitNumber
    Next NodeId
    Return -1
End Function

Private Function CollectCErrnoChecks(ByRef Context As CErrnoContext, _
    Findings() As CErrnoFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then Return 0
    WorkLeft = C_ERRNO_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    If WorkLeft < 1 Then
        FailureText = "C errno control-flow budget exceeded"
        Return 0
    End If
    If CErrnoIndexBlockSlots(Context, WorkLeft, FailureText) = 0 Then Return 0
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        FailureText = "C errno no-return reachability is incomplete"
        Return 0
    End If
    ReDim Context.RelevantPhases(0 To Schema27RowCount)
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.FindingBits(0 To UBound(ContractNodes))
    ReDim Context.IncomingHeads(0 To Context.BlockCount)
    ReDim Context.Cells(0 To C_ERRNO_STATE_CELL_LIMIT)
    ReDim Context.Queue(0 To C_ERRNO_STATE_CELL_LIMIT - 1)
    If CErrnoBuildEvaluationIndex(Context, WorkLeft, FailureText) = 0 OrElse _
       CErrnoBuildContracts(Context, FailureText) = 0 OrElse _
       CErrnoIndexGlobalSymbols(Context, WorkLeft, FailureText) = 0 OrElse _
       CErrnoIndexAccessExpressions(Context, WorkLeft, FailureText) = 0 OrElse _
       CErrnoIndexCalls(Context, WorkLeft, FailureText) = 0 OrElse _
       CErrnoMarkRelevantAccesses(Context, WorkLeft, FailureText) = 0 OrElse _
       CErrnoValidatePhases(Context, WorkLeft, FailureText) = 0 Then Return 0

    Dim As LongInt RelevantCount, UnsafeCount
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then
            FailureText = "C errno procedure-analysis budget exceeded"
            Return 0
        End If
        If Context.RelevantPhases(PhaseRow) Then
            RelevantCount += 1
            If Context.UnsafePhases(PhaseRow) Then
                UnsafeCount += 1
            ElseIf CErrnoAnalyzePhase(PhaseRow, Context, WorkLeft, _
               FailureText) = 0 Then
                Return 0
            End If
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    TraceLog "C errno phases relevant=" + LTrim(Str(RelevantCount)) + _
        " unsafe=" + LTrim(Str(UnsafeCount)) + " contracts=" + _
        LTrim(Str(Context.ContractCount))
    Return CErrnoCollectFindings(Context, Findings(), FindingCount, _
        WorkLeft, FailureText)
End Function

Sub RunCErrnoChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-API-028", "api") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: C errno checks require complete " + _
            "compiler expression and control-flow facts for " + RootPath
        Exit Sub
    End If
    Dim As String FailureText
    If CErrnoCapabilitiesAvailable(FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As CErrnoContext Context
    Dim As CErrnoFinding Findings()
    ReDim Findings(0 To 31)
    Dim As LongInt FindingCount, WorkLeft
    If CollectCErrnoChecks(Context, Findings(), FindingCount, WorkLeft, _
       FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "C errno analysis is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    '' Verify every accepted physical source before publishing the first
    '' diagnostic. Damaged or replayed source identities therefore cannot
    '' expose a misleading prefix of path-sensitive findings.
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, _
       ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To FindingCount - 1
        With Findings(Index)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               "FBL-API-028", .MessageText) = 0 Then Exit For
        End With
    Next Index
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: C errno finding publication " + _
            "budget exceeded for " + RootPath
        Exit Sub
    End If
    For Index As LongInt = 0 To FindingCount - 1
        With Findings(Index)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                "FBL-API-028", .MessageText, "api"
        End With
    Next Index
End Sub

#EndIf
'' end of fb_linter_c_errno_rules.bi
