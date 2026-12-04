''
'' Project: fb-linter
'' ------------------
''
'' File: fb_linter_taint_rules.bi
''
'' Purpose:
''
''     Trace compiler-confirmed external input to security-sensitive calls,
''     allocation extents, and integer divisors.
''
'' Responsibilities:
''
''     * recognize built-in and ABI-validated taint sources and sinks
''     * propagate local scalar and String taint through native control flow
''     * keep divisor and allocation-bound proofs separate from taint
''     * stop atomically when required model facts or resource bounds fail
''
'' This file intentionally does NOT contain:
''
''     * source-name heuristics or an independent FreeBASIC parser
''     * field-sensitive, array-sensitive, or interprocedural alias analysis
''     * edits or automatic security fixes
''
'' Targets: Native FreeBASIC host build; lint subjects use shared target options.
'' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_TAINT_RULES_BI
#Define FB_LINTER_TAINT_RULES_BI
#Include Once "fb_linter_semantic_native_calls.bi"

'' Seven bitsets are retained for each incoming block state: taint, zero,
'' nonzero, negative, small, bounded, and too-large. The cell cap therefore
'' limits the largest procedure state to fourteen MiB. Scratch and edge states
'' add less than one block row. A larger procedure is refused rather than partly
'' read.
'' The compile-only test override exercises that refusal with a small model;
'' production builds have no runtime control that can raise or lower the cap.
Const TAINT_WORD_BITS As Integer = 64
#Ifdef FBLINT_TAINT_TEST_STATE_CELL_LIMIT
#If FBLINT_TAINT_TEST_STATE_CELL_LIMIT < 1
#Error FBLINT_TAINT_TEST_STATE_CELL_LIMIT must be positive
#EndIf
Const TAINT_STATE_CELL_LIMIT As LongInt = _
    FBLINT_TAINT_TEST_STATE_CELL_LIMIT
#Else
Const TAINT_STATE_CELL_LIMIT As LongInt = 262144
#EndIf
Const TAINT_WORK_LIMIT As LongInt = 16 * SCHEMA27_ROW_LIMIT
Const TAINT_ARGUMENT_NODE As LongInt = 22

Const TAINT_RANGE_NEGATIVE As UByte = 1
Const TAINT_RANGE_SMALL As UByte = 2
Const TAINT_RANGE_BOUNDED As UByte = 4
Const TAINT_RANGE_LARGE As UByte = 8
Const TAINT_RANGE_UNKNOWN As UByte = TAINT_RANGE_NEGATIVE Or _
    TAINT_RANGE_SMALL Or TAINT_RANGE_BOUNDED Or TAINT_RANGE_LARGE
Const TAINT_RANGE_ALLOCATION_SAFE As UByte = TAINT_RANGE_SMALL Or _
    TAINT_RANGE_BOUNDED

Const TAINT_ZERO_ZERO As UByte = 1
Const TAINT_ZERO_NONZERO As UByte = 2
Const TAINT_ZERO_UNKNOWN As UByte = TAINT_ZERO_ZERO Or TAINT_ZERO_NONZERO

Const TAINT_CALL_SOURCE_RETURN As UInteger = &h0001
Const TAINT_CALL_SOURCE_OUTPUT As UInteger = &h0002
Const TAINT_CALL_GENERIC_SINK As UInteger = &h0004
Const TAINT_CALL_ALLOC_SINK As UInteger = &h0008
Const TAINT_CALL_STRING_ASSIGN As UInteger = &h0010
Const TAINT_CALL_STRING_APPEND As UInteger = &h0020
Const TAINT_CALL_STRING_CLEAR As UInteger = &h0040
Const TAINT_CALL_STRING_SWAP As UInteger = &h0080
Const TAINT_CALL_PROPAGATE As UInteger = &h0100
Const TAINT_CALL_MODELED As UInteger = &h0200
Const TAINT_CALL_RESULT_SMALL As UInteger = &h0400
Const TAINT_CALL_RESULT_UINT32 As UInteger = &h0800
Const TAINT_CALL_PROPAGATE_VARARGS As UInteger = &h1000
Const TAINT_CALL_GENERIC_ARGUMENTS As UInteger = &h2000

Type TaintContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    Calls As SemanticCallIndex
    CallSlots(Any) As LongInt
    CallKinds(Any) As UInteger
    CallValueA(Any) As LongInt
    CallValueB(Any) As LongInt
    CallTargetA(Any) As LongInt
    CallTargetB(Any) As LongInt
    DivisorExpressions(Any) As LongInt
    DivisorValues(Any) As LongInt
    GenericFindings(Any) As UByte
    AllocationFindings(Any) As UByte
    DivisionFindings(Any) As UByte
    CandidateSymbols(Any) As UByte
    EscapedSymbols(Any) As UByte
    FirstProcedureSymbol(Any) As LongInt
    NextProcedureSymbol(Any) As LongInt
    SymbolSlots(Any) As LongInt
    SlotSymbols(Any) As LongInt
    PhaseSources(Any) As UByte
    PhaseSinks(Any) As UByte
    UnsafePhases(Any) As UByte
    UnknownPhases(Any) As UByte
    Reachable(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    BlockOrdinals(Any) As LongInt
    IncomingTaint(Any) As ULongInt
    IncomingZero(Any) As ULongInt
    IncomingNonzero(Any) As ULongInt
    IncomingNegative(Any) As ULongInt
    IncomingSmall(Any) As ULongInt
    IncomingBounded(Any) As ULongInt
    IncomingLarge(Any) As ULongInt
    StateTaint(Any) As ULongInt
    StateZero(Any) As ULongInt
    StateNonzero(Any) As ULongInt
    StateNegative(Any) As ULongInt
    StateSmall(Any) As ULongInt
    StateBounded(Any) As ULongInt
    StateLarge(Any) As ULongInt
    EdgeTaint(Any) As ULongInt
    EdgeZero(Any) As ULongInt
    EdgeNonzero(Any) As ULongInt
    EdgeNegative(Any) As ULongInt
    EdgeSmall(Any) As ULongInt
    EdgeBounded(Any) As ULongInt
    EdgeLarge(Any) As ULongInt
    Queued(Any) As UByte
    Visited(Any) As UByte
    Queue(Any) As LongInt
    WordCount As LongInt
    PhaseBlockCount As LongInt
    AllocationMax As ULongInt
    AllocationFactorMax As ULongInt
End Type

'' -------------------------------------------------------------------------
'' Compiler-confirmed symbols, storage, and bitsets
'' -------------------------------------------------------------------------

Private Function TaintCandidateSymbol(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) OrElse _
           .ArrayRank <> 0 Then Return 0
        Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And RejectedAttributes) <> 0 Then Return 0
        If (.DataTypeId And &h1e0) <> 0 Then Return -1
        Dim As LongInt TypeIndex = .DataTypeId And 31
        ' T rows are the canonical procedure records and retain their owning
        ' module even when a procedure has no executable phase. Looking up the
        ' owner directly also avoids interpreting an absent P/PH relationship.
        Dim As LongInt ProcedureRow = Schema27Find("T", LTrim(Str(.OwnerId)))
        If ProcedureRow < 1 OrElse ProcedureRow > Schema27RowCount Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ProcedureRow).ModuleOrdinal
        If ModuleOrdinal < 1 Then Return 0
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), _
            LTrim(Str(TypeIndex)))
        Select Case Schema27Value(TypeRow, 3)
        Case "integer", "float"
            Return (.ElementBytes > 0 AndAlso .ElementBytes <= 8)
        Case "string"
            Return (TypeIndex = 17 OrElse TypeIndex = 18 OrElse TypeIndex = 26)
        End Select
    End With
    Return 0
End Function

Private Function TaintDirectSymbol(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        Select Case ContractNodes(NodeId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, TAINT_ARGUMENT_NODE
            NodeId = ContractNodes(NodeId).LeftId
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            NodeId = ContractNodes(NodeId).LeftId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            If ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
            Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
            If TaintCandidateSymbol(SymbolId) Then Return SymbolId
            Return 0
        Case Else
            Return 0
        End Select
    Loop
    Return 0
End Function

Private Function TaintStateBit(ByVal SymbolId As LongInt, StateWords() As ULongInt, _
    ByRef Context As TaintContext) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(Context.SymbolSlots) Then Return 0
    Dim As LongInt Slot = Context.SymbolSlots(SymbolId)
    If Slot < 1 OrElse Context.WordCount < 1 Then Return 0
    Dim As LongInt WordSlot = (Slot - 1) \ TAINT_WORD_BITS
    If WordSlot < LBound(StateWords) OrElse WordSlot > UBound(StateWords) Then Return 0
    Dim As ULongInt BitValue = 1ull Shl ((Slot - 1) Mod TAINT_WORD_BITS)
    Return ((StateWords(WordSlot) And BitValue) <> 0)
End Function

Private Sub TaintSetStateBit(ByVal SymbolId As LongInt, StateWords() As ULongInt, _
    ByRef Context As TaintContext, ByVal Enabled As Integer)
    If SymbolId < 1 OrElse SymbolId > UBound(Context.SymbolSlots) Then Exit Sub
    Dim As LongInt Slot = Context.SymbolSlots(SymbolId)
    If Slot < 1 OrElse Context.WordCount < 1 Then Exit Sub
    Dim As LongInt WordSlot = (Slot - 1) \ TAINT_WORD_BITS
    If WordSlot < LBound(StateWords) OrElse WordSlot > UBound(StateWords) Then Exit Sub
    Dim As ULongInt BitValue = 1ull Shl ((Slot - 1) Mod TAINT_WORD_BITS)
    If Enabled Then
        StateWords(WordSlot) Or= BitValue
    Else
        StateWords(WordSlot) And= Not BitValue
    End If
End Sub

Private Sub TaintSetZeroState(ByVal SymbolId As LongInt, ByVal State As UByte, _
    ByRef Context As TaintContext)
    TaintSetStateBit SymbolId, Context.StateZero(), Context, _
        ((State And TAINT_ZERO_ZERO) <> 0)
    TaintSetStateBit SymbolId, Context.StateNonzero(), Context, _
        ((State And TAINT_ZERO_NONZERO) <> 0)
End Sub

Private Sub TaintSetRangeState(ByVal SymbolId As LongInt, ByVal State As UByte, _
    ByRef Context As TaintContext)
    TaintSetStateBit SymbolId, Context.StateNegative(), Context, _
        ((State And TAINT_RANGE_NEGATIVE) <> 0)
    TaintSetStateBit SymbolId, Context.StateSmall(), Context, _
        ((State And TAINT_RANGE_SMALL) <> 0)
    TaintSetStateBit SymbolId, Context.StateBounded(), Context, _
        ((State And TAINT_RANGE_BOUNDED) <> 0)
    TaintSetStateBit SymbolId, Context.StateLarge(), Context, _
        ((State And TAINT_RANGE_LARGE) <> 0)
End Sub

Private Function TaintGetZeroState(ByVal SymbolId As LongInt, _
    ByRef Context As TaintContext) As UByte
    Dim As UByte Result
    If TaintStateBit(SymbolId, Context.StateZero(), Context) Then _
        Result Or= TAINT_ZERO_ZERO
    If TaintStateBit(SymbolId, Context.StateNonzero(), Context) Then _
        Result Or= TAINT_ZERO_NONZERO
    Return Result
End Function

Private Function TaintGetRangeState(ByVal SymbolId As LongInt, _
    ByRef Context As TaintContext) As UByte
    Dim As UByte Result
    If TaintStateBit(SymbolId, Context.StateNegative(), Context) Then _
        Result Or= TAINT_RANGE_NEGATIVE
    If TaintStateBit(SymbolId, Context.StateSmall(), Context) Then _
        Result Or= TAINT_RANGE_SMALL
    If TaintStateBit(SymbolId, Context.StateBounded(), Context) Then _
        Result Or= TAINT_RANGE_BOUNDED
    If TaintStateBit(SymbolId, Context.StateLarge(), Context) Then _
        Result Or= TAINT_RANGE_LARGE
    Return Result
End Function

Private Function TaintLastMask(ByVal SymbolCount As LongInt) As ULongInt
    Dim As Integer UsedBits = CInt(SymbolCount Mod TAINT_WORD_BITS)
    If UsedBits = 0 Then Return &hffffffffffffffffull
    Return (1ull Shl UsedBits) - 1ull
End Function

'' -------------------------------------------------------------------------
'' ABI-validated sources, propagators, and sinks
'' -------------------------------------------------------------------------

Private Function TaintProcedureHasVararg(ByVal ProcedureId As LongInt) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt FormalCount = Schema27Number(ProcedureRow, 4)
    If FormalCount < 1 Then Return 0
    Dim As LongInt LastFormal = Schema27Find("G", ProcedureText, _
        LTrim(Str(FormalCount - 1)))
    Return (Schema27Value(LastFormal, 4) = "vararg")
End Function

Private Function TaintExternalFormal(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As Integer, ByRef KindText As String) As Integer
    If KindText <> "char-array" Then _
        Return SemanticCallFormal(ProcedureId, Ordinal, KindText)
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, _
        LTrim(Str(Ordinal)))
    If FormalRow = 0 Then Return 0
    Dim As String PassingMode = Schema27Value(FormalRow, 4)
    If PassingMode <> "byval" AndAlso PassingMode <> "byref" Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
        Schema27Value(FormalRow, 2), "value")
    Dim As LongInt Depth = Schema27Number(TypeRow, 6)
    If PassingMode = "byref" Then Depth += 1
    If Depth <> 2 OrElse Schema27Number(TypeRow, 5) <> 0 Then Return 0
    Return Schema20Choice(Schema27Value(TypeRow, 4), _
        "|zstring|byte|ubyte|")
