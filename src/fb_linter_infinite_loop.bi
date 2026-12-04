' Project: fb-linter loop termination policy
' File: fb_linter_infinite_loop.bi
' Purpose: Detect loops whose stable local condition cannot change or exit.
' Responsibilities: Validate condition variables, writes, aliases and resolved
' control transfers before reporting an obvious infinite repetition.
' This file intentionally does NOT reason about shared state, floating values,
' member storage, arbitrary calls in conditions or bare Boolean predicates.
'
' LLVM's bugprone-infinite-loop checker requires local condition variables,
' no aliases, no condition call, no mutation and no descendant escape. This
' implementation keeps that boundary and consumes compiler facts instead of
' matching names or reparsing FreeBASIC source text.
#Ifndef FB_LINTER_INFINITE_LOOP_BI
#Define FB_LINTER_INFINITE_LOOP_BI

Const INFINITE_LOOP_RULE_ID As String = "FBL-LOOP-025"
Const INFINITE_LOOP_WORK_LIMIT As LongInt = 32000000
Const INFINITE_LOOP_DEPTH_LIMIT As Integer = 128

Type InfiniteLoopCandidate
    HeaderRow As LongInt
    ConditionRow As LongInt
    BlockRow As LongInt
    FirstVariable As LongInt
    VariableCount As LongInt
    Unsafe As UByte
End Type

Type InfiniteLoopVariable
    CandidateSlot As LongInt
    SymbolId As LongInt
    NextForSymbol As LongInt
End Type

Type InfiniteLoopFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
End Type

' -------------------------------------------------------------------------
' Compiler-owned loop and lexical scope relationships
' -------------------------------------------------------------------------

Private Function InfiniteLoopContainsStatement(ByVal LoopBlockRow As LongInt, _
    ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    If LoopBlockRow = 0 OrElse StatementRow = 0 Then Return 0
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To INFINITE_LOOP_DEPTH_LIMIT - 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Return 0
        If BlockRow = LoopBlockRow Then Return -1
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function InfiniteLoopIndexBlocks(OpeningBlocks() As LongInt, _
    ClosingBlocks() As LongInt, ByRef WorkLeft As LongInt) As Integer
    ReDim OpeningBlocks(0 To Schema27RowCount)
    ReDim ClosingBlocks(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "while" OrElse _
           Schema27Value(RowIndex, 5) = "do" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If StatementRow = 0 OrElse OpeningBlocks(StatementRow) <> 0 Then Return 0
            OpeningBlocks(StatementRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        If Schema27Value(BlockRow, 5) = "do" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
            If StatementRow = 0 OrElse ClosingBlocks(StatementRow) <> 0 Then Return 0
            ClosingBlocks(StatementRow) = BlockRow
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Stable condition variables
' -------------------------------------------------------------------------

Private Function InfiniteLoopStableVariable(ByVal ExpressionRow As LongInt, _
    Aliases() As LongInt, ByRef SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    SymbolId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), _
        Aliases(), WorkLeft)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As ConversionNumericType NumericType
    If NumericSemanticExpressionType(ExpressionRow, NumericType) = 0 OrElse _
       NumericType.IsFloating OrElse NumericType.IsBoolean Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
           (.Attributes And Rejected) <> 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) = 0 Then Return 0
        If .DataTypeId <> Schema27Number(ExpressionRow, 12) OrElse _
           .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) OrElse _
           ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           ContractSymbols(.OwnerId).BodyHasOpaqueCode Then Return 0
    End With
    Return -1
End Function

