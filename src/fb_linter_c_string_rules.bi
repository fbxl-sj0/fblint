''
'' Project: fb-linter semantic rules
'' ---------------------------------
''
'' File: fb_linter_c_string_rules.bi
''
'' Purpose:
''
''     Adapt the applicable LLVM CString analyzer checks to compiler-selected
''     FreeBASIC calls and storage.
''
'' Responsibilities:
''
''     * bind bodyless C memory and string APIs by exact alias and ABI shape
''     * diagnose direct and path-constrained null arguments at verified sites
''     * diagnose non-string arguments at verified string API sites
''     * recognize dangerous strncat, strlcpy and strlcat size arguments
''     * prove fixed-storage byte initialization through compiler control flow
''     * stage all findings until the complete semantic model is accepted
''
'' This file intentionally does NOT contain:
''
''     * source-text call parsing or name-only API guesses
''     * general buffer-overlap, out-of-bounds, taint or lifetime policies
''     * automatic source rewrites or changes to compiler lowering
''
'' Targets: Native FreeBASIC host build; lint subjects use shared target options.
'' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_C_STRING_RULES_BI
#Define FB_LINTER_C_STRING_RULES_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"

'' -------------------------------------------------------------------------
'' Bounded model and diagnostic families
'' -------------------------------------------------------------------------

Const C_STRING_WORK_LIMIT As LongInt = 16000000
Const C_STRING_FINDING_LIMIT As LongInt = 4096
Const C_STRING_ARRAY_RANK_LIMIT As Integer = 32
Const C_STRING_EXPRESSION_DEPTH_LIMIT As Integer = 128
Const C_STRING_BUFFER_BYTE_LIMIT As ULongInt = 1048576
Const C_STRING_STATE_WORD_LIMIT As ULongInt = 4194304
Const C_STRING_DONT_INITIALIZE As LongInt = &H800

'' Pointer flow keeps unconstrained input separate from concrete alternatives.
'' A by-value parameter is not a warning by itself, but a guard such as
'' "pointer = 0" converts that unconstrained state into a concrete null path.
Const C_STRING_POINTER_NULL As UByte = 1
Const C_STRING_POINTER_NONNULL As UByte = 2
Const C_STRING_POINTER_UNCONSTRAINED As UByte = 4

Const C_STRING_KIND_NONE As UByte = 0
Const C_STRING_KIND_MEMCPY As UByte = 1
Const C_STRING_KIND_MEMPCPY As UByte = 2
Const C_STRING_KIND_MEMMOVE As UByte = 3
Const C_STRING_KIND_MEMCMP As UByte = 4
Const C_STRING_KIND_MEMSET As UByte = 5
Const C_STRING_KIND_STRCPY As UByte = 6
Const C_STRING_KIND_STRNCPY As UByte = 7
Const C_STRING_KIND_STPCPY As UByte = 8
Const C_STRING_KIND_STRLCPY As UByte = 9
Const C_STRING_KIND_STRCAT As UByte = 10
Const C_STRING_KIND_STRNCAT As UByte = 11
Const C_STRING_KIND_STRLCAT As UByte = 12
Const C_STRING_KIND_STRLEN As UByte = 13
Const C_STRING_KIND_STRNLEN As UByte = 14
Const C_STRING_KIND_STRCMP As UByte = 15
Const C_STRING_KIND_STRNCMP As UByte = 16
Const C_STRING_KIND_STRSEP As UByte = 17
Const C_STRING_KIND_STRXFRM As UByte = 18
Const C_STRING_KIND_BCOPY As UByte = 19
Const C_STRING_KIND_BCMP As UByte = 20
Const C_STRING_KIND_BZERO As UByte = 21

Type CStringFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    RuleText As String
    CategoryText As String
    MessageText As String
End Type

Type CStringCall
    CallSlot As LongInt
    NodeId As LongInt
    BlockSlot As LongInt
    Kind As UByte
    AliasText As String
End Type

Type CStringStorage
    SymbolId As LongInt
    TotalBytes As ULongInt
    ByteOffset As ULongInt
    RemainingBytes As ULongInt
    ElementBytes As LongInt
    Rank As Integer
End Type