End Function

Private Function TaintExternalSignature(ByVal ProcedureId As LongInt, _
    ByRef SignatureText As String, ByRef ResultKind As String, _
    ByVal RequiresVararg As Integer = 0) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    ' FBC's F count includes the trailing G vararg record. SignatureText lists
    ' only fixed ABI parameters because a variadic tail has no single type.
    Dim As LongInt ExpectedFormals = Len(SignatureText)
    If RequiresVararg Then ExpectedFormals += 1
    If Schema27Number(ProcedureRow, 4) <> ExpectedFormals Then Return 0
    If RequiresVararg <> TaintProcedureHasVararg(ProcedureId) Then Return 0
    If ResultKind = "void" Then
        If Schema27Value(ProcedureRow, 2) <> "sub" Then Return 0
    Else
        If Schema27Value(ProcedureRow, 2) <> "function" Then Return 0
        Select Case ResultKind
        Case "ptr"
            If Schema27Number(TypeRow, 6) <> 1 Then Return 0
        Case "int"
            If Schema27Number(TypeRow, 6) <> 0 OrElse _
               Schema27Number(TypeRow, 5) <> 0 OrElse _
               Schema27Number(TypeRow, 9) <> 4 OrElse _
               Schema20Choice(Schema27Value(TypeRow, 4), _
                   "|long|integer|") = 0 Then Return 0
        Case "int64"
            If Schema27Number(TypeRow, 6) <> 0 OrElse _
               Schema27Number(TypeRow, 5) <> 0 OrElse _
               Schema27Number(TypeRow, 9) <> 8 OrElse _
               Schema20Choice(Schema27Value(TypeRow, 4), _
                   "|longint|integer|") = 0 Then Return 0
        Case "uint64"
            If Schema27Number(TypeRow, 6) <> 0 OrElse _
               Schema27Number(TypeRow, 5) <> 0 OrElse _
               Schema27Number(TypeRow, 9) <> 8 OrElse _
               Schema20Choice(Schema27Value(TypeRow, 4), _
                   "|ulongint|uinteger|") = 0 Then Return 0
        Case "status"
            '' POSIX exec functions return int, while the Microsoft CRT uses
            '' intptr_t. Both are signed scalar status values in the published
            '' ABI. Reject every other width and all pointer/subtype results.
            Dim As LongInt ResultBytes = Schema27Number(TypeRow, 9)
            Dim As LongInt TargetRow = Schema27Find("Q", _
                LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)))
            Dim As LongInt PointerBytes = Schema27Number(TargetRow, 6)
            If Schema27Number(TypeRow, 6) <> 0 OrElse _
               Schema27Number(TypeRow, 5) <> 0 OrElse _
               (ResultBytes <> 4 AndAlso ResultBytes <> PointerBytes) OrElse _
               Schema20Choice(Schema27Value(TypeRow, 4), _
                   "|long|longint|integer|") = 0 Then Return 0
        Case Else
            Return 0
        End Select
    End If
    For Ordinal As Integer = 0 To Len(SignatureText) - 1
        Dim As String KindText
        Select Case Mid(SignatureText, Ordinal + 1, 1)
        Case "c": KindText = "char"
        Case "w": KindText = "wide"
        Case "p": KindText = "ptr"
        Case "q": KindText = "char-array"
        Case "s": KindText = "size"
        Case "i": KindText = "int"
        Case Else: Return 0
        End Select
        If TaintExternalFormal(ProcedureId, Ordinal, KindText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function TaintRuntimeAlias(ByVal NodeId As LongInt) As String
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
           .CallKind <> "runtime" OrElse .SymbolId < 1 OrElse _
           .SymbolId > UBound(ContractSymbols) Then Return ""
        With ContractSymbols(.SymbolId)
            If .OriginText = "runtime" Then Return .AliasText
        End With
    End With
    Return ""
End Function

Private Function TaintOutputOrdinal(ByRef AliasText As String) As Integer
    Select Case AliasText
    Case "fb_InputBool", "fb_InputByte", "fb_InputUbyte", _
         "fb_InputShort", "fb_InputUshort", "fb_InputInt", _
         "fb_InputUint", "fb_InputLongint", "fb_InputUlongint", _
         "fb_InputSingle", "fb_InputDouble", "fb_InputString", _
         "fb_InputWstr"
        Return 0
    Case "fb_LineInput", "fb_LineInputWstr", "fb_FileLineInput", _
         "fb_FileLineInputWstr"
        Return 1
    Case "fb_FileGetStr", "fb_FileGetStrLarge", "fb_FileGetStrIOB", _
         "fb_FileGetStrLargeIOB"
        Return 2
    End Select
    Return -1
End Function

Private Function TaintReturnSource(ByRef AliasText As String) As Integer
    Select Case AliasText
    Case "fb_Command", "fb_GetEnviron", "fb_FileStrInput", _
         "fb_FileWstrInput", "fb_Inkey", "fb_Getkey"
        Return -1
    End Select
    Return 0
End Function

Private Function TaintRuntimeDivisorOperator(ByRef AliasText As String) As String
    Select Case AliasText
    Case "__divdi3", "__udivdi3"
        Return "integer-divide"
    Case "__moddi3", "__umoddi3"
        Return "modulo"
    End Select
    Return ""
End Function

Private Function TaintRuntimePropagator(ByRef AliasText As String, _
    ByRef FirstOrdinal As Integer, ByRef SecondOrdinal As Integer) As Integer
    FirstOrdinal = -1: SecondOrdinal = -1
    Select Case AliasText
    Case "fb_StrAllocTempDescZEx", "fb_StrAllocTempDescF", _
         "fb_StrAllocTempDescV", "fb_StrToWstr", "fb_WstrToStr", _
         "fb_UStrFromWstr", "fb_UStrFromBytes", "fb_UStrToStr", _
         "fb_UStrToWstr"
        FirstOrdinal = 0: Return -1
    Case "fb_StrMid", "fb_TRIM", "fb_TrimAny", "fb_TrimEx", _
         "fb_RTRIM", "fb_RTrimAny", "fb_RTrimEx", _
         "fb_LTRIM", "fb_LTrimAny", "fb_LTrimEx", _
         "fb_StrLcase2", "fb_StrUcase2", "fb_LEFT", "fb_RIGHT", _
         "fb_WstrMid", "fb_WstrTrim", "fb_WstrTrimAny", _
         "fb_WstrTrimEx", "fb_WstrRTrim", "fb_WstrRTrimAny", _
         "fb_WstrRTrimEx", "fb_WstrLTrim", "fb_WstrLTrimAny", _
         "fb_WstrLTrimEx", "fb_WstrLcase2", "fb_WstrUcase2", _
         "fb_WstrLeft", "fb_WstrRight"
        '' These runtime helpers can remove or rewrite characters, but their
        '' result still consists of data selected from the first argument.
        '' Pattern, range and case-mode arguments cannot introduce content.
        FirstOrdinal = 0: Return -1
    Case "fb_ASC", "fb_WstrAsc", _
         "fb_VAL", "fb_VALBOOL", "fb_VALINT", "fb_VALUINT", _
         "fb_VALLNG", "fb_VALULNG", "fb_WstrVal", _
         "fb_WstrValBool", "fb_WstrValInt", "fb_WstrValUInt", _
         "fb_WstrValLng", "fb_WstrValULng", _
         "fb_CVD", "fb_CVS", "fb_CVSHORT", "fb_CVL", _
         "fb_CVLONGINT", "fb_CVDFROMLONGINT", "fb_CVSFROML", _
         "fb_CVLFROMS", "fb_CVLONGINTFROMD"
        '' Parsing, character extraction and binary reinterpretation change
        '' representation, not trust. Their result remains controlled by the
        '' first input value.
        FirstOrdinal = 0: Return -1
    Case "fb_StrConcat"
        FirstOrdinal = 1: SecondOrdinal = 3: Return -1
    Case "fb_WstrConcat", "fb_WstrConcatWA"
        FirstOrdinal = 0: SecondOrdinal = 1: Return -1
    Case "fb_WstrConcatAW"
        FirstOrdinal = 0: SecondOrdinal = 2: Return -1
    Case "__divdi3", "__udivdi3", "__moddi3", "__umoddi3"
        '' On 32-bit targets FBC lowers 64-bit division and remainder to these
        '' compiler-owned helpers. Both operands still control the result.
        FirstOrdinal = 0: SecondOrdinal = 1: Return -1
    End Select
    Return 0
End Function

Private Function TaintClassifyExternalInput(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef AliasText As String, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt) As Integer
    Dim As String SignatureText, ResultKind
    Select Case AliasText
    Case "getenv"
        SignatureText = "c": ResultKind = "ptr"
    Case "getchar", "getchar_unlocked"
        SignatureText = "": ResultKind = "int"
    Case "fgetc", "getc", "getw"
        SignatureText = "p": ResultKind = "int"
    Case "fgets"
        SignatureText = "cip": ResultKind = "ptr"
    Case "fgetws"
        SignatureText = "wip": ResultKind = "ptr"
    Case "gets", "getwd"
        SignatureText = "c": ResultKind = "ptr"
    Case "gets_s", "getcwd"
        SignatureText = "cs": ResultKind = "ptr"
    Case "get_current_dir_name", "getlogin"
        SignatureText = "": ResultKind = "ptr"
    Case "atoi", "_wtoi"
        SignatureText = IIf(AliasText = "atoi", "c", "w")
        ResultKind = "int"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_PROPAGATE Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
        Return -1
    Case "atoll", "_wtoi64"
        SignatureText = IIf(AliasText = "atoll", "c", "w")
        ResultKind = "int64"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_PROPAGATE Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
        Return -1
    Case "strtoll", "strtoull"
        SignatureText = "cqi"
        ResultKind = IIf(AliasText = "strtoll", "int64", "uint64")
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_PROPAGATE Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
        Return -1
    Case "tolower", "toupper"
        SignatureText = "i": ResultKind = "int"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_PROPAGATE Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
        Return -1
    Case Else
        Return 0
    End Select
    If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then _
        Context.CallKinds(NodeId) Or= TAINT_CALL_SOURCE_RETURN Or _
            TAINT_CALL_MODELED
    Return -1
End Function

Private Sub TaintClassifyExternalCall(ByVal NodeId As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String)
    Dim As LongInt CallSlot = Context.CallSlots(NodeId)
    If CallSlot < 1 Then Exit Sub
    Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, CallSlot, _
        WorkLeft, FailureText, -1)
    If WorkLeft < 0 OrElse Len(AliasText) = 0 Then Exit Sub
    Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
    If TaintClassifyExternalInput(NodeId, ProcedureId, AliasText, Context, _
       WorkLeft) Then Exit Sub
    Dim As String SignatureText, ResultKind
    Select Case AliasText
    Case "system"
        SignatureText = "c": ResultKind = "int"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    Case "_wsystem"
        SignatureText = "w": ResultKind = "int"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    Case "popen", "_popen"
        SignatureText = "cc": ResultKind = "ptr"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    Case "_wpopen"
        SignatureText = "ww": ResultKind = "ptr"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    Case "dlopen", "LoadLibraryA"
        SignatureText = IIf(AliasText = "dlopen", "ci", "c")
        ResultKind = "ptr"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    Case "LoadLibraryW"
        SignatureText = "w": ResultKind = "ptr"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    Case "execv", "execvp"
        SignatureText = "cq": ResultKind = "status"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_GENERIC_ARGUMENTS Or TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
            Context.CallValueB(NodeId) = MemorySizeArgument(NodeId, 1, WorkLeft)
        End If
    Case "execve", "execvpe"
        SignatureText = "cqq": ResultKind = "status"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_GENERIC_ARGUMENTS Or TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
            Context.CallValueB(NodeId) = MemorySizeArgument(NodeId, 1, WorkLeft)
        End If
    Case "fexecve"
        SignatureText = "iqq": ResultKind = "status"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then _
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_GENERIC_ARGUMENTS Or TAINT_CALL_MODELED
    Case "execl", "execle", "execlp", "execlpe"
        SignatureText = "cc": ResultKind = "status"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind, -1) Then _
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_GENERIC_ARGUMENTS Or TAINT_CALL_MODELED
    Case "printf", "setproctitle", "setproctitle_fast"
        SignatureText = "c": ResultKind = "int"
        If AliasText <> "printf" Then ResultKind = "void"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind, -1) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    Case "fprintf", "sprintf"
        SignatureText = "pc": ResultKind = "int"
        If AliasText = "sprintf" Then SignatureText = "cc"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind, -1) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 1, WorkLeft)
        End If
    Case "snprintf"
        SignatureText = "csc": ResultKind = "int"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind, -1) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 2, WorkLeft)
        End If
    Case "syslog"
        SignatureText = "ic": ResultKind = "void"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind, -1) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 1, WorkLeft)
        End If
    Case "malloc", "__builtin_malloc", "alloca", "_alloca"
        SignatureText = "s": ResultKind = "ptr"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_ALLOC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    Case "calloc", "__builtin_calloc"
        SignatureText = "ss": ResultKind = "ptr"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_ALLOC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
            Context.CallValueB(NodeId) = MemorySizeArgument(NodeId, 1, WorkLeft)
        End If
    Case "realloc", "__builtin_realloc"
        SignatureText = "ps": ResultKind = "ptr"
        If TaintExternalSignature(ProcedureId, SignatureText, ResultKind) Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_ALLOC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 1, WorkLeft)
        End If
    End Select