Private Function InfiniteLoopConditionExpression(ByVal ExpressionRow As LongInt, _
    Aliases() As LongInt, Symbols() As LongInt, ByRef SymbolCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "infinite-loop condition work budget exceeded": Return 0
    If Depth >= INFINITE_LOOP_DEPTH_LIMIT Then _
        FailureText = "infinite-loop condition depth exceeded": Return 0
    If ExpressionRow = 0 Then _
        FailureText = "infinite-loop condition expression is unavailable": Return 0
    ' Generated condition nodes can hide macro-controlled state or an origin
    ' that cannot be edited at the reported loop header. Keep those conditions
    ' outside this source-level diagnostic.
    If Schema27Number(ExpressionRow, 2) <> 1 Then Return 0
    If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt ClassId = Schema27Number(ExpressionRow, 8)
    Select Case ClassId
    Case FBLINT_SEMANTIC_NODE_CLASS_VAR
        Dim As LongInt SymbolId
        If InfiniteLoopStableVariable(ExpressionRow, Aliases(), SymbolId, _
           WorkLeft) = 0 Then Return 0
        For Slot As LongInt = 1 To SymbolCount
            If Symbols(Slot) = SymbolId Then Return -1
        Next Slot
        If SymbolCount >= UBound(Symbols) Then _
            FailureText = "infinite-loop condition variable capacity exceeded": Return 0
        SymbolCount += 1
        Symbols(SymbolCount) = SymbolId
        Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_CONST
        Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_CALL, 19
        Return 0
    End Select
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow = 0 Then Return 0
    Dim As String KindText = Schema27Value(OperandRow, 2)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Select Case KindText
    Case "group", "cast", "unary"
        Return InfiniteLoopConditionExpression(LeftRow, Aliases(), Symbols(), _
            SymbolCount, WorkLeft, FailureText, Depth + 1)
    Case "binary"
        If InfiniteLoopConditionExpression(LeftRow, Aliases(), Symbols(), _
           SymbolCount, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        Return InfiniteLoopConditionExpression(RightRow, Aliases(), Symbols(), _
            SymbolCount, WorkLeft, FailureText, Depth + 1)
    End Select
    Return 0
End Function

Private Function InfiniteLoopBareBoolean(ByVal ExpressionRow As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Return (Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
        Schema27Number(ExpressionRow, 12) = 1 AndAlso _
        Schema27Number(ExpressionRow, 14) = 0)
End Function

Private Function InfiniteLoopKnownTruth(ByVal ExpressionRow As LongInt, _
    Aliases() As LongInt, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    Known = 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then
        Known = -1
        Return (Magnitude <> 0)
    End If
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", _
        Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) <> "binary" Then Return 0
    Dim As LongInt LeftRow = NumericUngroup(Schema27Find("E", _
        Schema27Value(OperandRow, 4)), WorkLeft)
    Dim As LongInt RightRow = NumericUngroup(Schema27Find("E", _
        Schema27Value(OperandRow, 5)), WorkLeft)
    If LeftRow = 0 OrElse RightRow = 0 OrElse _
       Schema27Number(LeftRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       Schema27Number(RightRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Dim As LongInt LeftSymbol = ContractResolveSymbol( _
        Schema27Number(LeftRow, 13), Aliases(), WorkLeft)
    Dim As LongInt RightSymbol = ContractResolveSymbol( _
        Schema27Number(RightRow, 13), Aliases(), WorkLeft)
    If LeftSymbol < 1 OrElse LeftSymbol <> RightSymbol Then Return 0
    Select Case Schema27Value(OperandRow, 3)
    Case "equal", "less-or-equal", "greater-or-equal"
        Known = -1
        Return -1
    Case "not-equal", "less-than", "greater-than"
        Known = -1
        Return 0
    End Select
    Return 0
End Function

' WHILE repeats on true, while UNTIL repeats on false. Preserve that polarity
' when the compiler proves the original predicate value. Exact self-comparisons
' are also safe to fold because both operands are the same local storage read.
Private Function InfiniteLoopCannotRepeat(ByVal ExpressionRow As LongInt, _
    ByRef KindText As String, Aliases() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Known
    Dim As Integer IsTrue = InfiniteLoopKnownTruth(ExpressionRow, _
        Aliases(), Known, WorkLeft)
    If Known = 0 Then Return 0
    If KindText = "do-until" OrElse KindText = "loop-until" Then _
        Return IsTrue
    Return (IsTrue = 0)
End Function

' -------------------------------------------------------------------------
' Writes, aliases and exits
' -------------------------------------------------------------------------

Private Function InfiniteLoopInitializationAddress(ByVal AddressId As LongInt, _
    ByVal SymbolId As LongInt) As Integer
    Dim As LongInt MemoryId = ContractNodes(AddressId).ParentId
    If MemoryId < 1 OrElse ContractNodes(MemoryId).ClassId <> _
       FBLINT_SEMANTIC_NODE_CLASS_MEM OrElse _
       ContractNodes(MemoryId).LeftId <> AddressId OrElse _
       ContractNodes(MemoryId).MemoryOperation <> "fill" OrElse _
       ContractNodes(MemoryId).FillByte <> 0 Then Return 0
    Dim As LongInt DeclarationId = ContractNodes(MemoryId).ParentId
    If DeclarationId < 1 Then Return 0
    Return (ContractNodes(DeclarationId).ClassId = 24 AndAlso _
        ContractNodes(DeclarationId).SymbolId = SymbolId)
End Function

Private Sub InfiniteLoopMarkWrite(ByVal StatementRow As LongInt, _
    ByVal SymbolId As LongInt, Aliases() As LongInt, _
    FirstForSymbol() As LongInt, Variables() As InfiniteLoopVariable, _
    Candidates() As InfiniteLoopCandidate, ByRef WorkLeft As LongInt)
    SymbolId = ContractResolveSymbol(SymbolId, Aliases(), WorkLeft)
    If SymbolId < 1 OrElse SymbolId > UBound(FirstForSymbol) Then Exit Sub
    Dim As LongInt VariableSlot = FirstForSymbol(SymbolId)
    Do While VariableSlot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt CandidateSlot = Variables(VariableSlot).CandidateSlot
        If InfiniteLoopContainsStatement(Candidates(CandidateSlot).BlockRow, _
           StatementRow, WorkLeft) Then Candidates(CandidateSlot).Unsafe = 1
        VariableSlot = Variables(VariableSlot).NextForSymbol
    Loop
End Sub

Private Sub InfiniteLoopMarkSymbolUnsafe(ByVal SymbolId As LongInt, _
    FirstForSymbol() As LongInt, Variables() As InfiniteLoopVariable, _
    Candidates() As InfiniteLoopCandidate, ByRef WorkLeft As LongInt)
    If SymbolId < 1 OrElse SymbolId > UBound(FirstForSymbol) Then Exit Sub
    Dim As LongInt VariableSlot = FirstForSymbol(SymbolId)
    Do While VariableSlot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Candidates(Variables(VariableSlot).CandidateSlot).Unsafe = 1
        VariableSlot = Variables(VariableSlot).NextForSymbol
    Loop
End Sub

Private Sub InfiniteLoopMarkEnclosing(ByVal StatementRow As LongInt, _
    CandidateByBlock() As LongInt, Candidates() As InfiniteLoopCandidate, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    For Depth As Integer = 0 To INFINITE_LOOP_DEPTH_LIMIT - 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Exit Sub
        Dim As LongInt CandidateSlot = CandidateByBlock(BlockRow)
        If CandidateSlot > 0 Then Candidates(CandidateSlot).Unsafe = 1
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
End Sub

Declare Function ImmutableReadOnlyAddress(ByVal AddressId As LongInt, ByRef WorkLeft As LongInt) As Integer
Declare Function ImmutableReadOnlyBinding(ByVal SymbolId As LongInt, ByVal StatementRow As LongInt, _
    Aliases() As LongInt, Paths() As ContractStoragePath, ByRef WorkLeft As LongInt) As Integer
Declare Function ImmutableDescriptorAddress(ByVal AddressId As LongInt, ByVal SymbolId As LongInt, _
    DescriptorOwners() As LongInt, Paths() As ContractStoragePath, ByRef WorkLeft As LongInt) As Integer

Private Function InfiniteLoopIndexEffects(Aliases() As LongInt, _
    FirstForSymbol() As LongInt, Variables() As InfiniteLoopVariable, _
    Candidates() As InfiniteLoopCandidate, ByVal CandidateCount As LongInt, _
    CandidateByBlock() As LongInt, Escapes() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal ImmutablePolicy As Integer = 0) As Integer
    Dim As ContractStoragePath StoragePaths()
    Dim As LongInt DescriptorOwners()
    Dim As UByte PureConditionStatements()
    If ImmutablePolicy Then
        ReDim StoragePaths(0 To UBound(ContractNodes))
        ReDim DescriptorOwners(0 To UBound(ContractSymbols))
        ReDim PureConditionStatements(0 To Schema27RowCount)
        For Slot As LongInt = 1 To CandidateCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            PureConditionStatements(Candidates(Slot).ConditionRow) = 1
        Next Slot
        Dim As LongInt RelationRow = Schema27First("H")
        Do While RelationRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Schema27Value(RelationRow, 5) = "array-descriptor" Then _
                DescriptorOwners(Schema27Number(RelationRow, 4)) = Schema27Number(RelationRow, 2)
            RelationRow = Schema27Rows(RelationRow).NextTag
        Loop
    End If
    ReDim Escapes(0 To UBound(ContractSymbols))
    Dim As LongInt BindingRows(), BindingCount = Schema27Count("B")
    Dim As String BindingRoles()
    ReDim BindingRows(0 To BindingCount)
    ReDim BindingRoles(0 To BindingCount)
    Dim As LongInt RowIndex = Schema27First("B"), BindingId
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        BindingId += 1
        If BindingId > BindingCount Then _
            FailureText = "infinite-loop binding count is inconsistent": Return 0
        BindingRows(BindingId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then _
        FailureText = "infinite-loop binding index is incomplete": Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then _
            FailureText = "infinite-loop access binding is invalid": Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 2)
        If Schema20Choice(RoleText, _
           "|read|write|read-write|address|byref|callee|") = 0 Then _
            FailureText = "infinite-loop access role is invalid": Return 0
        If Len(BindingRoles(BindingId)) = 0 Then
            BindingRoles(BindingId) = RoleText
        ElseIf BindingRoles(BindingId) <> RoleText Then
            BindingRoles(BindingId) = "invalid"
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For BindingId = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt BindingRow = BindingRows(BindingId)
        If Schema27Value(BindingRow, 2) <> "reference" Then Continue For
        Dim As LongInt SymbolId = ContractResolveSymbol( _
            Schema27Number(BindingRow, 1), Aliases(), WorkLeft)
        If SymbolId < 1 OrElse SymbolId > UBound(FirstForSymbol) OrElse _
           FirstForSymbol(SymbolId) = 0 Then Continue For
        Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", _
            LTrim(Str(BindingId)))
        Dim As LongInt StatementRow = Schema27Find("ST", _
            Schema27Value(OwnerRow, 3))
        If OwnerRow = 0 OrElse StatementRow = 0 OrElse _
           Len(BindingRoles(BindingId)) = 0 OrElse _
           BindingRoles(BindingId) = "invalid" Then
            InfiniteLoopMarkSymbolUnsafe SymbolId, FirstForSymbol(), _
                Variables(), Candidates(), WorkLeft
        Else
            Select Case BindingRoles(BindingId)
            Case "address"
                Escapes(SymbolId) = 1
            Case "byref"
                If ImmutablePolicy = 0 OrElse ImmutableReadOnlyBinding(SymbolId, StatementRow, _
                    Aliases(), StoragePaths(), WorkLeft) = 0 Then Escapes(SymbolId) = 1
            Case "write", "read-write"
                InfiniteLoopMarkWrite StatementRow, SymbolId, Aliases(), _
                    FirstForSymbol(), Variables(), Candidates(), WorkLeft
            End Select
        End If
    Next BindingId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As LongInt TargetId, SymbolId
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET Then
                SymbolId = ContractResolveSymbol(.SymbolId, Aliases(), WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) Then _
                    Escapes(SymbolId) = 1
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                TargetId = MemorySemanticUnwrap(.LeftId, WorkLeft)
                If TargetId > 0 AndAlso (ImmutablePolicy OrElse ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR) Then
                    Dim As LongInt RootId = ContractNodes(TargetId).SymbolId
                    If ImmutablePolicy Then RootId = ContractStorageRoot(TargetId, StoragePaths(), WorkLeft)
                    SymbolId = ContractResolveSymbol(RootId, Aliases(), WorkLeft)
                    If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) Then
                        Dim As Integer Confined = InfiniteLoopInitializationAddress(NodeId, SymbolId)
                        If ImmutablePolicy Then
                            Confined = InfiniteLoopInitializationAddress(NodeId, RootId)
                            Confined Or= ImmutableDescriptorAddress(NodeId, SymbolId, DescriptorOwners(), StoragePaths(), WorkLeft)
                            Confined Or= ImmutableReadOnlyAddress(NodeId, WorkLeft)
                            ' The complete original condition already excludes
                            ' calls, explicit addresses and indirect loads.
                            ' Addresses introduced by builtin lowering there
                            ' implement reads; they do not publish aliases.
                            Dim As LongInt SourceRow = Schema27Find("ST", Schema27Value( _
                                Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
                            If SourceRow > 0 AndAlso PureConditionStatements(SourceRow) Then Confined = -1
                        End If
                        If Confined = 0 Then Escapes(SymbolId) = 1
                    End If
                End If
                If ImmutablePolicy Then TargetId = 0
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                TargetId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
                   .OperatorOptionsKnown AndAlso (.OperatorOptions And 1) = 0 AndAlso _
                   .BranchTargetId = 0 Then
                TargetId = .LeftId
            End If
        End With
        If ImmutablePolicy AndAlso TargetId > 0 Then
            Dim As LongInt RootId = ContractStorageRoot(TargetId, StoragePaths(), WorkLeft)
            Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value( _
                Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            If OwnerRow > 0 Then InfiniteLoopMarkWrite OwnerRow, RootId, Aliases(), _
                FirstForSymbol(), Variables(), Candidates(), WorkLeft
            Continue For
        End If
        If TargetId < 1 OrElse ContractNodes(TargetId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value( _
            Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        SymbolId = ContractResolveSymbol(ContractNodes(TargetId).SymbolId, _
            Aliases(), WorkLeft)
        If StatementRow = 0 Then
            InfiniteLoopMarkSymbolUnsafe SymbolId, FirstForSymbol(), _
                Variables(), Candidates(), WorkLeft
        Else
            InfiniteLoopMarkWrite StatementRow, SymbolId, Aliases(), _
                FirstForSymbol(), Variables(), Candidates(), WorkLeft
        End If
    Next NodeId
    For VariableSlot As LongInt = 1 To UBound(Variables)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Variables(VariableSlot).CandidateSlot = 0 Then Exit For
        If Escapes(Variables(VariableSlot).SymbolId) Then _
            Candidates(Variables(VariableSlot).CandidateSlot).Unsafe = 1
    Next VariableSlot

    Dim As String KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then Return 0
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String KeywordText = EmptyBodyKeyword(RowIndex, KeywordNames())
        If ImmutablePolicy = 0 AndAlso Schema20Choice(KeywordText, "|EXIT|GOTO|RETURN|") <> 0 Then
            Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
            If Schema27Value(EndingRow, 3) <> "parsed" Then Return 0
            InfiniteLoopMarkEnclosing RowIndex, CandidateByBlock(), _
                Candidates(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then Return 0
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), _
       UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then Return 0
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ' Ordinary loop backedges and resolved GOTO blocks also terminate a
        ' basic block. Only a terminating call represents the upstream
        ' no-return-call exclusion; source transfers were handled above.
        If (ImmutablePolicy = 0 AndAlso Blocks(Slot).KindText = "call" AndAlso Blocks(Slot).Terminates) OrElse _
           Blocks(Slot).HasOpaqueFlow OrElse Blocks(Slot).HasEmbeddedAssembly OrElse _
           Blocks(Slot).KindText = "assembly" Then _
            InfiniteLoopMarkEnclosing Blocks(Slot).OwnerRow, _
                CandidateByBlock(), Candidates(), WorkLeft
    Next Slot
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Candidate collection and atomic publication
' -------------------------------------------------------------------------

Sub RunInfiniteLoopChecks(ByRef RootPath As String)
    Dim As String RuleId = INFINITE_LOOP_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "loop") = 0 Then Exit Sub
    TraceLog "infinite-loop analysis: " + RootPath
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, _
           "loop-condition-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "direct-source-writes"), 3) <> "available" OrElse _
           Schema20Choice(Schema27Value(Schema27Find("CAP", ModuleText, _
           "source-access-roles"), 3), "|partial|available|") = 0 OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "statement-control-operations"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "lowered-ast"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: infinite-loop inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27ValidateLoopConditionCoverage() = 0 Then
        RecordAnalysisFailure "fb-linter: infinite-loop condition coverage is incomplete for " + RootPath
        Exit Sub
    End If

    Dim As LongInt WorkLeft = INFINITE_LOOP_WORK_LIMIT
    Dim As String FailureText
    Dim As LongInt Aliases(), OpeningBlocks(), ClosingBlocks()
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 OrElse InfiniteLoopIndexBlocks(OpeningBlocks(), _
       ClosingBlocks(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: infinite-loop block index is incomplete for " + RootPath
        Exit Sub
    End If

    Dim As InfiniteLoopCandidate Candidates()
    Dim As InfiniteLoopVariable Variables()
    Dim As LongInt FirstForSymbol(), CandidateByBlock()
    ReDim Candidates(0 To Schema27Count("ST"))
    ReDim Variables(0 To Schema27Count("E"))
    ReDim FirstForSymbol(0 To UBound(ContractSymbols))
    ReDim CandidateByBlock(0 To Schema27RowCount)
    Dim As LongInt CandidateCount, VariableCount
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
           Left(Schema27Value(RowIndex, 3), 26) <> _
           "loop-condition-expression:" OrElse _
           Schema27Value(RowIndex, 4) = "0" Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As String StatementText = Mid(Schema27Value(RowIndex, 3), 27)
        Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
        Dim As LongInt KindRow = Schema27Find("K", "symbol", _
            Schema27Value(RowIndex, 2), "loop-condition-kind:" + StatementText)
        Dim As String KindText = Schema27Value(KindRow, 4)
        Dim As LongInt LoopBlockRow
        Select Case KindText
        Case "while", "do-while", "do-until"
            LoopBlockRow = OpeningBlocks(StatementRow)
        Case "loop-while", "loop-until"
            LoopBlockRow = ClosingBlocks(StatementRow)
        Case Else
            FailureText = "infinite-loop condition kind is invalid"
        End Select
        Dim As LongInt ExpressionRow = Schema27Find("E", _
            Schema27Value(RowIndex, 4))
        If LoopBlockRow = 0 OrElse StatementRow = 0 OrElse _
           ExpressionRow = 0 Then
            FailureText = "infinite-loop condition ownership is incomplete"
        ElseIf Schema27Number(StatementRow, 11) = 1 AndAlso _
               InfiniteLoopBareBoolean(ExpressionRow, WorkLeft) = 0 AndAlso _
               InfiniteLoopCannotRepeat(ExpressionRow, KindText, _
                   Aliases(), WorkLeft) = 0 Then
            Dim As LongInt Symbols()
            ReDim Symbols(0 To Schema27Count("E"))
            Dim As LongInt SymbolCount
            If InfiniteLoopConditionExpression(ExpressionRow, Aliases(), _
               Symbols(), SymbolCount, WorkLeft, FailureText) AndAlso _
               SymbolCount > 0 Then
                Dim As Integer SameProcedure = -1
                Dim As LongInt ProcedureId = Schema27Number(StatementRow, 4)
                For Slot As LongInt = 1 To SymbolCount
                    If ContractSymbols(Symbols(Slot)).OwnerId <> ProcedureId Then
                        SameProcedure = 0
                        Exit For
                    End If
                Next Slot
                If SameProcedure = 0 Then _
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                If CandidateCount >= UBound(Candidates) Then _
                    FailureText = "infinite-loop candidate capacity exceeded": Exit Do
                CandidateCount += 1
                With Candidates(CandidateCount)
                    .HeaderRow = Schema27Find("ST", Schema27Value(LoopBlockRow, 3))
                    .ConditionRow = StatementRow
                    .BlockRow = LoopBlockRow
                    .FirstVariable = VariableCount + 1
                    .VariableCount = SymbolCount
                End With
                If Candidates(CandidateCount).HeaderRow = 0 OrElse _
                   CandidateByBlock(LoopBlockRow) <> 0 Then
                    FailureText = "infinite-loop block ownership is ambiguous": Exit Do
                End If
                CandidateByBlock(LoopBlockRow) = CandidateCount
                For Slot As LongInt = 1 To SymbolCount
                    If VariableCount >= UBound(Variables) Then _
                        FailureText = "infinite-loop variable capacity exceeded": Exit For
                    VariableCount += 1
                    Variables(VariableCount).CandidateSlot = CandidateCount
                    Variables(VariableCount).SymbolId = Symbols(Slot)
                    Variables(VariableCount).NextForSymbol = _
                        FirstForSymbol(Symbols(Slot))
                    FirstForSymbol(Symbols(Slot)) = VariableCount
                Next Slot
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "infinite-loop traversal work budget exceeded"
    If Len(FailureText) Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    TraceLog "infinite-loop candidates=" + LTrim(Str(CandidateCount))

    Dim As UByte Escapes()
    If InfiniteLoopIndexEffects(Aliases(), FirstForSymbol(), Variables(), _
       Candidates(), CandidateCount, CandidateByBlock(), Escapes(), _
       WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "infinite-loop effect proof is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt UnsafeCount
    For Slot As LongInt = 1 To CandidateCount
        If Candidates(Slot).Unsafe Then UnsafeCount += 1
    Next Slot
    TraceLog "infinite-loop unsafe=" + LTrim(Str(UnsafeCount))

    Dim As InfiniteLoopFinding Pending()
    ReDim Pending(0 To CandidateCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Candidates(Slot).Unsafe Then Continue For
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        EmptyBodyReportSite RootPath, Candidates(Slot).HeaderRow, _
            SitePath, SiteLine, SiteColumn
        If Len(SitePath) = 0 OrElse SiteLine < 1 OrElse SiteColumn < 1 Then
            FailureText = "infinite-loop reporting site is unavailable": Exit For
        End If
        Pending(PendingCount).Path = SitePath
        Pending(PendingCount).LineNumber = SiteLine
        Pending(PendingCount).ColumnNumber = SiteColumn
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "infinite-loop publication work budget exceeded"
    If Len(FailureText) Then _
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

    Dim As String MessageText = "Once this loop repeats, none of its stable local integer condition variables can change and no accepted exit can end the repetition. Update a condition variable or add an explicit terminating path."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, _
               Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
               RuleId, MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: infinite-loop finding publication failed for " + RootPath
            Exit Sub
        End If
    End If
    ConstantInitializeReporting
    Dim As String CategoryText = "loop"
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, _
            Pending(Slot).ColumnNumber, RuleId, MessageText, CategoryText, _
            SEVERITY_WARNING
    Next Slot
End Sub

#Include Once "fb_linter_immutable_conditions.bi"

#EndIf
' end of fb_linter_infinite_loop.bi
