' Project: fb-linter conditional initialization policy
' File: fb_linter_conditional_initialization.bi
' Purpose: Review explicit defaults immediately replaced by complete IF arms.
' Responsibilities: Discardable defaults, native uses, branch writes and effects.
' This file intentionally does NOT parse IF text or manufacture value blocks.
#Ifndef FB_LINTER_CONDITIONAL_INITIALIZATION_BI
#Define FB_LINTER_CONDITIONAL_INITIALIZATION_BI

Type ConditionalInitContext
    Initializers(Any) As Long
    SafeValues(Any) As UByte
    NativeHeads(Any) As Long
    NativeNext(Any) As Long
    NativeCounts(Any) As Long
    NativeWrites(Any) As Long
End Type

Private Function ConditionalInitNativeStore(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    ' A trivial aggregate literal can lower directly into several destination
    ' field writes. Count these as stores, while retaining every hidden RHS
    ' read as a reason to keep the original staged declaration.
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        If Schema27Value(Schema27Find("N", LTrim(Str(NodeId))), 3) = "root" Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
        With ContractNodes(ParentId)
            If .LeftId <> NodeId Then Return 0
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN, FBLINT_SEMANTIC_NODE_CLASS_MEM
                Return -1
            Case 5, 6, 19, 20
                NodeId = ParentId
            Case 3
                If .OperatorText <> "add" AndAlso .OperatorText <> "subtract" Then Return 0
                If .RightId < 1 OrElse ContractNodes(.RightId).ClassId <> 16 Then Return 0
                NodeId = ParentId
            Case Else: Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function ConditionalInitNativeBase(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = 17 Then Return EnumCanonicalSymbolId(.SymbolId)
            Select Case .ClassId
            Case 5, 6, 18, 19, 20: NodeId = .LeftId
            Case 3
                If .OperatorText <> "add" AndAlso .OperatorText <> "subtract" Then Return 0
                NodeId = .LeftId
            Case Else: Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Sub ConditionalInitIndex(ByRef InputsContext As ConditionalInitContext, ByRef Context As LateInitContext, _
    Groups() As DeclarationInputGroup, Inputs() As DeclarationTypeInput, ByVal InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    Dim As LongInt Bound = UBound(ContractSymbols)
    ReDim InputsContext.Initializers(0 To Bound), InputsContext.SafeValues(0 To Bound)
    ReDim InputsContext.NativeHeads(0 To Bound), InputsContext.NativeNext(0 To Schema27RowCount)
    ReDim InputsContext.NativeCounts(0 To Schema27RowCount)
    ReDim InputsContext.NativeWrites(0 To Schema27RowCount)
    Dim As UByte Initialized()
    ReDim Initialized(0 To Bound)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(Inputs(Slot).SymbolRow, 1))
        If SymbolId > 0 AndAlso Inputs(Slot).InitializerKind <> 1 AndAlso _
           Schema20Choice(Groups(Inputs(Slot).GroupSlot).KindText, "|dim|var|") Then Initialized(SymbolId) = 1
    Next Slot
    For SymbolId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractSymbols(SymbolId)
            Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
               .ArrayRank = 0 AndAlso (.Attributes And Rejected) = 0 Then
                If Initialized(SymbolId) OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) Then
                    If LateInitValueType(.DataTypeId, .SubTypeId, LateInitSymbolModule(SymbolId), -1, Context, WorkLeft) Then InputsContext.SafeValues(SymbolId) = 1
                End If
            End If
        End With
    Next SymbolId
    Dim As Long Parents(), ByRefParameters()
    ReDim Parents(0 To UBound(ContractNodes)), ByRefParameters(0 To Bound)
    For Slot As LongInt = 0 To ContractParameterCount - 1
        With ContractParameters(Slot)
            If .ModeText = "byref" OrElse .ModeText = "bydesc" Then ByRefParameters(.SymbolId) = 1
        End With
    Next Slot
    Dim As LongInt RowIndex = Schema27First("B"), BindingId
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        BindingId += 1
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId > 0 AndAlso InputsContext.SafeValues(SymbolId) AndAlso Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt AccessRow = Schema27Find("ACC", LTrim(Str(BindingId)))
            If Schema20Choice(Schema27Value(AccessRow, 2), "|read|write|read-write|") = 0 Then InputsContext.SafeValues(SymbolId) = 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "source-assignment-kind" AndAlso _
           Schema27Value(RowIndex, 4) = "initializer" Then
            Dim As String Identity = Schema27Value(RowIndex, 2)
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(Schema27Find("K", "expression", Identity, "source-assignment-symbol"), 4))
            If SymbolId > 0 AndAlso Context.Candidates(SymbolId) Then
                Dim As LongInt ExpressionRow = Schema27Find("E", Identity)
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Identity), 3))
                If InputsContext.Initializers(SymbolId) OrElse StatementRow <> Context.Declarations(SymbolId) Then
                    FailureText = "conditional initialization original default ownership is inconsistent": Exit Do
                End If
                InputsContext.Initializers(SymbolId) = CLng(ExpressionRow)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        Parents(NodeId) = CLng(Schema27Number(RowIndex, 2))
        If ContractNodes(NodeId).ClassId = 17 Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            Dim As LongInt PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", LTrim(Str(NodeId))), 2))
            If SymbolId > 0 AndAlso Context.Candidates(SymbolId) AndAlso Schema27Value(PhaseRow, 3) = "pre-load" Then
                InputsContext.NativeNext(RowIndex) = InputsContext.NativeHeads(SymbolId)
                InputsContext.NativeHeads(SymbolId) = CLng(RowIndex)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolId, ParentId = Parents(NodeId)
        With ContractNodes(NodeId)
            If .ClassId = 6 Then
                SymbolId = ConditionalInitNativeBase(.LeftId, WorkLeft)
                If SymbolId < 1 Then Continue For
                For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                    If ParentId < 1 OrElse ParentId > UBound(Parents) Then Exit For
                    If ContractNodes(ParentId).ClassId <> 22 AndAlso ContractNodes(ParentId).ClassId <> 5 Then Exit For
                    ParentId = Parents(ParentId)
                Next Depth
                ' Native MEM nodes clear/copy buffers without retaining their
                ' addresses. Automatic zeroing and POD copies use this route.
                If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
                   ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then Continue For
                Dim As Integer NativeStringUse
                If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso ContractNodes(ParentId).ClassId = 9 Then
                    Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(ContractNodes(ParentId).SymbolId)))
                    Dim As String AliasText = UCase(Schema27Value(TypeRow, 15))
                    NativeStringUse = Schema27Value(TypeRow, 18) = "runtime" AndAlso _
                        (Left(AliasText, 6) = "FB_STR" OrElse Left(AliasText, 7) = "FB_WSTR" OrElse Left(AliasText, 7) = "FB_USTR")
                End If
                If NativeStringUse Then Continue For
            ElseIf .ClassId = 22 Then
                If .SymbolId < 1 OrElse .SymbolId > Bound OrElse ByRefParameters(.SymbolId) = 0 Then Continue For
                Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(ContractSymbols(.SymbolId).OwnerId)))
                If Schema27Value(TypeRow, 18) = "runtime" Then Continue For
                SymbolId = ConditionalInitNativeBase(.LeftId, WorkLeft)
            End If
        End With
        If SymbolId > 0 Then
            InputsContext.SafeValues(SymbolId) = 0
            If Context.Candidates(SymbolId) Then Context.UnsafeSymbols(SymbolId) = 1
        End If
    Next NodeId
    For SymbolId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Context.Candidates(SymbolId) AndAlso InputsContext.Initializers(SymbolId) = 0 Then
            FailureText = "conditional initialization original default is missing": Exit For
        End If
    Next SymbolId
    If WorkLeft < 0 Then FailureText = "conditional initialization input budget exceeded"
