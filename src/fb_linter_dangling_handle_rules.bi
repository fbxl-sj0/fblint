' Project: fb-linter
' File: fb_linter_dangling_handle_rules.bi
' Purpose: Follow borrowed pointers through compiler-owned aggregate copies.
' Responsibilities: Trivial record layouts, pointer-leaf state and bounded control flow.
' This file intentionally does NOT infer handle types from names, model managed
' objects, accept custom copy operations or guess through opaque mutation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - direct scalar escape checks, which remain in fb_linter_pointer_lifetime_rules.bi.
#Ifndef FB_LINTER_DANGLING_HANDLE_RULES_BI
#Define FB_LINTER_DANGLING_HANDLE_RULES_BI

Const DANGLING_HANDLE_FIELD_NODE As LongInt = 19
Const DANGLING_HANDLE_OFFSET_NODE As LongInt = 23
Const DANGLING_HANDLE_TARGET_LIMIT As LongInt = 4096
Const DANGLING_HANDLE_WORK_LIMIT As LongInt = _
    64 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES

#Ifdef FBLINT_DANGLING_HANDLE_TEST_STATE_CELL_LIMIT
#If FBLINT_DANGLING_HANDLE_TEST_STATE_CELL_LIMIT < 1
#Error FBLINT_DANGLING_HANDLE_TEST_STATE_CELL_LIMIT must be positive
#EndIf
Const DANGLING_HANDLE_STATE_CELL_LIMIT As LongInt = _
    FBLINT_DANGLING_HANDLE_TEST_STATE_CELL_LIMIT
#Else
Const DANGLING_HANDLE_STATE_CELL_LIMIT As LongInt = 262144
#EndIf

Type DanglingHandleContext
    Blocks(Any) As CompilerControlBlock
    BlockCount As LongInt
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    NodeOwners(Any) As LongInt
    CandidatePhases(Any) As LongInt
    CandidateUnstable(Any) As UByte
    RootTypes(Any) As LongInt
    RootBytes(Any) As LongInt
    RootFirstTargets(Any) As LongInt
    RootTargetCounts(Any) As LongInt
    RootPhases(Any) As LongInt
    RootUnsafe(Any) As UByte
    TargetRoots(Any) As LongInt
    TargetOffsets(Any) As LongInt
    TargetBytes(Any) As LongInt
    TargetCount As LongInt
    SourcePhases(Any) As LongInt
    SourceKinds(Any) As UByte
    SourceInvalid(Any) As UByte
End Type

Declare Sub DanglingHandleEvaluate(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    CandidateSlots() As LongInt, TargetSlots() As LongInt, _
    ByVal CellCount As LongInt, State() As UByte, Findings() As UByte, _
    ByRef Context As DanglingHandleContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0)

' -------------------------------------------------------------------------
' Canonical record layouts
' -------------------------------------------------------------------------

Private Function DanglingHandlePointerType(ByVal DataTypeId As LongInt) As Integer
    Return ((DataTypeId And &H1E0) <> 0)
End Function

Private Function DanglingHandleRecordHeader(ByVal TypeId As LongInt) As Integer
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(TypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           .OriginText <> "source" OrElse .IsUnion OrElse .BaseTypeId <> 0 OrElse _
           .ElementBytes < 1 OrElse .HasDeclaredFieldCount = 0 OrElse _
           .DeclaredFieldCount < 1 OrElse .DefaultConstructorId <> 0 OrElse _
           .CopyConstructorId <> 0 OrElse .ConstCopyConstructorId <> 0 OrElse _
           .DestructorId <> 0 OrElse .CopyAssignmentId <> 0 OrElse _
           .ConstCopyAssignmentId <> 0 OrElse .VirtualTableId <> 0 OrElse _
           .VirtualTableElements <> 0 Then Return 0
    End With
    Return (Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TypeId)), _
        "layout-finalized"), 4) = "1")
End Function

