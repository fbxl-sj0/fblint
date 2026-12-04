' Project: fb-linter
' File: fb_linter_heap_lifetime_rules.bi
' Purpose: Follow local heap ownership through compiler-observed control flow.
' Responsibilities: Conditional leaks, repeated release, stale uses and family pairing.
' This file intentionally does NOT infer ownership through aliases, opaque calls
' or ReAllocate's correlated success and failure results.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_HEAP_LIFETIME_RULES_BI
#Define FB_LINTER_HEAP_LIFETIME_RULES_BI

#Include Once "fb_linter_semantic_producer.bi"

' A tracked allocation has four independent path alternatives. Allocate and New
' can return zero, owned storage can escape through an alias, and an explicit
' release leaves the source pointer stale. Zero means an unreachable path.
Const HEAP_LIFETIME_NULL As UByte = 1
Const HEAP_LIFETIME_LIVE_OWNED As UByte = 2
Const HEAP_LIFETIME_LIVE_ESCAPED As UByte = 4
Const HEAP_LIFETIME_RELEASED As UByte = 8
Const HEAP_LIFETIME_LIVE As UByte = HEAP_LIFETIME_LIVE_OWNED Or HEAP_LIFETIME_LIVE_ESCAPED
Const HEAP_LIFETIME_NONNULL As UByte = HEAP_LIFETIME_LIVE Or HEAP_LIFETIME_RELEASED

Const HEAP_LIFETIME_RELEASE_RAW_FROM_DELETE As UByte = 1
Const HEAP_LIFETIME_RELEASE_NEW_FROM_RAW As UByte = 2
Const HEAP_LIFETIME_RELEASE_SHAPE As UByte = 4
Const HEAP_LIFETIME_RELEASE_AGAIN As UByte = 8

Const HEAP_LIFETIME_USE_DEREFERENCE As UByte = 1
Const HEAP_LIFETIME_USE_VALUE As UByte = 2

Const HEAP_LIFETIME_RELEASE_STATEMENT_KNOWN As UByte = 1
Const HEAP_LIFETIME_RELEASE_STATEMENT_UNKNOWN As UByte = 2

Const HEAP_LIFETIME_ACTION_USE As Integer = 1
Const HEAP_LIFETIME_ACTION_ESCAPE As Integer = 2
Const HEAP_LIFETIME_ACTION_BARRIER As Integer = 3

' Schema 27 exposes these node classes numerically but the shared reader does
' not yet give them named constants. Keep the meanings local and explicit.
Const HEAP_LIFETIME_NODE_CLASS_INDEX As LongInt = 18
Const HEAP_LIFETIME_NODE_CLASS_ARGUMENT As LongInt = 22

Const HEAP_LIFETIME_PREDICATE_STABLE As UByte = 1
Const HEAP_LIFETIME_PREDICATE_UNSTABLE As UByte = 2

Type HeapLifetimeContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    AllocationFamilies(Any) As UByte
    ReleaseFamilies(Any) As UByte
    ReleaseTargets(Any) As LongInt
    ReleaseExpressions(Any) As LongInt
    ReleaseStatements(Any) As UByte
    LeakFindings(Any) As UByte
    ReleaseFindings(Any) As UByte
    UseFindings(Any) As UByte
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    FirstPredecessors(Any) As LongInt
    NextPredecessors(Any) As LongInt
    PredecessorBlocks(Any) As LongInt
    PredecessorEdges(Any) As LongInt
    BranchPredicateSymbols(Any) As LongInt
    BranchPredicateNonzero(Any) As UByte
    PredicateStability(Any) As UByte
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
End Type