End Sub

Private Sub TaintClassifyRuntimeCall(ByVal NodeId As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt)
    Dim As String AliasText = TaintRuntimeAlias(NodeId)
    If Len(AliasText) = 0 Then Exit Sub
    If TaintReturnSource(AliasText) Then _
        Context.CallKinds(NodeId) Or= TAINT_CALL_SOURCE_RETURN Or _
            TAINT_CALL_MODELED
    Dim As Integer OutputOrdinal = TaintOutputOrdinal(AliasText)
    If OutputOrdinal >= 0 Then
        Context.CallKinds(NodeId) Or= TAINT_CALL_SOURCE_OUTPUT Or _
            TAINT_CALL_MODELED
        Context.CallTargetA(NodeId) = TaintDirectSymbol( _
            MemorySizeArgument(NodeId, OutputOrdinal, WorkLeft), WorkLeft)
    End If
    Dim As Integer FirstOrdinal, SecondOrdinal
    If TaintRuntimePropagator(AliasText, FirstOrdinal, SecondOrdinal) Then
        Context.CallKinds(NodeId) Or= TAINT_CALL_PROPAGATE Or _
            TAINT_CALL_MODELED
        Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, FirstOrdinal, WorkLeft)
        If SecondOrdinal >= 0 Then _
            Context.CallValueB(NodeId) = MemorySizeArgument(NodeId, SecondOrdinal, WorkLeft)
    End If
    If AliasText = "fb_ASC" OrElse AliasText = "fb_WstrAsc" Then _
        Context.CallKinds(NodeId) Or= TAINT_CALL_RESULT_SMALL
    If AliasText = "fb_VALUINT" OrElse AliasText = "fb_WstrValUInt" Then _
        Context.CallKinds(NodeId) Or= TAINT_CALL_RESULT_UINT32
    If AliasText = "fb_CHR" OrElse AliasText = "fb_WstrChr" OrElse _
       AliasText = "fb_UStrChr" Then
        Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
        Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
        If Schema27Number(ProcedureRow, 4) = 2 AndAlso _
           TaintProcedureHasVararg(ProcedureId) Then _
            Context.CallKinds(NodeId) Or= TAINT_CALL_PROPAGATE_VARARGS Or _
                TAINT_CALL_MODELED
    End If
    Select Case AliasText
    Case "fb_StrInit", "fb_StrAssign", "fb_WstrAssignToA", _
         "fb_WstrAssignToA_Init", "fb_UStrInit", "fb_UStrAssign"
        '' The runtime returns the assigned destination as an expression value
        '' while also updating its storage. Preserve both parts of that
        '' contract so compiler-generated temporary assignments do not break a
        '' surrounding conversion or transformation chain.
        Context.CallKinds(NodeId) Or= TAINT_CALL_STRING_ASSIGN Or _
            TAINT_CALL_PROPAGATE Or TAINT_CALL_MODELED
        Context.CallTargetA(NodeId) = StringStorageDescriptor( _
            MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
        Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 2, WorkLeft)
    Case "fb_StrConcatAssign", "fb_StrConcatByref", "fb_UStrConcatAssign"
        Context.CallKinds(NodeId) Or= TAINT_CALL_STRING_APPEND Or _
            TAINT_CALL_MODELED
        Context.CallTargetA(NodeId) = StringStorageDescriptor( _
            MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
        Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 2, WorkLeft)
    Case "fb_StrDelete"
        Context.CallKinds(NodeId) Or= TAINT_CALL_STRING_CLEAR Or _
            TAINT_CALL_MODELED
        Context.CallTargetA(NodeId) = StringStorageDescriptor( _
            MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
    Case "fb_StrSwap"
        Context.CallKinds(NodeId) Or= TAINT_CALL_STRING_SWAP Or _
            TAINT_CALL_MODELED
        Context.CallTargetA(NodeId) = StringStorageDescriptor( _
            MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
        Context.CallTargetB(NodeId) = StringStorageDescriptor( _
            MemorySizeArgument(NodeId, 3, WorkLeft), WorkLeft)
    End Select
    Dim As LongInt CallSlot = Context.CallSlots(NodeId)
    If CallSlot > 0 Then
        Dim As String CommandAlias = NativeSecurityRuntimeAlias(Context.Calls, CallSlot)
        If Len(CommandAlias) > 0 Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_GENERIC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        End If
    End If
    With ContractSymbols(ContractNodes(NodeId).SymbolId)
        If ((.NameText = "ALLOCATE" OrElse .NameText = "__ALLOCATE") AndAlso _
            .AliasText = "malloc") Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_ALLOC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
        ElseIf ((.NameText = "CALLOCATE" OrElse .NameText = "__CALLOCATE") AndAlso _
            .AliasText = "calloc") Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_ALLOC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 0, WorkLeft)
            Context.CallValueB(NodeId) = MemorySizeArgument(NodeId, 1, WorkLeft)
        ElseIf ((.NameText = "REALLOCATE" OrElse .NameText = "__REALLOCATE") AndAlso _
            .AliasText = "realloc") Then
            Context.CallKinds(NodeId) Or= TAINT_CALL_ALLOC_SINK Or _
                TAINT_CALL_MODELED
            Context.CallValueA(NodeId) = MemorySizeArgument(NodeId, 1, WorkLeft)
        End If
    End With
End Sub

'' -------------------------------------------------------------------------
'' Value propagation and abstract numeric state
'' -------------------------------------------------------------------------

Private Function TaintValueSymbol(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        Select Case ContractNodes(NodeId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, TAINT_ARGUMENT_NODE
            NodeId = ContractNodes(NodeId).LeftId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            If ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
            Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
            If TaintCandidateSymbol(SymbolId) Then Return SymbolId
            Return 0
        Case Else
            Return 0
        End Select
    Loop
    Return 0
End Function

Private Function TaintConstantStates(ByVal NodeId As LongInt, _
    ByVal AllocationMax As ULongInt, ByVal AllocationFactorMax As ULongInt, _
    ByRef ZeroState As UByte, ByRef RangeState As UByte) As Integer
    ZeroState = 0: RangeState = 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) = 0 Then Return 0
    If Magnitude = 0 Then
        ZeroState = TAINT_ZERO_ZERO
    Else
        ZeroState = TAINT_ZERO_NONZERO
    End If
    If NegativeValue Then
        RangeState = TAINT_RANGE_NEGATIVE
    ElseIf Magnitude <= AllocationFactorMax Then
        RangeState = TAINT_RANGE_SMALL
    ElseIf Magnitude <= AllocationMax Then
        RangeState = TAINT_RANGE_BOUNDED
    Else
        RangeState = TAINT_RANGE_LARGE
    End If
    Return -1
End Function

Private Function TaintValueZeroState(ByVal NodeId As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt) As UByte
    Dim As UByte ZeroState, RangeState
    If TaintConstantStates(NodeId, Context.AllocationMax, _
       Context.AllocationFactorMax, ZeroState, RangeState) Then _
        Return ZeroState
    Dim As LongInt SymbolId = TaintValueSymbol(NodeId, WorkLeft)
    If SymbolId > 0 Then Return TaintGetZeroState(SymbolId, Context)
    If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
       ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return TaintValueZeroState(ContractNodes(NodeId).RightId, Context, WorkLeft)
    Return TAINT_ZERO_UNKNOWN
End Function

Private Function TaintValueRangeState(ByVal NodeId As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt) As UByte
    Dim As UByte ZeroState, RangeState
    If TaintConstantStates(NodeId, Context.AllocationMax, _
       Context.AllocationFactorMax, ZeroState, RangeState) Then _
        Return RangeState
    Dim As LongInt SymbolId = TaintValueSymbol(NodeId, WorkLeft)
    If SymbolId > 0 Then Return TaintGetRangeState(SymbolId, Context)
    If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
        Select Case ContractNodes(NodeId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
            Return TaintValueRangeState(ContractNodes(NodeId).RightId, Context, _
                WorkLeft)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, TAINT_ARGUMENT_NODE
            Return TaintValueRangeState(ContractNodes(NodeId).LeftId, Context, _
                WorkLeft)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            If (Context.CallKinds(NodeId) And TAINT_CALL_RESULT_SMALL) Then _
                Return TAINT_RANGE_SMALL
            If (Context.CallKinds(NodeId) And TAINT_CALL_RESULT_UINT32) Then
                If Context.AllocationMax >= &hffffffffull Then _
                    Return TAINT_RANGE_SMALL Or TAINT_RANGE_BOUNDED
                Return TAINT_RANGE_SMALL Or TAINT_RANGE_BOUNDED Or _
                    TAINT_RANGE_LARGE
            End If
        End Select
    End If
    Return TAINT_RANGE_UNKNOWN
End Function

Private Function TaintValue(ByVal NodeId As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt SymbolId = TaintValueSymbol(NodeId, WorkLeft)
    If SymbolId > 0 Then Return TaintStateBit(SymbolId, Context.StateTaint(), Context)
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            Return 0
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, _
             FBLINT_SEMANTIC_NODE_CLASS_UOP, _
             FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
             FBLINT_SEMANTIC_NODE_CLASS_DEREF, _
             FBLINT_SEMANTIC_NODE_CLASS_OFFSET, _
             TAINT_ARGUMENT_NODE
            Return TaintValue(.LeftId, Context, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
            Return TaintValue(.RightId, Context, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If .OperatorText = "assign" Then _
                Return TaintValue(.RightId, Context, WorkLeft, Depth + 1)
            If TaintValue(.LeftId, Context, WorkLeft, Depth + 1) Then Return -1
            Return TaintValue(.RightId, Context, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            Dim As UInteger KindValue = Context.CallKinds(NodeId)
            If (KindValue And TAINT_CALL_SOURCE_RETURN) Then Return -1
            If (KindValue And TAINT_CALL_PROPAGATE) Then
                If TaintValue(Context.CallValueA(NodeId), Context, WorkLeft, _
                   Depth + 1) Then Return -1
                If Context.CallValueB(NodeId) > 0 Then _
                    Return TaintValue(Context.CallValueB(NodeId), Context, _
                        WorkLeft, Depth + 1)
            End If
            If (KindValue And TAINT_CALL_PROPAGATE_VARARGS) Then
                Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
                Dim As String ProcedureText = LTrim(Str(ProcedureId))
                Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
                Dim As LongInt FormalCount = Schema27Number(ProcedureRow, 4)
                Dim As LongInt VarargRow = Schema27Find("G", ProcedureText, _
                    LTrim(Str(FormalCount - 1)))
                Dim As LongInt VarargSymbol = Schema27Number(VarargRow, 2)
                Dim As LongInt ArgumentId = ContractNodes(NodeId).RightId
                Dim As Integer ArgumentDepth
                Do While ArgumentId > 0
                    WorkLeft -= 1: ArgumentDepth += 1
                    If WorkLeft < 0 OrElse _
                       ArgumentDepth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
                       ArgumentId > UBound(ContractNodes) OrElse _
                       ContractNodes(ArgumentId).ClassId <> TAINT_ARGUMENT_NODE Then
                        WorkLeft = -1
                        Return 0
                    End If
                    If ContractNodes(ArgumentId).SymbolId = VarargSymbol AndAlso _
                       TaintValue(ContractNodes(ArgumentId).LeftId, Context, _
                           WorkLeft, Depth + 1) Then Return -1
                    ArgumentId = ContractNodes(ArgumentId).RightId
                Loop
            End If
            Return 0
        Case FBLINT_SEMANTIC_NODE_CLASS_IIF
            Dim As LongInt EdgeRow = Context.Heads(NodeId)
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                Dim As String ConditionText = Schema27Value(EdgeRow, 4)
                If ConditionText = "true" OrElse ConditionText = "false" OrElse _
                   ConditionText = "result" Then
                    If TaintValue(Schema27Number(EdgeRow, 2), Context, _
                       WorkLeft, Depth + 1) Then Return -1
                End If
                EdgeRow = Context.NextEdges(EdgeRow)
            Loop
            Return 0
        Case 15
            '' LINK nodes sequence compiler-generated value scaffolding. Their
            '' data result, when present, is on the rightmost value child.
            If .RightId > 0 AndAlso TaintValue(.RightId, Context, _
               WorkLeft, Depth + 1) Then Return -1
            If .LeftId > 0 Then Return TaintValue(.LeftId, Context, _
                WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Private Function TaintCallArgumentsTainted(ByVal NodeId As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
        Return 0
    Dim As LongInt ArgumentId = ContractNodes(NodeId).RightId
    Dim As Integer ArgumentDepth
    Do While ArgumentId > 0
        WorkLeft -= 1: ArgumentDepth += 1
        If WorkLeft < 0 OrElse _
           ArgumentDepth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
           ArgumentId > UBound(ContractNodes) OrElse _
           ContractNodes(ArgumentId).ClassId <> TAINT_ARGUMENT_NODE Then
            WorkLeft = -1
            Return 0
        End If
        If TaintValue(ContractNodes(ArgumentId).LeftId, Context, _
           WorkLeft, 1) Then Return -1
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return 0
End Function

Private Function TaintRangeAllocationSafe(ByVal State As UByte) As Integer
    If State = 0 Then Return 0
    Return ((State And (TAINT_RANGE_NEGATIVE Or TAINT_RANGE_LARGE)) = 0)
End Function

Private Function TaintRangeProductFactorSafe(ByVal State As UByte) As Integer
    If State = 0 Then Return 0
    Return ((State And (TAINT_RANGE_NEGATIVE Or TAINT_RANGE_BOUNDED Or _
        TAINT_RANGE_LARGE)) = 0)
End Function

'' Clang's tainted-allocation checker tests calloc's combined extent, not each
'' argument independently. This finite domain proves the product only when both
'' factors are no larger than floor(sqrt(the largest safe allocation)), or when
'' an exact zero or one makes the multiplication independently decidable.
Private Function TaintConstantOne(ByVal NodeId As LongInt) As Integer
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    Return (MemorySizeInteger(NodeId, Magnitude, NegativeValue) AndAlso _
        NegativeValue = 0 AndAlso Magnitude = 1)
End Function

Private Function TaintAllocationProductSafe(ByVal FirstValue As LongInt, _
    ByVal SecondValue As LongInt, ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As UByte FirstZero = TaintValueZeroState(FirstValue, Context, WorkLeft)
    Dim As UByte SecondZero = TaintValueZeroState(SecondValue, Context, WorkLeft)
    If WorkLeft < 0 Then Return 0
    If FirstZero = TAINT_ZERO_ZERO OrElse SecondZero = TAINT_ZERO_ZERO Then Return -1
    Dim As UByte FirstRange = TaintValueRangeState(FirstValue, Context, WorkLeft)
    Dim As UByte SecondRange = TaintValueRangeState(SecondValue, Context, WorkLeft)
    If WorkLeft < 0 Then Return 0
    If TaintRangeProductFactorSafe(FirstRange) AndAlso _
       TaintRangeProductFactorSafe(SecondRange) Then Return -1
    If TaintConstantOne(FirstValue) AndAlso _
       TaintRangeAllocationSafe(SecondRange) Then Return -1
    If TaintConstantOne(SecondValue) AndAlso _
       TaintRangeAllocationSafe(FirstRange) Then Return -1
    Return 0
End Function

Private Sub TaintAssignAbstractValue(ByVal TargetSymbol As LongInt, _
    ByVal ValueId As LongInt, ByVal ConditionalWrite As Integer, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt)
    If TargetSymbol < 1 OrElse TargetSymbol > UBound(Context.SymbolSlots) OrElse _
       Context.SymbolSlots(TargetSymbol) = 0 Then Exit Sub
    Dim As Integer IsTainted = TaintValue(ValueId, Context, WorkLeft)
    Dim As UByte ZeroState = TaintValueZeroState(ValueId, Context, WorkLeft)
    Dim As UByte RangeState = TaintValueRangeState(ValueId, Context, WorkLeft)
    If ConditionalWrite Then
        If IsTainted Then TaintSetStateBit TargetSymbol, Context.StateTaint(), _
            Context, -1
        ZeroState Or= TaintGetZeroState(TargetSymbol, Context)
        RangeState Or= TaintGetRangeState(TargetSymbol, Context)
    Else
        TaintSetStateBit TargetSymbol, Context.StateTaint(), Context, IsTainted
    End If
    TaintSetZeroState TargetSymbol, ZeroState, Context
    TaintSetRangeState TargetSymbol, RangeState, Context
End Sub

Private Sub TaintMarkExternalValue(ByVal TargetSymbol As LongInt, _
    ByRef Context As TaintContext)
    If TargetSymbol < 1 OrElse TargetSymbol > UBound(Context.SymbolSlots) OrElse _
       Context.SymbolSlots(TargetSymbol) = 0 Then Exit Sub
    TaintSetStateBit TargetSymbol, Context.StateTaint(), Context, -1
    TaintSetZeroState TargetSymbol, TAINT_ZERO_UNKNOWN, Context
    TaintSetRangeState TargetSymbol, TAINT_RANGE_UNKNOWN, Context
End Sub

Private Sub TaintApplyCall(ByVal NodeId As LongInt, ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal ConditionalWrite As Integer)
    Dim As UInteger KindValue = Context.CallKinds(NodeId)
    If (KindValue And TAINT_CALL_GENERIC_SINK) AndAlso Publish Then
        Dim As Integer UnsafeArgument
        If (KindValue And TAINT_CALL_GENERIC_ARGUMENTS) Then
            UnsafeArgument = TaintCallArgumentsTainted(NodeId, Context, WorkLeft)
        Else
            UnsafeArgument = TaintValue(Context.CallValueA(NodeId), Context, _
                WorkLeft)
            If UnsafeArgument = 0 AndAlso Context.CallValueB(NodeId) > 0 Then _
                UnsafeArgument = TaintValue(Context.CallValueB(NodeId), Context, _
                    WorkLeft)
        End If
        If UnsafeArgument Then Context.GenericFindings(NodeId) = 1
    End If
    If (KindValue And TAINT_CALL_ALLOC_SINK) AndAlso Publish Then
        Dim As Integer UnsafeExtent, FirstTainted, SecondTainted
        FirstTainted = TaintValue(Context.CallValueA(NodeId), Context, WorkLeft)
        If Context.CallValueB(NodeId) > 0 Then _
            SecondTainted = TaintValue(Context.CallValueB(NodeId), Context, WorkLeft)
        If FirstTainted OrElse SecondTainted Then
            If Context.CallValueB(NodeId) > 0 Then
                If TaintAllocationProductSafe(Context.CallValueA(NodeId), _
                   Context.CallValueB(NodeId), Context, WorkLeft) = 0 Then _
                    UnsafeExtent = -1
            Else
                Dim As UByte AllocationRange = TaintValueRangeState( _
                    Context.CallValueA(NodeId), Context, WorkLeft)
                If TraceEnabled() Then _
                    TraceLog "taint allocation node=" + LTrim(Str(NodeId)) + _
                        " value=" + LTrim(Str(Context.CallValueA(NodeId))) + _
                        " tainted=" + LTrim(Str(FirstTainted)) + _
                        " range=&h" + Hex(AllocationRange)
                If TaintRangeAllocationSafe(AllocationRange) = 0 Then _
                    UnsafeExtent = -1
            End If
        End If
        If UnsafeExtent Then Context.AllocationFindings(NodeId) = 1
    End If
    If (KindValue And TAINT_CALL_SOURCE_OUTPUT) Then _
        TaintMarkExternalValue Context.CallTargetA(NodeId), Context
    If (KindValue And TAINT_CALL_STRING_ASSIGN) Then
        TaintAssignAbstractValue Context.CallTargetA(NodeId), _
            Context.CallValueA(NodeId), ConditionalWrite, Context, WorkLeft
    ElseIf (KindValue And TAINT_CALL_STRING_APPEND) Then
        Dim As LongInt TargetSymbol = Context.CallTargetA(NodeId)
        If TargetSymbol > 0 AndAlso TargetSymbol <= UBound(Context.SymbolSlots) AndAlso _
           Context.SymbolSlots(TargetSymbol) > 0 Then
            If TaintValue(Context.CallValueA(NodeId), Context, WorkLeft) Then _
                TaintSetStateBit TargetSymbol, Context.StateTaint(), Context, -1
        End If
    ElseIf (KindValue And TAINT_CALL_STRING_CLEAR) Then
        If ConditionalWrite = 0 Then
            TaintSetStateBit Context.CallTargetA(NodeId), Context.StateTaint(), _
                Context, 0
        End If
    ElseIf (KindValue And TAINT_CALL_STRING_SWAP) Then
        Dim As LongInt LeftSymbol = Context.CallTargetA(NodeId)
        Dim As LongInt RightSymbol = Context.CallTargetB(NodeId)
        Dim As Integer LeftTaint = TaintStateBit(LeftSymbol, _
            Context.StateTaint(), Context)
        Dim As Integer RightTaint = TaintStateBit(RightSymbol, _
            Context.StateTaint(), Context)
        If ConditionalWrite Then
            If RightTaint Then TaintSetStateBit LeftSymbol, _
                Context.StateTaint(), Context, -1
            If LeftTaint Then TaintSetStateBit RightSymbol, _
                Context.StateTaint(), Context, -1
        Else
            TaintSetStateBit LeftSymbol, Context.StateTaint(), Context, RightTaint
            TaintSetStateBit RightSymbol, Context.StateTaint(), Context, LeftTaint
        End If
    End If
End Sub

Private Sub TaintApplyNode(ByVal NodeId As LongInt, ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal ConditionalWrite As Integer)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1
        Exit Sub
    End If
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            TaintApplyCall NodeId, Context, WorkLeft, Publish, ConditionalWrite
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt TargetSymbol = TaintDirectSymbol(.LeftId, WorkLeft)
            If TargetSymbol > 0 Then TaintAssignAbstractValue TargetSymbol, _
                .RightId, ConditionalWrite, Context, WorkLeft
        End If
        If Publish AndAlso Context.DivisorExpressions(NodeId) > 0 Then
            Dim As LongInt DivisorValue = Context.DivisorValues(NodeId)
            Dim As Integer DivisorTainted = TaintValue(DivisorValue, Context, _
                WorkLeft)
            Dim As UByte DivisorZero = TAINT_ZERO_UNKNOWN
            If DivisorTainted Then _
                DivisorZero = TaintValueZeroState(DivisorValue, Context, WorkLeft)
            If TraceEnabled() Then _
                TraceLog "taint divisor node=" + LTrim(Str(NodeId)) + _
                    " value=" + LTrim(Str(DivisorValue)) + _
                    " tainted=" + LTrim(Str(DivisorTainted)) + _
                    " zero=&h" + Hex(DivisorZero)
            If DivisorTainted AndAlso DivisorZero <> TAINT_ZERO_NONZERO Then _
                Context.DivisionFindings(NodeId) = 1
        End If
    End With
End Sub

Private Sub TaintEvaluate(ByVal NodeId As LongInt, ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal ConditionalWrite As Integer = 0, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1
        Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As String ConditionText = Schema27Value(EdgeRow, 4)
        Dim As Integer ChildConditional = ConditionalWrite
        If ConditionText = "true" OrElse ConditionText = "false" Then _
            ChildConditional = -1
        TaintEvaluate Schema27Number(EdgeRow, 2), Context, WorkLeft, _
            Publish, ChildConditional, Depth + 1
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    TaintApplyNode NodeId, Context, WorkLeft, Publish, ConditionalWrite
End Sub

'' -------------------------------------------------------------------------
'' Branch restrictions for divisor and allocation safety
'' -------------------------------------------------------------------------

Private Sub TaintRestrictEdge(ByVal SymbolId As LongInt, _
    ByVal ZeroMask As UByte, ByVal RangeMask As UByte, _
    ByRef Context As TaintContext)
    If SymbolId < 1 OrElse SymbolId > UBound(Context.SymbolSlots) OrElse _
       Context.SymbolSlots(SymbolId) = 0 Then Exit Sub
    If (ZeroMask And TAINT_ZERO_ZERO) = 0 Then _
        TaintSetStateBit SymbolId, Context.EdgeZero(), Context, 0
    If (ZeroMask And TAINT_ZERO_NONZERO) = 0 Then _
        TaintSetStateBit SymbolId, Context.EdgeNonzero(), Context, 0
    If (RangeMask And TAINT_RANGE_NEGATIVE) = 0 Then _
        TaintSetStateBit SymbolId, Context.EdgeNegative(), Context, 0
    If (RangeMask And TAINT_RANGE_SMALL) = 0 Then _
        TaintSetStateBit SymbolId, Context.EdgeSmall(), Context, 0
    If (RangeMask And TAINT_RANGE_BOUNDED) = 0 Then _
        TaintSetStateBit SymbolId, Context.EdgeBounded(), Context, 0
    If (RangeMask And TAINT_RANGE_LARGE) = 0 Then _
        TaintSetStateBit SymbolId, Context.EdgeLarge(), Context, 0
End Sub

Private Function TaintReverseComparison(ByRef OperatorText As String) As String
    Select Case OperatorText
    Case "less-than": Return "greater-than"
    Case "less-or-equal": Return "greater-or-equal"
    Case "greater-than": Return "less-than"
    Case "greater-or-equal": Return "less-or-equal"
    End Select
    Return OperatorText
End Function

Private Function TaintNegateComparison(ByRef OperatorText As String) As String
    Select Case OperatorText
    Case "equal": Return "not-equal"
    Case "not-equal": Return "equal"
    Case "less-than": Return "greater-or-equal"
    Case "less-or-equal": Return "greater-than"
    Case "greater-than": Return "less-or-equal"
    Case "greater-or-equal": Return "less-than"
    End Select
    Return ""
End Function

Private Sub TaintRestrictComparison(ByVal SymbolId As LongInt, _
    ByRef OperatorText As String, ByVal Magnitude As ULongInt, _
    ByVal NegativeValue As Integer, ByRef Context As TaintContext)
    Dim As UByte ZeroMask = TAINT_ZERO_UNKNOWN
    Dim As UByte RangeMask = TAINT_RANGE_UNKNOWN
    Dim As UByte NonnegativeMask = TAINT_RANGE_ALLOCATION_SAFE Or _
        TAINT_RANGE_LARGE
    Select Case OperatorText
    Case "equal"
        If Magnitude = 0 AndAlso NegativeValue = 0 Then
            ZeroMask = TAINT_ZERO_ZERO
        Else
            ZeroMask = TAINT_ZERO_NONZERO
        End If
        If NegativeValue Then
            RangeMask = TAINT_RANGE_NEGATIVE
        ElseIf Magnitude <= Context.AllocationFactorMax Then
            RangeMask = TAINT_RANGE_SMALL
        ElseIf Magnitude <= Context.AllocationMax Then
            RangeMask = TAINT_RANGE_BOUNDED
        Else
            RangeMask = TAINT_RANGE_LARGE
        End If
    Case "not-equal"
        If Magnitude = 0 AndAlso NegativeValue = 0 Then _
            ZeroMask = TAINT_ZERO_NONZERO
    Case "greater-or-equal"
        If NegativeValue = 0 AndAlso Magnitude = 0 Then
            RangeMask = NonnegativeMask
        ElseIf NegativeValue = 0 AndAlso _
               Magnitude <= Context.AllocationFactorMax Then
            RangeMask = NonnegativeMask: ZeroMask = TAINT_ZERO_NONZERO
        ElseIf NegativeValue = 0 AndAlso _
               Magnitude <= Context.AllocationMax Then
            RangeMask = TAINT_RANGE_BOUNDED Or TAINT_RANGE_LARGE
            ZeroMask = TAINT_ZERO_NONZERO
        ElseIf NegativeValue = 0 AndAlso Magnitude > Context.AllocationMax Then
            RangeMask = TAINT_RANGE_LARGE: ZeroMask = TAINT_ZERO_NONZERO
        End If
    Case "greater-than"
        If NegativeValue AndAlso Magnitude = 1 Then
            RangeMask = NonnegativeMask
        ElseIf NegativeValue = 0 AndAlso _
               Magnitude < Context.AllocationFactorMax Then
            RangeMask = NonnegativeMask: ZeroMask = TAINT_ZERO_NONZERO
        ElseIf NegativeValue = 0 AndAlso _
               Magnitude < Context.AllocationMax Then
            RangeMask = TAINT_RANGE_BOUNDED Or TAINT_RANGE_LARGE
            ZeroMask = TAINT_ZERO_NONZERO
        ElseIf NegativeValue = 0 Then
            RangeMask = TAINT_RANGE_LARGE: ZeroMask = TAINT_ZERO_NONZERO
        End If
    Case "less-or-equal"
        If NegativeValue Then
            RangeMask = TAINT_RANGE_NEGATIVE: ZeroMask = TAINT_ZERO_NONZERO
        ElseIf Magnitude <= Context.AllocationFactorMax Then
            RangeMask = TAINT_RANGE_NEGATIVE Or TAINT_RANGE_SMALL
        ElseIf Magnitude <= Context.AllocationMax Then
            RangeMask = TAINT_RANGE_NEGATIVE Or TAINT_RANGE_SMALL Or _
                TAINT_RANGE_BOUNDED
        End If
    Case "less-than"
        If NegativeValue = 0 AndAlso Magnitude = 0 Then
            RangeMask = TAINT_RANGE_NEGATIVE: ZeroMask = TAINT_ZERO_NONZERO
        ElseIf NegativeValue Then
            RangeMask = TAINT_RANGE_NEGATIVE: ZeroMask = TAINT_ZERO_NONZERO
        ElseIf Magnitude <= Context.AllocationFactorMax + 1ull Then
            RangeMask = TAINT_RANGE_NEGATIVE Or TAINT_RANGE_SMALL
        ElseIf NegativeValue = 0 AndAlso Magnitude <= Context.AllocationMax + 1ull Then
            RangeMask = TAINT_RANGE_NEGATIVE Or TAINT_RANGE_SMALL Or _
                TAINT_RANGE_BOUNDED
        End If
    End Select
    TaintRestrictEdge SymbolId, ZeroMask, RangeMask, Context
End Sub

Private Sub TaintRefineAstTruth(ByVal NodeId As LongInt, ByVal TruthValue As Integer, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            TaintRefineAstTruth .LeftId, TruthValue, Context, WorkLeft
            Exit Sub
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Dim As LongInt SymbolId = TaintValueSymbol(NodeId, WorkLeft)
            If TruthValue Then
                TaintRestrictEdge SymbolId, TAINT_ZERO_NONZERO, _
                    TAINT_RANGE_UNKNOWN, Context
            Else
                TaintRestrictEdge SymbolId, TAINT_ZERO_ZERO, _
                    TAINT_RANGE_SMALL, Context
            End If
            Exit Sub
        End If
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Exit Sub
        Dim As String OperatorText = .OperatorText
        If TruthValue = 0 Then OperatorText = TaintNegateComparison(OperatorText)
        If Len(OperatorText) = 0 Then Exit Sub
        Dim As LongInt SymbolId = TaintValueSymbol(.LeftId, WorkLeft)
        Dim As LongInt ConstantId = .RightId
        If SymbolId = 0 Then
            SymbolId = TaintValueSymbol(.RightId, WorkLeft)
            ConstantId = .LeftId
            OperatorText = TaintReverseComparison(OperatorText)
        End If
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If SymbolId > 0 AndAlso MemorySizeInteger(ConstantId, Magnitude, _
           NegativeValue) Then TaintRestrictComparison SymbolId, OperatorText, _
            Magnitude, NegativeValue, Context
    End With
End Sub

'' The selected AST lowers AndAlso through an IIF temporary. When the final
'' branch compares that temporary with zero, the IIF's original expression is
'' the stable way to recover the written conjunction. Only implications that
'' hold for every alternative are applied: both sides of a true AND and both
'' sides of a false OR. The opposite cases deliberately retain unknown state.
Private Sub TaintRefineExpression(ByVal ExpressionId As LongInt, _
    ByVal TruthValue As Integer, ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Exit Sub
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(ExpressionId, Fact) = 0 Then Exit Sub
    Dim As SemanticExpressionFact Ungrouped
    If SemanticExpressionUngroup(Fact, Ungrouped, WorkLeft) Then Fact = Ungrouped
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) = 0 OrElse _
       Operation.HasSelectedOperands = 0 Then
        Dim As LongInt SymbolId = SemanticSourceNameSymbol(Fact.SymbolId)
        If SymbolId > 0 AndAlso SymbolId <= UBound(Context.SymbolSlots) AndAlso _
           Context.SymbolSlots(SymbolId) > 0 Then
            If TruthValue Then
                TaintRestrictEdge SymbolId, TAINT_ZERO_NONZERO, _
                    TAINT_RANGE_UNKNOWN, Context
            Else
                TaintRestrictEdge SymbolId, TAINT_ZERO_ZERO, _
                    TAINT_RANGE_SMALL, Context
            End If
        End If
        Exit Sub
    End If
    If Operation.OperatorText = "logical-and" AndAlso TruthValue Then
        TaintRefineExpression Operation.OriginalLeft.Identity, -1, Context, _
            WorkLeft, Depth + 1
        TaintRefineExpression Operation.OriginalRight.Identity, -1, Context, _
            WorkLeft, Depth + 1
        Exit Sub
    End If
    If Operation.OperatorText = "logical-or" AndAlso TruthValue = 0 Then
        TaintRefineExpression Operation.OriginalLeft.Identity, 0, Context, _
            WorkLeft, Depth + 1
        TaintRefineExpression Operation.OriginalRight.Identity, 0, Context, _
            WorkLeft, Depth + 1
        Exit Sub
    End If
    Dim As String OperatorText = Operation.OperatorText
    If TruthValue = 0 Then OperatorText = TaintNegateComparison(OperatorText)
    If Len(OperatorText) = 0 Then Exit Sub
    Dim As SemanticExpressionFact VariableFact = Operation.OriginalLeft
    Dim As SemanticExpressionFact ConstantFact = Operation.OriginalRight
    Dim As LongInt SymbolId = SemanticSourceNameSymbol(VariableFact.SymbolId)
    If SymbolId = 0 OrElse SymbolId > UBound(Context.SymbolSlots) OrElse _
       Context.SymbolSlots(SymbolId) = 0 Then
        VariableFact = Operation.OriginalRight
        ConstantFact = Operation.OriginalLeft
        SymbolId = SemanticSourceNameSymbol(VariableFact.SymbolId)
        OperatorText = TaintReverseComparison(OperatorText)
    End If
    If SymbolId < 1 OrElse SymbolId > UBound(Context.SymbolSlots) OrElse _
       Context.SymbolSlots(SymbolId) = 0 Then Exit Sub
    Dim As SemanticNumericLiteral Literal
    If SemanticExpressionFindLiteral(ConstantFact, Literal, WorkLeft) = 0 OrElse _
       Literal.TextComplete = 0 Then Exit Sub
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If ConversionIntegerMagnitude(Literal.CanonicalText, Magnitude, _
       NegativeValue) = 0 Then Exit Sub
    TaintRestrictComparison SymbolId, OperatorText, Magnitude, NegativeValue, Context
End Sub

Private Function TaintIifSourceExpression(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt RowIndex = Schema27First("H"), Found
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Number(RowIndex, 2) = NodeId AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(ExpressionId, Fact) Then
                Dim As SemanticExpressionOperation Operation
                If SemanticExpressionGetOperation(Fact, Operation) AndAlso _
                   (Operation.OperatorText = "logical-and" OrElse _
                    Operation.OperatorText = "logical-or") Then
                    If Found > 0 AndAlso Found <> ExpressionId Then Return 0
                    Found = ExpressionId
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return Found
End Function

Private Sub TaintRefineBranch(ByVal NodeId As LongInt, ByVal TruthValue As Integer, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           (.OperatorText = "equal" OrElse .OperatorText = "not-equal") Then
            Dim As LongInt IifId, ConstantId
            If .LeftId > 0 AndAlso .LeftId <= UBound(ContractNodes) AndAlso _
               ContractNodes(.LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
                IifId = .LeftId: ConstantId = .RightId
            ElseIf .RightId > 0 AndAlso .RightId <= UBound(ContractNodes) AndAlso _
                   ContractNodes(.RightId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
                IifId = .RightId: ConstantId = .LeftId
            End If
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If IifId > 0 AndAlso MemorySizeInteger(ConstantId, Magnitude, _
               NegativeValue) AndAlso Magnitude = 0 Then
                Dim As LongInt ExpressionId = TaintIifSourceExpression(IifId, _
                    WorkLeft)
                If ExpressionId > 0 Then
                    Dim As Integer SourceTruth = TruthValue
                    If .OperatorText = "equal" Then SourceTruth = Not TruthValue
                    TaintRefineExpression ExpressionId, SourceTruth, Context, WorkLeft
                    Exit Sub
                End If
            End If
        End If
    End With
    TaintRefineAstTruth NodeId, TruthValue, Context, WorkLeft
End Sub

'' -------------------------------------------------------------------------
'' Bounded model indexing and escape checks
'' -------------------------------------------------------------------------

Private Function TaintPhaseRow(ByVal NodeId As LongInt) As LongInt
    Return MemorySemanticPhase(NodeId)
End Function

Private Function TaintPhaseEligible(ByVal PhaseRow As LongInt) As Integer
    If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then Return 0
    ' FBC retains a validated observed CFG for unused private routines even
    ' though it does not select those bodies for code generation. Security
    ' review must include that dormant source. Other flow consumers use the
    ' emitted flag to prove runtime reachability; this pass instead starts at
    ' each accepted procedure entry and treats every feasible path as live.
    Return (Schema27Value(PhaseRow, 3) = "pre-load" AndAlso _
        Schema27Number(PhaseRow, 2) > 0)
End Function

Private Sub TaintIndexEvaluation(ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt)
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(Context.Heads) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then
            WorkLeft = -1
            Exit Sub
        End If
        If Context.Heads(ParentId) = 0 Then
            Context.Heads(ParentId) = RowIndex
        Else
            Context.NextEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Private Sub TaintIndexSymbols(ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt)
    ReDim Context.CandidateSymbols(0 To UBound(ContractSymbols))
    ReDim Context.EscapedSymbols(0 To UBound(ContractSymbols))
    ReDim Context.FirstProcedureSymbol(0 To UBound(ContractSymbols))
    ReDim Context.NextProcedureSymbol(0 To UBound(ContractSymbols))
    ReDim Context.SymbolSlots(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If TaintCandidateSymbol(SymbolId) = 0 Then Continue For
        Dim As LongInt ProcedureId = ContractSymbols(SymbolId).OwnerId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Continue For
        Context.CandidateSymbols(SymbolId) = 1
        Context.NextProcedureSymbol(SymbolId) = _
            Context.FirstProcedureSymbol(ProcedureId)
        Context.FirstProcedureSymbol(ProcedureId) = SymbolId
    Next SymbolId
End Sub

Private Sub TaintIndexCalls(ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    ReDim Context.CallSlots(0 To UBound(ContractNodes))
    ReDim Context.CallKinds(0 To UBound(ContractNodes))
    ReDim Context.CallValueA(0 To UBound(ContractNodes))
    ReDim Context.CallValueB(0 To UBound(ContractNodes))
    ReDim Context.CallTargetA(0 To UBound(ContractNodes))
    ReDim Context.CallTargetB(0 To UBound(ContractNodes))
    ReDim Context.GenericFindings(0 To UBound(ContractNodes))
    ReDim Context.AllocationFindings(0 To UBound(ContractNodes))
    ReDim Context.DivisionFindings(0 To UBound(ContractNodes))
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt NodeId = Schema27Number( _
            Context.Calls.Nodes(CallSlot).RowIndex, 1)
        If NodeId > 0 AndAlso NodeId <= UBound(Context.CallSlots) Then _
            Context.CallSlots(NodeId) = CallSlot
    Next CallSlot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        If ContractNodes(NodeId).CallKind = "runtime" Then
            TaintClassifyRuntimeCall NodeId, Context, WorkLeft
        Else
            TaintClassifyExternalCall NodeId, Context, WorkLeft, FailureText
        End If
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt PhaseRow = TaintPhaseRow(NodeId)
        If TaintPhaseEligible(PhaseRow) = 0 Then Continue For
        Dim As UInteger KindValue = Context.CallKinds(NodeId)
        If (KindValue And (TAINT_CALL_SOURCE_RETURN Or TAINT_CALL_SOURCE_OUTPUT Or _
           TAINT_CALL_GENERIC_SINK Or TAINT_CALL_ALLOC_SINK Or _
           TAINT_CALL_PROPAGATE Or TAINT_CALL_RESULT_SMALL Or _
           TAINT_CALL_RESULT_UINT32 Or TAINT_CALL_PROPAGATE_VARARGS)) <> 0 AndAlso _
           TraceEnabled() Then _
            TraceLog "taint call node=" + LTrim(Str(NodeId)) + _
                " phase=" + LTrim(Str(PhaseRow)) + " alias=" + _
                TaintRuntimeAlias(NodeId) + " kinds=&h" + Hex(KindValue) + _
                " value-a=" + LTrim(Str(Context.CallValueA(NodeId))) + _
                " value-b=" + LTrim(Str(Context.CallValueB(NodeId)))
        If (KindValue And TAINT_CALL_SOURCE_RETURN) OrElse _
           ((KindValue And TAINT_CALL_SOURCE_OUTPUT) AndAlso _
            Context.CallTargetA(NodeId) > 0) Then Context.PhaseSources(PhaseRow) = 1
        If (KindValue And (TAINT_CALL_GENERIC_SINK Or _
           TAINT_CALL_ALLOC_SINK)) Then Context.PhaseSinks(PhaseRow) = 1
    Next NodeId
End Sub

Private Sub TaintIndexDivisors(ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt, ByRef FailureReason As String)
    ReDim Context.DivisorExpressions(0 To UBound(ContractNodes))
    ReDim Context.DivisorValues(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
                Dim As String OperatorText
                Dim As LongInt DivisorId
                If ContractNodes(NodeId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_BOP Then
                    OperatorText = ContractNodes(NodeId).OperatorText
                    If OperatorText = "integer-divide" OrElse _
                       OperatorText = "modulo" Then _
                        DivisorId = ContractNodes(NodeId).RightId
                ElseIf ContractNodes(NodeId).ClassId = _
                       FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                    Dim As String AliasText = TaintRuntimeAlias(NodeId)
                    OperatorText = TaintRuntimeDivisorOperator(AliasText)
                    If Len(OperatorText) > 0 Then _
                        DivisorId = MemorySizeArgument(NodeId, 1, WorkLeft)
                End If
                If WorkLeft < 0 Then Exit Sub
                If DivisorId > 0 Then
                    Dim As LongInt ExpressionRow = Schema27Find("E", _
                        LTrim(Str(ExpressionId)))
                    Dim As LongInt OperandRow
                    Dim As Integer ExpressionMatches
                    If ContractNodes(NodeId).ClassId = _
                       FBLINT_SEMANTIC_NODE_CLASS_BOP Then
                        ExpressionMatches = (ExpressionRow > 0 AndAlso _
                            Schema27Value(ExpressionRow, 11) = "builtin" AndAlso _
                            Schema27Value(ExpressionRow, 10) = OperatorText)
                    ElseIf ExpressionRow > 0 Then
                        '' The 32-bit helper replaces the BOP in the selected
                        '' tree. Its expression keeps the compiler's original
                        '' operator location even though E now describes a call.
                        ExpressionMatches = (Schema27Find("LOC", "expression", _
                            LTrim(Str(ExpressionId)), "operator") > 0)
                    End If
                    If ExpressionMatches Then
                        '' Groups and normalized expressions can share this
                        '' native divisor node. Only the parsed binary input
                        '' identifies the written operation. Certified complete
                        '' statements can also exclude generated E facts which
                        '' have no parsed operands; older models retain their
                        '' existing relationship checks.
                        OperandRow = Schema27Find("EX", _
                            LTrim(Str(ExpressionId)))
                        If OperandRow > 0 Then
                            ExpressionMatches = (Schema27Value(OperandRow, 2) = "binary" AndAlso _
                                Schema27Value(OperandRow, 3) = OperatorText)
                        Else
                            Dim As LongInt OwnerRow = Schema27Find("OWN", "expression", _
                                LTrim(Str(ExpressionId)))
                            Dim As LongInt StatementRow = Schema27Find("ST", _
                                Schema27Value(OwnerRow, 3))
                            If Schema27ParsedExpressionInputs(StatementRow) Then ExpressionMatches = 0
                        End If
                    End If
                    If ExpressionMatches Then
                        If Context.DivisorExpressions(NodeId) > 0 AndAlso _
                           Context.DivisorExpressions(NodeId) <> ExpressionRow Then
                            Dim As LongInt PreviousExpressionId = _
                                Schema27Number(Context.DivisorExpressions(NodeId), 1)
                            Dim As LongInt PreviousOperandRow = _
                                Schema27Find("EX", LTrim(Str(PreviousExpressionId)))
                            If OperandRow = 0 AndAlso PreviousOperandRow > 0 Then
                                ' Retain the parsed binary fact when a generated
                                ' wrapper also maps to this native divisor node.
                                ExpressionMatches = 0
                            ElseIf OperandRow = 0 OrElse PreviousOperandRow > 0 Then
                                FailureReason = "taint divisor expression relationship is ambiguous (node=" + _
                                    LTrim(Str(NodeId)) + ", previous-expression=" + _
                                    LTrim(Str(PreviousExpressionId)) + _
                                    ", current-expression=" + LTrim(Str(ExpressionId)) + ")"
                                WorkLeft = -1
                                Exit Sub
                            End If
                        End If
                        If ExpressionMatches Then
                            Context.DivisorExpressions(NodeId) = ExpressionRow
                            Context.DivisorValues(NodeId) = DivisorId
                            Dim As LongInt PhaseRow = TaintPhaseRow(NodeId)
                            If TaintPhaseEligible(PhaseRow) Then _
                                Context.PhaseSinks(PhaseRow) = 1
                        End If
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Private Function TaintAddressCall(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
        Return 0
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    Dim As Integer Depth, SawArgument
    Do While Depth <= MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ParentId < 1 OrElse _
           ParentId > UBound(ContractNodes) Then Return 0
        Select Case ContractNodes(ParentId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            ParentId = ContractNodes(ParentId).ParentId
        Case TAINT_ARGUMENT_NODE
            ' Runtime calls serialize their complete argument list as a
            ' right-linked ARG chain. An expression may therefore have several
            ' ARG ancestors before reaching the owning call.
            SawArgument = -1
            ParentId = ContractNodes(ParentId).ParentId
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            If SawArgument Then Return ParentId
            Return 0
        Case Else
            Return 0
        End Select
        Depth += 1
    Loop
    WorkLeft = -1
    Return 0
End Function

Private Sub TaintIndexEscapes(ByRef Context As TaintContext, _
    ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
            Continue For
        Dim As LongInt SymbolId = TaintDirectSymbol(NodeId, WorkLeft)
        If SymbolId < 1 OrElse Context.CandidateSymbols(SymbolId) = 0 Then Continue For
        If DivideZeroAddressWrite(NodeId, WorkLeft) > 0 Then Continue For
        Dim As LongInt CallId = TaintAddressCall(NodeId, WorkLeft)
        ' FBC lowers a source BYREF argument to a pointer-valued BYVAL ABI
        ' argument, so the call-node passing mode cannot prove that the pointee
        ' is preserved. Only a modeled call contract can retain local state.
        If CallId > 0 AndAlso Context.CallKinds(CallId) <> 0 Then Continue For
        Dim As LongInt PhaseRow = TaintPhaseRow(NodeId)
        Context.EscapedSymbols(SymbolId) = 1
        If PhaseRow > 0 Then
            Context.UnsafePhases(PhaseRow) = 1
            If TraceEnabled() Then _
                TraceLog "taint phase=" + LTrim(Str(PhaseRow)) + _
                    " refused escaped symbol=" + LTrim(Str(SymbolId)) + _
                    " address-node=" + LTrim(Str(NodeId))
        End If
    Next NodeId
End Sub

Private Function TaintIndex(ByRef Context As TaintContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText, FailureReason, FailureStage = "block indexing"
    Dim As UByte NoReturnProcedures()
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, _
       FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: taint " + FailureText + " for " + RootPath
        Return 0
    End If
    WorkLeft = TAINT_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    If WorkLeft < 1 Then
        RecordAnalysisFailure "fb-linter: taint control-flow budget exceeded for " + RootPath
        Return 0
    End If
    FailureStage = "conditional block refinement"
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    If WorkLeft < 0 Then GoTo TaintIndexFailed
    FailureStage = "noreturn reachability"
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: taint reachability is incomplete for " + RootPath
        Return 0
    End If
    ReDim Context.PhaseSources(0 To Schema27RowCount)
    ReDim Context.PhaseSinks(0 To Schema27RowCount)
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.BlockOrdinals(0 To BlockCount)
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then
            WorkLeft = -1
            Exit For
        End If
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
        ' CollectCompilerReachability marks every observed-only body unknown
        ' because it cannot prove whole-program runtime reachability. That is
        ' not a missing intraprocedural CFG. Concrete opaque nodes and edge
        ' kinds below remain hard refusals for both emitted and dormant bodies.
        If (Schema27Number(PhaseRow, 4) = 1 AndAlso _
            Context.UnknownPhases(PhaseRow)) OrElse _
           Context.Blocks(Slot).HasOpaqueFlow OrElse _
           Context.Blocks(Slot).HasEmbeddedAssembly Then _
            Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    If WorkLeft < 0 Then GoTo TaintIndexFailed
    FailureStage = "evaluation indexing"
    TaintIndexEvaluation Context, WorkLeft
    If WorkLeft < 0 Then GoTo TaintIndexFailed
    FailureStage = "symbol indexing"
    TaintIndexSymbols Context, WorkLeft
    If WorkLeft < 0 Then GoTo TaintIndexFailed
    FailureStage = "call indexing"
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: taint " + FailureText + " for " + RootPath
        Return 0
    End If
    FailureStage = "call classification"
    TaintIndexCalls Context, WorkLeft, FailureText
    If WorkLeft < 0 Then GoTo TaintIndexFailed
    FailureStage = "divisor indexing"
    TaintIndexDivisors Context, WorkLeft, FailureReason
    If WorkLeft < 0 Then GoTo TaintIndexFailed
    FailureStage = "escape indexing"
    TaintIndexEscapes Context, WorkLeft
    If WorkLeft < 0 Then GoTo TaintIndexFailed
    Return -1
TaintIndexFailed:
    If Len(FailureReason) Then
        RecordAnalysisFailure "fb-linter: " + FailureReason + " for " + RootPath
        Return 0
    End If
    RecordAnalysisFailure "fb-linter: taint " + FailureStage + _
        " budget or semantic relationship failed for " + RootPath
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Per-procedure fixed point
'' -------------------------------------------------------------------------

Private Function TaintAllocationMaximum(ByVal ModuleOrdinal As LongInt) As ULongInt
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    Select Case Schema27Number(TargetRow, 6)
    Case 4: Return (&hffffffffull \ 4ull) - 1ull
    Case 8: Return (&hffffffffffffffffull \ 4ull) - 1ull
    End Select
    Return 0
End Function

Private Function TaintAllocationFactorMaximum( _
    ByVal ModuleOrdinal As LongInt) As ULongInt
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    Select Case Schema27Number(TargetRow, 6)
    Case 4: Return 32767ull
    Case 8: Return 2147483647ull
    End Select
    Return 0
End Function

Private Function TaintPreparePhase(ByVal PhaseRow As LongInt, _
    ByRef Context As TaintContext, ByRef EntrySlot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    EntrySlot = 0: FailureText = ""
    Context.WordCount = 0: Context.PhaseBlockCount = 0
    Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
    If ProcedureId < 1 OrElse ProcedureId > UBound(Context.FirstProcedureSymbol) Then
        FailureText = "taint phase has no valid procedure"
        Return 0
    End If
    Dim As LongInt SymbolCount, SymbolId = Context.FirstProcedureSymbol(ProcedureId)
    Do While SymbolId > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Context.EscapedSymbols(SymbolId) = 0 Then
            SymbolCount += 1
            Context.SymbolSlots(SymbolId) = SymbolCount
        End If
        SymbolId = Context.NextProcedureSymbol(SymbolId)
    Loop
    If WorkLeft < 0 Then FailureText = "taint symbol budget exceeded": Return 0
    ReDim Context.SlotSymbols(0 To SymbolCount)
    SymbolId = Context.FirstProcedureSymbol(ProcedureId)
    Do While SymbolId > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "taint symbol budget exceeded": Return 0
        If Context.SymbolSlots(SymbolId) > 0 Then _
            Context.SlotSymbols(Context.SymbolSlots(SymbolId)) = SymbolId
        SymbolId = Context.NextProcedureSymbol(SymbolId)
    Loop
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "taint block budget exceeded": Return 0
        Context.PhaseBlockCount += 1
        Context.BlockOrdinals(Slot) = Context.PhaseBlockCount
        If Schema27Number(Context.Blocks(Slot).RowIndex, 3) = 0 Then
            If EntrySlot > 0 Then FailureText = "taint phase has duplicate entry blocks": Return 0
            EntrySlot = Slot
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    If Context.PhaseBlockCount < 1 OrElse EntrySlot < 1 Then
        FailureText = "taint phase has no entry block"
        Return 0
    End If
    Context.WordCount = (SymbolCount + TAINT_WORD_BITS - 1) \ TAINT_WORD_BITS
    ' A direct source-to-sink expression may have no source-owned locals. One
    ' empty word still lets the CFG run while all symbol lookups remain absent.
    If Context.WordCount = 0 Then Context.WordCount = 1
    If Context.WordCount < 1 OrElse _
       Context.PhaseBlockCount > TAINT_STATE_CELL_LIMIT \ Context.WordCount Then
        FailureText = "taint phase exceeds its state memory limit"
        Return 0
    End If
    Dim As LongInt CellCount = Context.PhaseBlockCount * Context.WordCount
    ReDim Context.IncomingTaint(0 To CellCount - 1)
    ReDim Context.IncomingZero(0 To CellCount - 1)
    ReDim Context.IncomingNonzero(0 To CellCount - 1)
    ReDim Context.IncomingNegative(0 To CellCount - 1)
    ReDim Context.IncomingSmall(0 To CellCount - 1)
    ReDim Context.IncomingBounded(0 To CellCount - 1)
    ReDim Context.IncomingLarge(0 To CellCount - 1)
    ReDim Context.StateTaint(0 To Context.WordCount - 1)
    ReDim Context.StateZero(0 To Context.WordCount - 1)
    ReDim Context.StateNonzero(0 To Context.WordCount - 1)
    ReDim Context.StateNegative(0 To Context.WordCount - 1)
    ReDim Context.StateSmall(0 To Context.WordCount - 1)
    ReDim Context.StateBounded(0 To Context.WordCount - 1)
    ReDim Context.StateLarge(0 To Context.WordCount - 1)
    ReDim Context.EdgeTaint(0 To Context.WordCount - 1)
    ReDim Context.EdgeZero(0 To Context.WordCount - 1)
    ReDim Context.EdgeNonzero(0 To Context.WordCount - 1)
    ReDim Context.EdgeNegative(0 To Context.WordCount - 1)
    ReDim Context.EdgeSmall(0 To Context.WordCount - 1)
    ReDim Context.EdgeBounded(0 To Context.WordCount - 1)
    ReDim Context.EdgeLarge(0 To Context.WordCount - 1)
    ReDim Context.Queued(0 To UBound(Context.Blocks))
    ReDim Context.Visited(0 To UBound(Context.Blocks))
    ReDim Context.Queue(0 To Context.PhaseBlockCount)
    Dim As LongInt ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
    Context.AllocationMax = TaintAllocationMaximum(ModuleOrdinal)
    Context.AllocationFactorMax = TaintAllocationFactorMaximum(ModuleOrdinal)
    If Context.AllocationMax = 0 OrElse Context.AllocationFactorMax = 0 Then
        FailureText = "taint phase has no supported target pointer width"
        Return 0
    End If
    Dim As LongInt EntryOrdinal = Context.BlockOrdinals(EntrySlot)
    Dim As LongInt EntryBase = (EntryOrdinal - 1) * Context.WordCount
    For WordSlot As LongInt = 0 To Context.WordCount - 1
        Dim As ULongInt MaskValue
        If SymbolCount > 0 Then MaskValue = &hffffffffffffffffull
        If SymbolCount > 0 AndAlso WordSlot = Context.WordCount - 1 Then _
            MaskValue = TaintLastMask(SymbolCount)
        Context.IncomingZero(EntryBase + WordSlot) = MaskValue
        Context.IncomingNonzero(EntryBase + WordSlot) = MaskValue
        Context.IncomingNegative(EntryBase + WordSlot) = MaskValue
        Context.IncomingSmall(EntryBase + WordSlot) = MaskValue
        Context.IncomingBounded(EntryBase + WordSlot) = MaskValue
        Context.IncomingLarge(EntryBase + WordSlot) = MaskValue
    Next WordSlot
    Return -1
End Function

Private Sub TaintFinishPhase(ByVal PhaseRow As LongInt, ByVal ProcedureId As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt)
    If ProcedureId < 1 OrElse ProcedureId > UBound(Context.FirstProcedureSymbol) Then Exit Sub
    Dim As LongInt SymbolId = Context.FirstProcedureSymbol(ProcedureId)
    Do While SymbolId > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.SymbolSlots(SymbolId) = 0
        SymbolId = Context.NextProcedureSymbol(SymbolId)
    Loop
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then Exit Sub
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.BlockOrdinals(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

Private Sub TaintLoadBlockState(ByVal Slot As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt)
    Dim As LongInt Ordinal = Context.BlockOrdinals(Slot)
    If Ordinal < 1 OrElse Ordinal > Context.PhaseBlockCount Then
        WorkLeft = -1
        Exit Sub
    End If
    Dim As LongInt StateBase = (Ordinal - 1) * Context.WordCount
    For WordSlot As LongInt = 0 To Context.WordCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.StateTaint(WordSlot) = Context.IncomingTaint(StateBase + WordSlot)
        Context.StateZero(WordSlot) = Context.IncomingZero(StateBase + WordSlot)
        Context.StateNonzero(WordSlot) = Context.IncomingNonzero(StateBase + WordSlot)
        Context.StateNegative(WordSlot) = Context.IncomingNegative(StateBase + WordSlot)
        Context.StateSmall(WordSlot) = Context.IncomingSmall(StateBase + WordSlot)
        Context.StateBounded(WordSlot) = Context.IncomingBounded(StateBase + WordSlot)
        Context.StateLarge(WordSlot) = Context.IncomingLarge(StateBase + WordSlot)
    Next WordSlot
End Sub

Private Sub TaintPrepareEdge(ByVal RootId As LongInt, ByVal TruthValue As Integer, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt)
    For WordSlot As LongInt = 0 To Context.WordCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.EdgeTaint(WordSlot) = Context.StateTaint(WordSlot)
        Context.EdgeZero(WordSlot) = Context.StateZero(WordSlot)
        Context.EdgeNonzero(WordSlot) = Context.StateNonzero(WordSlot)
        Context.EdgeNegative(WordSlot) = Context.StateNegative(WordSlot)
        Context.EdgeSmall(WordSlot) = Context.StateSmall(WordSlot)
        Context.EdgeBounded(WordSlot) = Context.StateBounded(WordSlot)
        Context.EdgeLarge(WordSlot) = Context.StateLarge(WordSlot)
    Next WordSlot
    If TruthValue <> 2 Then _
        TaintRefineBranch RootId, TruthValue, Context, WorkLeft
End Sub

Private Sub TaintQueueState(ByVal TargetSlot As LongInt, _
    ByRef Context As TaintContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    If TargetSlot < 1 OrElse TargetSlot > UBound(Context.BlockOrdinals) OrElse _
       Context.BlockOrdinals(TargetSlot) < 1 Then
        WorkLeft = -1
        Exit Sub
    End If
    Dim As LongInt Ordinal = Context.BlockOrdinals(TargetSlot)
    Dim As LongInt StateBase = (Ordinal - 1) * Context.WordCount
    Dim As Integer Changed = (Context.Visited(TargetSlot) = 0)
    Context.Visited(TargetSlot) = 1
    For WordSlot As LongInt = 0 To Context.WordCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt Cell = StateBase + WordSlot
        Dim As ULongInt Joined = Context.IncomingTaint(Cell) Or _
            Context.EdgeTaint(WordSlot)
        If Joined <> Context.IncomingTaint(Cell) Then _
            Context.IncomingTaint(Cell) = Joined: Changed = -1
        Joined = Context.IncomingZero(Cell) Or Context.EdgeZero(WordSlot)
        If Joined <> Context.IncomingZero(Cell) Then _
            Context.IncomingZero(Cell) = Joined: Changed = -1
        Joined = Context.IncomingNonzero(Cell) Or Context.EdgeNonzero(WordSlot)
        If Joined <> Context.IncomingNonzero(Cell) Then _
            Context.IncomingNonzero(Cell) = Joined: Changed = -1
        Joined = Context.IncomingNegative(Cell) Or Context.EdgeNegative(WordSlot)
        If Joined <> Context.IncomingNegative(Cell) Then _
            Context.IncomingNegative(Cell) = Joined: Changed = -1
        Joined = Context.IncomingSmall(Cell) Or Context.EdgeSmall(WordSlot)
        If Joined <> Context.IncomingSmall(Cell) Then _
            Context.IncomingSmall(Cell) = Joined: Changed = -1
        Joined = Context.IncomingBounded(Cell) Or Context.EdgeBounded(WordSlot)
        If Joined <> Context.IncomingBounded(Cell) Then _
            Context.IncomingBounded(Cell) = Joined: Changed = -1
        Joined = Context.IncomingLarge(Cell) Or Context.EdgeLarge(WordSlot)
        If Joined <> Context.IncomingLarge(Cell) Then _
            Context.IncomingLarge(Cell) = Joined: Changed = -1
    Next WordSlot
    If Changed = 0 OrElse Context.Queued(TargetSlot) Then Exit Sub
    If QueueCount > UBound(Context.Queue) Then WorkLeft = -1: Exit Sub
    Context.Queue(WriteIndex) = TargetSlot
    WriteIndex = (WriteIndex + 1) Mod (UBound(Context.Queue) + 1)
    QueueCount += 1: Context.Queued(TargetSlot) = 1
End Sub

Private Sub TaintFollowEdges(ByVal Slot As LongInt, ByVal RootId As LongInt, _
    ByRef Context As TaintContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    If Context.Blocks(Slot).Terminates Then Exit Sub
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        If Schema20Choice(KindText, _
           "|label|conditional-label|fallthrough|case-label|default-label|") Then
            Dim As Integer TruthValue = 2
            If RootId > 0 AndAlso RootId <= UBound(ContractNodes) AndAlso _
               ContractNodes(RootId).BranchTargetId > 0 Then
                If KindText = "conditional-label" Then TruthValue = -1
                If KindText = "fallthrough" Then TruthValue = 0
            End If
            TaintPrepareEdge RootId, TruthValue, Context, WorkLeft
            If WorkLeft < 0 Then Exit Sub
            TaintQueueState Schema27Rows(EdgeRow).WorkValue, Context, _
                WriteIndex, QueueCount, WorkLeft
        End If
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

Private Function TaintAnalyzePhase(ByVal PhaseRow As LongInt, _
    ByRef Context As TaintContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt EntrySlot
    If TaintPreparePhase(PhaseRow, Context, EntrySlot, WorkLeft, FailureText) = 0 Then _
        Return 0
    If Context.WordCount = 0 Then Return -1
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot
    Context.Queued(EntrySlot) = 1: Context.Visited(EntrySlot) = 1
    Do While QueueCount > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "taint fixed-point budget exceeded": Return 0
        Dim As LongInt Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        TaintLoadBlockState Slot, Context, WorkLeft
        Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        TaintEvaluate RootId, Context, WorkLeft, 0
        TaintFollowEdges Slot, RootId, Context, WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then FailureText = "taint fixed-point budget exceeded": Return 0
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "taint publication budget exceeded": Return 0
        If Context.Visited(Slot) Then
            TaintLoadBlockState Slot, Context, WorkLeft
            Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            TaintEvaluate RootId, Context, WorkLeft, -1
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    If WorkLeft < 0 Then FailureText = "taint publication budget exceeded": Return 0
    Return -1
End Function

Private Function TaintAnalyze(ByRef Context As TaintContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            RecordAnalysisFailure "fb-linter: taint phase budget exceeded for " + RootPath
            Return 0
        End If
        If TaintPhaseEligible(PhaseRow) AndAlso _
           Context.PhaseSources(PhaseRow) AndAlso Context.PhaseSinks(PhaseRow) Then
            If TraceEnabled() Then _
                TraceLog "taint phase=" + LTrim(Str(PhaseRow)) + _
                    " source=" + LTrim(Str(Context.PhaseSources(PhaseRow))) + _
                    " sink=" + LTrim(Str(Context.PhaseSinks(PhaseRow))) + _
                    " unsafe=" + LTrim(Str(Context.UnsafePhases(PhaseRow)))
            If Context.UnsafePhases(PhaseRow) = 0 Then
                Dim As String FailureText
                If TaintAnalyzePhase(PhaseRow, Context, WorkLeft, FailureText) = 0 Then
                    RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
                    Return 0
                End If
            End If
            TaintFinishPhase PhaseRow, Schema27Number(PhaseRow, 2), Context, WorkLeft
            If WorkLeft < 0 Then
                RecordAnalysisFailure "fb-linter: taint cleanup budget exceeded for " + RootPath
                Return 0
            End If
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Atomic source-location validation and reporting
'' -------------------------------------------------------------------------

Private Function TaintLocation(ByVal LocationRow As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt) As Integer
    SitePath = "": SiteLine = 0: SiteColumn = 0
    If LocationRow < 1 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If SourceRow = 0 OrElse FileRow = 0 Then Return 0
    SitePath = Schema27Value(FileRow, 2)
    SiteLine = Schema27Number(LocationRow, 5)
    SiteColumn = Schema27Number(LocationRow, 6) + 1
    Return (Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso SiteColumn > 0)
End Function

Private Function TaintExpressionLocation(ByVal ExpressionRow As LongInt, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    LocationRow = 0
    If ExpressionRow < 1 Then Return 0
    Dim As SemanticExpressionFact Fact
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
       SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then Return 0
    LocationRow = Origin.LocationRow
    Return (LocationRow > 0)
End Function

Private Function TaintResolveFindings(ByRef Context As TaintContext, _
    PendingLocations() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim PendingLocations(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "taint reporting budget exceeded": Return 0
        Dim As Integer NeedsCall = _
            (Context.GenericFindings(NodeId) AndAlso _
             RuleIsEnabled("FBL-SEC-024", "sec")) OrElse _
            (Context.AllocationFindings(NodeId) AndAlso _
             RuleIsEnabled("FBL-SEC-025", "sec"))
        If NeedsCall Then
            Dim As LongInt CallSlot = Context.CallSlots(NodeId)
            Dim As Integer Generated
            If CallSlot < 1 OrElse NativeSecurityCallLocation(Context.Calls, _
               CallSlot, PendingLocations(NodeId), Generated, WorkLeft, _
               FailureText) = 0 Then Return 0
        ElseIf Context.DivisionFindings(NodeId) AndAlso _
               RuleIsEnabled("FBL-SEC-026", "sec") Then
            If TaintExpressionLocation(Context.DivisorExpressions(NodeId), _
               PendingLocations(NodeId), WorkLeft) = 0 Then
                FailureText = "tainted divisor origin is unavailable"
                Return 0
            End If
        End If
        If PendingLocations(NodeId) > 0 Then
            Dim As String SitePath
            Dim As LongInt SiteLine, SiteColumn
            If TaintLocation(PendingLocations(NodeId), SitePath, SiteLine, _
               SiteColumn) = 0 Then
                FailureText = "taint finding has no verified physical location"
                Return 0
            End If
        End If
    Next NodeId
    Return -1
End Function

Private Sub TaintPublishFindings(ByRef Context As TaintContext, _
    PendingLocations() As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If PendingLocations(NodeId) = 0 Then Continue For
        Dim As String SitePath
        Dim As LongInt SiteLine, SiteColumn
        If TaintLocation(PendingLocations(NodeId), SitePath, SiteLine, _
           SiteColumn) = 0 Then Exit Sub
        If Context.GenericFindings(NodeId) AndAlso _
           RuleIsEnabled("FBL-SEC-024", "sec") Then _
            ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-SEC-024", _
                "external input reaches this command, loader, or format-string sink without an explicit validation policy.", "sec"
        If Context.AllocationFindings(NodeId) AndAlso _
           RuleIsEnabled("FBL-SEC-025", "sec") Then _
            ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-SEC-025", _
                "external input reaches this allocation extent without a compiler-proved safe bound.", "sec"
        If Context.DivisionFindings(NodeId) AndAlso _
           RuleIsEnabled("FBL-SEC-026", "sec") Then _
            ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-SEC-026", _
                "external input reaches this integer divisor without a compiler-proved nonzero guard.", "sec"
    Next NodeId
End Sub

Sub RunTaintChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    If RuleIsEnabled("FBL-SEC-024", "sec") = 0 AndAlso _
       RuleIsEnabled("FBL-SEC-025", "sec") = 0 AndAlso _
       RuleIsEnabled("FBL-SEC-026", "sec") = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "selected-call-argument-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "source-assignment-targets"), 3) <> "available" Then
            If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
                RecordAnalysisFailure "fb-linter: taint call and assignment facts are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As TaintContext Context
    Dim As LongInt WorkLeft
    If TaintIndex(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    If TaintAnalyze(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    Dim As LongInt PendingLocations()
    Dim As String FailureText
    If TaintResolveFindings(Context, PendingLocations(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    TaintPublishFindings Context, PendingLocations()
End Sub

#EndIf
'' end of fb_linter_taint_rules.bi