End Sub

Private Function ConditionalInitStableLiteral(ByRef Fact As SemanticExpressionFact, ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Destination = ContractSymbols(SymbolId).DataTypeId And &H1FF
    Dim As Integer CrossEncoding = (Fact.ValueKind = "bytes" AndAlso Destination = 7) OrElse _
        (Fact.ValueKind = "wide-units" AndAlso (Destination = 17 OrElse Destination = 18))
    If CrossEncoding = 0 Then Return -1
    ' Cross narrow/wide conversion can depend on locale state changed by the
    ' condition. Only ordinary ASCII text has an invariant conversion here;
    ' escape/shift controls and extended units must retain their staging.
    Dim As Integer WideBytes
    If Fact.ValueKind = "wide-units" Then WideBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(Schema27Rows(Fact.RowIndex).ModuleOrdinal)), "7"), 4))
    Dim As ULong Units()
    Dim As Integer Count, Known
    If SemanticStringConstantUnits(Fact, WideBytes, Units(), Count, Known, WorkLeft, FailureText) = 0 OrElse Known = 0 Then Return 0
    For Index As Integer = 0 To Count - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Units(Index) <> 0 AndAlso Units(Index) <> 9 AndAlso Units(Index) <> 10 AndAlso Units(Index) <> 13 AndAlso _
           (Units(Index) < 32 OrElse Units(Index) > 126) Then Return 0
    Next Index
    Return -1