Private Function DanglingHandleAppendTarget(ByRef Context As DanglingHandleContext, _
    ByVal RootId As LongInt, ByVal OffsetBytes As LongInt, _
    ByVal LengthBytes As LongInt, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse RootId < 1 OrElse RootId > UBound(ContractSymbols) OrElse _
       OffsetBytes < 0 OrElse LengthBytes < 1 Then Return 0
    Context.TargetCount += 1
    If Context.TargetCount > DANGLING_HANDLE_TARGET_LIMIT Then Return 0
    Context.TargetRoots(Context.TargetCount) = RootId
    Context.TargetOffsets(Context.TargetCount) = OffsetBytes
    Context.TargetBytes(Context.TargetCount) = LengthBytes
    If Context.RootFirstTargets(RootId) = 0 Then _
        Context.RootFirstTargets(RootId) = Context.TargetCount
    Context.RootTargetCounts(RootId) += 1
    Return -1
End Function

Private Function DanglingHandleAppendRecordPointers( _
    ByRef Context As DanglingHandleContext, ByVal RootId As LongInt, _
    ByVal TypeId As LongInt, ByVal BaseOffset As LongInt, _
    TypeStack() As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       DanglingHandleRecordHeader(TypeId) = 0 OrElse TypeStack(TypeId) Then Return 0
    TypeStack(TypeId) = 1
    Dim As LongInt PreviousEnd
    For FieldOrdinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
        WorkLeft -= 1
        If WorkLeft < 0 Then TypeStack(TypeId) = 0: Return 0
        Dim As LongInt PropertyRow = Schema27Find("K", "symbol", _
            LTrim(Str(TypeId)), "declared-field:" + LTrim(Str(FieldOrdinal)))
        Dim As LongInt FieldId = Schema27Number(PropertyRow, 4)
        If PropertyRow = 0 OrElse FieldId < 1 OrElse _
           FieldId > UBound(ContractSymbols) Then TypeStack(TypeId) = 0: Return 0
        With ContractSymbols(FieldId)
            If .OwnerId <> TypeId OrElse _
               .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
               .OriginText <> "source" OrElse .HasFieldArrayRank = 0 OrElse _
               .FieldArrayRank <> 0 OrElse .ArrayIsRuntime OrElse _
               .ElementBytes < 1 Then TypeStack(TypeId) = 0: Return 0
        End With
        Dim As LongInt FieldRow = Schema27Find("T", LTrim(Str(FieldId)))
        Dim As LongInt FieldOffset = Schema27Number(FieldRow, 14)
        Dim As LongInt FieldBytes = ContractSymbols(FieldId).ElementBytes
        If FieldRow = 0 OrElse FieldOffset < PreviousEnd OrElse FieldOffset < 0 OrElse _
           FieldBytes > ContractSymbols(TypeId).ElementBytes OrElse _
           FieldOffset > ContractSymbols(TypeId).ElementBytes - FieldBytes OrElse _
           Schema27Value(Schema27Find("K", "symbol", LTrim(Str(FieldId)), _
               "bit-width"), 4) <> "0" Then TypeStack(TypeId) = 0: Return 0
        PreviousEnd = FieldOffset + FieldBytes
        If BaseOffset > Context.RootBytes(RootId) - PreviousEnd Then _
            TypeStack(TypeId) = 0: Return 0
        If DanglingHandlePointerType(ContractSymbols(FieldId).DataTypeId) Then
            If DanglingHandleAppendTarget(Context, RootId, _
               BaseOffset + FieldOffset, FieldBytes, WorkLeft) = 0 Then _
                TypeStack(TypeId) = 0: Return 0
        ElseIf (ContractSymbols(FieldId).DataTypeId And 31) = 20 AndAlso _
               ContractSymbols(FieldId).SubTypeId > 0 Then
            If DanglingHandleAppendRecordPointers(Context, RootId, _
               ContractSymbols(FieldId).SubTypeId, BaseOffset + FieldOffset, _
               TypeStack(), WorkLeft, Depth + 1) = 0 Then _
                TypeStack(TypeId) = 0: Return 0
        End If
    Next FieldOrdinal
    TypeStack(TypeId) = 0
    Return -1
End Function

Private Function DanglingHandleRootCandidate(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ArrayRank <> 0 OrElse _
           (.DataTypeId And 31) <> 20 OrElse .SubTypeId < 1 OrElse _
           .SubTypeId > UBound(ContractSymbols) OrElse .ElementBytes < 1 OrElse _
           .ElementBytes <> ContractSymbols(.SubTypeId).ElementBytes OrElse _
           (.Attributes And RejectedAttributes) <> 0 OrElse _
           (.OriginText <> "source" AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT) = 0) Then Return 0
        Return DanglingHandleRecordHeader(.SubTypeId)
    End With
End Function

Private Function DanglingHandleIndexRoots(ByRef Context As DanglingHandleContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.RootTypes(0 To UBound(ContractSymbols))
    ReDim Context.RootBytes(0 To UBound(ContractSymbols))
    ReDim Context.RootFirstTargets(0 To UBound(ContractSymbols))
    ReDim Context.RootTargetCounts(0 To UBound(ContractSymbols))
    ReDim Context.RootPhases(0 To UBound(ContractSymbols))
    ReDim Context.RootUnsafe(0 To UBound(ContractSymbols))
    ReDim Context.TargetRoots(0 To DANGLING_HANDLE_TARGET_LIMIT)
    ReDim Context.TargetOffsets(0 To DANGLING_HANDLE_TARGET_LIMIT)
    ReDim Context.TargetBytes(0 To DANGLING_HANDLE_TARGET_LIMIT)
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If DanglingHandleRootCandidate(SymbolId) = 0 Then Continue For
        Dim As LongInt FirstTarget = Context.TargetCount + 1
        Context.RootTypes(SymbolId) = ContractSymbols(SymbolId).SubTypeId
        Context.RootBytes(SymbolId) = ContractSymbols(SymbolId).ElementBytes
        Dim As UByte TypeStack(0 To UBound(ContractSymbols))
        If DanglingHandleAppendRecordPointers(Context, SymbolId, _
           Context.RootTypes(SymbolId), 0, TypeStack(), WorkLeft) = 0 OrElse _
           Context.TargetCount < FirstTarget Then
            Context.RootTypes(SymbolId) = 0
            Context.RootBytes(SymbolId) = 0
            Context.RootFirstTargets(SymbolId) = 0
            Context.RootTargetCounts(SymbolId) = 0
            Context.TargetCount = FirstTarget - 1
        End If
    Next SymbolId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Exact storage places
' -------------------------------------------------------------------------

Private Function DanglingHandleResolve(ByVal NodeId As LongInt, _
    ByRef Context As DanglingHandleContext, ByRef RootId As LongInt, _
    ByRef OffsetBytes As LongInt, ByRef LengthBytes As LongInt, _
    ByRef TypeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    RootId = 0: OffsetBytes = 0: LengthBytes = 0: TypeId = 0
    Dim As Integer Depth
    Dim As LongInt ExtraOffset
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                If .RightId <> 0 Then Return 0
                NodeId = .LeftId
            Case DANGLING_HANDLE_OFFSET_NODE
                If .RightId <> 0 OrElse .ByteOffset < 0 OrElse _
                   ExtraOffset > 2147483647 - .ByteOffset Then Return 0
                ExtraOffset += .ByteOffset
                NodeId = .LeftId
            Case DANGLING_HANDLE_FIELD_NODE
                If .RightId <> 0 OrElse .SymbolId < 1 OrElse _
                   .SymbolId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(.SymbolId).ClassId <> _
                       FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
                If LengthBytes = 0 Then
                    LengthBytes = ContractSymbols(.SymbolId).ElementBytes
                    If (ContractSymbols(.SymbolId).DataTypeId And 31) = 20 Then _
                        TypeId = ContractSymbols(.SymbolId).SubTypeId
                End If
                NodeId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                RootId = .SymbolId
                If RootId < 1 OrElse RootId > UBound(Context.RootTypes) OrElse _
                   Context.RootTypes(RootId) = 0 OrElse .ByteOffset < 0 OrElse _
                   ExtraOffset > 2147483647 - .ByteOffset Then Return 0
                OffsetBytes = .ByteOffset + ExtraOffset
                If LengthBytes = 0 Then
                    LengthBytes = Context.RootBytes(RootId)
                    TypeId = Context.RootTypes(RootId)
                End If
                Exit Do
            Case Else
                Return 0
            End Select
        End With
    Loop
    If RootId < 1 OrElse LengthBytes < 1 OrElse OffsetBytes < 0 OrElse _
       LengthBytes > Context.RootBytes(RootId) OrElse _
       OffsetBytes > Context.RootBytes(RootId) - LengthBytes Then Return 0
    Return -1
End Function

Private Function DanglingHandleTargetAt(ByRef Context As DanglingHandleContext, _
    ByVal RootId As LongInt, ByVal OffsetBytes As LongInt, _
    ByVal LengthBytes As LongInt, ByRef WorkLeft As LongInt) As LongInt
    If RootId < 1 OrElse RootId > UBound(Context.RootFirstTargets) Then Return 0
    Dim As LongInt FirstTarget = Context.RootFirstTargets(RootId)
    For TargetId As LongInt = FirstTarget To _
        FirstTarget + Context.RootTargetCounts(RootId) - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.TargetOffsets(TargetId) = OffsetBytes AndAlso _
           Context.TargetBytes(TargetId) = LengthBytes Then Return TargetId
    Next TargetId
    Return 0
End Function

Private Function DanglingHandleStaticRoot(ByVal RootId As LongInt) As Integer
    If RootId < 1 OrElse RootId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(RootId)
        Return (.StorageText = "static" OrElse .StorageText = "shared" OrElse _
            .StorageText = "global" OrElse .StorageText = "external" OrElse _
            (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
             FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
             FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN)) <> 0)
    End With
End Function

Private Sub DanglingHandleObserveRootPhase(ByVal RootId As LongInt, _
    ByVal PhaseRow As LongInt, ByRef Context As DanglingHandleContext)
    If RootId < 1 OrElse RootId > UBound(Context.RootPhases) OrElse _
       Context.RootTypes(RootId) = 0 OrElse DanglingHandleStaticRoot(RootId) Then Exit Sub
    If PhaseRow < 1 OrElse Schema27Number(PhaseRow, 4) <> 1 Then _
        Context.RootUnsafe(RootId) = 1: Exit Sub
    If Context.RootPhases(RootId) = 0 Then
        Context.RootPhases(RootId) = PhaseRow
    ElseIf Context.RootPhases(RootId) <> PhaseRow Then
        Context.RootUnsafe(RootId) = 1
    End If
End Sub

Private Function DanglingHandleMemoryAddress(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse _
           NodeId > UBound(ContractNodes) Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
        If ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then Return -1
        Select Case ContractNodes(ParentId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
             DANGLING_HANDLE_FIELD_NODE, DANGLING_HANDLE_OFFSET_NODE
            NodeId = ParentId
        Case Else
            Return 0
        End Select
    Next Depth
    Return 0
End Function

' -------------------------------------------------------------------------
' Sources and candidate aliases
' -------------------------------------------------------------------------

Private Sub DanglingHandleMarkSource(ByVal SourceId As LongInt, _
    ByVal PhaseRow As LongInt, ByVal SourceKind As UByte, _
    ByRef Context As DanglingHandleContext)
    If SourceId < 1 OrElse SourceId > UBound(Context.SourceKinds) OrElse _
       PhaseRow < 1 Then Exit Sub
    With ContractSymbols(SourceId)
        If .OriginText <> "source" OrElse .StorageText <> "local" Then Exit Sub
    End With
    If Context.SourcePhases(SourceId) = 0 Then
        Context.SourcePhases(SourceId) = PhaseRow
    ElseIf Context.SourcePhases(SourceId) <> PhaseRow Then
        Context.SourceInvalid(SourceId) = 1
    End If
    Context.SourceKinds(SourceId) Or= SourceKind
End Sub

Private Sub DanglingHandleConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As DanglingHandleContext, ByRef ConditionId As LongInt, _
    ByRef TrueId As LongInt, ByRef FalseId As LongInt, ByRef ResultId As LongInt, _
    ByRef WorkLeft As LongInt)
    ConditionId = 0: TrueId = 0: FalseId = 0: ResultId = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.Heads) Then WorkLeft = -1: Exit Sub
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then _
            WorkLeft = -1: Exit Sub
        Select Case Schema27Value(EdgeRow, 4)
        Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        Case "result": ResultId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
End Sub

Private Sub DanglingHandleCollectExpressionSources(ByVal NodeId As LongInt, _
    ByVal PhaseRow As LongInt, ByRef Context As DanglingHandleContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Exit Sub
    Dim As LongInt SourceId = PointerLifetimeAddressOwner(NodeId, WorkLeft)
    If SourceId > 0 Then DanglingHandleMarkSource SourceId, PhaseRow, _
        POINTER_LIFETIME_SOURCE_ADDRESS, Context
    SourceId = StringStorageBorrowBase(NodeId, Context.NodeOwners(), WorkLeft)
    If SourceId > 0 Then DanglingHandleMarkSource SourceId, PhaseRow, _
        POINTER_LIFETIME_SOURCE_STRING, Context
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As LongInt ConditionId, TrueId, FalseId, ResultId
            DanglingHandleConditionalChildren NodeId, Context, ConditionId, _
                TrueId, FalseId, ResultId, WorkLeft
            If TrueId < 1 OrElse FalseId < 1 Then WorkLeft = -1: Exit Sub
            DanglingHandleCollectExpressionSources TrueId, PhaseRow, Context, _
                WorkLeft, Depth + 1
            DanglingHandleCollectExpressionSources FalseId, PhaseRow, Context, _
                WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            DanglingHandleCollectExpressionSources .RightId, PhaseRow, Context, _
                WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            DanglingHandleCollectExpressionSources .LeftId, PhaseRow, Context, _
                WorkLeft, Depth + 1
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               DanglingHandlePointerType(.DataTypeId) AndAlso _
               (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
            If .LeftId > 0 AndAlso _
               DanglingHandlePointerType(ContractNodes(.LeftId).DataTypeId) Then _
                DanglingHandleCollectExpressionSources .LeftId, PhaseRow, Context, _
                    WorkLeft, Depth + 1
            If .OperatorText = "add" AndAlso .RightId > 0 AndAlso _
               DanglingHandlePointerType(ContractNodes(.RightId).DataTypeId) Then _
                DanglingHandleCollectExpressionSources .RightId, PhaseRow, Context, _
                    WorkLeft, Depth + 1
        End If
    End With
End Sub

Private Function DanglingHandleIndexCandidates(ByRef Context As DanglingHandleContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.CandidatePhases(0 To UBound(ContractSymbols))
    ReDim Context.CandidateUnstable(0 To UBound(ContractSymbols))
    ReDim Context.SourcePhases(0 To UBound(ContractSymbols))
    ReDim Context.SourceKinds(0 To UBound(ContractSymbols))
    ReDim Context.SourceInvalid(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt SymbolId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
                If SymbolId > 0 AndAlso PhaseRow > 0 AndAlso _
                   Schema27Number(PhaseRow, 4) = 1 Then
                    If Context.CandidatePhases(SymbolId) = 0 Then
                        Context.CandidatePhases(SymbolId) = PhaseRow
                    ElseIf Context.CandidatePhases(SymbolId) <> PhaseRow Then
                        Context.CandidateUnstable(SymbolId) = 1
                    End If
                End If
                If .SymbolId > 0 AndAlso .SymbolId <= UBound(Context.RootTypes) AndAlso _
                   Context.RootTypes(.SymbolId) > 0 Then _
                    DanglingHandleObserveRootPhase .SymbolId, PhaseRow, Context
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                Dim As LongInt SymbolId = PointerLifetimeAliasVariable(.LeftId, WorkLeft)
                If SymbolId > 0 AndAlso PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then _
                    Context.CandidateUnstable(SymbolId) = 1
                Dim As LongInt RootId, OffsetBytes, LengthBytes, TypeId
                If DanglingHandleResolve(.LeftId, Context, RootId, OffsetBytes, _
                   LengthBytes, TypeId, WorkLeft) Then
                    DanglingHandleObserveRootPhase RootId, PhaseRow, Context
                    If DanglingHandleMemoryAddress(NodeId, WorkLeft) = 0 Then _
                        Context.RootUnsafe(RootId) = 1
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                If .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) OrElse _
                   DanglingHandlePointerType(ContractNodes(.LeftId).DataTypeId) = 0 Then _
                    Continue For
                If PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then _
                    DanglingHandleCollectExpressionSources .RightId, PhaseRow, _
                        Context, WorkLeft
            End If
        End With
    Next NodeId
    Return (WorkLeft >= 0)
End Function

Private Function DanglingHandleCapabilities(ByRef Context As DanglingHandleContext, _
    ByRef RootPath As String) As Integer
    Dim As String Capabilities(0 To 3) = {"lowered-ast", _
        "assignment-storage-trees", "aggregate-field-order", _
        "parsed-pointer-addresses"}
    Dim As UByte SeenModules()
    ReDim SeenModules(0 To Schema27Count("M"))
    For SourceId As LongInt = 1 To UBound(Context.SourceKinds)
        If Context.SourceKinds(SourceId) = 0 OrElse Context.SourceInvalid(SourceId) Then _
            Continue For
        Dim As LongInt PhaseRow = Context.SourcePhases(SourceId)
        If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
        If ModuleOrdinal < 1 OrElse ModuleOrdinal > UBound(SeenModules) Then Return 0
        If SeenModules(ModuleOrdinal) Then Continue For
        SeenModules(ModuleOrdinal) = 1
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        For CapabilitySlot As Integer = 0 To UBound(Capabilities)
            If Schema27Value(Schema27Find("CAP", ModuleText, _
               Capabilities(CapabilitySlot)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: dangling-handle " + _
                    Capabilities(CapabilitySlot) + " facts are unavailable for " + RootPath
                Return 0
            End If
        Next CapabilitySlot
    Next SourceId
    Return -1
End Function

' -------------------------------------------------------------------------
' Evaluation-order transfer
' -------------------------------------------------------------------------

Private Function DanglingHandleExpressionCarries(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    CandidateSlots() As LongInt, TargetSlots() As LongInt, State() As UByte, _
    ByRef Context As DanglingHandleContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    If SourceKind = POINTER_LIFETIME_SOURCE_ADDRESS Then
        If PointerLifetimeAddressOwner(NodeId, WorkLeft) = SourceId Then Return -1
    ElseIf SourceKind = POINTER_LIFETIME_SOURCE_STRING Then
        If StringStorageBorrowBase(NodeId, Context.NodeOwners(), WorkLeft) = SourceId Then Return -1
    Else
        WorkLeft = -1: Return 0
    End If
    Dim As LongInt SymbolId = PointerFlowPointeeBase(NodeId, WorkLeft)
    If SymbolId = 0 Then SymbolId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
    If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) AndAlso _
       CandidateSlots(SymbolId) > 0 Then _
        Return (State(CandidateSlots(SymbolId)) <> 0)
    Dim As LongInt RootId, OffsetBytes, LengthBytes, TypeId
    If DanglingHandleResolve(NodeId, Context, RootId, OffsetBytes, LengthBytes, _
       TypeId, WorkLeft) Then
        Dim As LongInt TargetId = DanglingHandleTargetAt(Context, RootId, _
            OffsetBytes, LengthBytes, WorkLeft)
        If TargetId > 0 AndAlso TargetSlots(TargetId) > 0 Then _
            Return (State(TargetSlots(TargetId)) <> 0)
    End If
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As LongInt ConditionId, TrueId, FalseId, ResultId
            DanglingHandleConditionalChildren NodeId, Context, ConditionId, _
                TrueId, FalseId, ResultId, WorkLeft
            If ResultId > 0 Then Return DanglingHandleExpressionCarries(ResultId, _
                SourceId, SourceKind, CandidateSlots(), TargetSlots(), State(), _
                Context, WorkLeft, Depth + 1)
            If TrueId < 1 OrElse FalseId < 1 Then WorkLeft = -1: Return 0
            If DanglingHandleExpressionCarries(TrueId, SourceId, SourceKind, _
               CandidateSlots(), TargetSlots(), State(), Context, WorkLeft, _
               Depth + 1) Then Return -1
            Return DanglingHandleExpressionCarries(FalseId, SourceId, SourceKind, _
                CandidateSlots(), TargetSlots(), State(), Context, WorkLeft, _
                Depth + 1)
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then _
            Return DanglingHandleExpressionCarries(.LeftId, SourceId, SourceKind, _
                CandidateSlots(), TargetSlots(), State(), Context, WorkLeft, _
                Depth + 1)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           DanglingHandlePointerType(.DataTypeId) AndAlso _
           (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
            If .LeftId > 0 AndAlso _
               DanglingHandlePointerType(ContractNodes(.LeftId).DataTypeId) Then
                If DanglingHandleExpressionCarries(.LeftId, SourceId, SourceKind, _
                   CandidateSlots(), TargetSlots(), State(), Context, WorkLeft, _
                   Depth + 1) Then Return -1
            End If
            If .OperatorText = "add" AndAlso .RightId > 0 AndAlso _
               DanglingHandlePointerType(ContractNodes(.RightId).DataTypeId) Then _
                Return DanglingHandleExpressionCarries(.RightId, SourceId, _
                    SourceKind, CandidateSlots(), TargetSlots(), State(), _
                    Context, WorkLeft, Depth + 1)
        End If
    End With
    Return 0
End Function

Private Sub DanglingHandleClearRegion(ByVal RootId As LongInt, _
    ByVal OffsetBytes As LongInt, ByVal LengthBytes As LongInt, _
    TargetSlots() As LongInt, State() As UByte, _
    ByRef Context As DanglingHandleContext, ByRef WorkLeft As LongInt)
    If RootId < 1 OrElse RootId > UBound(Context.RootFirstTargets) Then Exit Sub
    Dim As LongInt RegionEnd = OffsetBytes + LengthBytes
    Dim As LongInt FirstTarget = Context.RootFirstTargets(RootId)
    For TargetId As LongInt = FirstTarget To _
        FirstTarget + Context.RootTargetCounts(RootId) - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt TargetEnd = Context.TargetOffsets(TargetId) + _
            Context.TargetBytes(TargetId)
        If Context.TargetOffsets(TargetId) < RegionEnd AndAlso _
           OffsetBytes < TargetEnd AndAlso TargetSlots(TargetId) > 0 Then _
            State(TargetSlots(TargetId)) = 0
    Next TargetId
End Sub

Private Sub DanglingHandleCopyAggregate(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    TargetSlots() As LongInt, State() As UByte, Findings() As UByte, _
    ByRef Context As DanglingHandleContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer)
    Dim As LongInt DestinationRoot, DestinationOffset, DestinationBytes, DestinationType
    Dim As LongInt SourceRoot, SourceOffset, SourceBytes, SourceType
    If DanglingHandleResolve(ContractNodes(NodeId).LeftId, Context, _
       DestinationRoot, DestinationOffset, DestinationBytes, DestinationType, _
       WorkLeft) = 0 Then Exit Sub
    If ContractNodes(NodeId).MemoryOperation <> "move" OrElse _
       DanglingHandleResolve(ContractNodes(NodeId).RightId, Context, SourceRoot, _
       SourceOffset, SourceBytes, SourceType, WorkLeft) = 0 Then
        DanglingHandleClearRegion DestinationRoot, DestinationOffset, _
            DestinationBytes, TargetSlots(), State(), Context, WorkLeft
        Exit Sub
    End If
    Dim As LongInt CopyBytes = ContractNodes(NodeId).MemoryBytes
    If DestinationType < 1 OrElse DestinationType <> SourceType OrElse _
       DanglingHandleRecordHeader(DestinationType) = 0 OrElse _
       CopyBytes <> ContractSymbols(DestinationType).ElementBytes OrElse _
       DestinationBytes <> CopyBytes OrElse SourceBytes <> CopyBytes Then
        DanglingHandleClearRegion DestinationRoot, DestinationOffset, _
            DestinationBytes, TargetSlots(), State(), Context, WorkLeft
        Exit Sub
    End If
    Dim As LongInt TargetCount = Context.RootTargetCounts(DestinationRoot)
    Dim As LongInt FirstTarget = Context.RootFirstTargets(DestinationRoot)
    Dim As LongInt LastTarget = FirstTarget + TargetCount - 1
    Dim As UByte Copied(), HasCopy()
    ReDim Copied(0 To LastTarget)
    ReDim HasCopy(0 To LastTarget)
    For DestinationTarget As LongInt = FirstTarget To LastTarget
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt RelativeOffset = _
            Context.TargetOffsets(DestinationTarget) - DestinationOffset
        If RelativeOffset < 0 OrElse _
           RelativeOffset > CopyBytes - Context.TargetBytes(DestinationTarget) Then _
            Continue For
        Dim As LongInt SourceTarget = DanglingHandleTargetAt(Context, SourceRoot, _
            SourceOffset + RelativeOffset, Context.TargetBytes(DestinationTarget), _
            WorkLeft)
        If SourceTarget < 1 OrElse TargetSlots(DestinationTarget) < 1 OrElse _
           TargetSlots(SourceTarget) < 1 Then Continue For
        HasCopy(DestinationTarget) = 1
        Copied(DestinationTarget) = State(TargetSlots(SourceTarget))
        If Publish AndAlso Copied(DestinationTarget) Then
            Dim As UByte EscapeBits = PointerLifetimeEscapeBits(SourceId, _
                DestinationRoot, WorkLeft)
            Findings(NodeId) Or= EscapeBits
            If EscapeBits > 0 AndAlso _
               SourceKind = POINTER_LIFETIME_SOURCE_STRING Then _
                Findings(NodeId) Or= 4
        End If
    Next DestinationTarget
    For DestinationTarget As LongInt = FirstTarget To LastTarget
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If HasCopy(DestinationTarget) AndAlso TargetSlots(DestinationTarget) > 0 Then _
            State(TargetSlots(DestinationTarget)) = Copied(DestinationTarget)
    Next DestinationTarget
End Sub

Private Sub DanglingHandleApplyNode(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    CandidateSlots() As LongInt, TargetSlots() As LongInt, State() As UByte, _
    Findings() As UByte, ByRef Context As DanglingHandleContext, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer)
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt RootId, OffsetBytes, LengthBytes, TypeId
            If DanglingHandleResolve(.LeftId, Context, RootId, OffsetBytes, _
               LengthBytes, TypeId, WorkLeft) Then
                Dim As LongInt TargetId = DanglingHandleTargetAt(Context, RootId, _
                    OffsetBytes, LengthBytes, WorkLeft)
                If TargetId > 0 AndAlso TargetSlots(TargetId) > 0 Then _
                    State(TargetSlots(TargetId)) = IIf( _
                        DanglingHandleExpressionCarries(.RightId, SourceId, _
                            SourceKind, CandidateSlots(), TargetSlots(), State(), _
                            Context, WorkLeft), 1, 0)
            Else
                Dim As LongInt SymbolId = PointerLifetimeAliasVariable(.LeftId, WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) AndAlso _
                   CandidateSlots(SymbolId) > 0 Then _
                    State(CandidateSlots(SymbolId)) = IIf( _
                        DanglingHandleExpressionCarries(.RightId, SourceId, _
                            SourceKind, CandidateSlots(), TargetSlots(), State(), _
                            Context, WorkLeft), 1, 0)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            DanglingHandleCopyAggregate NodeId, SourceId, SourceKind, _
                TargetSlots(), State(), Findings(), Context, WorkLeft, Publish
        End If
    End With
End Sub

Sub DanglingHandleEvaluate(ByVal NodeId As LongInt, _
    ByVal SourceId As LongInt, ByVal SourceKind As UByte, _
    CandidateSlots() As LongInt, TargetSlots() As LongInt, _
    ByVal CellCount As LongInt, State() As UByte, Findings() As UByte, _
    ByRef Context As DanglingHandleContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Exit Sub
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId, ResultId
        DanglingHandleConditionalChildren NodeId, Context, ConditionId, _
            TrueId, FalseId, ResultId, WorkLeft
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then _
            WorkLeft = -1: Exit Sub
        DanglingHandleEvaluate ConditionId, SourceId, SourceKind, CandidateSlots(), _
            TargetSlots(), CellCount, State(), Findings(), Context, WorkLeft, _
            Publish, Depth + 1
        Dim As UByte TrueState(), FalseState()
        ReDim TrueState(0 To CellCount)
        ReDim FalseState(0 To CellCount)
        For Cell As LongInt = 1 To CellCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            TrueState(Cell) = State(Cell): FalseState(Cell) = State(Cell)
        Next Cell
        DanglingHandleEvaluate TrueId, SourceId, SourceKind, CandidateSlots(), _
            TargetSlots(), CellCount, TrueState(), Findings(), Context, WorkLeft, _
            Publish, Depth + 1
        DanglingHandleEvaluate FalseId, SourceId, SourceKind, CandidateSlots(), _
            TargetSlots(), CellCount, FalseState(), Findings(), Context, WorkLeft, _
            Publish, Depth + 1
        For Cell As LongInt = 1 To CellCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            State(Cell) = TrueState(Cell) Or FalseState(Cell)
        Next Cell
        Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        DanglingHandleEvaluate Schema27Number(EdgeRow, 2), SourceId, SourceKind, _
            CandidateSlots(), TargetSlots(), CellCount, State(), Findings(), _
            Context, WorkLeft, Publish, Depth + 1
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    DanglingHandleApplyNode NodeId, SourceId, SourceKind, CandidateSlots(), _
        TargetSlots(), State(), Findings(), Context, WorkLeft, Publish
End Sub

' -------------------------------------------------------------------------
' Bounded graph propagation and publication
' -------------------------------------------------------------------------

Private Function DanglingHandleAnalyzeOrigin(ByVal SourceId As LongInt, _
    ByVal SourceKind As UByte, Findings() As UByte, _
    ByRef Context As DanglingHandleContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt PhaseRow = Context.SourcePhases(SourceId)
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.UnknownPhases) OrElse _
       Context.UnknownPhases(PhaseRow) Then Return -1
    Dim As LongInt CandidateSlots(), TargetSlots()
    ReDim CandidateSlots(0 To UBound(Context.CandidatePhases))
    ReDim TargetSlots(0 To Context.TargetCount)
    Dim As LongInt CellCount
    For SymbolId As LongInt = 1 To UBound(Context.CandidatePhases)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "dangling-handle work budget exceeded": Return 0
        If Context.CandidatePhases(SymbolId) = PhaseRow AndAlso _
           Context.CandidateUnstable(SymbolId) = 0 Then
            CellCount += 1: CandidateSlots(SymbolId) = CellCount
        End If
    Next SymbolId
    For TargetId As LongInt = 1 To Context.TargetCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "dangling-handle work budget exceeded": Return 0
        Dim As LongInt RootId = Context.TargetRoots(TargetId)
        If Context.RootUnsafe(RootId) = 0 AndAlso _
           (DanglingHandleStaticRoot(RootId) OrElse _
            Context.RootPhases(RootId) = PhaseRow) Then
            CellCount += 1: TargetSlots(TargetId) = CellCount
        End If
    Next TargetId
    If CellCount = 0 Then Return -1
    Dim As LongInt BlockLocal(), PhaseBlockCount
    ReDim BlockLocal(0 To Context.BlockCount)
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot > Context.BlockCount Then _
            FailureText = "dangling-handle block index is incomplete": Return 0
        PhaseBlockCount += 1: BlockLocal(Slot) = PhaseBlockCount
        Slot = Context.NextBlocks(Slot)
    Loop
    If PhaseBlockCount = 0 Then Return -1
    Dim As LongInt Stride = CellCount + 1
    If Stride > DANGLING_HANDLE_STATE_CELL_LIMIT \ (PhaseBlockCount + 1) Then
        FailureText = "dangling-handle phase exceeds its state memory limit"
        Return 0
    End If
    Dim As LongInt StateCellCount = Stride * (PhaseBlockCount + 1)
    Dim As UByte Incoming(), State(), Seen(), Queued()
    Dim As LongInt Queue()
    ReDim Incoming(0 To StateCellCount - 1)
    ReDim State(0 To CellCount)
    ReDim Seen(0 To Context.BlockCount)
    ReDim Queued(0 To Context.BlockCount)
    ReDim Queue(0 To PhaseBlockCount)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount OrElse _
       BlockLocal(EntrySlot) = 0 Then
        FailureText = "dangling-handle entry block is incomplete": Return 0
    End If
    If Context.Reachable(EntrySlot) = 0 Then Return -1
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Queue(0) = EntrySlot: Queued(EntrySlot) = 1: Seen(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (PhaseBlockCount + 1)
        QueueCount -= 1: Queued(Slot) = 0
        Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
        For Cell As LongInt = 1 To CellCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            State(Cell) = Incoming(IncomingBase + Cell)
        Next Cell
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        DanglingHandleEvaluate NodeId, SourceId, SourceKind, CandidateSlots(), _
            TargetSlots(), CellCount, State(), Findings(), Context, WorkLeft, 0
        If WorkLeft < 0 OrElse Context.Blocks(Slot).Terminates Then Continue Do
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso TargetSlot <= Context.BlockCount AndAlso _
               Context.Blocks(TargetSlot).PhaseRow = PhaseRow AndAlso _
               Context.Reachable(TargetSlot) <> 0 Then
                If BlockLocal(TargetSlot) = 0 Then _
                    FailureText = "dangling-handle successor block is incomplete": Return 0
                Dim As LongInt TargetBase = BlockLocal(TargetSlot) * Stride
                Dim As Integer Changed = (Seen(TargetSlot) = 0)
                For Cell As LongInt = 1 To CellCount
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit For
                    Dim As UByte Joined = Incoming(TargetBase + Cell) Or State(Cell)
                    If Joined <> Incoming(TargetBase + Cell) Then
                        Incoming(TargetBase + Cell) = Joined: Changed = -1
                    End If
                Next Cell
                If WorkLeft < 0 Then Exit Do
                Seen(TargetSlot) = 1
                If Changed AndAlso Queued(TargetSlot) = 0 Then
                    If QueueCount >= PhaseBlockCount Then _
                        FailureText = "dangling-handle work queue overflow": Return 0
                    Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod (PhaseBlockCount + 1)
                    QueueCount += 1: Queued(TargetSlot) = 1
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then FailureText = "dangling-handle work budget exceeded": Return 0
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "dangling-handle work budget exceeded": Return 0
        If Seen(Slot) Then
            Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
            For Cell As LongInt = 1 To CellCount
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit For
                State(Cell) = Incoming(IncomingBase + Cell)
            Next Cell
            If WorkLeft < 0 Then FailureText = "dangling-handle work budget exceeded": Return 0
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            DanglingHandleEvaluate NodeId, SourceId, SourceKind, _
                CandidateSlots(), TargetSlots(), CellCount, State(), Findings(), _
                Context, WorkLeft, -1
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    Return (WorkLeft >= 0)
End Function

Sub RunDanglingHandleChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL-PTR-011", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL-PTR-012", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL427", "lifetime") = 0) OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    Dim As DanglingHandleContext Context
    Dim As LongInt FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: dangling-handle " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = _
        DANGLING_HANDLE_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If WorkLeft < 0 OrElse ApplyCompilerNoReturnCalls(Context.Blocks(), _
       Context.BlockCount, Context.Reachable(), Context.UnknownPhases(), _
       NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: dangling-handle reachability is incomplete for " + RootPath
        Exit Sub
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), Context.BlockCount, _
        Context.Heads(), Tails(), Context.NextEdges(), Context.FirstBlocks(), _
        Context.NextBlocks(), WorkLeft
    Dim As UByte Unevaluated()
    StringStorageBorrowIndex Context.NodeOwners(), Unevaluated(), WorkLeft
    If WorkLeft < 0 OrElse DanglingHandleIndexRoots(Context, WorkLeft) = 0 OrElse _
       DanglingHandleIndexCandidates(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: dangling-handle index budget exceeded for " + RootPath
        Exit Sub
    End If
    If DanglingHandleCapabilities(Context, RootPath) = 0 Then Exit Sub
    Dim As UByte Findings()
    ReDim Findings(0 To UBound(ContractNodes))
    For SourceId As LongInt = 1 To UBound(Context.SourceKinds)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "dangling-handle work budget exceeded": Exit For
        If Context.SourceKinds(SourceId) = 0 OrElse Context.SourceInvalid(SourceId) Then Continue For
        If Context.SourceKinds(SourceId) And POINTER_LIFETIME_SOURCE_ADDRESS Then
            If DanglingHandleAnalyzeOrigin(SourceId, _
               POINTER_LIFETIME_SOURCE_ADDRESS, Findings(), Context, WorkLeft, _
               FailureText) = 0 Then Exit For
        End If
        If Context.SourceKinds(SourceId) And POINTER_LIFETIME_SOURCE_STRING Then
            If DanglingHandleAnalyzeOrigin(SourceId, _
               POINTER_LIFETIME_SOURCE_STRING, Findings(), Context, WorkLeft, _
               FailureText) = 0 Then Exit For
        End If
    Next SourceId
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For NodeId As LongInt = 1 To UBound(Findings)
        If Findings(NodeId) And 1 Then MemorySemanticReport RootPath, NodeId, _
            "FBL-PTR-011", "compiler-owned local storage address is assigned to pointer storage with a longer lifetime.", "ptr"
        If Findings(NodeId) And 2 Then MemorySemanticReport RootPath, NodeId, _
            "FBL-PTR-012", "compiler-selected result slot receives an address of local storage that expires before its caller can use it.", "ptr"
        If Findings(NodeId) And 4 Then MemorySemanticReport RootPath, NodeId, _
            "FBL427", "compiler-confirmed character-buffer pointer is retained beyond its temporary or local owner's storage lifetime.", "lifetime"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_dangling_handle_rules.bi