Type CStringContext
    Calls As SemanticCallIndex
    Blocks(Any) As CompilerControlBlock
    BlockSlots(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    SelectedCalls(Any) As CStringCall
    EvaluationHeads(Any) As LongInt
    NextEvaluationEdges(Any) As LongInt
    NodeExpressionHeads(Any) As LongInt
    NextExpressionLinks(Any) As LongInt
    SelectedCallByNode(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    SelectedCallCount As LongInt
    BlockCount As LongInt
    ByteGraphIndexed As Integer
End Type

Type CStringByteAnalysis
    SymbolId As LongInt
    PhaseRow As LongInt
    TotalBytes As ULongInt
    WordCount As LongInt
    IncomingBits(Any) As ULongInt
    Present(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
End Type

'' -------------------------------------------------------------------------
'' Exact C identities and signatures
'' -------------------------------------------------------------------------

Private Function CStringNormalizeAlias(ByVal AliasText As String) As String
    Select Case AliasText
    Case "__builtin_memcpy": Return "memcpy"
    Case "__builtin_mempcpy": Return "mempcpy"
    Case "__builtin_memmove": Return "memmove"
    Case "__builtin_memcmp": Return "memcmp"
    Case "__builtin_memset": Return "memset"
    Case "__builtin_strcpy": Return "strcpy"
    Case "__builtin_strncpy": Return "strncpy"
    Case "__builtin_stpcpy": Return "stpcpy"
    Case "__builtin_strcat": Return "strcat"
    Case "__builtin_strncat": Return "strncat"
    Case "__builtin_strlen": Return "strlen"
    Case "__builtin_strcmp": Return "strcmp"
    Case "__builtin_strncmp": Return "strncmp"
    End Select
    Return AliasText
End Function

Declare Function CStringFixedStorage(ByRef Fact As SemanticExpressionFact, _
    ByRef Storage As CStringStorage, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

'' -------------------------------------------------------------------------
'' Byte-state graph and fixed-buffer candidates
'' -------------------------------------------------------------------------

Private Function CStringIndexByteGraph(ByRef Context As CStringContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Context.ByteGraphIndexed Then Return -1
    ReDim Context.EvaluationHeads(0 To UBound(ContractNodes))
    ReDim Context.NextEvaluationEdges(0 To Schema27RowCount)
    ReDim Context.NodeExpressionHeads(0 To UBound(ContractNodes))
    ReDim Context.NextExpressionLinks(0 To Schema27RowCount)
    ReDim Context.SelectedCallByNode(0 To UBound(ContractNodes))
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)

    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C string evaluation-edge budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then
            FailureText = "C string evaluation edge is invalid": Return 0
        End If
        If Context.EvaluationHeads(ParentId) = 0 Then
            Context.EvaluationHeads(ParentId) = RowIndex
        Else
            Context.NextEvaluationEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C string source-link budget exceeded", FailureText) = 0 Then _
            Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               ExpressionId < 1 Then
                FailureText = "C string node-expression link is invalid": Return 0
            End If
            Context.NextExpressionLinks(RowIndex) = _
                Context.NodeExpressionHeads(NodeId)
            Context.NodeExpressionHeads(NodeId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For Slot As LongInt = 1 To Context.BlockCount
        If SemanticValueSpendWork(WorkLeft, _
           "C string phase-index budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then
            FailureText = "C string phase identity is invalid": Return 0
        End If
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
    Next Slot
    For Slot As LongInt = 1 To Context.SelectedCallCount
        Dim As LongInt NodeId = Context.SelectedCalls(Slot).NodeId
        If NodeId < 1 OrElse NodeId > UBound(Context.SelectedCallByNode) OrElse _
           Context.SelectedCallByNode(NodeId) <> 0 Then
            FailureText = "C string selected-call identity is duplicated": Return 0
        End If
        Context.SelectedCallByNode(NodeId) = Slot
    Next Slot
    Context.ByteGraphIndexed = -1
    Return -1
End Function

Private Function CStringCandidateStorage(ByVal SymbolId As LongInt, _
    ByRef Storage As CStringStorage, ByRef IsCandidate As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As CStringStorage EmptyStorage
    Storage = EmptyStorage: IsCandidate = 0
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return -1
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ElementBytes < 1 OrElse (.StatusFlags And C_STRING_DONT_INITIALIZE) = 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then _
            Return -1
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
        If (.Attributes And RejectedAttributes) <> 0 OrElse .ArrayIsRuntime Then _
            Return -1
        Storage.SymbolId = SymbolId: Storage.ElementBytes = .ElementBytes
        Storage.Rank = CInt(.ArrayRank)
    End With

    If Storage.Rank = 0 Then
        Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
            LTrim(Str(SymbolId)), "value")
        If Schema27Number(TypeRow, 6) <> 0 OrElse _
           Schema20Choice(Schema27Value(TypeRow, 4), _
               "|zstring|wstring|") = 0 Then Return -1
        Storage.TotalBytes = CULngInt(Storage.ElementBytes)
    Else
        If Storage.Rank < 1 OrElse Storage.Rank > C_STRING_ARRAY_RANK_LIMIT Then _
            Return -1
        Dim As LongInt BoundRows(0 To C_STRING_ARRAY_RANK_LIMIT - 1)
        Dim As LongInt RowIndex = Schema27First("A")
        Do While RowIndex > 0
            If SemanticValueSpendWork(WorkLeft, _
               "C string candidate-bound budget exceeded", FailureText) = 0 Then _
                Return 0
            If Schema27Number(RowIndex, 1) = SymbolId Then
                Dim As LongInt RankValue = Schema27Number(RowIndex, 2)
                Dim As LongInt Ordinal = Schema27Number(RowIndex, 3)
                If RankValue <> Storage.Rank OrElse Ordinal < 0 OrElse _
                   Ordinal >= Storage.Rank OrElse _
                   Schema27Value(RowIndex, 4) <> "fixed" Then
                    FailureText = "C string candidate bounds are inconsistent": Return 0
                End If
                If BoundRows(Ordinal) > 0 Then
                    For FieldNumber As Integer = 2 To 6
                        If Schema27Value(BoundRows(Ordinal), FieldNumber) <> _
                           Schema27Value(RowIndex, FieldNumber) Then
                            FailureText = "C string candidate bounds disagree": Return 0
                        End If
                    Next FieldNumber
                Else
                    BoundRows(Ordinal) = RowIndex
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        Dim As ULongInt ElementCount = 1
        For Ordinal As Integer = 0 To Storage.Rank - 1
            If BoundRows(Ordinal) = 0 Then
                FailureText = "C string candidate bound is unavailable": Return 0
            End If
            Dim As LongInt LowerValue = Schema27Number(BoundRows(Ordinal), 5)
            Dim As LongInt UpperValue = Schema27Number(BoundRows(Ordinal), 6)
            If UpperValue < LowerValue Then Return -1
            Dim As ULongInt Span = CULngInt(UpperValue) - CULngInt(LowerValue) + 1
            If Span = 0 OrElse ElementCount > C_STRING_BUFFER_BYTE_LIMIT \ Span Then _
                Return -1
            ElementCount *= Span
        Next Ordinal
        If ElementCount > C_STRING_BUFFER_BYTE_LIMIT \ _
           CULngInt(Storage.ElementBytes) Then Return -1
        Storage.TotalBytes = ElementCount * CULngInt(Storage.ElementBytes)
    End If
    If Storage.TotalBytes < 1 OrElse _
       Storage.TotalBytes > C_STRING_BUFFER_BYTE_LIMIT Then Return -1
    Storage.RemainingBytes = Storage.TotalBytes
    IsCandidate = -1
    Return -1
End Function

Private Function CStringStorageForNodeDirect(ByRef Context As CStringContext, _
    ByVal NodeId As LongInt, ByRef Storage As CStringStorage, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As CStringStorage EmptyStorage
    Storage = EmptyStorage: Known = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.NodeExpressionHeads) Then _
        Return -1
    Dim As LongInt LinkRow = Context.NodeExpressionHeads(NodeId)
    Do While LinkRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C string storage-link budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(Schema27Number(LinkRow, 4), Fact) = 0 Then
            FailureText = "C string linked expression is unavailable": Return 0
        End If
        Dim As CStringStorage Candidate
        Dim As Integer CandidateKnown
        If CStringFixedStorage(Fact, Candidate, CandidateKnown, WorkLeft, _
           FailureText) = 0 Then Return 0
        If CandidateKnown Then
            If Known AndAlso (Storage.SymbolId <> Candidate.SymbolId OrElse _
               Storage.TotalBytes <> Candidate.TotalBytes OrElse _
               Storage.ByteOffset <> Candidate.ByteOffset OrElse _
               Storage.RemainingBytes <> Candidate.RemainingBytes) Then
                FailureText = "C string node storage observations disagree": Return 0
            End If
            Storage = Candidate: Known = -1
        End If
        LinkRow = Context.NextExpressionLinks(LinkRow)
    Loop
    Return -1
End Function

Private Function CStringSameStorage(ByRef LeftStorage As CStringStorage, _
    ByRef RightStorage As CStringStorage) As Integer
    Return (LeftStorage.SymbolId = RightStorage.SymbolId AndAlso _
        LeftStorage.TotalBytes = RightStorage.TotalBytes AndAlso _
        LeftStorage.ByteOffset = RightStorage.ByteOffset AndAlso _
        LeftStorage.RemainingBytes = RightStorage.RemainingBytes AndAlso _
        LeftStorage.ElementBytes = RightStorage.ElementBytes AndAlso _
        LeftStorage.Rank = RightStorage.Rank)
End Function

Private Function CStringAliasStorage(ByRef Context As CStringContext, _
    ByVal AliasSymbol As LongInt, ByRef Storage As CStringStorage, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As CStringStorage EmptyStorage
    Storage = EmptyStorage: Known = 0
    If AliasSymbol < 1 OrElse AliasSymbol > UBound(ContractSymbols) Then Return -1
    With ContractSymbols(AliasSymbol)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           (.DataTypeId And &H1E0) = 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return -1
    End With

    Dim As LongInt AssignmentId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "C string alias-definition budget exceeded", FailureText) = 0 Then _
            Return 0
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
           PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft) = _
               AliasSymbol Then
            If WorkLeft < 0 Then
                FailureText = "C string alias-definition budget exceeded": Return 0
            End If
            If AssignmentId <> 0 OrElse ContractNodes(NodeId).InitializationFlag = 0 Then _
                Return -1
            AssignmentId = NodeId
        End If
    Next NodeId
    If AssignmentId = 0 Then Return -1
    If CStringStorageForNodeDirect(Context, _
       ContractNodes(AssignmentId).RightId, Storage, Known, WorkLeft, _
       FailureText) = 0 OrElse Known = 0 Then Return IIf(Len(FailureText), 0, -1)

    '' The alias remains exact only while it is neither copied nor used for
    '' pointer arithmetic, indirect writes, or a ByRef pointer argument.
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
           ContractNodes(NodeId).SymbolId <> AliasSymbol Then Continue For
        If SemanticValueSpendWork(WorkLeft, _
           "C string alias-use budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt CurrentId = NodeId
        Dim As LongInt ParentId = ContractNodes(CurrentId).ParentId
        Do While ParentId > 0 AndAlso _
                 ContractNodes(ParentId).ClassId = _
                    FBLINT_SEMANTIC_NODE_CLASS_CONV AndAlso _
                 ContractNodes(ParentId).LeftId = CurrentId
            CurrentId = ParentId: ParentId = ContractNodes(CurrentId).ParentId
            If SemanticValueSpendWork(WorkLeft, _
               "C string alias-wrapper budget exceeded", FailureText) = 0 Then _
                Return 0
        Loop
        If ParentId = AssignmentId AndAlso _
           ContractNodes(ParentId).LeftId = CurrentId Then Continue For
        If ParentId > 0 AndAlso ContractNodes(ParentId).ClassId = 22 AndAlso _
           ContractNodes(ParentId).LeftId = CurrentId AndAlso _
           ContractNodes(ParentId).ArgumentMode <> "byref" Then Continue For
        Return -1
    Next NodeId
    Return -1
End Function

Private Function CStringStorageForNode(ByRef Context As CStringContext, _
    ByVal NodeId As LongInt, ByRef Storage As CStringStorage, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If CStringStorageForNodeDirect(Context, NodeId, Storage, Known, _
       WorkLeft, FailureText) = 0 OrElse Known Then Return IIf(Len(FailureText), 0, -1)
    Dim As LongInt AliasSymbol = PointerFlowVariable(NodeId, WorkLeft)
    If WorkLeft < 0 Then
        FailureText = "C string alias lookup budget exceeded": Return 0
    End If
    If AliasSymbol = 0 Then Return -1
    Return CStringAliasStorage(Context, AliasSymbol, Storage, Known, _
        WorkLeft, FailureText)
End Function

Private Function CStringKindForAlias(ByRef AliasText As String) As UByte
    Select Case AliasText
    Case "memcpy", "wmemcpy": Return C_STRING_KIND_MEMCPY
    Case "mempcpy", "wmempcpy": Return C_STRING_KIND_MEMPCPY
    Case "memmove", "wmemmove": Return C_STRING_KIND_MEMMOVE
    Case "memcmp", "wmemcmp": Return C_STRING_KIND_MEMCMP
    Case "memset", "explicit_memset": Return C_STRING_KIND_MEMSET
    Case "strcpy": Return C_STRING_KIND_STRCPY
    Case "strncpy": Return C_STRING_KIND_STRNCPY
    Case "stpcpy": Return C_STRING_KIND_STPCPY
    Case "strlcpy": Return C_STRING_KIND_STRLCPY
    Case "strcat": Return C_STRING_KIND_STRCAT
    Case "strncat": Return C_STRING_KIND_STRNCAT
    Case "strlcat": Return C_STRING_KIND_STRLCAT
    Case "strlen", "wcslen": Return C_STRING_KIND_STRLEN
    Case "strnlen", "wcsnlen": Return C_STRING_KIND_STRNLEN
    Case "strcmp", "strcasecmp": Return C_STRING_KIND_STRCMP
    Case "strncmp", "strncasecmp": Return C_STRING_KIND_STRNCMP
    Case "strsep": Return C_STRING_KIND_STRSEP
    Case "strxfrm": Return C_STRING_KIND_STRXFRM
    Case "bcopy": Return C_STRING_KIND_BCOPY
    Case "bcmp": Return C_STRING_KIND_BCMP
    Case "bzero", "explicit_bzero": Return C_STRING_KIND_BZERO
    End Select
    Return C_STRING_KIND_NONE
End Function

Private Function CStringSignature(ByVal KindValue As UByte, _
    ByRef ArgumentKinds As String, ByRef ResultKind As String) As Integer
    ArgumentKinds = "": ResultKind = ""
    Select Case KindValue
    Case C_STRING_KIND_MEMCPY, C_STRING_KIND_MEMPCPY, C_STRING_KIND_MEMMOVE
        ArgumentKinds = "pps": ResultKind = "ptr"
    Case C_STRING_KIND_MEMCMP, C_STRING_KIND_BCMP
        ArgumentKinds = "pps": ResultKind = "int"
    Case C_STRING_KIND_MEMSET
        ArgumentKinds = "pis": ResultKind = "ptr"
    Case C_STRING_KIND_STRCPY, C_STRING_KIND_STPCPY, C_STRING_KIND_STRCAT
        ArgumentKinds = "pp": ResultKind = "ptr"
    Case C_STRING_KIND_STRNCPY, C_STRING_KIND_STRNCAT
        ArgumentKinds = "pps": ResultKind = "ptr"
    Case C_STRING_KIND_STRLCPY, C_STRING_KIND_STRLCAT
        ArgumentKinds = "pps": ResultKind = "size"
    Case C_STRING_KIND_STRLEN
        ArgumentKinds = "p": ResultKind = "size"
    Case C_STRING_KIND_STRNLEN
        ArgumentKinds = "ps": ResultKind = "size"
    Case C_STRING_KIND_STRCMP
        ArgumentKinds = "pp": ResultKind = "int"
    Case C_STRING_KIND_STRNCMP
        ArgumentKinds = "pps": ResultKind = "int"
    Case C_STRING_KIND_STRSEP
        ArgumentKinds = "Pp": ResultKind = "ptr"
    Case C_STRING_KIND_STRXFRM
        ArgumentKinds = "pps": ResultKind = "size"
    Case C_STRING_KIND_BCOPY
        ArgumentKinds = "pps": ResultKind = "void"
    Case C_STRING_KIND_BZERO
        ArgumentKinds = "ps": ResultKind = "void"
    Case Else
        Return 0
    End Select
    Return -1
End Function

Private Function CStringResultMatches(ByVal ProcedureId As LongInt, _
    ByRef ResultKind As String) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    If ResultKind = "void" Then Return (Schema27Value(ProcedureRow, 2) = "sub")
    If Schema27Value(ProcedureRow, 2) <> "function" Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    Select Case ResultKind
    Case "ptr"
        Return (Schema27Number(TypeRow, 6) = 1)
    Case "size"
        Return (Schema27Number(TypeRow, 6) = 0 AndAlso _
            Schema27Number(TypeRow, 5) = 0 AndAlso _
            Schema27Number(TypeRow, 9) = Schema27Number(Schema27Find("Q", _
                LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal))), 6) AndAlso _
            Schema20Choice(Schema27Value(TypeRow, 4), _
                "|ubyte|ushort|ulong|uinteger|ulongint|"))
    Case "int"
        Return (Schema27Number(TypeRow, 6) = 0 AndAlso _
            Schema27Number(TypeRow, 5) = 0 AndAlso _
            Schema27Number(TypeRow, 9) = 4 AndAlso _
            Schema20Choice(Schema27Value(TypeRow, 4), _
                "|long|integer|ulong|uinteger|"))
    End Select
    Return 0
End Function

Private Function CStringSignatureMatches(ByVal ProcedureId As LongInt, _
    ByVal KindValue As UByte) As Integer
    Dim As String ArgumentKinds, ResultKind
    If CStringSignature(KindValue, ArgumentKinds, ResultKind) = 0 Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If Schema27Number(ProcedureRow, 4) <> Len(ArgumentKinds) OrElse _
       CStringResultMatches(ProcedureId, ResultKind) = 0 Then Return 0
    For Ordinal As Integer = 0 To Len(ArgumentKinds) - 1
        Dim As String KindText
        Select Case Mid(ArgumentKinds, Ordinal + 1, 1)
        Case "p": KindText = "ptr"
        Case "s": KindText = "size"
        Case "i": KindText = "int"
        Case "P"
            Dim As LongInt FormalRow = Schema27Find("G", _
                LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
            Dim As LongInt TypeRow = Schema27Find("NT", "symbol", _
                Schema27Value(FormalRow, 2), "value")
            Dim As LongInt Depth = Schema27Number(TypeRow, 6)
            If Schema27Value(FormalRow, 4) = "byref" Then Depth += 1
            If Depth <> 2 Then Return 0
            Continue For
        End Select
        If SemanticCallFormal(ProcedureId, Ordinal, KindText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function CStringExternalAlias(ByRef Context As CStringContext, _
    ByVal CallSlot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String
    Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
        CallSlot, WorkLeft, FailureText, -1)
    If Len(AliasText) = 0 Then Return ""
    AliasText = CStringNormalizeAlias(AliasText)
    Dim As LongInt ProcedureId = Schema27Number( _
        Context.Calls.Nodes(CallSlot).RowIndex, 9)
    Dim As UByte KindValue = CStringKindForAlias(AliasText)
    If KindValue = C_STRING_KIND_NONE OrElse _
       CStringSignatureMatches(ProcedureId, KindValue) = 0 Then Return ""
    Return AliasText
End Function

'' -------------------------------------------------------------------------
'' Reachability and selected arguments
'' -------------------------------------------------------------------------

Private Function CStringIndexControlFlow(ByRef Context As CStringContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then Return 0
    WorkLeft = C_STRING_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    If WorkLeft < 1 Then FailureText = "C string control-flow budget exceeded": Return 0
    ReDim Context.BlockSlots(0 To UBound(ContractNodes))
    For Slot As LongInt = 1 To Context.BlockCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then _
            FailureText = "C string block-index budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        If NodeId < 1 OrElse NodeId > UBound(Context.BlockSlots) OrElse _
           Context.BlockSlots(NodeId) <> 0 Then
            FailureText = "C string control-block identity is invalid": Return 0
        End If
        Context.BlockSlots(NodeId) = Slot
    Next Slot
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        FailureText = "C string reachability is incomplete": Return 0
    End If
    Return -1
End Function

Private Function CStringCallReachable(ByRef Context As CStringContext, _
    ByVal CallNode As LongInt, ByRef BlockSlot As LongInt) As Integer
    BlockSlot = 0
    If CallNode < 1 OrElse CallNode > UBound(ContractNodes) Then Return 0
    Dim As LongInt RootNode = ContractNodes(CallNode).RootId
    If RootNode < 1 OrElse RootNode > UBound(Context.BlockSlots) Then Return 0
    BlockSlot = Context.BlockSlots(RootNode)
    If BlockSlot < 1 OrElse BlockSlot > Context.BlockCount OrElse _
       Context.Reachable(BlockSlot) = 0 Then Return 0
    Dim As LongInt PhaseRow = Context.Blocks(BlockSlot).PhaseRow
    Return (PhaseRow > 0 AndAlso PhaseRow <= UBound(Context.UnknownPhases) AndAlso _
        Context.UnknownPhases(PhaseRow) = 0)
End Function

Private Function CStringArgument(ByRef Context As CStringContext, _
    ByVal CallSlot As LongInt, ByVal Ordinal As Integer, _
    ByRef Fact As SemanticExpressionFact, ByRef NodeId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    NodeId = 0
    Dim As LongInt ArgumentSlot
    If SemanticCallArgument(Context.Calls, CallSlot, Ordinal, ArgumentSlot, _
       Fact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt ValueSlot = Context.Calls.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Context.Calls.NodeCount Then
        FailureText = "C string argument has no selected value": Return 0
    End If
    NodeId = Schema27Number(Context.Calls.Nodes(ValueSlot).RowIndex, 1)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        FailureText = "C string selected argument is out of range": Return 0
    End If
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Original storage and expression proofs
'' -------------------------------------------------------------------------

Private Function CStringInputReceipt(ByRef Fact As SemanticExpressionFact, _
    ByRef Result As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticExpressionUngroup(Fact, Result, WorkLeft) = 0 Then
        FailureText = "C string argument grouping is unavailable": Return 0
    End If
    Dim As Integer Depth
    Do While Depth <= C_STRING_EXPRESSION_DEPTH_LIMIT
        If SemanticValueSpendWork(WorkLeft, _
           "C string argument provenance budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As SemanticExpressionFact Previous
        If Result.OperatorRow > 0 OrElse _
           SemanticExpressionPredecessor(Result, Previous) = 0 Then Return -1
        If Previous.Identity >= Result.Identity OrElse _
           Previous.ClassId <> Result.ClassId OrElse _
           Previous.SymbolId <> Result.SymbolId OrElse _
           SemanticExpressionSameType(Result, Previous) = 0 Then Return -1
        Result = Previous
        Depth += 1
    Loop
    FailureText = "C string argument provenance depth exceeded"
    Return 0
End Function

Function CStringFixedStorage(ByRef Fact As SemanticExpressionFact, _
    ByRef Storage As CStringStorage, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As CStringStorage EmptyStorage
    Storage = EmptyStorage: Known = 0
    Dim As SemanticExpressionFact StorageFact
    If CStringInputReceipt(Fact, StorageFact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(StorageFact.Identity))
    If StorageFact.PointerDepth > 0 Then
        If Schema27Value(Schema27Find("K", "expression", IdentityText, _
           "pointer-address-kind"), 4) <> "address-of" Then Return -1
        Dim As LongInt OperandId = ExpressionReceiptNumber(IdentityText, _
            "pointer-address-operand")
        If SemanticExpressionRead(OperandId, StorageFact) = 0 Then
            FailureText = "C string address operand is unavailable": Return 0
        End If
    End If
    If CStringInputReceipt(StorageFact, StorageFact, WorkLeft, FailureText) = 0 Then Return 0
    If StorageFact.PointerDepth <> 0 OrElse StorageFact.SymbolId < 1 OrElse _
       (StorageFact.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
        StorageFact.ClassId <> 18) Then Return -1
    Storage.SymbolId = StorageFact.SymbolId
    Dim As String SymbolText = LTrim(Str(Storage.SymbolId))
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
    If Schema27Value(SymbolRow, 3) <> "variable" Then Return -1
    Storage.ElementBytes = Schema27Number(SymbolRow, 13)
    If Storage.ElementBytes < 1 Then Return -1

    Dim As LongInt BoundRows(0 To C_STRING_ARRAY_RANK_LIMIT - 1)
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C string array-bound budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = SymbolText Then
            If Schema27Value(RowIndex, 4) <> "fixed" Then Return -1
            Dim As LongInt RowRank = Schema27Number(RowIndex, 2)
            Dim As LongInt Ordinal = Schema27Number(RowIndex, 3)
            If RowRank < 1 OrElse RowRank > C_STRING_ARRAY_RANK_LIMIT OrElse _
               Ordinal < 0 OrElse Ordinal >= RowRank OrElse _
               (Storage.Rank > 0 AndAlso Storage.Rank <> RowRank) Then
                FailureText = "C string array rank is inconsistent": Return 0
            End If
            Storage.Rank = CInt(RowRank)
            If BoundRows(Ordinal) > 0 Then
                For FieldNumber As Integer = 2 To 6
                    If Schema27Value(BoundRows(Ordinal), FieldNumber) <> _
                       Schema27Value(RowIndex, FieldNumber) Then
                        FailureText = "C string array bounds disagree": Return 0
                    End If
                Next FieldNumber
            End If
            BoundRows(Ordinal) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    If Storage.Rank = 0 Then
        If StorageFact.Primitive <> "zstring" AndAlso _
           StorageFact.Primitive <> "wstring" Then Return -1
        Storage.TotalBytes = CULngInt(Storage.ElementBytes)
        Storage.RemainingBytes = Storage.TotalBytes
        Known = -1
        Return -1
    End If

    IdentityText = LTrim(Str(StorageFact.Identity))
    If ExpressionReceiptNumber(IdentityText, "array-subscript-symbol") <> _
       Storage.SymbolId OrElse _
       ExpressionReceiptNumber(IdentityText, "array-subscript-rank") <> _
       Storage.Rank Then Return -1
    Dim As ULongInt ElementCount = 1, ElementOffset
    For Ordinal As Integer = 0 To Storage.Rank - 1
        If SemanticValueSpendWork(WorkLeft, _
           "C string array-subscript budget exceeded", FailureText) = 0 Then _
            Return 0
        If BoundRows(Ordinal) = 0 Then
            FailureText = "C string array bound is unavailable": Return 0
        End If
        Dim As LongInt LowerValue = Schema27Number(BoundRows(Ordinal), 5)
        Dim As LongInt UpperValue = Schema27Number(BoundRows(Ordinal), 6)
        If UpperValue < LowerValue Then Return -1
        Dim As ULongInt Span = CULngInt(UpperValue) - CULngInt(LowerValue)
        If Span >= &H7FFFFFFFFFFFFFFFULL Then Return -1
        Span += 1
        If ElementCount > &HFFFFFFFFFFFFFFFFULL \ Span Then Return -1
        Dim As SemanticExpressionFact IndexFact
        If SemanticExpressionRead(ExpressionReceiptNumber(IdentityText, _
           "array-subscript-selected-index:" + LTrim(Str(Ordinal))), _
           IndexFact) = 0 Then
            FailureText = "C string selected subscript is unavailable": Return 0
        End If
        Dim As LongInt IndexValue
        If IndexFact.ClassId <> 16 OrElse _
           Schema20Choice(IndexFact.ValueKind, "|signed|unsigned|") = 0 OrElse _
           FblintParseSemanticSignedInteger(IndexFact.ValueText, IndexValue) = 0 Then _
            Return -1
        If IndexValue < LowerValue OrElse IndexValue > UpperValue Then Return -1
        ElementCount *= Span
        ElementOffset = ElementOffset * Span + _
            (CULngInt(IndexValue) - CULngInt(LowerValue))
    Next Ordinal
    If ElementCount > &HFFFFFFFFFFFFFFFFULL \ CULngInt(Storage.ElementBytes) Then Return -1
    Storage.TotalBytes = ElementCount * CULngInt(Storage.ElementBytes)
    Storage.ByteOffset = ElementOffset * CULngInt(Storage.ElementBytes)
    Storage.RemainingBytes = Storage.TotalBytes - Storage.ByteOffset
    Known = -1
    Return -1
End Function

Private Function CStringProcedureAddress(ByRef Fact As SemanticExpressionFact, _
    ByRef ProcedureId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ProcedureId = 0
    Dim As SemanticExpressionFact Current
    If CStringInputReceipt(Fact, Current, WorkLeft, FailureText) = 0 Then Return 0
    For Depth As Integer = 0 To C_STRING_EXPRESSION_DEPTH_LIMIT
        If SemanticValueSpendWork(WorkLeft, _
           "C string procedure-address budget exceeded", FailureText) = 0 Then _
            Return 0
        If Current.SymbolId > 0 AndAlso Current.SymbolId <= UBound(ContractSymbols) AndAlso _
           ContractSymbols(Current.SymbolId).ClassId = _
               FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            ProcedureId = Current.SymbolId
            Return -1
        End If
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Current, Operation) = 0 OrElse _
           (Operation.Family <> "cast" AndAlso Operation.Family <> "group") Then _
            Return -1
        Current = Operation.OriginalLeft
    Next Depth
    FailureText = "C string procedure-address depth exceeded"
    Return 0
End Function

Private Function CStringSizeQuery(ByRef Fact As SemanticExpressionFact, _
    ByRef Query As SemanticSizeQuery, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticSizeQuery EmptyQuery
    Query = EmptyQuery
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(Fact, Current, WorkLeft) = 0 Then
        FailureText = "C string size expression grouping is unavailable": Return 0
    End If
    For Depth As Integer = 0 To C_STRING_EXPRESSION_DEPTH_LIMIT
        If SemanticValueSpendWork(WorkLeft, _
           "C string size-query budget exceeded", FailureText) = 0 Then Return 0
        If SemanticExpressionGetSizeQuery(Current, Query) Then Return -1
        Dim As SemanticExpressionFact Source
        If SemanticExpressionSizeQuerySource(Current, Source) = 0 Then
            FailureText = "C string size-query provenance is unavailable": Return 0
        End If
        If Source.Identity > 0 Then
            If Source.Identity >= Current.Identity Then
                FailureText = "C string size-query provenance is cyclic": Return 0
            End If
            Current = Source
            Continue For
        End If
        Dim As SemanticExpressionFact Previous
        If Current.OperatorRow > 0 OrElse _
           SemanticExpressionPredecessor(Current, Previous) = 0 Then Return -1
        If Previous.Identity >= Current.Identity Then
            FailureText = "C string size-query predecessor is cyclic": Return 0
        End If
        Current = Previous
    Next Depth
    FailureText = "C string size-query depth exceeded"
    Return 0
End Function

Private Function CStringSizeQueryMatches(ByRef SizeFact As SemanticExpressionFact, _
    ByRef BufferFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticSizeQuery Query
    If CStringSizeQuery(SizeFact, Query, WorkLeft, FailureText) = 0 Then Return 0
    If Len(FailureText) OrElse Query.Kind <> "sizeof" OrElse _
       Query.InputKind <> "expression" OrElse Query.HasOperand = 0 Then Return 0
    Dim As CStringStorage QueryStorage, BufferStorage
    Dim As Integer QueryKnown, BufferKnown
    If CStringFixedStorage(Query.Operand, QueryStorage, QueryKnown, WorkLeft, _
       FailureText) = 0 OrElse Len(FailureText) Then Return 0
    If CStringFixedStorage(BufferFact, BufferStorage, BufferKnown, WorkLeft, _
       FailureText) = 0 OrElse Len(FailureText) Then Return 0
    Return (QueryKnown AndAlso BufferKnown AndAlso _
        QueryStorage.SymbolId = BufferStorage.SymbolId AndAlso _
        QueryStorage.ByteOffset = BufferStorage.ByteOffset)
End Function

Private Function CStringLiteralOne(ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticNumericLiteral Literal
    If SemanticExpressionFindLiteral(Fact, Literal, WorkLeft) = 0 Then Return 0
    Dim As LongInt Value
    Return (Literal.TextComplete AndAlso _
        FblintParseSemanticSignedInteger(Literal.CanonicalText, Value) AndAlso _
        Value = 1)
End Function

Private Function CStringDirectSizeQueryMatches( _
    ByRef SizeFact As SemanticExpressionFact, _
    ByRef BufferFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(SizeFact, Current, WorkLeft) = 0 Then
        FailureText = "C string size expression grouping is unavailable": Return 0
    End If
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Current, Operation) Then Return 0
    Return CStringSizeQueryMatches(Current, BufferFact, WorkLeft, FailureText)
End Function

Private Function CStringLengthCallMatches(ByRef Context As CStringContext, _
    ByRef LengthFact As SemanticExpressionFact, _
    ByRef BufferFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current
    If CStringInputReceipt(LengthFact, Current, WorkLeft, FailureText) = 0 Then _
        Return 0
    For Slot As LongInt = 1 To Context.SelectedCallCount
        If SemanticValueSpendWork(WorkLeft, _
           "C string length-call budget exceeded", FailureText) = 0 Then Return 0
        If Context.SelectedCalls(Slot).Kind <> C_STRING_KIND_STRLEN Then _
            Continue For
        Dim As LongInt CallSlot = Context.SelectedCalls(Slot).CallSlot
        Dim As LongInt CallNode = Context.SelectedCalls(Slot).NodeId
        Dim As Integer LinkedExpression
        Dim As LongInt LinkRow = Schema27First("H")
        Do While LinkRow > 0
            If SemanticValueSpendWork(WorkLeft, _
               "C string length-link budget exceeded", FailureText) = 0 Then _
                Return 0
            If Schema27Value(LinkRow, 1) = "node" AndAlso _
               Schema27Number(LinkRow, 2) = CallNode AndAlso _
               Schema27Value(LinkRow, 3) = "expression" AndAlso _
               Schema27Number(LinkRow, 4) = Current.Identity AndAlso _
               Schema27Value(LinkRow, 5) = "source-expression" Then _
                LinkedExpression = -1: Exit Do
            LinkRow = Schema27Rows(LinkRow).NextTag
        Loop
        If LinkedExpression = 0 Then Continue For
        Dim As SemanticExpressionFact ArgumentFact
        Dim As LongInt ArgumentNode
        If CStringArgument(Context, CallSlot, 0, ArgumentFact, ArgumentNode, _
           WorkLeft, FailureText) = 0 Then Return 0
        Dim As CStringStorage LengthStorage, BufferStorage
        Dim As Integer LengthKnown, BufferKnown
        If CStringFixedStorage(ArgumentFact, LengthStorage, LengthKnown, _
           WorkLeft, FailureText) = 0 OrElse _
           CStringFixedStorage(BufferFact, BufferStorage, BufferKnown, _
           WorkLeft, FailureText) = 0 Then Return 0
        If Len(FailureText) Then Return 0
        Return (LengthKnown AndAlso BufferKnown AndAlso _
            CStringSameStorage(LengthStorage, BufferStorage))
    Next Slot
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Atomic findings
'' -------------------------------------------------------------------------

Private Function CStringRememberFinding(Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByRef Fact As SemanticExpressionFact, _
    ByRef RuleText As String, ByRef CategoryText As String, _
    ByRef MessageText As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If FindingCount >= C_STRING_FINDING_LIMIT Then
        FailureText = "C string finding limit exceeded": Return 0
    End If
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
        FailureText = "C string argument has no verified reporting origin": Return 0
    End If
    For Slot As LongInt = 0 To FindingCount - 1
        If Findings(Slot).Path = Origin.Path AndAlso _
           Findings(Slot).LineNumber = Origin.LineNumber AndAlso _
           Findings(Slot).ColumnNumber = Origin.ColumnNumber AndAlso _
           Findings(Slot).RuleText = RuleText AndAlso _
           Findings(Slot).MessageText = MessageText Then Return -1
    Next Slot
    If FindingCount > UBound(Findings) Then
        Dim As LongInt Capacity = (UBound(Findings) + 1) * 2
        If Capacity > C_STRING_FINDING_LIMIT Then Capacity = C_STRING_FINDING_LIMIT
        ReDim Preserve Findings(0 To Capacity - 1)
    End If
    With Findings(FindingCount)
        .Path = Origin.Path: .LineNumber = Origin.LineNumber
        .ColumnNumber = Origin.ColumnNumber: .RuleText = RuleText
        .CategoryText = CategoryText: .MessageText = MessageText
        If Origin.Generated Then _
            .MessageText = "Macro expansion at this invocation: " + .MessageText
    End With
    FindingCount += 1
    Return -1
End Function

Private Function CStringOrdinal(ByVal Value As Integer) As String
    Dim As Integer Tens = (Value \ 10) Mod 10
    Dim As Integer Ones = Value Mod 10
    Dim As String Suffix = "th"
    If Tens <> 1 Then
        If Ones = 1 Then Suffix = "st"
        If Ones = 2 Then Suffix = "nd"
        If Ones = 3 Then Suffix = "rd"
    End If
    Return LTrim(Str(Value)) + Suffix
End Function

Private Function CStringFunctionDescription(ByVal KindValue As UByte) As String
    Select Case KindValue
    Case C_STRING_KIND_MEMCPY, C_STRING_KIND_MEMPCPY, _
         C_STRING_KIND_MEMMOVE, C_STRING_KIND_BCOPY
        Return "memory copy function"
    Case C_STRING_KIND_MEMCMP, C_STRING_KIND_BCMP
        Return "memory comparison function"
    Case C_STRING_KIND_MEMSET, C_STRING_KIND_BZERO
        Return "memory set function"
    Case C_STRING_KIND_STRLEN, C_STRING_KIND_STRNLEN
        Return "string length function"
    Case C_STRING_KIND_STRCPY, C_STRING_KIND_STRNCPY, _
         C_STRING_KIND_STPCPY, C_STRING_KIND_STRLCPY
        Return "string copy function"
    Case C_STRING_KIND_STRCAT, C_STRING_KIND_STRNCAT, C_STRING_KIND_STRLCAT
        Return "string concatenation function"
    Case C_STRING_KIND_STRCMP, C_STRING_KIND_STRNCMP
        Return "string comparison function"
    Case C_STRING_KIND_STRSEP
        Return "string separation function"
    Case C_STRING_KIND_STRXFRM
        Return "locale transformation function"
    End Select
    Return "C library function"
End Function

'' -------------------------------------------------------------------------
'' Null, non-string and bad-size checks
'' -------------------------------------------------------------------------

Private Function CStringSizeOrdinal(ByVal KindValue As UByte) As Integer
    Select Case KindValue
    Case C_STRING_KIND_MEMCPY, C_STRING_KIND_MEMPCPY, _
         C_STRING_KIND_MEMMOVE, C_STRING_KIND_MEMCMP, C_STRING_KIND_MEMSET, _
         C_STRING_KIND_STRNCPY, C_STRING_KIND_STRLCPY, _
         C_STRING_KIND_STRNCAT, C_STRING_KIND_STRLCAT, _
         C_STRING_KIND_STRNCMP, _
         C_STRING_KIND_STRXFRM, C_STRING_KIND_BCOPY, C_STRING_KIND_BCMP
        Return 2
    Case C_STRING_KIND_STRNLEN, C_STRING_KIND_BZERO
        Return 1
    End Select
    Return -1
End Function

Private Function CStringPointerMask(ByVal KindValue As UByte) As ULongInt
    Select Case KindValue
    Case C_STRING_KIND_MEMCPY, C_STRING_KIND_MEMPCPY, _
         C_STRING_KIND_MEMMOVE, C_STRING_KIND_MEMCMP, _
         C_STRING_KIND_STRCPY, C_STRING_KIND_STRNCPY, _
         C_STRING_KIND_STPCPY, C_STRING_KIND_STRLCPY, _
         C_STRING_KIND_STRCAT, C_STRING_KIND_STRNCAT, _
         C_STRING_KIND_STRLCAT, C_STRING_KIND_STRCMP, _
         C_STRING_KIND_STRNCMP, C_STRING_KIND_STRSEP, _
         C_STRING_KIND_STRXFRM, C_STRING_KIND_BCOPY, C_STRING_KIND_BCMP
        Return 3
    Case C_STRING_KIND_MEMSET, C_STRING_KIND_STRLEN, _
         C_STRING_KIND_STRNLEN, C_STRING_KIND_BZERO
        Return 1
    End Select
    Return 0
End Function

Private Function CStringZeroSizeExemptMask(ByVal KindValue As UByte) As ULongInt
    Select Case KindValue
    Case C_STRING_KIND_MEMCPY, C_STRING_KIND_MEMPCPY, _
         C_STRING_KIND_MEMMOVE, C_STRING_KIND_MEMCMP, _
         C_STRING_KIND_MEMSET, C_STRING_KIND_BCOPY, _
         C_STRING_KIND_BCMP, C_STRING_KIND_BZERO
        Return CStringPointerMask(KindValue)
    Case C_STRING_KIND_STRNLEN
        Return 1
    Case C_STRING_KIND_STRXFRM
        '' strxfrm always reads the source, but a zero size permits a null
        '' destination because no output bytes are written.
        Return 1
    End Select
    Return 0
End Function

Private Function CStringStringMask(ByVal KindValue As UByte) As ULongInt
    Select Case KindValue
    Case C_STRING_KIND_STRLEN, C_STRING_KIND_STRNLEN
        Return 1
    Case C_STRING_KIND_STRCPY, C_STRING_KIND_STRNCPY, _
         C_STRING_KIND_STPCPY, C_STRING_KIND_STRLCPY, _
         C_STRING_KIND_STRCAT, C_STRING_KIND_STRNCAT, _
         C_STRING_KIND_STRLCAT, C_STRING_KIND_STRCMP, _
         C_STRING_KIND_STRNCMP
        Return 3
    Case C_STRING_KIND_STRSEP
        Return 2
    Case C_STRING_KIND_STRXFRM
        Return 2
    End Select
    Return 0
End Function

Private Function CStringScalarIntegerSymbol(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
           .ByteOffset <> 0 OrElse .SymbolId < 1 OrElse _
           .SymbolId > UBound(ContractSymbols) Then Return 0
        Dim As LongInt SymbolId = .SymbolId
        With ContractSymbols(SymbolId)
            Dim As LongInt RejectedAttributes = _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               (.DataTypeId And &H1E0) <> 0 OrElse .ArrayRank <> 0 OrElse _
               (.Attributes And RejectedAttributes) <> 0 OrElse _
               Schema20Choice(LCase(.TypeText), _
                   "|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|") = 0 Then _
                Return 0
        End With
        Return SymbolId
    End With
End Function

Private Function CStringKnownInteger(ByVal NodeId As LongInt, _
    ByRef Magnitude As ULongInt, ByRef NegativeValue As Integer, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Magnitude = 0: NegativeValue = 0: Known = 0
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        Known = -1: Return -1
    End If
    Dim As LongInt SymbolId = CStringScalarIntegerSymbol(NodeId, WorkLeft)
    If WorkLeft < 0 Then
        FailureText = "C string integer-alias budget exceeded": Return 0
    End If
    If SymbolId = 0 Then Return -1
    Dim As LongInt InitializerAssignment = _
        ContractSymbols(SymbolId).InitializerAssignmentId
    Dim As LongInt InitializerNode = ContractSymbols(SymbolId).InitializerNodeId
    If InitializerAssignment < 1 OrElse _
       InitializerAssignment > UBound(ContractNodes) Then _
        Return -1
    If InitializerNode = 0 Then _
        InitializerNode = ContractNodes(InitializerAssignment).RightId
    If InitializerNode < 1 OrElse InitializerNode > UBound(ContractNodes) Then _
        Return -1

    '' A single compiler-identified initializer is immutable for this query.
    '' Any later assignment, address exposure or ByRef argument makes the
    '' source variable unsuitable for constant propagation.
    Dim As Integer AssignmentCount
    For CurrentId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "C string integer-alias scan budget exceeded", FailureText) = 0 Then _
            Return 0
        With ContractNodes(CurrentId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               CStringScalarIntegerSymbol(.LeftId, WorkLeft) = SymbolId Then
                AssignmentCount += 1
                If CurrentId <> InitializerAssignment Then Return -1
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   CStringScalarIntegerSymbol(.LeftId, WorkLeft) = SymbolId Then
                Return -1
            ElseIf .ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT AndAlso _
                   CStringScalarIntegerSymbol(.LeftId, WorkLeft) = SymbolId Then
                Dim As LongInt CallId = .ParentId
                Do While CallId > 0 AndAlso _
                         ContractNodes(CallId).ClassId = _
                            POINTER_FLOW_NODE_CLASS_ARGUMENT
                    If SemanticValueSpendWork(WorkLeft, _
                       "C string integer-alias call budget exceeded", _
                       FailureText) = 0 Then Return 0
                    CallId = ContractNodes(CallId).ParentId
                Loop
                If MemorySemanticByValue(CurrentId, CallId, WorkLeft) = 0 Then _
                    Return -1
            End If
        End With
        If WorkLeft < 0 Then
            FailureText = "C string integer-alias budget exceeded": Return 0
        End If
    Next CurrentId
    If AssignmentCount <> 1 OrElse _
       ContractNodes(InitializerAssignment).InitializationFlag = 0 Then Return -1
    If MemorySizeInteger(InitializerNode, Magnitude, NegativeValue) Then _
        Known = -1
    Return -1
End Function

Private Function CStringKnownSize(ByRef Context As CStringContext, _
    ByRef CallValue As CStringCall, ByRef Magnitude As ULongInt, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Magnitude = 0: Known = 0
    Dim As Integer Ordinal = CStringSizeOrdinal(CallValue.Kind)
    If Ordinal < 0 Then Return -1
    Dim As SemanticExpressionFact Fact
    Dim As LongInt NodeId
    If CStringArgument(Context, CallValue.CallSlot, Ordinal, Fact, NodeId, _
       WorkLeft, FailureText) = 0 Then Return 0
    Dim As Integer NegativeValue
    If CStringKnownInteger(NodeId, Magnitude, NegativeValue, Known, WorkLeft, _
       FailureText) = 0 Then Return 0
    If Known Then
        If NegativeValue AndAlso Magnitude <> 0 Then Return -1
    End If
    Return -1
End Function

Private Function CStringKnownMemoryBytes(ByRef Context As CStringContext, _
    ByRef CallValue As CStringCall, ByRef ByteCount As ULongInt, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If CStringKnownSize(Context, CallValue, ByteCount, Known, WorkLeft, _
       FailureText) = 0 OrElse Known = 0 Then _
        Return IIf(Len(FailureText), 0, -1)
    If Left(CallValue.AliasText, 4) <> "wmem" Then Return -1

    Dim As LongInt CallRow = Context.Calls.Nodes( _
        CallValue.CallSlot).RowIndex
    Dim As LongInt ModuleOrdinal = Schema27Rows(CallRow).ModuleOrdinal
    Dim As LongInt ContextRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
    Dim As LongInt WideBytes = Schema27Number(ContextRow, 8)
    If ContextRow = 0 OrElse _
       (WideBytes <> 1 AndAlso WideBytes <> 2 AndAlso _
        WideBytes <> 4 AndAlso WideBytes <> 8) Then
        FailureText = "C string target wide-character width is unavailable"
        Return 0
    End If
    If ByteCount > &HFFFFFFFFFFFFFFFFULL \ CULngInt(WideBytes) Then
        '' An overflowing element count cannot describe a bounded fixed range.
        '' Leave it to the existing bounds policies instead of wrapping here.
        Known = 0: ByteCount = 0
        Return -1
    End If
    ByteCount *= CULngInt(WideBytes)
    Return -1
End Function

Private Function CStringCheckNullArguments(ByRef Context As CStringContext, _
    ByRef CallValue As CStringCall, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As ULongInt SizeValue
    Dim As Integer SizeKnown
    If CStringKnownSize(Context, CallValue, SizeValue, SizeKnown, WorkLeft, _
       FailureText) = 0 Then Return 0
    Dim As Integer ZeroSize = (SizeKnown AndAlso SizeValue = 0)
    Dim As ULongInt ExemptMask = CStringZeroSizeExemptMask(CallValue.Kind)
    Dim As ULongInt Mask = CStringPointerMask(CallValue.Kind)
    For Ordinal As Integer = 0 To 15
        If (Mask And (CULngInt(1) Shl Ordinal)) = 0 Then Continue For
        If ZeroSize AndAlso _
           (ExemptMask And (CULngInt(1) Shl Ordinal)) Then Continue For
        Dim As SemanticExpressionFact Fact
        Dim As LongInt NodeId
        If CStringArgument(Context, CallValue.CallSlot, Ordinal, Fact, NodeId, _
           WorkLeft, FailureText) = 0 Then Return 0
        If PointerFlowZero(NodeId, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "C string null-value budget exceeded": Return 0
            Continue For
        End If
        Dim As String RuleText = "FBL-API-029", CategoryText = "api"
        Dim As String MessageText = "Null pointer passed as " + _
            CStringOrdinal(Ordinal + 1) + " argument to " + _
            CStringFunctionDescription(CallValue.Kind) + "."
        If CStringRememberFinding(Findings(), FindingCount, Fact, RuleText, _
           CategoryText, MessageText, WorkLeft, FailureText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function CStringCheckNonStringArguments(ByRef Context As CStringContext, _
    ByRef CallValue As CStringCall, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As ULongInt SizeValue
    Dim As Integer SizeKnown
    If CStringKnownSize(Context, CallValue, SizeValue, SizeKnown, WorkLeft, _
       FailureText) = 0 Then Return 0
    Dim As Integer ZeroSize = (SizeKnown AndAlso SizeValue = 0)
    Dim As ULongInt ExemptMask = CStringZeroSizeExemptMask(CallValue.Kind)
    Dim As ULongInt Mask = CStringStringMask(CallValue.Kind)
    For Ordinal As Integer = 0 To 15
        If (Mask And (CULngInt(1) Shl Ordinal)) = 0 Then Continue For
        If ZeroSize AndAlso _
           (ExemptMask And (CULngInt(1) Shl Ordinal)) Then Continue For
        Dim As SemanticExpressionFact Fact
        Dim As LongInt NodeId, ProcedureId
        If CStringArgument(Context, CallValue.CallSlot, Ordinal, Fact, NodeId, _
           WorkLeft, FailureText) = 0 OrElse _
           CStringProcedureAddress(Fact, ProcedureId, WorkLeft, FailureText) = 0 Then _
            Return 0
        If ProcedureId = 0 Then Continue For
        Dim As String ProcedureName = ContractSymbols(ProcedureId).NameText
        If Len(ProcedureName) = 0 Then ProcedureName = "<anonymous>"
        Dim As String RuleText = "FBL-STR-023", CategoryText = "string"
        Dim As String MessageText = "Argument to " + _
            CStringFunctionDescription(CallValue.Kind) + _
            " is the address of the procedure '" + ProcedureName + _
            "', which is not a NUL-terminated string."
        If CStringRememberFinding(Findings(), FindingCount, Fact, RuleText, _
           CategoryText, MessageText, WorkLeft, FailureText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function CStringBadStrncatSize(ByRef Context As CStringContext, _
    ByRef SizeFact As SemanticExpressionFact, _
    ByRef DestinationFact As SemanticExpressionFact, _
    ByRef SourceFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If CStringDirectSizeQueryMatches(SizeFact, DestinationFact, WorkLeft, _
       FailureText) OrElse CStringDirectSizeQueryMatches(SizeFact, SourceFact, _
       WorkLeft, FailureText) Then Return -1
    If Len(FailureText) Then Return 0
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(SizeFact, Current, WorkLeft) = 0 Then
        FailureText = "C string size expression grouping is unavailable": Return 0
    End If
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Current, Operation) = 0 OrElse _
       Operation.Family <> "binary" OrElse _
       Operation.OperatorText <> "subtract" Then Return 0
    If CStringDirectSizeQueryMatches(Operation.OriginalLeft, DestinationFact, _
       WorkLeft, FailureText) = 0 Then Return 0
    If Len(FailureText) Then Return 0
    If CStringLiteralOne(Operation.OriginalRight, WorkLeft) Then Return -1
    Return CStringLengthCallMatches(Context, Operation.OriginalRight, _
        DestinationFact, WorkLeft, FailureText)
End Function

Private Function CStringCheckBadSize(ByRef Context As CStringContext, _
    ByRef CallValue As CStringCall, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If CallValue.Kind <> C_STRING_KIND_STRNCAT AndAlso _
       CallValue.Kind <> C_STRING_KIND_STRLCPY AndAlso _
       CallValue.Kind <> C_STRING_KIND_STRLCAT Then Return -1
    Dim As SemanticExpressionFact DestinationFact, SourceFact, SizeFact
    Dim As LongInt DestinationNode, SourceNode, SizeNode
    If CStringArgument(Context, CallValue.CallSlot, 0, DestinationFact, _
       DestinationNode, WorkLeft, FailureText) = 0 OrElse _
       CStringArgument(Context, CallValue.CallSlot, 1, SourceFact, _
       SourceNode, WorkLeft, FailureText) = 0 OrElse _
       CStringArgument(Context, CallValue.CallSlot, 2, SizeFact, _
       SizeNode, WorkLeft, FailureText) = 0 Then Return 0
    Dim As Integer BadSize
    Dim As String MessageText
    If CallValue.Kind = C_STRING_KIND_STRNCAT Then
        BadSize = CStringBadStrncatSize(Context, SizeFact, DestinationFact, _
            SourceFact, _
            WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If BadSize Then
            MessageText = "Potential buffer overflow in strncat size argument; " + _
                "use the remaining destination capacity after its current " + _
                "length and the terminating NUL."
        End If
    Else
        Dim As CStringStorage Storage
        Dim As Integer StorageKnown, NegativeValue, SizeKnown
        Dim As ULongInt SizeValue
        If CStringFixedStorage(DestinationFact, Storage, StorageKnown, _
           WorkLeft, FailureText) = 0 OrElse Len(FailureText) Then Return 0
        If CStringKnownInteger(SizeNode, SizeValue, NegativeValue, SizeKnown, _
           WorkLeft, FailureText) = 0 Then Return 0
        If StorageKnown AndAlso SizeKnown AndAlso NegativeValue = 0 AndAlso _
           SizeValue > Storage.RemainingBytes Then
            BadSize = -1
            MessageText = "The third argument to " + CallValue.AliasText + _
                " permits " + LTrim(Str(SizeValue)) + _
                " byte(s), but only " + LTrim(Str(Storage.RemainingBytes)) + _
                " byte(s) remain in the fixed destination; use its remaining " + _
                "capacity or less."
        End If
    End If
    If BadSize = 0 Then Return -1
    Dim As String RuleText = "FBL-API-029", CategoryText = "api"
    Return CStringRememberFinding(Findings(), FindingCount, SizeFact, RuleText, _
        CategoryText, MessageText, WorkLeft, FailureText)
End Function

'' -------------------------------------------------------------------------
'' Path-sensitive initialized-byte transfer
'' -------------------------------------------------------------------------

Private Function CStringReadMask(ByVal KindValue As UByte) As ULongInt
    Select Case KindValue
    Case C_STRING_KIND_MEMCPY, C_STRING_KIND_MEMPCPY, _
         C_STRING_KIND_MEMMOVE
        Return 2
    Case C_STRING_KIND_MEMCMP, C_STRING_KIND_BCMP
        Return 3
    Case C_STRING_KIND_BCOPY
        Return 1
    End Select
    Return 0
End Function

Private Function CStringWriteMask(ByVal KindValue As UByte) As ULongInt
    Select Case KindValue
    Case C_STRING_KIND_MEMCPY, C_STRING_KIND_MEMPCPY, _
         C_STRING_KIND_MEMMOVE, C_STRING_KIND_MEMSET, C_STRING_KIND_BZERO
        Return 1
    Case C_STRING_KIND_BCOPY
        Return 2
    End Select
    Return 0
End Function

Private Function CStringRangeMask(ByVal LowBit As Integer, _
    ByVal HighBit As Integer) As ULongInt
    Dim As Integer WidthValue = HighBit - LowBit + 1
    If WidthValue >= 64 Then Return &HFFFFFFFFFFFFFFFFULL
    Return ((CULngInt(1) Shl WidthValue) - 1) Shl LowBit
End Function

Private Function CStringSetByteRange(Bits() As ULongInt, _
    ByVal ByteOffset As ULongInt, ByVal ByteCount As ULongInt, _
    ByVal TotalBytes As ULongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If ByteCount = 0 Then Return -1
    If ByteOffset >= TotalBytes OrElse ByteCount > TotalBytes - ByteOffset Then
        FailureText = "C string byte write exceeds fixed storage": Return 0
    End If
    Dim As ULongInt LastByte = ByteOffset + ByteCount - 1
    Dim As ULongInt FirstWord = ByteOffset \ 64, LastWord = LastByte \ 64
    For WordIndex As ULongInt = FirstWord To LastWord
        If SemanticValueSpendWork(WorkLeft, _
           "C string byte-write budget exceeded", FailureText) = 0 Then Return 0
        If WordIndex > CULngInt(UBound(Bits)) Then
            FailureText = "C string byte state is undersized": Return 0
        End If
        Dim As Integer LowBit = 0, HighBit = 63
        If WordIndex = FirstWord Then LowBit = CInt(ByteOffset And 63)
        If WordIndex = LastWord Then HighBit = CInt(LastByte And 63)
        Bits(CLngInt(WordIndex)) Or= CStringRangeMask(LowBit, HighBit)
    Next WordIndex
    Return -1
End Function

Private Function CStringFirstMissingByte(Bits() As ULongInt, _
    ByVal ByteOffset As ULongInt, ByVal ByteCount As ULongInt, _
    ByVal TotalBytes As ULongInt, ByRef MissingByte As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    MissingByte = 0
    If ByteCount = 0 Then Return 0
    If ByteOffset >= TotalBytes OrElse ByteCount > TotalBytes - ByteOffset Then
        FailureText = "C string byte read exceeds fixed storage": Return 0
    End If
    Dim As ULongInt LastByte = ByteOffset + ByteCount - 1
    Dim As ULongInt FirstWord = ByteOffset \ 64, LastWord = LastByte \ 64
    For WordIndex As ULongInt = FirstWord To LastWord
        If SemanticValueSpendWork(WorkLeft, _
           "C string byte-read budget exceeded", FailureText) = 0 Then Return 0
        If WordIndex > CULngInt(UBound(Bits)) Then
            FailureText = "C string byte state is undersized": Return 0
        End If
        Dim As Integer LowBit = 0, HighBit = 63
        If WordIndex = FirstWord Then LowBit = CInt(ByteOffset And 63)
        If WordIndex = LastWord Then HighBit = CInt(LastByte And 63)
        Dim As ULongInt RequiredMask = CStringRangeMask(LowBit, HighBit)
        Dim As ULongInt MissingMask = RequiredMask And Not Bits(CLngInt(WordIndex))
        If MissingMask Then
            For BitIndex As Integer = LowBit To HighBit
                If (MissingMask And (CULngInt(1) Shl BitIndex)) Then
                    MissingByte = WordIndex * 64 + CULngInt(BitIndex)
                    Return -1
                End If
            Next BitIndex
        End If
    Next WordIndex
    Return 0
End Function

Private Function CStringCallArgumentStorage(ByRef Context As CStringContext, _
    ByRef CallValue As CStringCall, ByVal Ordinal As Integer, _
    ByRef Fact As SemanticExpressionFact, ByRef Storage As CStringStorage, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt NodeId
    If CStringArgument(Context, CallValue.CallSlot, Ordinal, Fact, NodeId, _
       WorkLeft, FailureText) = 0 Then Return 0
    Dim As CStringStorage FactStorage, NodeStorage
    Dim As Integer FactKnown, NodeKnown
    If CStringFixedStorage(Fact, FactStorage, FactKnown, WorkLeft, _
       FailureText) = 0 Then Return 0
    If CStringStorageForNode(Context, NodeId, NodeStorage, NodeKnown, _
       WorkLeft, FailureText) = 0 Then Return 0
    If FactKnown AndAlso NodeKnown AndAlso _
       CStringSameStorage(FactStorage, NodeStorage) = 0 Then
        FailureText = "C string argument storage observations disagree"
        Return 0
    End If
    If FactKnown Then
        Storage = FactStorage: Known = -1
    ElseIf NodeKnown Then
        Storage = NodeStorage: Known = -1
    Else
        Dim As CStringStorage EmptyStorage
        Storage = EmptyStorage: Known = 0
    End If
    Return -1
End Function

Private Function CStringApplyMemoryCall(ByRef Context As CStringContext, _
    ByRef CallValue As CStringCall, ByRef Analysis As CStringByteAnalysis, _
    Bits() As ULongInt, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As ULongInt ReadMask = CStringReadMask(CallValue.Kind)
    Dim As ULongInt WriteMask = CStringWriteMask(CallValue.Kind)
    If ReadMask = 0 AndAlso WriteMask = 0 Then Return -1
    Dim As ULongInt ByteCount
    Dim As Integer SizeKnown
    If CStringKnownMemoryBytes(Context, CallValue, ByteCount, SizeKnown, WorkLeft, _
       FailureText) = 0 Then Return 0
    If SizeKnown = 0 Then
        FailureText = "C string memory byte count is not constant": Return 0
    End If
    If ByteCount = 0 Then Return -1

    For PassValue As Integer = 0 To 1
        Dim As ULongInt RoleMask = IIf(PassValue = 0, ReadMask, WriteMask)
        For Ordinal As Integer = 0 To 15
            If (RoleMask And (CULngInt(1) Shl Ordinal)) = 0 Then Continue For
            Dim As SemanticExpressionFact Fact
            Dim As CStringStorage Storage
            Dim As Integer StorageKnown
            If CStringCallArgumentStorage(Context, CallValue, Ordinal, Fact, _
               Storage, StorageKnown, WorkLeft, FailureText) = 0 Then Return 0
            If StorageKnown = 0 OrElse Storage.SymbolId <> Analysis.SymbolId Then _
                Continue For
            If ByteCount > Storage.RemainingBytes Then
                FailureText = "C string memory range exceeds fixed storage": Return 0
            End If
            If PassValue = 0 Then
                Dim As ULongInt MissingByte
                If CStringFirstMissingByte(Bits(), Storage.ByteOffset, _
                   ByteCount, Analysis.TotalBytes, MissingByte, WorkLeft, _
                   FailureText) Then
                    If Publish Then
                        Dim As String RuleText = "FBL-MEM-004"
                        Dim As String CategoryText = "memory"
                        Dim As ULongInt RelativeByte = MissingByte - _
                            Storage.ByteOffset
                        Dim As String MessageText = "The " + _
                            CStringOrdinal(Ordinal + 1) + " argument to " + _
                            CallValue.AliasText + " reads byte offset " + _
                            LTrim(Str(RelativeByte)) + _
                            " before that byte is definitely initialized."
                        If CStringRememberFinding(Findings(), FindingCount, _
                           Fact, RuleText, CategoryText, MessageText, WorkLeft, _
                           FailureText) = 0 Then Return 0
                    End If
                ElseIf Len(FailureText) Then
                    Return 0
                End If
            ElseIf CStringSetByteRange(Bits(), Storage.ByteOffset, ByteCount, _
               Analysis.TotalBytes, WorkLeft, FailureText) = 0 Then
                Return 0
            End If
        Next Ordinal
    Next PassValue
    Return -1
End Function

Private Function CStringCandidatePhase(ByRef Context As CStringContext, _
    ByVal SymbolId As LongInt, ByRef PhaseRow As LongInt, _
    ByRef Safe As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    PhaseRow = 0: Safe = -1
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "C string candidate-phase budget exceeded", FailureText) = 0 Then _
            Return 0
        If ContractNodes(NodeId).SymbolId = SymbolId Then
            Dim As LongInt NodePhase = MemorySemanticPhase(NodeId)
            If NodePhase > 0 Then
                If PhaseRow = 0 Then
                    PhaseRow = NodePhase
                ElseIf PhaseRow <> NodePhase Then
                    Safe = 0: Return -1
                End If
            End If
        End If
    Next NodeId
    If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then Safe = 0: Return -1
    If PhaseRow > UBound(Context.UnknownPhases) OrElse _
       Context.UnknownPhases(PhaseRow) Then Safe = 0: Return -1

    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C string candidate-block budget exceeded", FailureText) = 0 Then _
            Return 0
        If Context.Blocks(Slot).HasEmbeddedAssembly OrElse _
           (Context.Blocks(Slot).HasOpaqueFlow AndAlso _
            Context.Blocks(Slot).EmbeddedBound = 0) Then
            Safe = 0: Return -1
        End If
        Slot = Context.NextBlocks(Slot)
    Loop

    '' IIf is merged explicitly below. Other embedded transfers can skip a
    '' later write inside one lowered root, so this first implementation does
    '' not claim a definite byte state for those procedures.
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If ContractNodes(NodeId).BranchTargetId > 0 AndAlso _
           ContractNodes(NodeId).RootId <> NodeId AndAlso _
           ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As LongInt RootId = ContractNodes(NodeId).RootId
            If RootId > 0 AndAlso RootId <= UBound(Context.BlockSlots) Then
                Slot = Context.BlockSlots(RootId)
                If Slot > 0 AndAlso Context.Blocks(Slot).PhaseRow = PhaseRow Then _
                    Safe = 0: Return -1
            End If
        End If
    Next NodeId
    Return -1
End Function

Private Function CStringCandidateCallsSafe(ByRef Context As CStringContext, _
    ByRef Analysis As CStringByteAnalysis, ByRef Safe As Integer, _
    ByRef HasRead As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Safe = -1: HasRead = 0
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "C string candidate-call budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        Dim As LongInt CallNode = Schema27Number(CallRow, 1)
        Dim As LongInt SelectedIndex
        If CallNode > 0 AndAlso CallNode <= UBound(Context.SelectedCallByNode) Then _
            SelectedIndex = Context.SelectedCallByNode(CallNode)
        If SelectedIndex > 0 Then
            Dim As CStringCall CallValue = Context.SelectedCalls(SelectedIndex)
            Dim As ULongInt RoleMask = CStringReadMask(CallValue.Kind) Or _
                CStringWriteMask(CallValue.Kind)
            Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
            Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
            Dim As LongInt ArgumentCount = Schema27Number(ProcedureRow, 4)
            For Ordinal As Integer = 0 To ArgumentCount - 1
                Dim As SemanticExpressionFact Fact
                Dim As CStringStorage Storage
                Dim As Integer StorageKnown
                If CStringCallArgumentStorage(Context, CallValue, Ordinal, _
                   Fact, Storage, StorageKnown, WorkLeft, FailureText) = 0 Then _
                    Return 0
                If StorageKnown = 0 OrElse _
                   Storage.SymbolId <> Analysis.SymbolId Then Continue For
                If (RoleMask And (CULngInt(1) Shl Ordinal)) = 0 Then
                    Safe = 0: Return -1
                End If
                Dim As ULongInt ByteCount
                Dim As Integer SizeKnown
                If CStringKnownMemoryBytes(Context, CallValue, ByteCount, SizeKnown, _
                   WorkLeft, FailureText) = 0 Then Return 0
                If SizeKnown = 0 OrElse ByteCount > Storage.RemainingBytes Then
                    Safe = 0: Return -1
                End If
                If (CStringReadMask(CallValue.Kind) And _
                   (CULngInt(1) Shl Ordinal)) Then HasRead = -1
            Next Ordinal
        Else
            Dim As LongInt ArgumentSlot = Context.Calls.Nodes(CallSlot).RightSlot
            Do While ArgumentSlot > 0
                If SemanticValueSpendWork(WorkLeft, _
                   "C string opaque-call budget exceeded", FailureText) = 0 Then _
                    Return 0
                Dim As LongInt ValueSlot = _
                    Context.Calls.Nodes(ArgumentSlot).LeftSlot
                If ValueSlot < 1 OrElse ValueSlot > Context.Calls.NodeCount Then
                    FailureText = "C string opaque call argument is invalid"
                    Return 0
                End If
                Dim As LongInt ValueNode = Schema27Number( _
                    Context.Calls.Nodes(ValueSlot).RowIndex, 1)
                Dim As CStringStorage FactStorage, NodeStorage, Storage
                Dim As Integer FactKnown, NodeKnown, StorageKnown
                Dim As SemanticExpressionFact Fact
                Dim As LongInt ArgumentNode = Schema27Number( _
                    Context.Calls.Nodes(ArgumentSlot).RowIndex, 1)
                If SemanticCallArgumentInput(ArgumentNode, Fact) Then
                    If CStringFixedStorage(Fact, FactStorage, FactKnown, _
                       WorkLeft, FailureText) = 0 Then Return 0
                End If
                If CStringStorageForNode(Context, ValueNode, NodeStorage, _
                   NodeKnown, WorkLeft, FailureText) = 0 Then Return 0
                If FactKnown AndAlso NodeKnown AndAlso _
                   CStringSameStorage(FactStorage, NodeStorage) = 0 Then
                    FailureText = "C string opaque argument storage disagrees"
                    Return 0
                End If
                If FactKnown Then
                    Storage = FactStorage: StorageKnown = -1
                ElseIf NodeKnown Then
                    Storage = NodeStorage: StorageKnown = -1
                End If
                If StorageKnown AndAlso Storage.SymbolId = Analysis.SymbolId Then
                    Safe = 0: Return -1
                End If
                ArgumentSlot = Context.Calls.Nodes(ArgumentSlot).RightSlot
            Loop
        End If
    Next CallSlot
    Return -1
End Function

Private Function CStringEvaluateBytes(ByVal NodeId As LongInt, _
    ByRef Context As CStringContext, ByRef Analysis As CStringByteAnalysis, _
    Bits() As ULongInt, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       Depth > C_STRING_EXPRESSION_DEPTH_LIMIT Then
        FailureText = "C string evaluation node is invalid or too deep": Return 0
    End If
    If SemanticValueSpendWork(WorkLeft, _
       "C string byte-evaluation budget exceeded", FailureText) = 0 Then Return 0

    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
        Do While EdgeRow > 0
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
            Case "true": TrueId = Schema27Number(EdgeRow, 2)
            Case "false": FalseId = Schema27Number(EdgeRow, 2)
            End Select
            EdgeRow = Context.NextEvaluationEdges(EdgeRow)
        Loop
        If ConditionId = 0 OrElse TrueId = 0 OrElse FalseId = 0 Then
            FailureText = "C string IIf evaluation is incomplete": Return 0
        End If
        If CStringEvaluateBytes(ConditionId, Context, Analysis, Bits(), _
           Findings(), FindingCount, Publish, WorkLeft, FailureText, _
           Depth + 1) = 0 Then Return 0
        Dim As ULongInt TrueBits(), FalseBits()
        ReDim TrueBits(0 To Analysis.WordCount - 1)
        ReDim FalseBits(0 To Analysis.WordCount - 1)
        For WordIndex As LongInt = 0 To Analysis.WordCount - 1
            TrueBits(WordIndex) = Bits(WordIndex)
            FalseBits(WordIndex) = Bits(WordIndex)
        Next WordIndex
        If CStringEvaluateBytes(TrueId, Context, Analysis, TrueBits(), _
           Findings(), FindingCount, Publish, WorkLeft, FailureText, _
           Depth + 1) = 0 OrElse _
           CStringEvaluateBytes(FalseId, Context, Analysis, FalseBits(), _
           Findings(), FindingCount, Publish, WorkLeft, FailureText, _
           Depth + 1) = 0 Then Return 0
        For WordIndex As LongInt = 0 To Analysis.WordCount - 1
            Bits(WordIndex) = TrueBits(WordIndex) And FalseBits(WordIndex)
        Next WordIndex
        Return -1
    End If

    Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
    Do While EdgeRow > 0
        If CStringEvaluateBytes(Schema27Number(EdgeRow, 2), Context, _
           Analysis, Bits(), Findings(), FindingCount, Publish, WorkLeft, _
           FailureText, Depth + 1) = 0 Then Return 0
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop

    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
        Dim As CStringStorage Storage
        Dim As Integer StorageKnown
        If CStringStorageForNodeDirect(Context, ContractNodes(NodeId).LeftId, _
           Storage, StorageKnown, WorkLeft, FailureText) = 0 Then Return 0
        If StorageKnown AndAlso Storage.SymbolId = Analysis.SymbolId Then
            If CStringSetByteRange(Bits(), Storage.ByteOffset, _
               CULngInt(Storage.ElementBytes), Analysis.TotalBytes, WorkLeft, _
               FailureText) = 0 Then Return 0
        End If
    End If
    If NodeId <= UBound(Context.SelectedCallByNode) Then
        Dim As LongInt SelectedIndex = Context.SelectedCallByNode(NodeId)
        If SelectedIndex > 0 Then
            If CStringApplyMemoryCall(Context, _
               Context.SelectedCalls(SelectedIndex), Analysis, Bits(), _
               Findings(), FindingCount, Publish, WorkLeft, FailureText) = 0 Then _
                Return 0
        End If
    End If
    Return -1
End Function

Private Function CStringLoadIncoming(ByRef Analysis As CStringByteAnalysis, _
    ByVal Slot As LongInt, Bits() As ULongInt, _
    ByRef FailureText As String) As Integer
    If Slot < 1 OrElse Slot > UBound(Analysis.Present) OrElse _
       Analysis.Present(Slot) = 0 Then Return 0
    Dim As ULongInt BaseIndex = CULngInt(Slot) * CULngInt(Analysis.WordCount)
    For WordIndex As LongInt = 0 To Analysis.WordCount - 1
        If BaseIndex + CULngInt(WordIndex) > _
           CULngInt(UBound(Analysis.IncomingBits)) Then
            FailureText = "C string incoming byte state is invalid": Return 0
        End If
        Bits(WordIndex) = Analysis.IncomingBits( _
            CLngInt(BaseIndex + CULngInt(WordIndex)))
    Next WordIndex
    Return -1
End Function

Private Function CStringJoinIncoming(ByRef Analysis As CStringByteAnalysis, _
    ByVal TargetSlot As LongInt, Bits() As ULongInt, _
    ByRef Changed As Integer, ByRef FailureText As String) As Integer
    Changed = 0
    If TargetSlot < 1 OrElse TargetSlot > UBound(Analysis.Present) Then
        FailureText = "C string target block is invalid": Return 0
    End If
    Dim As ULongInt BaseIndex = CULngInt(TargetSlot) * _
        CULngInt(Analysis.WordCount)
    If Analysis.Present(TargetSlot) = 0 Then
        Analysis.Present(TargetSlot) = 1: Changed = -1
        For WordIndex As LongInt = 0 To Analysis.WordCount - 1
            Analysis.IncomingBits(CLngInt(BaseIndex + WordIndex)) = _
                Bits(WordIndex)
        Next WordIndex
        Return -1
    End If
    For WordIndex As LongInt = 0 To Analysis.WordCount - 1
        Dim As LongInt FlatIndex = CLngInt(BaseIndex + WordIndex)
        Dim As ULongInt Joined = Analysis.IncomingBits(FlatIndex) And _
            Bits(WordIndex)
        If Joined <> Analysis.IncomingBits(FlatIndex) Then
            Analysis.IncomingBits(FlatIndex) = Joined: Changed = -1
        End If
    Next WordIndex
    Return -1
End Function

Private Function CStringAnalyzeCandidate(ByRef Context As CStringContext, _
    ByRef Analysis As CStringByteAnalysis, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If Analysis.WordCount < 1 Then Return -1
    Dim As ULongInt StateWords = CULngInt(Context.BlockCount + 1) * _
        CULngInt(Analysis.WordCount)
    If StateWords = 0 OrElse StateWords > C_STRING_STATE_WORD_LIMIT Then
        FailureText = "C string byte-state storage limit exceeded": Return 0
    End If
    ReDim Analysis.IncomingBits(0 To CLngInt(StateWords) - 1)
    ReDim Analysis.Present(0 To Context.BlockCount)
    ReDim Analysis.Queued(0 To Context.BlockCount)
    ReDim Analysis.Queue(0 To Context.BlockCount)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(Analysis.PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount Then
        FailureText = "C string procedure entry block is unavailable": Return 0
    End If
    Analysis.Present(EntrySlot) = 1
    Analysis.Queue(0) = EntrySlot: Analysis.Queued(EntrySlot) = 1
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Dim As ULongInt Bits()
    ReDim Bits(0 To Analysis.WordCount - 1)
    Do While QueueCount > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C string propagation budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt Slot = Analysis.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Analysis.Queue) + 1)
        QueueCount -= 1: Analysis.Queued(Slot) = 0
        If CStringLoadIncoming(Analysis, Slot, Bits(), FailureText) = 0 Then _
            Return 0
        Dim As LongInt RootNode = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        If CStringEvaluateBytes(RootNode, Context, Analysis, Bits(), _
           Findings(), FindingCount, 0, WorkLeft, FailureText) = 0 Then Return 0
        If Context.Blocks(Slot).Terminates = 0 Then
            Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
            Do While EdgeRow > 0
                Dim As String KindText = Schema27Value(EdgeRow, 4)
                If Schema20Choice(KindText, _
                   "|label|conditional-label|fallthrough|case-label|default-label|") Then
                    Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                    If TargetSlot > 0 AndAlso _
                       Context.Blocks(TargetSlot).PhaseRow = Analysis.PhaseRow Then
                        Dim As Integer Changed
                        If CStringJoinIncoming(Analysis, TargetSlot, Bits(), _
                           Changed, FailureText) = 0 Then Return 0
                        If Changed AndAlso Analysis.Queued(TargetSlot) = 0 Then
                            If QueueCount > UBound(Analysis.Queue) Then
                                FailureText = "C string propagation queue overflow": Return 0
                            End If
                            Analysis.Queue(WriteIndex) = TargetSlot
                            WriteIndex = (WriteIndex + 1) Mod _
                                (UBound(Analysis.Queue) + 1)
                            QueueCount += 1: Analysis.Queued(TargetSlot) = 1
                        End If
                    End If
                End If
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
        End If
    Loop

    Dim As LongInt Slot = Context.FirstBlocks(Analysis.PhaseRow)
    Do While Slot > 0
        If Analysis.Present(Slot) Then
            If CStringLoadIncoming(Analysis, Slot, Bits(), FailureText) = 0 Then _
                Return 0
            Dim As LongInt RootNode = Schema27Number( _
                Context.Blocks(Slot).NodeRow, 1)
            If CStringEvaluateBytes(RootNode, Context, Analysis, Bits(), _
               Findings(), FindingCount, -1, WorkLeft, FailureText) = 0 Then _
                Return 0
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    Return -1
End Function

Private Function CStringCollectUninitialized(ByRef Context As CStringContext, _
    Findings() As CStringFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If RuleIsEnabled("FBL-MEM-004", "memory") = 0 Then Return -1
    If CStringIndexByteGraph(Context, WorkLeft, FailureText) = 0 Then Return 0
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If SemanticValueSpendWork(WorkLeft, _
           "C string candidate inventory budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As CStringStorage Storage
        Dim As Integer IsCandidate
        If CStringCandidateStorage(SymbolId, Storage, IsCandidate, WorkLeft, _
           FailureText) = 0 Then Return 0
        If IsCandidate = 0 Then Continue For
        Dim As CStringByteAnalysis Analysis
        Analysis.SymbolId = SymbolId: Analysis.TotalBytes = Storage.TotalBytes
        Analysis.WordCount = CLngInt((Storage.TotalBytes + 63) \ 64)
        Dim As Integer Safe
        If CStringCandidatePhase(Context, SymbolId, Analysis.PhaseRow, Safe, _
           WorkLeft, FailureText) = 0 Then Return 0
        If Safe = 0 Then Continue For
        Dim As Integer HasRead
        If CStringCandidateCallsSafe(Context, Analysis, Safe, HasRead, _
           WorkLeft, FailureText) = 0 Then Return 0
        If Safe = 0 OrElse HasRead = 0 Then Continue For
        If CStringAnalyzeCandidate(Context, Analysis, Findings(), FindingCount, _
           WorkLeft, FailureText) = 0 Then Return 0
    Next SymbolId
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Path-sensitive null arguments
'' -------------------------------------------------------------------------

Private Function CStringImmutablePointerState(ByVal SymbolId As LongInt, _
    ByRef State As UByte, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    State = C_STRING_POINTER_UNCONSTRAINED: Known = 0
    If Depth > C_STRING_EXPRESSION_DEPTH_LIMIT OrElse SymbolId < 1 OrElse _
       SymbolId > UBound(ContractSymbols) Then Return -1
    With ContractSymbols(SymbolId)
        Dim As LongInt RejectedAttributes = _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           (.DataTypeId And &H1E0) = 0 OrElse .ArrayRank <> 0 OrElse _
           (.Attributes And RejectedAttributes) <> 0 Then Return -1
    End With

    Dim As LongInt InitializerAssignment = _
        ContractSymbols(SymbolId).InitializerAssignmentId
    If InitializerAssignment < 1 OrElse _
       InitializerAssignment > UBound(ContractNodes) Then Return -1
    Dim As LongInt InitializerNode = _
        ContractSymbols(SymbolId).InitializerNodeId
    If InitializerNode = 0 Then _
        InitializerNode = ContractNodes(InitializerAssignment).RightId
    If InitializerNode < 1 OrElse InitializerNode > UBound(ContractNodes) Then _
        Return -1

    Dim As Integer AssignmentCount
    For CurrentId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "C string pointer-alias scan budget exceeded", FailureText) = 0 Then _
            Return 0
        With ContractNodes(CurrentId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
                AssignmentCount += 1
                If CurrentId <> InitializerAssignment Then Return -1
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
                Return -1
            ElseIf .ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT AndAlso _
                   PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
                Dim As LongInt CallId = .ParentId
                Do While CallId > 0 AndAlso _
                         ContractNodes(CallId).ClassId = _
                            POINTER_FLOW_NODE_CLASS_ARGUMENT
                    If SemanticValueSpendWork(WorkLeft, _
                       "C string pointer-alias call budget exceeded", _
                       FailureText) = 0 Then Return 0
                    CallId = ContractNodes(CallId).ParentId
                Loop
                If MemorySemanticByValue(CurrentId, CallId, WorkLeft) = 0 Then _
                    Return -1
            End If
        End With
        If WorkLeft < 0 Then
            FailureText = "C string pointer-alias budget exceeded": Return 0
        End If
    Next CurrentId
    If AssignmentCount <> 1 OrElse _
       ContractNodes(InitializerAssignment).InitializationFlag = 0 Then Return -1

    InitializerNode = MemorySemanticUnwrap(InitializerNode, WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(InitializerNode, Magnitude, NegativeValue) Then
        State = IIf(Magnitude = 0, C_STRING_POINTER_NULL, _
            C_STRING_POINTER_NONNULL)
        Known = -1
        Return -1
    End If
    If ContractNodes(InitializerNode).ClassId = _
       FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
        State = C_STRING_POINTER_NONNULL: Known = -1
        Return -1
    End If
    Dim As LongInt SourceSymbol = PointerFlowVariable(InitializerNode, WorkLeft)
    If SourceSymbol > 0 AndAlso SourceSymbol <> SymbolId Then
        Return CStringImmutablePointerState(SourceSymbol, State, Known, _
            WorkLeft, FailureText, Depth + 1)
    End If
    Return -1
End Function

Private Function CStringPointerSymbolSafe(ByVal SymbolId As LongInt, _
    ByRef Safe As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Safe = -1
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If SemanticValueSpendWork(WorkLeft, _
           "C string pointer-safety budget exceeded", FailureText) = 0 Then _
            Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
                Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
                Dim As LongInt SourceSymbol = PointerFlowVariable(ValueId, WorkLeft)
                If SourceSymbol > 0 AndAlso SourceSymbol <> SymbolId Then
                    Dim As UByte AliasState
                    Dim As Integer AliasKnown
                    If CStringImmutablePointerState(SourceSymbol, AliasState, _
                       AliasKnown, WorkLeft, FailureText) = 0 Then Return 0
                    If AliasKnown = 0 Then Safe = 0: Return -1
                ElseIf ValueId > 0 AndAlso _
                       ContractNodes(ValueId).ClassId = _
                           FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
                       MemorySemanticCall(ValueId) = 0 AndAlso _
                       MemorySizeReallocation(ValueId) = 0 Then
                    Safe = 0: Return -1
                ElseIf SourceSymbol = 0 AndAlso ValueId > 0 AndAlso _
                       (ContractNodes(ValueId).ClassId = _
                            FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
                        ContractNodes(ValueId).ClassId = _
                            FBLINT_SEMANTIC_NODE_CLASS_OFFSET OrElse _
                        ContractNodes(ValueId).ClassId = _
                            FBLINT_SEMANTIC_NODE_CLASS_DEREF) Then
                    Safe = 0: Return -1
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   PointerFlowVariable(.LeftId, WorkLeft) = SymbolId AndAlso _
                   PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then
                Safe = 0: Return -1
            ElseIf .ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT AndAlso _
                   PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
                Dim As LongInt CallId = .ParentId
                Do While CallId > 0 AndAlso _
                         ContractNodes(CallId).ClassId = _
                            POINTER_FLOW_NODE_CLASS_ARGUMENT
                    If SemanticValueSpendWork(WorkLeft, _
                       "C string pointer-safety call budget exceeded", _
                       FailureText) = 0 Then Return 0
                    CallId = ContractNodes(CallId).ParentId
                Loop
                If MemorySemanticByValue(NodeId, CallId, WorkLeft) = 0 Then
                    Safe = 0: Return -1
                End If
            End If
        End With
        If WorkLeft < 0 Then
            FailureText = "C string pointer-safety budget exceeded": Return 0
        End If
    Next NodeId
    Return -1
End Function

Private Function CStringPointerBranchState(ByVal State As UByte, _
    ByVal WantNull As Integer) As UByte
    Dim As UByte Result
    If WantNull Then
        Result = State And C_STRING_POINTER_NULL
        If State And C_STRING_POINTER_UNCONSTRAINED Then _
            Result Or= C_STRING_POINTER_NULL
    Else
        Result = State And C_STRING_POINTER_NONNULL
        If State And C_STRING_POINTER_UNCONSTRAINED Then _
            Result Or= C_STRING_POINTER_NONNULL
    End If
    Return Result
End Function

Private Function CStringObserveNullCall(ByRef Context As CStringContext, _
    ByRef CallValue As CStringCall, ByVal SymbolId As LongInt, _
    ByVal State As UByte, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If (State And C_STRING_POINTER_NULL) = 0 Then Return -1

    '' Keep the zero-count policy identical to the direct-value check. Some
    '' bounded string APIs still inspect strings when their bound is zero.
    Dim As ULongInt SizeValue
    Dim As Integer SizeKnown
    If CStringKnownSize(Context, CallValue, SizeValue, SizeKnown, WorkLeft, _
       FailureText) = 0 Then Return 0
    Dim As Integer ZeroSize = (SizeKnown AndAlso SizeValue = 0)
    Dim As ULongInt ExemptMask = CStringZeroSizeExemptMask(CallValue.Kind)

    Dim As ULongInt Mask = CStringPointerMask(CallValue.Kind)
    For Ordinal As Integer = 0 To 15
        If (Mask And (CULngInt(1) Shl Ordinal)) = 0 Then Continue For
        If ZeroSize AndAlso _
           (ExemptMask And (CULngInt(1) Shl Ordinal)) Then Continue For
        Dim As SemanticExpressionFact Fact
        Dim As LongInt NodeId
        If CStringArgument(Context, CallValue.CallSlot, Ordinal, Fact, NodeId, _
           WorkLeft, FailureText) = 0 Then Return 0
        Dim As LongInt ArgumentSymbol = PointerFlowVariable(NodeId, WorkLeft)
        If WorkLeft < 0 Then
            FailureText = "C string null-flow argument budget exceeded": Return 0
        End If
        If ArgumentSymbol <> SymbolId Then Continue For
        Dim As String RuleText = "FBL-API-029", CategoryText = "api"
        Dim As String MessageText = "Compiler control flow permits a null " + _
            "pointer as the " + CStringOrdinal(Ordinal + 1) + _
            " argument to " + CallValue.AliasText + "."
        If CStringRememberFinding(Findings(), FindingCount, Fact, RuleText, _
           CategoryText, MessageText, WorkLeft, FailureText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function CStringEvaluatePointer(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As CStringContext, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       Depth > C_STRING_EXPRESSION_DEPTH_LIMIT Then
        FailureText = "C string null-flow node is invalid or too deep": Return 0
    End If
    If SemanticValueSpendWork(WorkLeft, _
       "C string null-flow evaluation budget exceeded", FailureText) = 0 Then _
        Return 0

    Dim As UByte State = Incoming
    Dim As UByte ChildTrue, ChildFalse
    Dim As UByte LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow, ChildId

    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        EdgeRow = Context.EvaluationHeads(NodeId)
        Do While EdgeRow > 0
            If SemanticValueSpendWork(WorkLeft, _
               "C string null-flow edge budget exceeded", FailureText) = 0 Then _
                Return 0
            ChildId = Schema27Number(EdgeRow, 2)
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = ChildId
            Case "true": TrueId = ChildId
            Case "false": FalseId = ChildId
            End Select
            EdgeRow = Context.NextEvaluationEdges(EdgeRow)
        Loop
        If ConditionId = 0 OrElse TrueId = 0 OrElse FalseId = 0 Then
            FailureText = "C string null-flow IIf evaluation is incomplete"
            Return 0
        End If
        State = CStringEvaluatePointer(ConditionId, SymbolId, State, Context, _
            Findings(), FindingCount, ChildTrue, ChildFalse, Publish, WorkLeft, _
            FailureText, Depth + 1)
        If Len(FailureText) Then Return 0

        '' The lowered conditional jump names the false arm. Translate that
        '' machine edge back to the source-level IIf arms before evaluating
        '' their effects on the tracked pointer.
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
               ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        Else
            TrueInput = ChildTrue: FalseInput = ChildFalse
        End If
        Dim As UByte TrueOutput = CStringEvaluatePointer(TrueId, SymbolId, _
            TrueInput, Context, Findings(), FindingCount, LeftTrue, LeftFalse, _
            Publish, WorkLeft, FailureText, Depth + 1)
        If Len(FailureText) Then Return 0
        Dim As UByte FalseOutput = CStringEvaluatePointer(FalseId, SymbolId, _
            FalseInput, Context, Findings(), FindingCount, RightTrue, _
            RightFalse, Publish, WorkLeft, FailureText, Depth + 1)
        If Len(FailureText) Then Return 0
        TrueStates = LeftTrue Or RightTrue
        FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    '' EV edges preserve compiler load order. This matters when an argument
    '' expression assigns the same local pointer before the selected call.
    EdgeRow = Context.EvaluationHeads(NodeId)
    Do While EdgeRow > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C string null-flow edge budget exceeded", FailureText) = 0 Then _
            Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = CStringEvaluatePointer(ChildId, SymbolId, State, Context, _
            Findings(), FindingCount, ChildTrue, ChildFalse, Publish, WorkLeft, _
            FailureText, Depth + 1)
        If Len(FailureText) Then Return 0
        If ChildId = ContractNodes(NodeId).LeftId Then
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        End If
        If ChildId = ContractNodes(NodeId).RightId Then
            RightTrue = ChildTrue: RightFalse = ChildFalse
        End If
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop

    If NodeId <= UBound(Context.SelectedCallByNode) Then
        Dim As LongInt SelectedIndex = Context.SelectedCallByNode(NodeId)
        If SelectedIndex > 0 AndAlso Publish Then
            If CStringObserveNullCall(Context, _
               Context.SelectedCalls(SelectedIndex), SymbolId, State, _
               Findings(), FindingCount, WorkLeft, FailureText) = 0 Then Return 0
        End If
    End If

    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
           PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
            Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            Dim As LongInt SourceSymbol = PointerFlowVariable(ValueId, WorkLeft)
            If SourceSymbol = SymbolId Then
                '' A direct self-assignment preserves the established state.
            ElseIf SourceSymbol > 0 Then
                Dim As UByte AliasState
                Dim As Integer AliasKnown
                If CStringImmutablePointerState(SourceSymbol, AliasState, _
                   AliasKnown, WorkLeft, FailureText) = 0 Then Return 0
                If AliasKnown Then
                    State = AliasState
                Else
                    '' Mutable and otherwise relational pointer aliases require
                    '' multi-symbol propagation. Refuse to infer their value.
                    State = C_STRING_POINTER_UNCONSTRAINED
                End If
            ElseIf MemorySizeInteger(ValueId, Magnitude, NegativeValue) Then
                If Magnitude = 0 Then
                    State = C_STRING_POINTER_NULL
                Else
                    State = C_STRING_POINTER_NONNULL
                End If
            ElseIf ValueId > 0 AndAlso _
                   ContractNodes(ValueId).ClassId = _
                       FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                State = C_STRING_POINTER_NONNULL
            Else
                '' Calls, foreign pointer values and unmodelled expressions do
                '' not prove either concrete alternative.
                State = C_STRING_POINTER_UNCONSTRAINED
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If DestinationId > 0 AndAlso _
               ContractNodes(DestinationId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
               PointerFlowVariable(ContractNodes(DestinationId).LeftId, _
                   WorkLeft) = SymbolId Then
                State = C_STRING_POINTER_UNCONSTRAINED
                Dim As ULongInt Bytes
                Dim As Integer NegativeValue
                If .IsZeroFill AndAlso .FillByte = 0 Then
                    If .MemoryBytes = ContractSymbols(SymbolId).ElementBytes Then
                        State = C_STRING_POINTER_NULL
                    ElseIf MemorySizeInteger(.RightId, Bytes, NegativeValue) AndAlso _
                           NegativeValue = 0 AndAlso _
                           Bytes = ContractSymbols(SymbolId).ElementBytes Then
                        State = C_STRING_POINTER_NULL
                    End If
                End If
            End If
        ElseIf MemoryRawOperation(NodeId) > 0 Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap( _
                MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            If DestinationId > 0 AndAlso _
               ContractNodes(DestinationId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
               PointerFlowVariable(ContractNodes(DestinationId).LeftId, _
                   WorkLeft) = SymbolId Then
                State = C_STRING_POINTER_UNCONSTRAINED
                Dim As ULongInt Bytes
                Dim As Integer NegativeValue
                If MemoryRawOperation(NodeId) <= 2 AndAlso _
                   PointerFlowZero(MemorySizeArgument(NodeId, 1, WorkLeft), _
                       WorkLeft) AndAlso _
                   MemorySizeInteger(MemorySizeArgument(NodeId, 2, WorkLeft), _
                       Bytes, NegativeValue) AndAlso NegativeValue = 0 AndAlso _
                   Bytes = ContractSymbols(SymbolId).ElementBytes Then
                    State = C_STRING_POINTER_NULL
                End If
            End If
        End If

        If WorkLeft < 0 Then
            FailureText = "C string null-flow value budget exceeded": Return 0
        End If
        TrueStates = State: FalseStates = State
        Dim As Integer Guard = PointerFlowGuard(NodeId, SymbolId, WorkLeft)
        If Guard = 1 Then
            TrueStates = CStringPointerBranchState(State, -1)
            FalseStates = CStringPointerBranchState(State, 0)
        ElseIf Guard = -1 Then
            TrueStates = CStringPointerBranchState(State, 0)
            FalseStates = CStringPointerBranchState(State, -1)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               PointerFlowZero(.RightId, WorkLeft) AndAlso _
               (.OperatorText = "equal" OrElse .OperatorText = "not-equal") Then
            If .OperatorText = "equal" Then
                TrueStates = LeftFalse: FalseStates = LeftTrue
            Else
                TrueStates = LeftTrue: FalseStates = LeftFalse
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            If PointerFlowVariable(.LeftId, WorkLeft) <> SymbolId Then
                TrueStates = RightTrue: FalseStates = RightFalse
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            TrueStates = LeftTrue: FalseStates = LeftFalse
        Else
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
                If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
            End If
        End If
    End With
    If WorkLeft < 0 Then
        FailureText = "C string null-flow branch budget exceeded": Return 0
    End If
    Return State
End Function

Private Function CStringAnalyzePointerSymbol(ByRef Context As CStringContext, _
    ByVal SymbolId As LongInt, ByVal PhaseRow As LongInt, _
    Findings() As CStringFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    If EntryRow < 1 OrElse EntryRow > Schema27RowCount Then
        FailureText = "C string null-flow entry block is unavailable": Return 0
    End If
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount Then
        FailureText = "C string null-flow entry slot is invalid": Return 0
    End If

    Dim As UByte Incoming(), Queued()
    Dim As LongInt Queue()
    ReDim Incoming(0 To Context.BlockCount)
    ReDim Queued(0 To Context.BlockCount)
    ReDim Queue(0 To Context.BlockCount)
    Incoming(EntrySlot) = C_STRING_POINTER_UNCONSTRAINED
    Queue(0) = EntrySlot: Queued(EntrySlot) = 1
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1

    Do While QueueCount > 0
        If SemanticValueSpendWork(WorkLeft, _
           "C string null-flow propagation budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Queue) + 1)
        QueueCount -= 1: Queued(Slot) = 0
        Dim As LongInt RootNode = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = CStringEvaluatePointer(RootNode, SymbolId, _
            Incoming(Slot), Context, Findings(), FindingCount, TrueStates, _
            FalseStates, 0, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Context.Blocks(Slot).Terminates Then Continue Do

        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            If SemanticValueSpendWork(WorkLeft, _
               "C string null-flow control-edge budget exceeded", _
               FailureText) = 0 Then Return 0
            Dim As String KindText = Schema27Value(EdgeRow, 4)
            If Schema20Choice(KindText, _
               "|label|conditional-label|fallthrough|case-label|default-label|") Then
                Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                If TargetSlot > 0 AndAlso TargetSlot <= Context.BlockCount AndAlso _
                   Context.Blocks(TargetSlot).PhaseRow = PhaseRow Then
                    Dim As UByte EdgeState = State
                    If ContractNodes(RootNode).BranchTargetId > 0 Then
                        If KindText = "conditional-label" Then EdgeState = TrueStates
                        If KindText = "fallthrough" Then EdgeState = FalseStates
                    End If
                    Dim As UByte Joined = Incoming(TargetSlot) Or EdgeState
                    If Joined <> Incoming(TargetSlot) Then
                        Incoming(TargetSlot) = Joined
                        If Queued(TargetSlot) = 0 Then
                            If QueueCount >= Context.BlockCount Then
                                FailureText = "C string null-flow queue overflow"
                                Return 0
                            End If
                            Queue(WriteIndex) = TargetSlot
                            WriteIndex = (WriteIndex + 1) Mod (UBound(Queue) + 1)
                            QueueCount += 1: Queued(TargetSlot) = 1
                        End If
                    End If
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop

    '' Findings are emitted only after the monotone state has stabilized.
    '' This avoids preserving a warning from an intermediate work-list state.
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        If Incoming(Slot) <> 0 Then
            Dim As LongInt RootNode = Schema27Number( _
                Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte IgnoredState = CStringEvaluatePointer(RootNode, _
                SymbolId, Incoming(Slot), Context, Findings(), FindingCount, _
                TrueStates, FalseStates, -1, WorkLeft, FailureText)
            If Len(FailureText) Then Return 0
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    Return -1
End Function

Private Function CStringCollectPointerNulls(ByRef Context As CStringContext, _
    Findings() As CStringFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If RuleIsEnabled("FBL-API-029", "api") = 0 Then Return -1
    If CStringIndexByteGraph(Context, WorkLeft, FailureText) = 0 Then Return 0

    Dim As UByte Candidate(), Unstable(), Selected()
    Dim As LongInt SymbolPhases()
    ReDim Candidate(0 To UBound(ContractSymbols))
    ReDim Unstable(0 To UBound(ContractSymbols))
    ReDim Selected(0 To UBound(ContractSymbols))
    ReDim SymbolPhases(0 To UBound(ContractSymbols))
    PointerFlowIndexCandidates Candidate(), Unstable(), SymbolPhases(), WorkLeft
    If WorkLeft < 0 Then
        FailureText = "C string null-flow candidate budget exceeded": Return 0
    End If

    '' Analyze only symbols which are selected as pointer arguments. This
    '' bounds the number of control-flow passes in files with many locals.
    For Slot As LongInt = 1 To Context.SelectedCallCount
        Dim As ULongInt Mask = CStringPointerMask( _
            Context.SelectedCalls(Slot).Kind)
        For Ordinal As Integer = 0 To 15
            If (Mask And (CULngInt(1) Shl Ordinal)) = 0 Then Continue For
            Dim As SemanticExpressionFact Fact
            Dim As LongInt NodeId
            If CStringArgument(Context, Context.SelectedCalls(Slot).CallSlot, _
               Ordinal, Fact, NodeId, WorkLeft, FailureText) = 0 Then Return 0
            Dim As LongInt SymbolId = PointerFlowVariable(NodeId, WorkLeft)
            If WorkLeft < 0 Then
                FailureText = "C string null-flow selection budget exceeded"
                Return 0
            End If
            If SymbolId > 0 Then Selected(SymbolId) = 1
        Next Ordinal
    Next Slot

    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If Selected(SymbolId) = 0 OrElse Candidate(SymbolId) = 0 Then _
            Continue For
        If Unstable(SymbolId) Then
            Dim As Integer SymbolSafe
            If CStringPointerSymbolSafe(SymbolId, SymbolSafe, WorkLeft, _
               FailureText) = 0 Then Return 0
            If SymbolSafe = 0 Then Continue For
        End If
        Dim As LongInt PhaseRow
        Dim As Integer Safe
        If CStringCandidatePhase(Context, SymbolId, PhaseRow, Safe, WorkLeft, _
           FailureText) = 0 Then Return 0
        If Safe = 0 Then Continue For
        If SymbolPhases(SymbolId) > 0 AndAlso _
           SymbolPhases(SymbolId) <> PhaseRow Then Continue For
        If CStringAnalyzePointerSymbol(Context, SymbolId, PhaseRow, _
           Findings(), FindingCount, WorkLeft, FailureText) = 0 Then Return 0
    Next SymbolId
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Context construction and publication
'' -------------------------------------------------------------------------

Private Function CStringCapabilitiesAvailable(ByRef FailureText As String) As Integer
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
               "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
               "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
               "parsed-pointer-addresses") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
               "array-subscript-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
               "size-query-inputs") = 0 Then
            FailureText = "C string checks require linkage, original arguments, " + _
                "origins, pointer-address, subscript and size-query facts"
            Return 0
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Return -1
End Function

Private Function CStringBuildContext(ByRef Context As CStringContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If CStringIndexControlFlow(Context, WorkLeft, FailureText) = 0 OrElse _
       SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then Return 0
    ReDim Context.SelectedCalls(0 To 31)
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "C string call-index budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        Dim As String AliasText = CStringExternalAlias(Context, CallSlot, _
            WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Len(AliasText) = 0 Then Continue For
        Dim As LongInt NodeId = Schema27Number(CallRow, 1), BlockSlot
        If CStringCallReachable(Context, NodeId, BlockSlot) = 0 Then Continue For
        Context.SelectedCallCount += 1
        If Context.SelectedCallCount > UBound(Context.SelectedCalls) Then _
            ReDim Preserve Context.SelectedCalls(0 To _
                (UBound(Context.SelectedCalls) + 1) * 2 - 1)
        With Context.SelectedCalls(Context.SelectedCallCount)
            .CallSlot = CallSlot: .NodeId = NodeId: .BlockSlot = BlockSlot
            .AliasText = AliasText: .Kind = CStringKindForAlias(AliasText)
        End With
    Next CallSlot
    Return -1
End Function

Private Function CStringCollectStatic(ByRef Context As CStringContext, _
    Findings() As CStringFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For Slot As LongInt = 1 To Context.SelectedCallCount
        If SemanticValueSpendWork(WorkLeft, _
           "C string diagnostic budget exceeded", FailureText) = 0 Then Return 0
        If RuleIsEnabled("FBL-API-029", "api") Then
            If CStringCheckNullArguments(Context, Context.SelectedCalls(Slot), _
               Findings(), FindingCount, WorkLeft, FailureText) = 0 OrElse _
               CStringCheckBadSize(Context, Context.SelectedCalls(Slot), _
               Findings(), FindingCount, WorkLeft, FailureText) = 0 Then Return 0
        End If
        If RuleIsEnabled("FBL-STR-023", "string") Then
            If CStringCheckNonStringArguments(Context, Context.SelectedCalls(Slot), _
               Findings(), FindingCount, WorkLeft, FailureText) = 0 Then Return 0
        End If
    Next Slot
    Return -1
End Function

Private Sub CStringPublish(Findings() As CStringFinding, _
    ByVal FindingCount As LongInt)
    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            ConstantReportAt .Path, CInt(.LineNumber), CInt(.ColumnNumber), _
                .RuleText, .MessageText, .CategoryText
        End With
    Next Slot
End Sub

Sub RunCStringChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL-API-029", "api") = 0 AndAlso _
        RuleIsEnabled("FBL-STR-023", "string") = 0 AndAlso _
        RuleIsEnabled("FBL-MEM-004", "memory") = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: C string checks require a complete compiler model for " + RootPath
        Exit Sub
    End If
    Dim As String FailureText
    If CStringCapabilitiesAvailable(FailureText) = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As CStringContext Context
    Dim As LongInt WorkLeft = C_STRING_WORK_LIMIT
    Dim As CStringFinding Findings()
    Dim As LongInt FindingCount
    ReDim Findings(0 To 31)
    If CStringBuildContext(Context, WorkLeft, FailureText) = 0 OrElse _
       CStringCollectStatic(Context, Findings(), FindingCount, WorkLeft, _
           FailureText) = 0 OrElse _
       CStringCollectPointerNulls(Context, Findings(), FindingCount, _
           WorkLeft, FailureText) = 0 OrElse _
       CStringCollectUninitialized(Context, Findings(), FindingCount, _
           WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "C string analysis is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    CStringPublish Findings(), FindingCount
End Sub

#EndIf
'' end of fb_linter_c_string_rules.bi