End Function

Private Function ConditionalInitDefault(ByVal SymbolId As LongInt, ByRef InputsContext As ConditionalInitContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Fact, Original
    If SemanticExpressionRead(Schema27Number(InputsContext.Initializers(SymbolId), 1), Fact) = 0 Then Return 0
    ' A completed constant has no surviving evaluation. For a simple local
    ' read, independence is proved by complete access roles and native escapes.
    ' Calls, dereferences and arithmetic that might trap must remain staged.
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Fact.ClassId = 16 AndAlso Fact.ValueRow > 0 Then Return -1
        If Fact.ClassId = 17 Then
            Dim As LongInt BoundId = EnumCanonicalSymbolId(Fact.SymbolId)
            If BoundId > 0 AndAlso BoundId <= UBound(InputsContext.SafeValues) Then
                ' The compiler reserves attribute1024 for literal storage.
                If (ContractSymbols(BoundId).Attributes And 1024) AndAlso Fact.ValueRow > 0 Then _
                    Return ConditionalInitStableLiteral(Fact, SymbolId, WorkLeft, FailureText)
                ' Keep a variable's default conversion at its original point.
                ' A condition can change floating rounding or locale state even
                ' when it cannot mutate an unescaped source local.
                If BoundId <> SymbolId AndAlso InputsContext.SafeValues(BoundId) AndAlso Fact.OperatorRow = 0 AndAlso _
                   (Fact.Dtype And &H1FF) = (ContractSymbols(SymbolId).DataTypeId And &H1FF) AndAlso _
                   EnumCanonicalSymbolId(Fact.SubtypeId) = EnumCanonicalSymbolId(ContractSymbols(SymbolId).SubTypeId) Then Return -1
            End If
        End If
        If SemanticExpressionPredecessor(Fact, Original) = 0 Then Return 0
        If Original.Identity >= Fact.Identity OrElse SemanticExpressionSameType(Fact, Original) = 0 OrElse _
           Fact.ClassId <> Original.ClassId OrElse Fact.SymbolId <> Original.SymbolId Then Return 0
        Fact = Original
    Next Depth
    FailureText = "conditional initialization default provenance exceeds its depth limit": Return 0
End Function

' The backend may fold a macro-expanded read into the destination's native
' store. Walk the compiler's original expression graph as an independent
' witness before recommending that the initial value be moved.
Private Function ConditionalInitValueReadsTarget(ByVal ExpressionId As LongInt, ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    ' Bound temporary storage; a deeper expression is conservatively rejected.
    Const StackLimit As Integer = 256
    Dim As LongInt Pending(0 To StackLimit - 1)
    Dim As Integer Count = 1
    Pending(0) = ExpressionId

    Do While Count > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return -1
        Count -= 1
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(Pending(Count), Fact) = 0 Then Return -1
        If Fact.SymbolId > 0 AndAlso _
           EnumCanonicalSymbolId(Fact.SymbolId) = EnumCanonicalSymbolId(SymbolId) Then Return -1
        If Fact.OperatorRow > 0 Then
            For FieldIndex As Integer = 4 To 5
                Dim As LongInt ChildId = Schema27Number(Fact.OperatorRow, FieldIndex)
                If ChildId > 0 Then
                    If Count >= StackLimit Then Return -1
                    Pending(Count) = ChildId
                    Count += 1
                End If
            Next FieldIndex
        End If
    Loop
    Return 0
End Function

Private Function ConditionalInitFirstWrite(ByVal SymbolId As LongInt, Arms() As IfArmInput, Assignments() As AssignmentInput, _
    ByRef Context As LateInitContext, ByRef InputsContext As ConditionalInitContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt DeclarationRow = Context.Declarations(SymbolId), HeaderRow = Schema27Rows(DeclarationRow).NextTag
    If HeaderRow < 1 OrElse Schema27Value(HeaderRow, 3) <> Schema27Value(DeclarationRow, 3) OrElse _
       Schema27Value(HeaderRow, 4) <> Schema27Value(DeclarationRow, 4) OrElse Context.ArmHeads(HeaderRow) = 0 Then Return 0
    If ConditionalInitDefault(SymbolId, InputsContext, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt FirstBinding = Context.FirstUses(SymbolId)
    If FirstBinding < 1 OrElse LateInitTopStatement(Context.BindingStatements(FirstBinding), Schema27Number(DeclarationRow, 3), WorkLeft) <> HeaderRow Then Return 0
    Dim As LongInt Slot = Context.ArmHeads(HeaderRow), Count, WriteCount
    Dim As String LastRole
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Arms(Slot)
            Count += 1
            Dim As String RoleText = FblintTsvField(Schema27Value(.PropertyRow, 4), 0)
            If Count <> .Ordinal OrElse LastRole = "else" OrElse .ItemCount > 1 Then Return 0
            If .HeaderRow > 0 AndAlso Context.ConditionCleanup(.HeaderRow) Then Return 0
            If .ItemCount = 0 Then
                ' An explicit empty ELSE preserves the original default. A
                ' nonempty value-less arm needs staging, not a native IIF.
                If RoleText <> "else" Then Return 0
            Else
                Dim As LongInt StatementRow = LateInitSingleStatement(.FirstStatementRow, Context, WorkLeft)
                If StatementRow < 1 OrElse LateInitAssignment(StatementRow, SymbolId, Assignments(), Context, WorkLeft, FailureText) = 0 Then Return 0
                Dim As LongInt AssignmentSlot = Context.AssignmentSlots(StatementRow)
                Dim As LongInt ValueRow = Assignments(AssignmentSlot).RightRow
                If ValueRow < 1 OrElse ConditionalInitValueReadsTarget(Schema27Number(ValueRow, 1), SymbolId, WorkLeft) Then Return 0
                InputsContext.NativeCounts(StatementRow) = 0
                InputsContext.NativeWrites(StatementRow) = 0: WriteCount += 1
            End If
            LastRole = RoleText
        End With
        Slot = Context.ArmNext(Slot)
    Loop
    If WriteCount = 0 Then Return 0
    ' Written bindings and complete pre-load VARs are independent witnesses.
    ' A generated condition or argument may use the local without a physical B.
    Dim As LongInt BindingId = Context.ReferenceHeads(SymbolId), BlockId = Schema27Number(DeclarationRow, 3)
    Do While BindingId > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt StatementRow = Context.BindingStatements(BindingId)
        If LateInitTopStatement(StatementRow, BlockId, WorkLeft) = HeaderRow Then
            If Context.BindingRoles(BindingId) <> 2 OrElse Context.Claims(StatementRow) <> SymbolId Then Return 0
        End If
        BindingId = Context.ReferenceNext(BindingId)
    Loop
    Dim As LongInt NativeRow = InputsContext.NativeHeads(SymbolId)
    Do While NativeRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", Schema27Value(NativeRow, 1)), 3))
        If StatementRow > 0 AndAlso LateInitTopStatement(StatementRow, BlockId, WorkLeft) = HeaderRow Then
            If Context.Claims(StatementRow) <> SymbolId Then Return 0
            InputsContext.NativeCounts(StatementRow) += 1
            If ConditionalInitNativeStore(Schema27Number(NativeRow, 1), WorkLeft) Then InputsContext.NativeWrites(StatementRow) += 1
        End If
        NativeRow = InputsContext.NativeNext(NativeRow)
    Loop
    Slot = Context.ArmHeads(HeaderRow)
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Arms(Slot).ItemCount Then
            Dim As LongInt StatementRow = LateInitSingleStatement(Arms(Slot).FirstStatementRow, Context, WorkLeft)
            Dim As LongInt Uses = InputsContext.NativeCounts(StatementRow)
            If Uses = 0 Then Return 0
            If Uses > 1 Then
                If (ContractSymbols(SymbolId).DataTypeId And &H1FF) <> 20 OrElse InputsContext.NativeWrites(StatementRow) <> Uses Then Return 0
            End If
        End If
        Slot = Context.ArmNext(Slot)
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_conditional_initialization.bi