Declare Function HeapLifetimeEvaluate(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal AllocationNode As LongInt, ByVal AllocationFamily As Integer, ByVal Incoming As UByte, _
    ByRef Context As HeapLifetimeContext, ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte

' -------------------------------------------------------------------------
' Compiler-owned heap events
' -------------------------------------------------------------------------

Function HeapLifetimeNodeStatement(ByVal NodeId As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
    Return Schema27Find("ST", Schema27Value(OwnerRow, 3))
End Function

Function HeapLifetimeAllocationFamily(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Return 0
    Dim As LongInt ValueId = MemoryFamilyValue(ContractNodes(NodeId).RightId, WorkLeft)
    If ValueId < 1 Then Return 0
    If ValueId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
    ' ReAllocate can either preserve the old allocation or replace it. The
    ' existing FBL802/FBL-PTR-006 check owns unsafe self-overwrite until the
    ' semantic model can correlate both results without merging their paths.
    If MemorySizeReallocation(ValueId) Then Return 0
    If MemorySemanticCall(ValueId) = 1 Then Return MEMORY_FAMILY_RAW
    If ContractNodes(ValueId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As String TemporaryId = LTrim(Str(ContractNodes(ValueId).SymbolId))
    If Schema27Value(Schema27Find("K", "symbol", TemporaryId, _
       "memory-new-placement"), 4) = "1" Then Return 0
    Select Case Schema27Value(Schema27Find("K", "symbol", TemporaryId, "memory-new-kind"), 4)
    Case "scalar": Return MEMORY_FAMILY_SCALAR
    Case "array": Return MEMORY_FAMILY_ARRAY
    End Select
    Return 0
End Function

Function HeapLifetimeReleaseFamily(ByRef KindText As String) As Integer
    Select Case KindText
    Case "scalar": Return MEMORY_FAMILY_SCALAR
    Case "array": Return MEMORY_FAMILY_ARRAY
    End Select
    Return 0
End Function

' Parsed Delete is lowered into several compiler roots. Every source-expression
' clone names the same original operand, so only an unambiguous common root can
' become the release event. Generated cleanup uses remain attached to the source
' statement and are excluded from stale-value diagnostics.
Function HeapLifetimeIndexParsedReleases(ByRef Context As HeapLifetimeContext, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt MaxExpressionId
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "heap lifetime event budget exceeded": Return 0
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If MaxExpressionId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
        FailureText = "heap lifetime expression identity limit exceeded"
        Return 0
    End If
    Dim As LongInt ExpressionRoots()
    Dim As UByte AmbiguousExpressions()
    ReDim ExpressionRoots(0 To MaxExpressionId)
    ReDim AmbiguousExpressions(0 To MaxExpressionId)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "heap lifetime event budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
               ExpressionId > 0 AndAlso ExpressionId <= MaxExpressionId Then
                Dim As LongInt RootId = ContractNodes(NodeId).RootId
                If ExpressionRoots(ExpressionId) = 0 Then
                    ExpressionRoots(ExpressionId) = RootId
                ElseIf ExpressionRoots(ExpressionId) <> RootId Then
                    AmbiguousExpressions(ExpressionId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "heap lifetime event budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) <> "expression" OrElse _
           Schema27Value(RowIndex, 3) <> "memory-release-kind" Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
        Dim As LongInt OwnerRow = Schema27Find("OWN", "expression", LTrim(Str(ExpressionId)))
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        If StatementRow < 1 OrElse StatementRow > UBound(Context.ReleaseStatements) Then
            FailureText = "parsed Delete has no complete source statement"
            Return 0
        End If
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId OrElse _
           ExpressionRow = 0 OrElse ExpressionRoots(ExpressionId) = 0 Then
            FailureText = "parsed Delete has no complete compiler root"
            Return 0
        End If
        Dim As LongInt RootId = ExpressionRoots(ExpressionId)
        Dim As Integer Family = HeapLifetimeReleaseFamily(Schema27Value(RowIndex, 4))
        If RootId < 1 OrElse RootId > UBound(Context.ReleaseFamilies) OrElse Family = 0 Then
            FailureText = "parsed Delete release identity is inconsistent"
            Return 0
        End If
        If AmbiguousExpressions(ExpressionId) OrElse _
           Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Context.ReleaseStatements(StatementRow) Or= HEAP_LIFETIME_RELEASE_STATEMENT_UNKNOWN
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft)
        If SymbolId < 1 Then
            Context.ReleaseStatements(StatementRow) Or= HEAP_LIFETIME_RELEASE_STATEMENT_UNKNOWN
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        If Context.ReleaseFamilies(RootId) <> 0 AndAlso _
           (Context.ReleaseFamilies(RootId) <> Family OrElse Context.ReleaseTargets(RootId) <> SymbolId) Then
            FailureText = "parsed Delete release identity is inconsistent"
            Return 0
        End If
        Context.ReleaseStatements(StatementRow) Or= HEAP_LIFETIME_RELEASE_STATEMENT_KNOWN
        Context.ReleaseFamilies(RootId) = Family
        Context.ReleaseTargets(RootId) = SymbolId
        Context.ReleaseExpressions(RootId) = ExpressionRow
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function HeapLifetimeIndexEvents(ByRef Context As HeapLifetimeContext, _
    ByRef WorkLeft As LongInt, ByRef AllocationCount As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Aliases()
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "heap lifetime event budget exceeded": Return 0
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt SourceId = Schema27Number(RowIndex, 2)
            Dim As LongInt CanonicalId = Schema27Number(RowIndex, 4)
            If SourceId < 1 OrElse SourceId > UBound(Aliases) OrElse _
               CanonicalId < 1 OrElse CanonicalId > UBound(Aliases) Then
                FailureText = "heap lifetime canonical symbol is out of range"
                Return 0
            End If
            Aliases(SourceId) = CanonicalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If HeapLifetimeIndexParsedReleases(Context, Aliases(), WorkLeft, FailureText) = 0 Then Return 0
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "heap lifetime event budget exceeded": Return 0
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As Integer Family = HeapLifetimeAllocationFamily(NodeId, WorkLeft)
        If Family > 0 Then
            Dim As LongInt SymbolId = PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
            If SymbolId > 0 Then
                Context.AllocationFamilies(NodeId) = Family
                AllocationCount += 1
            End If
        End If
        If MemorySemanticCall(NodeId) <> 2 Then Continue For
        Dim As LongInt StatementRow = HeapLifetimeNodeStatement(NodeId)
        If StatementRow > UBound(Context.ReleaseStatements) Then
            FailureText = "heap lifetime release statement is out of range"
            Return 0
        End If
        If StatementRow > 0 AndAlso Context.ReleaseStatements(StatementRow) Then Continue For
        Dim As LongInt SymbolId = PointerFlowVariable(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
        If SymbolId = 0 Then
            If StatementRow > 0 Then _
                Context.ReleaseStatements(StatementRow) Or= HEAP_LIFETIME_RELEASE_STATEMENT_UNKNOWN
            Continue For
        End If
        Context.ReleaseFamilies(NodeId) = MEMORY_FAMILY_RAW
        Context.ReleaseTargets(NodeId) = SymbolId
        If StatementRow > 0 Then _
            Context.ReleaseStatements(StatementRow) Or= HEAP_LIFETIME_RELEASE_STATEMENT_KNOWN
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Pointer value uses and ownership barriers
' -------------------------------------------------------------------------

Function HeapLifetimeUseAction(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByRef Context As HeapLifetimeContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt StatementRow = HeapLifetimeNodeStatement(NodeId)
    If StatementRow > 0 AndAlso Context.ReleaseStatements(StatementRow) Then
        If Context.ReleaseStatements(StatementRow) And _
           HEAP_LIFETIME_RELEASE_STATEMENT_UNKNOWN Then Return HEAP_LIFETIME_ACTION_BARRIER
        Return 0
    End If
    Dim As LongInt AncestorId = NodeId
    Dim As Integer Depth
    Do
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        Dim As LongInt ParentId = ContractNodes(AncestorId).ParentId
        If ParentId < 1 Then Return HEAP_LIFETIME_ACTION_USE
        If ParentId > UBound(ContractNodes) Then WorkLeft = -1: Return HEAP_LIFETIME_ACTION_BARRIER
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                Return HEAP_LIFETIME_ACTION_BARRIER
            Case HEAP_LIFETIME_NODE_CLASS_INDEX, FBLINT_SEMANTIC_NODE_CLASS_DEREF
                ' The enclosing storage node owns the actual pointee use and
                ' reports its statement site once after evaluating this child.
                Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                If .LeftId = AncestorId Then Return 0
                If .RightId = AncestorId Then
                    If PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then Return HEAP_LIFETIME_ACTION_USE
                    Return HEAP_LIFETIME_ACTION_ESCAPE
                End If
                Return HEAP_LIFETIME_ACTION_USE
            Case HEAP_LIFETIME_NODE_CLASS_ARGUMENT
                ' ARG chains retain the selected formal and parent call.
                Dim As LongInt CallId = .ParentId
                Do While CallId > 0
                    If CallId > UBound(ContractNodes) Then _
                        WorkLeft = -1: Return HEAP_LIFETIME_ACTION_BARRIER
                    If ContractNodes(CallId).ClassId <> HEAP_LIFETIME_NODE_CLASS_ARGUMENT Then Exit Do
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Return 0
                    CallId = ContractNodes(CallId).ParentId
                Loop
                If MemorySemanticCall(CallId) = 2 Then Return HEAP_LIFETIME_ACTION_BARRIER
                If MemorySemanticByValue(ParentId, CallId, WorkLeft) Then Return HEAP_LIFETIME_ACTION_ESCAPE
                Return HEAP_LIFETIME_ACTION_BARRIER
            End Select
        End With
        AncestorId = ParentId
    Loop
End Function

Function HeapLifetimeEscapedState(ByVal State As UByte) As UByte
    If (State And HEAP_LIFETIME_LIVE_OWNED) = 0 Then Return State
    State = State And (HEAP_LIFETIME_NULL Or HEAP_LIFETIME_LIVE_ESCAPED Or HEAP_LIFETIME_RELEASED)
    Return State Or HEAP_LIFETIME_LIVE_ESCAPED
End Function

' -------------------------------------------------------------------------
' Immutable branch predicates
' -------------------------------------------------------------------------

' A repeated condition may deliberately pair different allocation and release
' families. Retaining one compiler-confirmed, immutable zero/nonzero predicate
' prevents a later join from inventing a path that the program cannot take.
Function HeapLifetimeBuiltInPredicateType(ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt) As Integer

    ' Built-in numeric equality cannot invoke user code. A subtype on one of
    ' these compiler primitive types is malformed, so reject it conservatively.
    If SubTypeId = 0 AndAlso _
       FblintSemanticCompilerNumericTypeCode(DataTypeId) <> 0 Then
        Return -1
    End If

    ' Pointer equality with zero is also built in. The shared semantic helper
    ' validates the private FBC datatype masks and pointer depth for this exact
    ' compiler version before this rule trusts the encoding.
    Dim As LongInt BaseTypeCode
    Dim As Integer PointerDepth
    If FblintSemanticCompilerPointerTypeInfo(DataTypeId, _
       BaseTypeCode, PointerDepth) Then
        Return (SubTypeId >= 0 AndAlso SubTypeId <= UBound(ContractSymbols))
    End If

    ' An enum comparison is built in only when both the datatype encoding and
    ' subtype resolve to a compiler-confirmed enum symbol. UDT equality may
    ' execute an overloaded operator and must remain outside this proof.
    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       DataTypeId < 0 Then Return 0
    If (DataTypeId And _
       (FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_REFERENCE_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK)) <> 0 Then Return 0
    If (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK) <> _
       FBLINT_SEMANTIC_FBC_DATATYPE_ENUM OrElse _
       SubTypeId < 1 OrElse SubTypeId > UBound(ContractSymbols) Then Return 0
    Return (ContractSymbols(SubTypeId).ClassId = _
        FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM)
End Function

Function HeapLifetimePlainVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 Then Return 0
        Dim As LongInt SymbolId = .SymbolId
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(SymbolId)
            If .OriginText <> "source" OrElse .StorageText <> "local" Then Return 0
            If (.Attributes And (CONTRACT_SYMBOL_ATTRIB_REF Or _
               POINTER_LIFETIME_BYREF_PARAMETER Or POINTER_LIFETIME_ARRAY_PARAMETER Or _
               FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
               FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN)) <> 0 Then Return 0
            If HeapLifetimeBuiltInPredicateType(.DataTypeId, .SubTypeId) = 0 Then Return 0
        End With
        Return SymbolId
    End With
End Function

Function HeapLifetimePredicateSymbol(ByVal NodeId As LongInt, _
    ByRef NonzeroOnTrue As UByte, ByRef WorkLeft As LongInt) As LongInt
    NonzeroOnTrue = 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           (.OperatorText <> "equal" AndAlso .OperatorText <> "not-equal") Then Return 0
        Dim As LongInt SymbolId = HeapLifetimePlainVariable(.LeftId, WorkLeft)
        If SymbolId > 0 AndAlso PointerFlowZero(.RightId, WorkLeft) Then
            NonzeroOnTrue = (.OperatorText = "not-equal")
            Return SymbolId
        End If
        SymbolId = HeapLifetimePlainVariable(.RightId, WorkLeft)
        If SymbolId > 0 AndAlso PointerFlowZero(.LeftId, WorkLeft) Then
            NonzeroOnTrue = (.OperatorText = "not-equal")
            Return SymbolId
        End If
    End With
    Return 0
End Function

Function HeapLifetimePredicateUseReadOnly(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt AncestorId = NodeId
    Dim As Integer Depth
    Do
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        Dim As LongInt ParentId = ContractNodes(AncestorId).ParentId
        If ParentId < 1 Then Return -1
        If ParentId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
        With ContractNodes(ParentId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Return 0
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                ' A declaration initializer is the value being proven, not a
                ' subsequent mutation. Trust only the exact assignment that
                ' the compiler contract associated with this symbol.
                If .LeftId = AncestorId Then
                    Return (.InitializationFlag <> 0 AndAlso _
                        ParentId = ContractSymbols(SymbolId).InitializerAssignmentId)
                End If
                Return -1
            End If
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
                If .LeftId = AncestorId Then Return 0
                Return -1
            End If
            If .ClassId = HEAP_LIFETIME_NODE_CLASS_ARGUMENT Then
                Dim As LongInt ArgumentId = ParentId
                Dim As LongInt CallId = .ParentId
                Do While CallId > 0
                    If CallId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
                    If ContractNodes(CallId).ClassId <> HEAP_LIFETIME_NODE_CLASS_ARGUMENT Then Exit Do
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Return 0
                    CallId = ContractNodes(CallId).ParentId
                Loop
                If CallId < 1 OrElse CallId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
                Return MemorySemanticByValue(ArgumentId, CallId, WorkLeft)
            End If
        End With
        AncestorId = ParentId
    Loop
End Function

Function HeapLifetimePredicateStable(ByVal SymbolId As LongInt, ByVal OwnerId As LongInt, _
    ByRef Context As HeapLifetimeContext, ByRef WorkLeft As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(Context.PredicateStability) Then Return 0
    If Context.PredicateStability(SymbolId) = HEAP_LIFETIME_PREDICATE_STABLE Then Return -1
    If Context.PredicateStability(SymbolId) = HEAP_LIFETIME_PREDICATE_UNSTABLE Then Return 0
    Context.PredicateStability(SymbolId) = HEAP_LIFETIME_PREDICATE_UNSTABLE
    If OwnerId < 1 OrElse ContractSymbols(SymbolId).OwnerId <> OwnerId Then Return 0
    Dim As String SymbolText = LTrim(Str(SymbolId))
    If Schema27Value(Schema27Find("K", "symbol", SymbolText, _
       "direct-source-write"), 4) <> "0" Then Return 0
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               .SymbolId <> SymbolId OrElse .OwnerId <> OwnerId Then Continue For
        End With
        If HeapLifetimePredicateUseReadOnly(NodeId, SymbolId, WorkLeft) = 0 Then Return 0
    Next NodeId
    Context.PredicateStability(SymbolId) = HEAP_LIFETIME_PREDICATE_STABLE
    Return -1
End Function

Function HeapLifetimeDominatingPredicate(ByVal OpenSlot As LongInt, _
    ByVal AllocationNode As LongInt, ByRef Context As HeapLifetimeContext, _
    ByRef PredicateSymbol As LongInt, ByRef PredicateNonzero As UByte, _
    ByRef WorkLeft As LongInt) As Integer
    PredicateSymbol = 0: PredicateNonzero = 0
    If OpenSlot < 1 OrElse OpenSlot > UBound(Context.Blocks) Then Return 0
    Dim As LongInt PhaseRow = Context.Blocks(OpenSlot).PhaseRow
    Dim As LongInt Slot = OpenSlot
    Dim As LongInt Depth
    Do
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 Then Return 0
        If Depth > UBound(Context.Blocks) Then Return 0
        Dim As LongInt LinkIndex = Context.FirstPredecessors(Slot)
        Dim As LongInt FoundLink, PredecessorSlot, PredecessorCount
        Do While LinkIndex > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse LinkIndex > UBound(Context.PredecessorBlocks) Then _
                WorkLeft = -1: Return 0
            Dim As LongInt CandidateSlot = Context.PredecessorBlocks(LinkIndex)
            If CandidateSlot > 0 AndAlso CandidateSlot <= UBound(Context.Blocks) AndAlso _
               Context.Blocks(CandidateSlot).PhaseRow = PhaseRow AndAlso _
               Context.Reachable(CandidateSlot) Then
                PredecessorCount += 1
                FoundLink = LinkIndex: PredecessorSlot = CandidateSlot
            End If
            LinkIndex = Context.NextPredecessors(LinkIndex)
        Loop
        If PredecessorCount <> 1 Then Return 0
        Dim As LongInt FoundEdge = Context.PredecessorEdges(FoundLink)
        If FoundEdge < 1 OrElse FoundEdge > Schema27RowCount Then WorkLeft = -1: Return 0
        Dim As String KindText = Schema27Value(FoundEdge, 4)
        If Context.BranchPredicateSymbols(PredecessorSlot) > 0 Then
            If KindText <> "conditional-label" AndAlso KindText <> "fallthrough" Then Return 0
            Dim As LongInt SymbolId = Context.BranchPredicateSymbols(PredecessorSlot)
            Dim As LongInt OwnerId = ContractNodes(AllocationNode).OwnerId
            If HeapLifetimePredicateStable(SymbolId, OwnerId, Context, WorkLeft) = 0 Then Return 0
            PredicateSymbol = SymbolId
            PredicateNonzero = Context.BranchPredicateNonzero(PredecessorSlot)
            If KindText = "fallthrough" Then PredicateNonzero = 1 - PredicateNonzero
            Return -1
        End If
        Slot = PredecessorSlot
    Loop
End Function

Function HeapLifetimeIsReleaseStatement(ByVal NodeId As LongInt, _
    ByRef Context As HeapLifetimeContext) As Integer
    Dim As LongInt StatementRow = HeapLifetimeNodeStatement(NodeId)
    Return (StatementRow > 0 AndAlso StatementRow <= UBound(Context.ReleaseStatements) AndAlso _
        Context.ReleaseStatements(StatementRow) <> 0)
End Function

Function HeapLifetimeApplyNodeEvent(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal AllocationNode As LongInt, ByVal AllocationFamily As Integer, ByVal Incoming As UByte, _
    ByRef Context As HeapLifetimeContext, ByRef WorkLeft As LongInt) As UByte
    Dim As UByte State = Incoming
    With ContractNodes(NodeId)
        If (.ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF OrElse _
            .ClassId = HEAP_LIFETIME_NODE_CLASS_INDEX) AndAlso _
           PointerFlowPointeeBase(.LeftId, WorkLeft) = SymbolId Then
            If (State And HEAP_LIFETIME_RELEASED) AndAlso _
               HeapLifetimeIsReleaseStatement(NodeId, Context) = 0 Then _
                Context.UseFindings(NodeId) Or= HEAP_LIFETIME_USE_DEREFERENCE
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
               PointerFlowVariable(NodeId, WorkLeft) = SymbolId Then
            Dim As Integer Action = HeapLifetimeUseAction(NodeId, SymbolId, Context, WorkLeft)
            If Action = HEAP_LIFETIME_ACTION_USE OrElse Action = HEAP_LIFETIME_ACTION_ESCAPE Then
                If State And HEAP_LIFETIME_RELEASED Then _
                    Context.UseFindings(NodeId) Or= HEAP_LIFETIME_USE_VALUE
            End If
            If Action = HEAP_LIFETIME_ACTION_ESCAPE Then
                State = HeapLifetimeEscapedState(State)
            ElseIf Action = HEAP_LIFETIME_ACTION_BARRIER Then
                State = 0
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
            Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
            Dim As LongInt ValueSymbol = PointerFlowVariable(ValueId, WorkLeft)
            If ValueSymbol <> SymbolId Then
                If MemorySizeReallocation(ValueId) = 0 AndAlso _
                   (State And HEAP_LIFETIME_LIVE_OWNED) Then Context.LeakFindings(AllocationNode) = 1
                State = 0
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .RootId = NodeId AndAlso _
               PointerFlowVariable(.LeftId, WorkLeft) = SymbolId AndAlso _
               (.DataTypeId And &H1E0) <> 0 AndAlso .OperatorOptionsKnown AndAlso _
               (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then
            If State And HEAP_LIFETIME_LIVE_OWNED Then Context.LeakFindings(AllocationNode) = 1
            State = 0
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If DestinationId > 0 AndAlso DestinationId <= UBound(ContractNodes) AndAlso _
               ContractNodes(DestinationId).ClassId = _
               FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                If PointerFlowVariable(ContractNodes(DestinationId).LeftId, WorkLeft) = SymbolId Then State = 0
            End If
        ElseIf MemoryRawOperation(NodeId) > 0 Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            If DestinationId > 0 AndAlso DestinationId <= UBound(ContractNodes) AndAlso _
               ContractNodes(DestinationId).ClassId = _
               FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                If PointerFlowVariable(ContractNodes(DestinationId).LeftId, WorkLeft) = SymbolId Then State = 0
            End If
        End If
    End With
    If Context.ReleaseFamilies(NodeId) = 0 OrElse _
       Context.ReleaseTargets(NodeId) <> SymbolId Then Return State
    If State And HEAP_LIFETIME_RELEASED Then _
        Context.ReleaseFindings(NodeId) Or= HEAP_LIFETIME_RELEASE_AGAIN
    If State And HEAP_LIFETIME_LIVE_OWNED Then
        If AllocationFamily = MEMORY_FAMILY_RAW AndAlso _
           Context.ReleaseFamilies(NodeId) <> MEMORY_FAMILY_RAW Then _
            Context.ReleaseFindings(NodeId) Or= HEAP_LIFETIME_RELEASE_RAW_FROM_DELETE
        If AllocationFamily <> MEMORY_FAMILY_RAW AndAlso _
           Context.ReleaseFamilies(NodeId) = MEMORY_FAMILY_RAW Then _
            Context.ReleaseFindings(NodeId) Or= HEAP_LIFETIME_RELEASE_NEW_FROM_RAW
        If (AllocationFamily = MEMORY_FAMILY_SCALAR OrElse AllocationFamily = MEMORY_FAMILY_ARRAY) AndAlso _
           (Context.ReleaseFamilies(NodeId) = MEMORY_FAMILY_SCALAR OrElse _
            Context.ReleaseFamilies(NodeId) = MEMORY_FAMILY_ARRAY) AndAlso _
           AllocationFamily <> Context.ReleaseFamilies(NodeId) Then _
            Context.ReleaseFindings(NodeId) Or= HEAP_LIFETIME_RELEASE_SHAPE
    End If
    Dim As UByte ReleasedState = State And HEAP_LIFETIME_NULL
    If State And (HEAP_LIFETIME_LIVE Or HEAP_LIFETIME_RELEASED) Then _
        ReleasedState Or= HEAP_LIFETIME_RELEASED
    Return ReleasedState
End Function

Sub HeapLifetimeRefineTruth(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal State As UByte, ByVal LeftTrue As UByte, ByVal LeftFalse As UByte, _
    ByVal RightTrue As UByte, ByVal RightFalse As UByte, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt)
    TrueStates = State: FalseStates = State
    Dim As Integer Guard = PointerFlowGuard(NodeId, SymbolId, WorkLeft)
    If Guard <> 0 Then
        If Guard = 1 Then
            TrueStates = State And HEAP_LIFETIME_NULL
            FalseStates = State And HEAP_LIFETIME_NONNULL
        Else
            TrueStates = State And HEAP_LIFETIME_NONNULL
            FalseStates = State And HEAP_LIFETIME_NULL
        End If
        Exit Sub
    End If
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           PointerFlowZero(.RightId, WorkLeft) AndAlso _
           (.OperatorText = "equal" OrElse .OperatorText = "not-equal") Then
            TrueStates = IIf(.OperatorText = "equal", LeftFalse, LeftTrue)
            FalseStates = IIf(.OperatorText = "equal", LeftTrue, LeftFalse)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            If PointerFlowVariable(.LeftId, WorkLeft) <> SymbolId Then _
                TrueStates = RightTrue: FalseStates = RightFalse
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
End Sub

' -------------------------------------------------------------------------
' Evaluation-order transfer
' -------------------------------------------------------------------------

Function HeapLifetimeEvaluate(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal AllocationNode As LongInt, ByVal AllocationFamily As Integer, ByVal Incoming As UByte, _
    ByRef Context As HeapLifetimeContext, ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0
        Return 0
    End If
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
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
            WorkLeft = -1: TrueStates = 0: FalseStates = 0
            Return 0
        End If
        State = HeapLifetimeEvaluate(ConditionId, SymbolId, AllocationNode, AllocationFamily, State, _
            Context, ChildTrue, ChildFalse, WorkLeft, Depth + 1)
        If WorkLeft < 0 Then TrueStates = 0: FalseStates = 0: Return 0
        Dim As UByte TrueInput = State, FalseInput = State
        If ConditionId > 0 AndAlso ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = HeapLifetimeEvaluate(TrueId, SymbolId, AllocationNode, AllocationFamily, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Depth + 1)
        Dim As UByte FalseOutput = HeapLifetimeEvaluate(FalseId, SymbolId, AllocationNode, AllocationFamily, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    ' EV is the compiler's load order. In particular, assignment evaluates the
    ' value before the destination address and calls evaluate arguments before
    ' the release event itself.
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = HeapLifetimeEvaluate(ChildId, SymbolId, AllocationNode, AllocationFamily, State, _
            Context, ChildTrue, ChildFalse, WorkLeft, Depth + 1)
        If WorkLeft < 0 Then TrueStates = 0: FalseStates = 0: Return 0
        If ChildId = ContractNodes(NodeId).LeftId Then LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = HeapLifetimeApplyNodeEvent(NodeId, SymbolId, AllocationNode, AllocationFamily, _
        State, Context, WorkLeft)
    HeapLifetimeRefineTruth NodeId, SymbolId, State, LeftTrue, LeftFalse, RightTrue, _
        RightFalse, TrueStates, FalseStates, WorkLeft
    Return State
End Function

' -------------------------------------------------------------------------
' Bounded graph propagation
' -------------------------------------------------------------------------

Sub HeapLifetimeQueueState(ByVal TargetSlot As LongInt, ByVal OpenSlot As LongInt, _
    ByVal State As UByte, ByVal AllocationNode As LongInt, ByRef Context As HeapLifetimeContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse State = 0 OrElse TargetSlot < 1 OrElse _
       TargetSlot > UBound(Context.Incoming) Then Exit Sub
    If TargetSlot = OpenSlot Then
        If State And HEAP_LIFETIME_LIVE_OWNED Then Context.LeakFindings(AllocationNode) = 1
        Exit Sub
    End If
    Dim As UByte Joined = Context.Incoming(TargetSlot) Or State
    If Joined = Context.Incoming(TargetSlot) Then Exit Sub
    Context.Incoming(TargetSlot) = Joined
    If Context.Queued(TargetSlot) Then Exit Sub
    If QueueCount > UBound(Context.Queue) Then WorkLeft = -1: Exit Sub
    Context.Queue(WriteIndex) = TargetSlot
    WriteIndex = (WriteIndex + 1) Mod (UBound(Context.Queue) + 1)
    QueueCount += 1
    Context.Queued(TargetSlot) = 1
End Sub

Sub HeapLifetimeFollowEdges(ByVal Slot As LongInt, ByVal OpenSlot As LongInt, _
    ByVal State As UByte, ByVal TrueStates As UByte, ByVal FalseStates As UByte, _
    ByVal AllocationNode As LongInt, ByVal PredicateSymbol As LongInt, _
    ByVal PredicateNonzero As UByte, ByRef Context As HeapLifetimeContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)
    If Slot < 1 OrElse Slot > UBound(Context.Blocks) OrElse _
       AllocationNode < 1 OrElse AllocationNode > UBound(Context.LeakFindings) Then _
        WorkLeft = -1: Exit Sub
    If Context.Blocks(Slot).Terminates Then Exit Sub
    ' New and parsed Delete contain compiler-generated internal branches. The
    ' tracked state begins after New, while Delete's null/live alternatives are
    ' summarized by its release transfer. Other opaque flow remains a proof
    ' barrier and cannot contribute successors or scope-exit findings.
    If Context.Blocks(Slot).HasOpaqueFlow Then
        Dim As Integer KnownRelease
        If Context.Blocks(Slot).OwnerRow > 0 AndAlso _
           Context.Blocks(Slot).OwnerRow <= UBound(Context.ReleaseStatements) Then _
            KnownRelease = Context.ReleaseStatements(Context.Blocks(Slot).OwnerRow)
        If Context.Blocks(Slot).HasEmbeddedAssembly OrElse _
           (Slot <> OpenSlot AndAlso KnownRelease = 0) Then Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Dim As LongInt ScanRow = EdgeRow
    Do While ScanRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema20Choice(Schema27Value(ScanRow, 4), _
           "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") <> 0 Then Exit Sub
        ScanRow = Schema27Rows(ScanRow).WorkCount
    Loop
    Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    If RootId < 1 OrElse RootId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
    If PredicateSymbol > 0 AndAlso ContractNodes(RootId).BranchTargetId > 0 AndAlso _
       Context.BranchPredicateSymbols(Slot) = PredicateSymbol Then
        If PredicateNonzero = Context.BranchPredicateNonzero(Slot) Then
            FalseStates = 0
        Else
            TrueStates = 0
        End If
    End If
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        Dim As UByte EdgeState = State
        If ContractNodes(RootId).BranchTargetId > 0 Then
            If KindText = "conditional-label" Then EdgeState = TrueStates
            If KindText = "fallthrough" Then EdgeState = FalseStates
        End If
        If KindText = "procedure-exit" Then
            If EdgeState And HEAP_LIFETIME_LIVE_OWNED Then Context.LeakFindings(AllocationNode) = 1
        ElseIf Schema20Choice(KindText, _
               "|label|conditional-label|fallthrough|case-label|default-label|") <> 0 Then
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso TargetSlot <= UBound(Context.Blocks) AndAlso _
               Context.Blocks(TargetSlot).PhaseRow = _
               Context.Blocks(Slot).PhaseRow Then _
                HeapLifetimeQueueState TargetSlot, OpenSlot, EdgeState, AllocationNode, _
                    Context, WriteIndex, QueueCount, WorkLeft
        End If
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

Sub HeapLifetimeAnalyzeAllocation(ByVal AllocationNode As LongInt, ByVal SymbolId As LongInt, _
    ByVal AllocationFamily As Integer, ByRef Context As HeapLifetimeContext, _
    ByRef WorkLeft As LongInt)
    If AllocationNode < 1 OrElse AllocationNode > UBound(ContractNodes) Then _
        WorkLeft = -1: Exit Sub
    Dim As LongInt RootId = ContractNodes(AllocationNode).RootId
    If RootId < 1 OrElse RootId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(RootId)))
    If NodeRow < 1 OrElse NodeRow > Schema27RowCount Then WorkLeft = -1: Exit Sub
    Dim As LongInt OpenSlot = Schema27Rows(NodeRow).WorkOrdinal
    If OpenSlot < 1 OrElse OpenSlot > UBound(Context.Blocks) OrElse _
       Context.Reachable(OpenSlot) = 0 Then Exit Sub
    Dim As LongInt PhaseRow = Context.Blocks(OpenSlot).PhaseRow
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then WorkLeft = -1: Exit Sub
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Slot > UBound(Context.NextBlocks) Then WorkLeft = -1: Exit Sub
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Dim As LongInt ReadIndex, WriteIndex, QueueCount
    Dim As LongInt PredicateSymbol
    Dim As UByte PredicateNonzero
    HeapLifetimeDominatingPredicate OpenSlot, AllocationNode, Context, PredicateSymbol, _
        PredicateNonzero, WorkLeft
    If WorkLeft < 0 Then Exit Sub
    Dim As UByte StartState = HEAP_LIFETIME_NULL Or HEAP_LIFETIME_LIVE_OWNED
    Dim As UByte StartTrue = StartState, StartFalse = StartState
    HeapLifetimeFollowEdges OpenSlot, OpenSlot, StartState, StartTrue, StartFalse, _
        AllocationNode, PredicateSymbol, PredicateNonzero, Context, WriteIndex, QueueCount, WorkLeft
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = HeapLifetimeEvaluate(NodeId, SymbolId, AllocationNode, _
            AllocationFamily, Context.Incoming(Slot), Context, TrueStates, FalseStates, WorkLeft)
        HeapLifetimeFollowEdges Slot, OpenSlot, State, TrueStates, FalseStates, _
            AllocationNode, PredicateSymbol, PredicateNonzero, Context, WriteIndex, QueueCount, WorkLeft
    Loop
End Sub

' -------------------------------------------------------------------------
' Atomic collection and reporting
' -------------------------------------------------------------------------

Function CollectHeapLifetime(ByRef Context As HeapLifetimeContext, ByRef RootPath As String, _
    ByRef WorkLeft As LongInt) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "parsed-storage-families"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed heap lifetime families are unavailable for " + RootPath
            Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: heap lifetime " + FailureText + " for " + RootPath
        Return 0
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Context.Reachable(), _
       Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: heap lifetime reachability is incomplete for " + RootPath
        Return 0
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.AllocationFamilies(0 To UBound(ContractNodes))
    ReDim Context.ReleaseFamilies(0 To UBound(ContractNodes))
    ReDim Context.ReleaseTargets(0 To UBound(ContractNodes))
    ReDim Context.ReleaseExpressions(0 To UBound(ContractNodes))
    ReDim Context.ReleaseStatements(0 To Schema27RowCount)
    ReDim Context.LeakFindings(0 To UBound(ContractNodes))
    ReDim Context.ReleaseFindings(0 To UBound(ContractNodes))
    ReDim Context.UseFindings(0 To UBound(ContractNodes))
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.FirstPredecessors(0 To BlockCount)
    ReDim Context.NextPredecessors(0 To Schema27Count("CE"))
    ReDim Context.PredecessorBlocks(0 To Schema27Count("CE"))
    ReDim Context.PredecessorEdges(0 To Schema27Count("CE"))
    ReDim Context.BranchPredicateSymbols(0 To BlockCount)
    ReDim Context.BranchPredicateNonzero(0 To BlockCount)
    ReDim Context.PredicateStability(0 To UBound(ContractSymbols))
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(Context.Heads) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then
            FailureText = "heap lifetime evaluation order is incomplete"
            Exit Do
        End If
        If Context.Heads(ParentId) = 0 Then
            Context.Heads(ParentId) = RowIndex
        Else
            Context.NextEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt PredecessorCount
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then
            FailureText = "heap lifetime phase identity is out of range"
            Exit For
        End If
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
        Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        If RootId < 1 OrElse RootId > UBound(ContractNodes) Then
            FailureText = "heap lifetime block root is out of range"
            Exit For
        End If
        If ContractNodes(RootId).BranchTargetId > 0 Then
            Context.BranchPredicateSymbols(Slot) = HeapLifetimePredicateSymbol(RootId, _
                Context.BranchPredicateNonzero(Slot), WorkLeft)
        End If
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse EdgeRow > Schema27RowCount Then
                WorkLeft = -1
                Exit Do
            End If
            Dim As String KindText = Schema27Value(EdgeRow, 4)
            If Schema20Choice(KindText, _
               "|label|conditional-label|fallthrough|case-label|default-label|") <> 0 Then
                Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
                If TargetSlot < 1 OrElse TargetSlot > BlockCount OrElse _
                   Context.Blocks(TargetSlot).PhaseRow <> PhaseRow Then
                    FailureText = "heap lifetime predecessor identity is out of range"
                    Exit Do
                End If
                PredecessorCount += 1
                If PredecessorCount > UBound(Context.PredecessorBlocks) Then
                    FailureText = "heap lifetime predecessor budget exceeded"
                    Exit Do
                End If
                Context.PredecessorBlocks(PredecessorCount) = Slot
                Context.PredecessorEdges(PredecessorCount) = EdgeRow
                Context.NextPredecessors(PredecessorCount) = Context.FirstPredecessors(TargetSlot)
                Context.FirstPredecessors(TargetSlot) = PredecessorCount
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
        If WorkLeft < 0 OrElse Len(FailureText) > 0 Then Exit For
    Next Slot
    Dim As LongInt AllocationCount
    If WorkLeft >= 0 AndAlso _
       HeapLifetimeIndexEvents(Context, WorkLeft, AllocationCount, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "heap lifetime event model is incomplete"
    End If
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then
        If Len(FailureText) = 0 Then FailureText = "heap lifetime work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Return 0
    End If
    If AllocationCount = 0 Then Return -1
    For AllocationNode As LongInt = 1 To UBound(Context.AllocationFamilies)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As Integer Family = Context.AllocationFamilies(AllocationNode)
        If Family = 0 Then Continue For
        Dim As LongInt SymbolId = PointerFlowVariable(ContractNodes(AllocationNode).LeftId, WorkLeft)
        If SymbolId > 0 Then _
            HeapLifetimeAnalyzeAllocation AllocationNode, SymbolId, Family, Context, WorkLeft
    Next AllocationNode
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: heap lifetime traversal budget exhausted for " + RootPath
        Return 0
    End If
    Return -1
End Function

Sub HeapLifetimeReportRelease(ByRef RootPath As String, ByVal NodeId As LongInt, _
    ByRef Context As HeapLifetimeContext)
    Dim As UByte Finding = Context.ReleaseFindings(NodeId)
    If Finding = 0 Then Exit Sub
    If Finding And HEAP_LIFETIME_RELEASE_RAW_FROM_DELETE Then
        NumericSemanticReport RootPath, Context.ReleaseExpressions(NodeId), 0, "FBL-PTR-022", _
            "compiler-owned raw allocation is released by parsed Delete rather than Deallocate.", "ptr"
    End If
    If Finding And HEAP_LIFETIME_RELEASE_NEW_FROM_RAW Then _
        MemorySemanticReport RootPath, NodeId, "FBL-PTR-022", _
            "compiler-owned New allocation is passed to raw Deallocate rather than its Delete family.", "ptr"
    If Finding And HEAP_LIFETIME_RELEASE_SHAPE Then
        NumericSemanticReport RootPath, Context.ReleaseExpressions(NodeId), 0, "FBL-PTR-032", _
            "compiler-owned New allocation and parsed Delete use different scalar/array forms.", "ptr"
    End If
    If Finding And HEAP_LIFETIME_RELEASE_AGAIN Then
        MemorySemanticReport RootPath, NodeId, "FBL806", _
            "compiler-owned local pointer is released again without an intervening new value."
        MemorySemanticReport RootPath, NodeId, "FBL-PTR-009", _
            "compiler-owned local pointer is released again or dereferenced after release without an intervening new value.", "ptr"
    End If
End Sub

Sub RunHeapLifetimeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    If RuleIsEnabled("FBL805", "memory") = 0 AndAlso RuleIsEnabled("FBL806", "memory") = 0 AndAlso _
       RuleIsEnabled("FBL-PTR-009", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-022", "ptr") = 0 AndAlso _
       RuleIsEnabled("FBL-PTR-032", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-034", "ptr") = 0 AndAlso _
       RuleIsEnabled("FBL316", "memory") = 0 Then Exit Sub
    Dim As HeapLifetimeContext Context
    Dim As LongInt WorkLeft
    If CollectHeapLifetime(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    For NodeId As LongInt = 1 To UBound(Context.AllocationFamilies)
        If Context.LeakFindings(NodeId) = 0 Then Continue For
        If Context.AllocationFamilies(NodeId) = MEMORY_FAMILY_RAW Then
            MemorySemanticReport RootPath, NodeId, "FBL805", _
                "compiler-owned local raw allocation has no observed release or ownership escape before scope exit."
        Else
            MemorySemanticReport RootPath, NodeId, "FBL-PTR-034", _
                "compiler control flow can lose this local New allocation before release or ownership transfer.", "ptr"
        End If
    Next NodeId
    For NodeId As LongInt = 1 To UBound(Context.ReleaseFindings)
        HeapLifetimeReportRelease RootPath, NodeId, Context
    Next NodeId
    For NodeId As LongInt = 1 To UBound(Context.UseFindings)
        If Context.UseFindings(NodeId) AndAlso RuleIsEnabled("FBL-PTR-009", "ptr") = 0 Then _
            MemorySemanticReport RootPath, NodeId, "FBL316", _
                "compiler control flow uses a local heap pointer after its allocation was released."
        If Context.UseFindings(NodeId) And HEAP_LIFETIME_USE_DEREFERENCE Then
            MemorySemanticReport RootPath, NodeId, "FBL806", _
                "compiler-owned local pointer is dereferenced after release without an intervening new value."
            MemorySemanticReport RootPath, NodeId, "FBL-PTR-009", _
                "compiler-owned local pointer is released again or dereferenced after release without an intervening new value.", "ptr"
        ElseIf Context.UseFindings(NodeId) And HEAP_LIFETIME_USE_VALUE Then
            MemorySemanticReport RootPath, NodeId, "FBL-PTR-009", _
                "compiler control flow uses a local heap pointer after its allocation was released.", "ptr"
        End If
    Next NodeId
End Sub

#EndIf
' end of fb_linter_heap_lifetime_rules.bi
