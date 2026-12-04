' Project: fb-linter
' File: fb_linter_null_storage_flow_rules.bi
' Purpose: Extend nullable-pointer analysis to compiler-proven storage places and calls.
' Responsibilities: Pointer fields, fixed arrays, direct aliases and bounded call transfer.
' This file intentionally does NOT infer source names, dynamic-array elements,
' union members, arbitrary pointer aliases or effects of unresolved callees.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - scalar pointer flow, which remains in fb_linter_pointer_flow_rules.bi.
#Ifndef FB_LINTER_NULL_STORAGE_FLOW_RULES_BI
#Define FB_LINTER_NULL_STORAGE_FLOW_RULES_BI

Const NULL_STORAGE_RECORD As UByte = 1
Const NULL_STORAGE_ARRAY As UByte = 2
Const NULL_STORAGE_SCALAR As UByte = 3
Const NULL_STORAGE_FORMAL As UByte = 4
Const NULL_STORAGE_FIELD_NODE As LongInt = 19
Const NULL_STORAGE_INDEX_NODE As LongInt = 18
Const NULL_STORAGE_TARGET_LIMIT As LongInt = 4096
Const NULL_STORAGE_ARRAY_ELEMENT_LIMIT As LongInt = 256

' The three value bits are deliberately simpler than the scalar engine's
' read-history encoding. A raw allocator has a distinct nullable bit so it
' continues to select FBL-PTR-002 rather than the ordinary-null diagnostic.
Const NULL_STORAGE_NULL As UByte = 1
Const NULL_STORAGE_NONNULL As UByte = 2
Const NULL_STORAGE_ALLOCATED_NULL As UByte = 4
Const NULL_STORAGE_OPAQUE As UByte = 8
Const NULL_STORAGE_UNKNOWN As UByte = NULL_STORAGE_NULL Or NULL_STORAGE_NONNULL
Const NULL_STORAGE_ALLOCATED As UByte = NULL_STORAGE_NONNULL Or NULL_STORAGE_ALLOCATED_NULL

Type NullStorageArithmeticContext
    Enabled As Integer
    Heads(Any) As LongInt
    NextSites(Any) As LongInt
    ExpressionRows(Any) As LongInt
    PointerNodes(Any) As LongInt
    Pending(Any) As UByte
End Type

Type NullStorageContext
    Blocks(Any) As CompilerControlBlock
    BlockCount As LongInt
    Heads(Any) As LongInt
    Tails(Any) As LongInt
    NextEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    UnknownPhases(Any) As UByte
    RootKinds(Any) As UByte
    RootReportable(Any) As UByte
    RootFirstTargets(Any) As LongInt
    RootTargetCounts(Any) As LongInt
    RootBytes(Any) As LongInt
    RootPhases(Any) As LongInt
    RootUnsafe(Any) As UByte
    RootObserved(Any) As UByte
    TargetRoots(Any) As LongInt
    TargetOffsets(Any) As LongInt
    TargetBytes(Any) As LongInt
    TargetCount As LongInt
    AliasRoots(Any) As LongInt
    AliasOffsets(Any) As LongInt
    AliasBytes(Any) As LongInt
    AliasValid(Any) As UByte
    AliasUnsafe(Any) As UByte
    SafeAddressNodes(Any) As UByte
    ResultStates(Any) As UByte
    ResultParameters(Any) As LongInt
    ResultKnown(Any) As UByte
    FormalEffects(Any) As UByte
    Findings(Any) As UByte
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
    Arithmetic As NullStorageArithmeticContext
End Type

Declare Function NullStorageEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As NullStorageContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UByte

' -------------------------------------------------------------------------
' Candidate storage layout
' -------------------------------------------------------------------------

Private Function NullStorageRejectedAttributes() As LongInt
    Return FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
End Function

Private Function NullStoragePointerType(ByVal DataTypeId As LongInt) As Integer
    Return ((DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0)
End Function

Private Function NullStorageLocalRoot(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
            .ElementBytes > 0 AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
            (.Attributes And NullStorageRejectedAttributes()) = 0)
    End With
End Function

Private Function NullStorageScalarRoot(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse .ElementBytes < 1 OrElse _
           NullStoragePointerType(.DataTypeId) = 0 OrElse _
           (.Attributes And NullStorageRejectedAttributes()) <> 0 Then Return 0
        Return ((.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) <> 0)
    End With
End Function

Private Function NullStorageRecordHeader(ByVal TypeId As LongInt) As Integer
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

Private Function NullStorageAppendTarget(ByRef Context As NullStorageContext, _
    ByVal RootId As LongInt, ByVal OffsetBytes As LongInt, _
    ByVal LengthBytes As LongInt, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse RootId < 1 OrElse RootId > UBound(ContractSymbols) OrElse _
       OffsetBytes < 0 OrElse LengthBytes < 1 Then Return 0
    Context.TargetCount += 1
    If Context.TargetCount > NULL_STORAGE_TARGET_LIMIT Then Return 0
    Context.TargetRoots(Context.TargetCount) = RootId
    Context.TargetOffsets(Context.TargetCount) = OffsetBytes
    Context.TargetBytes(Context.TargetCount) = LengthBytes
    If Context.RootFirstTargets(RootId) = 0 Then _
        Context.RootFirstTargets(RootId) = Context.TargetCount
    Context.RootTargetCounts(RootId) += 1
    Return -1
End Function

Private Function NullStorageAppendRecordPointers(ByRef Context As NullStorageContext, _
    ByVal RootId As LongInt, ByVal TypeId As LongInt, _
    ByVal BaseOffset As LongInt, TypeStack() As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       NullStorageRecordHeader(TypeId) = 0 OrElse TypeStack(TypeId) Then Return 0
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
        If NullStoragePointerType(ContractSymbols(FieldId).DataTypeId) Then
            If NullStorageAppendTarget(Context, RootId, BaseOffset + FieldOffset, _
               FieldBytes, WorkLeft) = 0 Then TypeStack(TypeId) = 0: Return 0
        ElseIf (ContractSymbols(FieldId).DataTypeId And 31) = 20 AndAlso _
               ContractSymbols(FieldId).SubTypeId > 0 Then
            If NullStorageAppendRecordPointers(Context, RootId, _
               ContractSymbols(FieldId).SubTypeId, BaseOffset + FieldOffset, _
               TypeStack(), WorkLeft, Depth + 1) = 0 Then _
                TypeStack(TypeId) = 0: Return 0
        End If
    Next FieldOrdinal
    TypeStack(TypeId) = 0
    Return -1
End Function

Private Function NullStorageEnsureScalarRoot(ByRef Context As NullStorageContext, _
    ByVal RootId As LongInt, ByVal Reportable As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If RootId < 1 OrElse RootId > UBound(Context.RootKinds) Then Return 0
    If Context.RootKinds(RootId) <> 0 Then
        If Reportable Then Context.RootReportable(RootId) = 1
        Return -1
    End If
    If NullStorageScalarRoot(RootId) = 0 Then Return 0
    Context.RootKinds(RootId) = NULL_STORAGE_SCALAR
    Context.RootBytes(RootId) = ContractSymbols(RootId).ElementBytes
    Context.RootReportable(RootId) = IIf(Reportable, 1, 0)
    If NullStorageAppendTarget(Context, RootId, 0, _
       Context.RootBytes(RootId), WorkLeft) = 0 Then _
        Context.RootKinds(RootId) = 0: Return 0
    Return -1
End Function

Private Function NullStorageIndexAggregateRoots(ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.RootKinds(0 To UBound(ContractSymbols))
    ReDim Context.RootReportable(0 To UBound(ContractSymbols))
    ReDim Context.RootFirstTargets(0 To UBound(ContractSymbols))
    ReDim Context.RootTargetCounts(0 To UBound(ContractSymbols))
    ReDim Context.RootBytes(0 To UBound(ContractSymbols))
    ReDim Context.RootPhases(0 To UBound(ContractSymbols))
    ReDim Context.RootUnsafe(0 To UBound(ContractSymbols))
    ReDim Context.RootObserved(0 To UBound(ContractSymbols))
    ReDim Context.TargetRoots(0 To NULL_STORAGE_TARGET_LIMIT)
    ReDim Context.TargetOffsets(0 To NULL_STORAGE_TARGET_LIMIT)
    ReDim Context.TargetBytes(0 To NULL_STORAGE_TARGET_LIMIT)
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If NullStorageLocalRoot(SymbolId) = 0 Then Continue For
        With ContractSymbols(SymbolId)
            If .ArrayRank > 0 AndAlso .ArrayIsRuntime = 0 AndAlso _
               NullStoragePointerType(.DataTypeId) Then
                Dim As LongInt ElementCount = Schema27Number(Schema27Find("K", _
                    "symbol", LTrim(Str(SymbolId)), "array-elements"), 4)
                If ElementCount < 1 OrElse _
                   ElementCount > NULL_STORAGE_ARRAY_ELEMENT_LIMIT OrElse _
                   ElementCount > 2147483647 \ .ElementBytes Then Continue For
                Context.RootKinds(SymbolId) = NULL_STORAGE_ARRAY
                Context.RootReportable(SymbolId) = 1
                Context.RootBytes(SymbolId) = ElementCount * .ElementBytes
                For ElementIndex As LongInt = 0 To ElementCount - 1
                    If NullStorageAppendTarget(Context, SymbolId, _
                       ElementIndex * .ElementBytes, .ElementBytes, WorkLeft) = 0 Then Return 0
                Next ElementIndex
            ElseIf .ArrayRank = 0 AndAlso (.DataTypeId And 31) = 20 AndAlso _
                   .SubTypeId > 0 AndAlso .SubTypeId <= UBound(ContractSymbols) AndAlso _
                   .ElementBytes = ContractSymbols(.SubTypeId).ElementBytes Then
                Dim As LongInt FirstTarget = Context.TargetCount + 1
                Dim As UByte TypeStack(0 To UBound(ContractSymbols))
                Context.RootKinds(SymbolId) = NULL_STORAGE_RECORD
                Context.RootReportable(SymbolId) = 1
                Context.RootBytes(SymbolId) = .ElementBytes
                If NullStorageAppendRecordPointers(Context, SymbolId, .SubTypeId, _
                   0, TypeStack(), WorkLeft) = 0 OrElse _
                   Context.TargetCount < FirstTarget Then
                    Context.RootKinds(SymbolId) = 0
                    Context.RootReportable(SymbolId) = 0
                    Context.RootFirstTargets(SymbolId) = 0
                    Context.RootTargetCounts(SymbolId) = 0
                    Context.RootBytes(SymbolId) = 0
                    Context.TargetCount = FirstTarget - 1
                End If
            End If
        End With
    Next SymbolId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Exact storage and direct alias resolution
' -------------------------------------------------------------------------

Private Function NullStorageResolve(ByVal NodeId As LongInt, _
    ByRef Context As NullStorageContext, ByRef RootId As LongInt, _
    ByRef OffsetBytes As LongInt, ByRef LengthBytes As LongInt, _
    ByRef ExactPlace As Integer, ByRef WorkLeft As LongInt) As Integer
    RootId = 0: OffsetBytes = 0: LengthBytes = 0: ExactPlace = -1
    Dim As LongInt IndexOffset
    Dim As Integer HasIndex, Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                If .RightId <> 0 Then Return 0
                NodeId = .LeftId
            Case NULL_STORAGE_FIELD_NODE
                If .RightId <> 0 OrElse .SymbolId < 1 OrElse _
                   .SymbolId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(.SymbolId).ClassId <> _
                       FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
                If LengthBytes = 0 Then LengthBytes = ContractSymbols(.SymbolId).ElementBytes
                NodeId = .LeftId
            Case NULL_STORAGE_INDEX_NODE
                If .RightId < 1 OrElse HasIndex Then Return 0
                HasIndex = -1
                If .LeftId <> 0 Then
                    ExactPlace = 0
                Else
                    If .ByteOffset < 0 Then Return 0
                    IndexOffset = .ByteOffset
                End If
                NodeId = .RightId
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                Dim As LongInt AliasNode = .LeftId
                Do While AliasNode > 0 AndAlso AliasNode <= UBound(ContractNodes) AndAlso _
                         ContractNodes(AliasNode).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                    WorkLeft -= 1: Depth += 1
                    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
                        WorkLeft = -1: Return 0
                    AliasNode = ContractNodes(AliasNode).LeftId
                Loop
                If AliasNode < 1 OrElse AliasNode > UBound(ContractNodes) OrElse _
                   ContractNodes(AliasNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
                Dim As LongInt AliasId = ContractNodes(AliasNode).SymbolId
                If AliasId > 0 AndAlso AliasId <= UBound(Context.RootKinds) AndAlso _
                   Context.RootKinds(AliasId) = NULL_STORAGE_FORMAL Then
                    RootId = AliasId
                    OffsetBytes = .ByteOffset
                    LengthBytes = Context.RootBytes(AliasId)
                    Exit Do
                End If
                If AliasId < 1 OrElse AliasId > UBound(Context.AliasValid) OrElse _
                   Context.AliasValid(AliasId) = 0 OrElse Context.AliasUnsafe(AliasId) Then Return 0
                RootId = Context.AliasRoots(AliasId)
                OffsetBytes = Context.AliasOffsets(AliasId) + .ByteOffset
                LengthBytes = Context.AliasBytes(AliasId)
                Exit Do
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                RootId = .SymbolId
                If RootId < 1 OrElse RootId > UBound(Context.RootKinds) OrElse _
                   Context.RootKinds(RootId) = 0 Then Return 0
                OffsetBytes = .ByteOffset
                If HasIndex AndAlso ExactPlace Then OffsetBytes += IndexOffset
                If LengthBytes = 0 Then
                    If Context.RootKinds(RootId) = NULL_STORAGE_ARRAY Then
                        LengthBytes = ContractSymbols(RootId).ElementBytes
                    Else
                        LengthBytes = Context.RootBytes(RootId)
                    End If
                End If
                Exit Do
            Case Else
                Return 0
            End Select
        End With
    Loop
    If RootId < 1 OrElse LengthBytes < 1 Then Return 0
    Dim As LongInt TotalBytes = Context.RootBytes(RootId)
    If TotalBytes < 1 OrElse OffsetBytes < 0 OrElse LengthBytes > TotalBytes OrElse _
       (ExactPlace AndAlso OffsetBytes > TotalBytes - LengthBytes) Then Return 0
    Return -1
End Function

Private Function NullStorageBaseVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse _
           NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
                 NULL_STORAGE_FIELD_NODE
                NodeId = .LeftId
            Case NULL_STORAGE_INDEX_NODE
                NodeId = .RightId
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                Dim As LongInt AliasNode = .LeftId
                Do While AliasNode > 0 AndAlso AliasNode <= UBound(ContractNodes) AndAlso _
                         ContractNodes(AliasNode).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                    AliasNode = ContractNodes(AliasNode).LeftId
                Loop
                If AliasNode > 0 AndAlso AliasNode <= UBound(ContractNodes) AndAlso _
                   ContractNodes(AliasNode).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                    Dim As LongInt AliasId = ContractNodes(AliasNode).SymbolId
                    If AliasId > 0 AndAlso AliasId <= UBound(ContractSymbols) AndAlso _
                       (ContractSymbols(AliasId).Attributes And _
                        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) <> 0 Then Return 0
                End If
                Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                Return .SymbolId
            Case Else
                Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function NullStorageIndexAliases(ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.AliasRoots(0 To UBound(ContractSymbols))
    ReDim Context.AliasOffsets(0 To UBound(ContractSymbols))
    ReDim Context.AliasBytes(0 To UBound(ContractSymbols))
    ReDim Context.AliasValid(0 To UBound(ContractSymbols))
    ReDim Context.AliasUnsafe(0 To UBound(ContractSymbols))
    ReDim Context.SafeAddressNodes(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
               .InitializationFlag = 0 Then Continue For
            Dim As LongInt LeftId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            Dim As LongInt RightId = MemorySemanticUnwrap(.RightId, WorkLeft)
            If LeftId < 1 OrElse LeftId > UBound(ContractNodes) OrElse _
               ContractNodes(LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               RightId < 1 OrElse RightId > UBound(ContractNodes) OrElse _
               ContractNodes(RightId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Continue For
            Dim As LongInt AliasId = ContractNodes(LeftId).SymbolId
            If AliasId < 1 OrElse AliasId > UBound(ContractSymbols) OrElse _
               (ContractSymbols(AliasId).Attributes And _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) = 0 Then Continue For
            Dim As LongInt StorageNode = ContractNodes(RightId).LeftId
            Dim As LongInt BaseId = NullStorageBaseVariable(StorageNode, WorkLeft)
            If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                NullStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
            Dim As LongInt RootId, OffsetBytes, LengthBytes
            Dim As Integer ExactPlace
            If NullStorageResolve(StorageNode, Context, RootId, OffsetBytes, _
               LengthBytes, ExactPlace, WorkLeft) = 0 OrElse ExactPlace = 0 Then Continue For
            If Context.AliasValid(AliasId) AndAlso _
               (Context.AliasRoots(AliasId) <> RootId OrElse _
                Context.AliasOffsets(AliasId) <> OffsetBytes OrElse _
                Context.AliasBytes(AliasId) <> LengthBytes) Then
                Context.AliasUnsafe(AliasId) = 1
            Else
                Context.AliasRoots(AliasId) = RootId
                Context.AliasOffsets(AliasId) = OffsetBytes
                Context.AliasBytes(AliasId) = LengthBytes
                Context.AliasValid(AliasId) = 1
                Context.RootReportable(RootId) = 1
                Context.SafeAddressNodes(RightId) = 1
            End If
        End With
    Next NodeId
    Return (WorkLeft >= 0)
End Function

Private Function NullStorageTargetApplies(ByRef Context As NullStorageContext, _
    ByVal TargetId As LongInt, ByVal RootId As LongInt, _
    ByVal OffsetBytes As LongInt, ByVal LengthBytes As LongInt, _
    ByVal ExactPlace As Integer) As Integer
    If TargetId < 1 OrElse TargetId > Context.TargetCount OrElse _
       RootId <> Context.TargetRoots(TargetId) Then Return 0
    If ExactPlace = 0 Then Return (Context.RootKinds(RootId) = NULL_STORAGE_ARRAY)
    Dim As LongInt TargetOffset = Context.TargetOffsets(TargetId)
    Dim As LongInt TargetBytes = Context.TargetBytes(TargetId)
    If OffsetBytes < 0 OrElse LengthBytes < 1 OrElse TargetOffset < 0 OrElse _
       TargetBytes < 1 Then Return 0
    Return (OffsetBytes < TargetOffset + TargetBytes AndAlso _
        TargetOffset < OffsetBytes + LengthBytes)
End Function

' -------------------------------------------------------------------------
' Evidence gates and bounded call summaries
' -------------------------------------------------------------------------

Private Function NullStorageRequireModuleCapability(ByRef RootPath As String, _
    ByVal FeatureText As String, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ModuleRow = Schema27First("M"), ModuleCount
    Do While ModuleRow > 0
        WorkLeft -= 1: ModuleCount += 1
        If WorkLeft < 0 OrElse ModuleCount > SCHEMA27_ROW_LIMIT Then
            WorkLeft = -1
            RecordAnalysisFailure "fb-linter: null-storage capability scan budget exceeded for " + RootPath
            Return 0
        End If
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ModuleOrdinal < 1 OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               FeatureText), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: null-storage " + FeatureText + _
                " evidence is unavailable for " + RootPath
            Return 0
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If ModuleCount = 0 Then
        RecordAnalysisFailure "fb-linter: null-storage module evidence is unavailable for " + RootPath
        Return 0
    End If
    Return -1
End Function

Private Function NullStorageFormalForVariable(ByVal ProcedureId As LongInt, _
    ByVal VariableId As LongInt, ByVal RequireByRef As Integer, _
    ByRef WorkLeft As LongInt) As LongInt
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
       VariableId < 1 OrElse VariableId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt Visited
    Do While ParameterIndex >= 0 AndAlso ParameterIndex < ContractParameterCount
        WorkLeft -= 1: Visited += 1
        If WorkLeft < 0 OrElse _
           Visited > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then _
            WorkLeft = -1: Return 0
        With ContractParameters(ParameterIndex)
            If .VariableId = VariableId AndAlso _
               (RequireByRef = 0 OrElse .ModeText = "byref") Then Return .SymbolId
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    Return 0
End Function

Private Function NullStorageResultExpression(ByVal ExpressionId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As UByte, _
    ByRef ParameterId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    State = 0: ParameterId = 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(ExpressionId, Fact) = 0 Then Return 0
    ' Function-result inputs point at the selected expression, while source
    ' shape receipts belong to its compiler-linked predecessor. Follow only
    ' the two pointer shapes whose value is preserved by that link. General
    ' provenance is not equality because constant folding may select an
    ' operand as the predecessor of a different result.
    Dim As SemanticExpressionFact Previous
    If SemanticExpressionPredecessor(Fact, Previous) AndAlso _
       SemanticExpressionSameType(Fact, Previous) Then
        Dim As String PreviousText = LTrim(Str(Previous.Identity))
        Dim As String AddressKind = Schema27Value(Schema27Find("K", _
            "expression", PreviousText, "pointer-address-kind"), 4)
        If Previous.ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF OrElse _
           AddressKind = "address-of" Then
            Fact = Previous
            ExpressionId = Fact.Identity
        End If
    End If
    ' A selected IIf result can retain several compiler provenance wrappers.
    ' Follow only same-type IIf nodes belonging to the same statement and
    ' physical range, stopping at the parser's intrinsic marker. A provenance
    ' edge alone is not enough because folded expressions can share an input.
    Do While Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF
        Dim As String CurrentText = LTrim(Str(Fact.Identity))
        If Schema27Alias(Schema27Key("iif-intrinsic-marker", CurrentText)) <> 0 Then Exit Do
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If SemanticExpressionPredecessor(Fact, Previous) = 0 OrElse _
           Previous.Identity >= Fact.Identity OrElse _
           Previous.ClassId <> Fact.ClassId OrElse _
           Previous.StatementRow <> Fact.StatementRow OrElse _
           SemanticExpressionSameType(Fact, Previous) = 0 Then Exit Do
        Dim As Integer SameRange = -1
        For FieldIndex As Integer = 3 To 7
            If Schema27Value(Fact.RowIndex, FieldIndex) <> _
               Schema27Value(Previous.RowIndex, FieldIndex) Then SameRange = 0: Exit For
        Next FieldIndex
        If SameRange = 0 Then Exit Do
        Fact = Previous
        ExpressionId = Fact.Identity
    Loop
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(Fact.RowIndex, Magnitude, NegativeValue) Then
        ' A source Return 0 remains integer-typed before FBC applies the
        ' function's pointer conversion. Only the canonical zero is a proved
        ' null pointer at this original-expression boundary.
        If Magnitude = 0 Then State = NULL_STORAGE_NULL: Return -1
    End If
    If Fact.PointerDepth < 1 Then Return 0
    Dim As String IdentityText = LTrim(Str(ExpressionId))
    If Schema27Value(Schema27Find("K", "expression", IdentityText, _
       "pointer-address-kind"), 4) = "address-of" Then
        State = NULL_STORAGE_NONNULL
        Return -1
    End If
    Select Case Fact.ClassId
    Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
        State = NULL_STORAGE_NONNULL
        Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_VAR
        ParameterId = NullStorageFormalForVariable(ProcedureId, _
            Fact.SymbolId, 0, WorkLeft)
        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
           NullStoragePointerType(ContractSymbols(ParameterId).DataTypeId) = 0 Then _
            ParameterId = 0: Return 0
        Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_CONV
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Fact, Operation) = 0 OrElse _
           Operation.OriginalLeft.Identity < 1 Then Return 0
        Return NullStorageResultExpression(Operation.OriginalLeft.Identity, _
            ProcedureId, State, ParameterId, WorkLeft, Depth + 1)
    Case FBLINT_SEMANTIC_NODE_CLASS_IIF
        Dim As LongInt ConditionId, TrueId, FalseId
        If ExpressionReceiptIIfArguments(IdentityText, Fact.RowIndex, ConditionId, _
           TrueId, FalseId) = 0 Then Return 0
        Dim As UByte TrueState, FalseState
        Dim As LongInt TrueParameter, FalseParameter
        If NullStorageResultExpression(TrueId, ProcedureId, TrueState, _
           TrueParameter, WorkLeft, Depth + 1) = 0 OrElse _
           NullStorageResultExpression(FalseId, ProcedureId, FalseState, _
           FalseParameter, WorkLeft, Depth + 1) = 0 Then Return 0
        If TrueParameter > 0 OrElse FalseParameter > 0 Then
            If TrueParameter < 1 OrElse TrueParameter <> FalseParameter OrElse _
               TrueState <> 0 OrElse FalseState <> 0 Then Return 0
            ParameterId = TrueParameter
        Else
            State = TrueState Or FalseState
        End If
        Return -1
    End Select
    Return 0
End Function

Private Function NullStorageIndexResults(ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.ResultStates(0 To UBound(ContractSymbols))
    ReDim Context.ResultParameters(0 To UBound(ContractSymbols))
    ReDim Context.ResultKnown(0 To UBound(ContractSymbols))
    Dim As FunctionResultInput Inputs()
    If IndexFunctionResultInputs(Inputs()) = 0 Then Return 0
    For StatementRow As LongInt = 1 To UBound(Inputs)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Inputs(StatementRow)
            If .PropertyRow = 0 OrElse .ProcedureId < 1 OrElse _
               .ProcedureId > UBound(ContractSymbols) OrElse _
               .ReferenceForm <> "value" OrElse _
               NullStoragePointerType(ContractSymbols(.ProcedureId).DataTypeId) = 0 Then Continue For
            Dim As UByte State
            Dim As LongInt ParameterId
            If .ExpressionId < 1 OrElse _
               NullStorageResultExpression(.ExpressionId, .ProcedureId, State, _
               ParameterId, WorkLeft) = 0 Then
                Context.ResultKnown(.ProcedureId) = 2
                Context.ResultStates(.ProcedureId) = NULL_STORAGE_UNKNOWN
                Context.ResultParameters(.ProcedureId) = 0
                Continue For
            End If
            If Context.ResultKnown(.ProcedureId) = 0 Then
                Context.ResultKnown(.ProcedureId) = 1
                Context.ResultStates(.ProcedureId) = State
                Context.ResultParameters(.ProcedureId) = ParameterId
            ElseIf Context.ResultKnown(.ProcedureId) = 1 Then
                If ParameterId > 0 OrElse Context.ResultParameters(.ProcedureId) > 0 Then
                    If ParameterId <> Context.ResultParameters(.ProcedureId) OrElse _
                       State <> 0 OrElse Context.ResultStates(.ProcedureId) <> 0 Then
                        Context.ResultKnown(.ProcedureId) = 2
                        Context.ResultStates(.ProcedureId) = NULL_STORAGE_UNKNOWN
                        Context.ResultParameters(.ProcedureId) = 0
                    End If
                Else
                    Context.ResultStates(.ProcedureId) Or= State
                End If
            End If
            If TraceEnabled() Then TraceLog "null-storage result procedure=" + _
                LTrim(Str(.ProcedureId)) + " state=" + _
                LTrim(Str(Context.ResultStates(.ProcedureId))) + " formal=" + _
                LTrim(Str(Context.ResultParameters(.ProcedureId))) + " known=" + _
                LTrim(Str(Context.ResultKnown(.ProcedureId)))
        End With
    Next StatementRow
    Return (WorkLeft >= 0)
End Function

Private Function NullStorageIndexFormalRoots(ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.FormalEffects(0 To UBound(ContractSymbols))
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractParameters(ParameterIndex)
            If .ModeText <> "byref" OrElse .SymbolId < 1 OrElse _
               .SymbolId > UBound(ContractSymbols) OrElse .VariableId < 1 OrElse _
               .VariableId > UBound(ContractSymbols) OrElse _
               NullStoragePointerType(ContractSymbols(.SymbolId).DataTypeId) = 0 OrElse _
               Context.RootKinds(.VariableId) <> 0 Then Continue For
            Context.RootKinds(.VariableId) = NULL_STORAGE_FORMAL
            Context.RootBytes(.VariableId) = ContractSymbols(.VariableId).ElementBytes
            If Context.RootBytes(.VariableId) < 1 OrElse _
               NullStorageAppendTarget(Context, .VariableId, 0, _
               Context.RootBytes(.VariableId), WorkLeft) = 0 Then Return 0
        End With
    Next ParameterIndex
    Return (WorkLeft >= 0)
End Function

Private Function NullStorageCallTarget(ByVal CallId As LongInt) As LongInt
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Select Case ContractNodes(CallId).CallKind
    Case "direct"
        Return ContractNodes(CallId).SymbolId
    Case "virtual"
        Return ContractNodes(CallId).StaticTargetId
    End Select
    Return 0
End Function

Private Function NullStorageIndexCallRoots(ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
                If ValueId > 0 AndAlso _
                   ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                    Dim As LongInt ProcedureId = NullStorageCallTarget(ValueId)
                    If ProcedureId > 0 AndAlso ProcedureId <= UBound(Context.ResultKnown) AndAlso _
                       Context.ResultKnown(ProcedureId) = 1 Then
                        Dim As LongInt BaseId = NullStorageBaseVariable(.LeftId, WorkLeft)
                        If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                            NullStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
                        If BaseId > 0 AndAlso BaseId <= UBound(Context.RootReportable) AndAlso _
                           Context.RootKinds(BaseId) <> 0 Then Context.RootReportable(BaseId) = 1
                    End If
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As LongInt ArgumentId = .RightId, Seen
                Do While ArgumentId > 0
                    WorkLeft -= 1: Seen += 1
                    If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse _
                       Seen > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS + 1 OrElse _
                       ContractNodes(ArgumentId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then Return 0
                    Dim As LongInt FormalId = ContractNodes(ArgumentId).SymbolId
                    If FormalId > 0 AndAlso FormalId <= UBound(Context.FormalEffects) AndAlso _
                       Context.FormalEffects(FormalId) <> 0 Then
                        Dim As LongInt BaseId = NullStorageBaseVariable( _
                            ContractNodes(ArgumentId).LeftId, WorkLeft)
                        If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                            NullStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
                        If BaseId > 0 AndAlso BaseId <= UBound(Context.RootReportable) AndAlso _
                           Context.RootKinds(BaseId) <> 0 Then Context.RootReportable(BaseId) = 1
                    End If
                    ArgumentId = ContractNodes(ArgumentId).RightId
                Loop
            End If
        End With
    Next NodeId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Source pointer-arithmetic sites
' -------------------------------------------------------------------------

Private Function NullStorageSourcePointerExpression(ByVal ExpressionRow As LongInt, _
    ByRef PointerExpressionId As LongInt, ByRef WorkLeft As LongInt) As Integer
    PointerExpressionId = 0
    If ExpressionRow = 0 OrElse Schema27Value(ExpressionRow, 11) <> "builtin" Then Return 0
    Dim As String OperationText = Schema27Value(ExpressionRow, 10)
    If OperationText <> "add" AndAlso OperationText <> "subtract" Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow = 0 OrElse Schema27Value(OperandRow, 2) <> "binary" OrElse _
       Schema27Value(OperandRow, 3) <> OperationText Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If LeftRow = 0 OrElse RightRow = 0 Then Return 0
    Dim As Integer LeftPointer = ((Schema27Number(LeftRow, 12) And _
        FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0)
    Dim As Integer RightPointer = ((Schema27Number(RightRow, 12) And _
        FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0)
    Dim As LongInt OffsetRow
    If OperationText = "add" Then
        If LeftPointer = RightPointer Then Return 0
        If LeftPointer Then
            PointerExpressionId = Schema27Number(LeftRow, 1): OffsetRow = RightRow
        Else
            PointerExpressionId = Schema27Number(RightRow, 1): OffsetRow = LeftRow
        End If
    Else
        If LeftPointer = 0 OrElse RightPointer Then Return 0
        PointerExpressionId = Schema27Number(LeftRow, 1): OffsetRow = RightRow
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(OffsetRow, Magnitude, NegativeValue) AndAlso _
       Magnitude = 0 Then PointerExpressionId = 0: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 Then PointerExpressionId = 0: Return 0
    Return -1
End Function

Private Function NullStorageArithmeticNode(ByVal NodeId As LongInt, _
    ByRef OperationText As String, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse _
           NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               .OperatorText = OperationText AndAlso _
               NullStoragePointerType(.DataTypeId) Then Return NodeId
            NodeId = .ParentId
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function NullStorageIndexArithmetic(ByRef Context As NullStorageContext, _
    ByVal Requested As Integer, ByRef WorkLeft As LongInt) As Integer
    If Requested = 0 Then Return -1
    Context.Arithmetic.Enabled = -1
    ReDim Context.Arithmetic.Heads(0 To UBound(ContractNodes))
    ReDim Context.Arithmetic.NextSites(0 To Schema27RowCount)
    ReDim Context.Arithmetic.ExpressionRows(0 To Schema27RowCount)
    ReDim Context.Arithmetic.PointerNodes(0 To Schema27RowCount)
    ReDim Context.Arithmetic.Pending(0 To Schema27RowCount)
    Dim As LongInt CandidateRows(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt PointerExpressionId
        If NullStorageSourcePointerExpression(RowIndex, PointerExpressionId, WorkLeft) Then
            If PointerExpressionId > Schema27RowCount OrElse _
               CandidateRows(PointerExpressionId) <> 0 Then Return 0
            CandidateRows(PointerExpressionId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If ExpressionId > 0 AndAlso ExpressionId <= Schema27RowCount AndAlso _
               CandidateRows(ExpressionId) > 0 Then
                Dim As LongInt PointerNode = Schema27Number(RowIndex, 2)
                Dim As LongInt ArithmeticNode = NullStorageArithmeticNode(PointerNode, _
                    Schema27Value(CandidateRows(ExpressionId), 10), WorkLeft)
                If ArithmeticNode > 0 Then
                    Context.Arithmetic.NextSites(RowIndex) = _
                        Context.Arithmetic.Heads(ArithmeticNode)
                    Context.Arithmetic.Heads(ArithmeticNode) = RowIndex
                    Context.Arithmetic.ExpressionRows(RowIndex) = CandidateRows(ExpressionId)
                    Context.Arithmetic.PointerNodes(RowIndex) = PointerNode
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Pointer values, calls and ordered node effects
' -------------------------------------------------------------------------

Private Function NullStorageCallState(ByVal CallId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As NullStorageContext, ByRef WorkLeft As LongInt) As UByte
    Dim As LongInt ProcedureId = NullStorageCallTarget(CallId)
    If ProcedureId < 1 OrElse ProcedureId > UBound(Context.ResultKnown) OrElse _
       Context.ResultKnown(ProcedureId) <> 1 Then Return NULL_STORAGE_OPAQUE
    If Context.ResultParameters(ProcedureId) > 0 Then
        Dim As LongInt ActualId = ContractCallArgument(CallId, _
            Context.ResultParameters(ProcedureId), WorkLeft)
        If ActualId < 1 Then Return NULL_STORAGE_OPAQUE
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If NullStorageResolve(ActualId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) AndAlso _
           NullStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) Then Return Incoming
        Dim As LongInt ValueId = MemorySemanticUnwrap(ActualId, WorkLeft)
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(ValueId, Magnitude, NegativeValue) Then _
            Return IIf(Magnitude = 0, NULL_STORAGE_NULL, NULL_STORAGE_NONNULL)
        If ValueId > 0 AndAlso _
           ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
            Return NULL_STORAGE_NONNULL
        Return NULL_STORAGE_OPAQUE
    End If
    Return Context.ResultStates(ProcedureId)
End Function

Private Function NullStorageValueState(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As NullStorageContext, ByRef WorkLeft As LongInt) As UByte
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return NULL_STORAGE_OPAQUE
    Dim As LongInt RootId, OffsetBytes, LengthBytes
    Dim As Integer ExactPlace
    If NullStorageResolve(NodeId, Context, RootId, OffsetBytes, LengthBytes, _
       ExactPlace, WorkLeft) AndAlso NullStorageTargetApplies(Context, TargetId, _
       RootId, OffsetBytes, LengthBytes, ExactPlace) Then Return Incoming
    If MemorySemanticCall(NodeId) = 1 OrElse MemorySizeReallocation(NodeId) Then _
        Return NULL_STORAGE_ALLOCATED
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then _
        Return IIf(Magnitude = 0, NULL_STORAGE_NULL, NULL_STORAGE_NONNULL)
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
            Return NULL_STORAGE_NONNULL
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Return NullStorageCallState(NodeId, TargetId, Incoming, Context, WorkLeft)
    End With
    Return NULL_STORAGE_OPAQUE
End Function

Private Function NullStorageWriteState(ByVal Incoming As UByte, _
    ByVal Written As UByte, ByVal ExactPlace As Integer) As UByte
    If ExactPlace Then Return Written
    Return Incoming Or Written
End Function

Private Function NullStorageStructuralDereference(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return -1
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
    If ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
       ContractNodes(ParentId).LeftId = NodeId Then Return -1
    If ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
       ContractNodes(ParentId).LeftId = NodeId Then Return -1
    Return 0
End Function

Private Function NullStorageGuard(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           (.OperatorText <> "equal" AndAlso .OperatorText <> "not-equal") Then Return 0
        Dim As LongInt StorageId, ZeroId
        If PointerFlowZero(.RightId, WorkLeft) Then
            StorageId = .LeftId: ZeroId = .RightId
        ElseIf PointerFlowZero(.LeftId, WorkLeft) Then
            StorageId = .RightId: ZeroId = .LeftId
        Else
            Return 0
        End If
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If NullStorageResolve(StorageId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) = 0 OrElse ExactPlace = 0 OrElse _
           NullStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) = 0 Then Return 0
        Return IIf(.OperatorText = "equal", 1, -1)
    End With
End Function

Private Function NullStorageApplyCall(ByVal CallId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As NullStorageContext, ByRef WorkLeft As LongInt) As UByte
    Dim As UByte State = Incoming
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId, Seen
    Do While ArgumentId > 0
        WorkLeft -= 1: Seen += 1
        If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse _
           Seen > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS + 1 OrElse _
           ContractNodes(ArgumentId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then _
            WorkLeft = -1: Return 0
        Dim As LongInt ActualId = ContractNodes(ArgumentId).LeftId
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If NullStorageResolve(ActualId, Context, RootId, OffsetBytes, LengthBytes, _
           ExactPlace, WorkLeft) AndAlso NullStorageTargetApplies(Context, TargetId, _
           RootId, OffsetBytes, LengthBytes, ExactPlace) Then
            Dim As LongInt FormalId = ContractNodes(ArgumentId).SymbolId
            Dim As UByte EffectState
            If FormalId > 0 AndAlso FormalId <= UBound(Context.FormalEffects) Then _
                EffectState = Context.FormalEffects(FormalId)
            If EffectState Then
                State = NullStorageWriteState(State, EffectState, ExactPlace)
            ElseIf MemorySemanticByValue(ArgumentId, CallId, WorkLeft) = 0 Then
                State = NullStorageWriteState(State, NULL_STORAGE_OPAQUE, ExactPlace)
            End If
        End If
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return State
End Function

Private Function NullStorageApplyMemory(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As NullStorageContext, ByRef WorkLeft As LongInt) As UByte
    Dim As LongInt DestinationId, ValueId, BytesId
    Dim As Integer ZeroFill
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            ValueId = .RightId
            ZeroFill = (.IsZeroFill AndAlso .FillByte = 0)
        ElseIf MemoryRawOperation(NodeId) > 0 Then
            DestinationId = MemorySemanticUnwrap( _
                MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            ValueId = MemorySizeArgument(NodeId, 1, WorkLeft)
            BytesId = MemorySizeArgument(NodeId, 2, WorkLeft)
            ZeroFill = (MemoryRawOperation(NodeId) <= 2 AndAlso _
                PointerFlowZero(ValueId, WorkLeft))
        Else
            Return Incoming
        End If
    End With
    If DestinationId < 1 OrElse DestinationId > UBound(ContractNodes) OrElse _
       ContractNodes(DestinationId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
        Return Incoming
    Dim As LongInt RootId, OffsetBytes, LengthBytes
    Dim As Integer ExactPlace
    If NullStorageResolve(ContractNodes(DestinationId).LeftId, Context, RootId, _
       OffsetBytes, LengthBytes, ExactPlace, WorkLeft) = 0 OrElse _
       NullStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
       LengthBytes, ExactPlace) = 0 Then Return Incoming
    Dim As ULongInt ByteCount
    Dim As Integer NegativeValue
    If BytesId > 0 AndAlso _
       MemorySizeInteger(BytesId, ByteCount, NegativeValue) Then
        If NegativeValue OrElse ByteCount < 1 OrElse ByteCount > 2147483647 Then _
            ZeroFill = 0
        If ByteCount > 0 Then LengthBytes = CLngInt(ByteCount)
    ElseIf ContractNodes(NodeId).MemoryBytes > 0 Then
        LengthBytes = ContractNodes(NodeId).MemoryBytes
    End If
    Return NullStorageWriteState(Incoming, _
        IIf(ZeroFill, NULL_STORAGE_NULL, NULL_STORAGE_OPAQUE), ExactPlace)
End Function

Private Sub NullStorageObserveArithmetic(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal State As UByte, _
    ByVal Publish As Integer, ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt)
    If Context.Arithmetic.Enabled = 0 OrElse Publish = 0 OrElse _
       (State And (NULL_STORAGE_NULL Or NULL_STORAGE_ALLOCATED_NULL)) = 0 Then Exit Sub
    Dim As LongInt SiteRow = Context.Arithmetic.Heads(NodeId)
    Do While SiteRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If NullStorageResolve(Context.Arithmetic.PointerNodes(SiteRow), Context, _
           RootId, OffsetBytes, LengthBytes, ExactPlace, WorkLeft) AndAlso _
           NullStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) Then _
            Context.Arithmetic.Pending(Context.Arithmetic.ExpressionRows(SiteRow)) = 1
        SiteRow = Context.Arithmetic.NextSites(SiteRow)
    Loop
End Sub

Private Function NullStorageApplyNode(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As NullStorageContext, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt) As UByte
    Dim As UByte State = Incoming
    NullStorageObserveArithmetic NodeId, TargetId, State, Publish, Context, WorkLeft
    If WorkLeft < 0 Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso _
           NullStorageStructuralDereference(NodeId) = 0 Then
            Dim As LongInt RootId, OffsetBytes, LengthBytes
            Dim As Integer ExactPlace
            If NullStorageResolve(.LeftId, Context, RootId, OffsetBytes, _
               LengthBytes, ExactPlace, WorkLeft) AndAlso _
               NullStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
               LengthBytes, ExactPlace) Then
                If Publish AndAlso (State And NULL_STORAGE_NULL) Then _
                    Context.Findings(NodeId) Or= 1
                If Publish AndAlso (State And NULL_STORAGE_ALLOCATED_NULL) Then _
                    Context.Findings(NodeId) Or= 2
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt RootId, OffsetBytes, LengthBytes
            Dim As Integer ExactPlace
            If NullStorageResolve(.LeftId, Context, RootId, OffsetBytes, _
               LengthBytes, ExactPlace, WorkLeft) AndAlso _
               NullStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
               LengthBytes, ExactPlace) Then
                State = NullStorageWriteState(State, _
                    NullStorageValueState(.RightId, TargetId, State, Context, _
                    WorkLeft), ExactPlace)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            State = NullStorageApplyCall(NodeId, TargetId, State, Context, WorkLeft)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM OrElse _
               MemoryRawOperation(NodeId) > 0 Then
            State = NullStorageApplyMemory(NodeId, TargetId, State, Context, WorkLeft)
        End If
    End With
    Return State
End Function

Private Function NullStorageEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As NullStorageContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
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
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then _
            WorkLeft = -1: Return 0
        State = NullStorageEvaluate(ConditionId, TargetId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
               ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = NullStorageEvaluate(TrueId, TargetId, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = NullStorageEvaluate(FalseId, TargetId, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = NullStorageEvaluate(ChildId, TargetId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then _
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then _
            RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = NullStorageApplyNode(NodeId, TargetId, State, Context, Publish, WorkLeft)
    TrueStates = State: FalseStates = State
    Dim As Integer Guard = NullStorageGuard(NodeId, TargetId, Context, WorkLeft)
    If Guard <> 0 Then
        Dim As UByte NullStates = State And _
            (NULL_STORAGE_NULL Or NULL_STORAGE_ALLOCATED_NULL)
        Dim As UByte NonNullStates = State And NULL_STORAGE_NONNULL
        Dim As UByte OpaqueStates = State And NULL_STORAGE_OPAQUE
        TrueStates = IIf(Guard = 1, NullStates, NonNullStates) Or OpaqueStates
        FalseStates = IIf(Guard = 1, NonNullStates, NullStates) Or OpaqueStates
    ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           PointerFlowZero(ContractNodes(NodeId).RightId, WorkLeft) AndAlso _
           (ContractNodes(NodeId).OperatorText = "equal" OrElse _
            ContractNodes(NodeId).OperatorText = "not-equal") Then
        TrueStates = IIf(ContractNodes(NodeId).OperatorText = "equal", _
            LeftFalse, LeftTrue)
        FalseStates = IIf(ContractNodes(NodeId).OperatorText = "equal", _
            LeftTrue, LeftFalse)
    ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If NullStorageResolve(ContractNodes(NodeId).LeftId, Context, RootId, _
           OffsetBytes, LengthBytes, ExactPlace, WorkLeft) = 0 OrElse _
           NullStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) = 0 Then
            TrueStates = RightTrue: FalseStates = RightFalse
        End If
    ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
        TrueStates = LeftTrue: FalseStates = LeftFalse
    Else
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
            If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
        End If
    End If
    Return State
End Function

' -------------------------------------------------------------------------
' Control-flow convergence, effect extraction and publication
' -------------------------------------------------------------------------

Private Function NullStorageIndexFlow(ByRef Context As NullStorageContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt) As Integer
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Return 0
    End If
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Reachable(), Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: null-storage reachability is incomplete for " + RootPath
        Return 0
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.Tails(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)
    ReDim Context.Findings(0 To UBound(ContractNodes))
    ReDim Context.Incoming(0 To Context.BlockCount)
    ReDim Context.Queued(0 To Context.BlockCount)
    ReDim Context.Queue(0 To Context.BlockCount)
    PointerFlowIndexExecution Context.Blocks(), Context.BlockCount, _
        Context.Heads(), Context.Tails(), Context.NextEdges(), _
        Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    Return (WorkLeft >= 0)
End Function

Private Function NullStorageDiscoverPhases(ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If NullStoragePointerType(ContractNodes(NodeId).DataTypeId) = 0 AndAlso _
           ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
            Continue For
        Dim As LongInt StorageId = NodeId
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
            StorageId = ContractNodes(NodeId).LeftId
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If NullStorageResolve(StorageId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow < 1 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Context.RootObserved(RootId) = 1
        If Context.RootPhases(RootId) = 0 Then
            Context.RootPhases(RootId) = PhaseRow
        ElseIf Context.RootPhases(RootId) <> PhaseRow Then
            Context.RootUnsafe(RootId) = 1
        End If
    Next NodeId
    Return (WorkLeft >= 0)
End Function

Private Function NullStorageRootCapabilities(ByRef Context As NullStorageContext, _
    ByRef RootPath As String) As Integer
    For RootId As LongInt = 1 To UBound(Context.RootKinds)
        If Context.RootKinds(RootId) = 0 OrElse Context.RootObserved(RootId) = 0 Then _
            Continue For
        Dim As LongInt PhaseRow = Context.RootPhases(RootId)
        If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then
            Context.RootUnsafe(RootId) = 1
            Continue For
        End If
        Dim As String ModuleText = LTrim(Str(Schema27Rows(PhaseRow).ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, _
           "assignment-storage-trees"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: null-storage assignment trees are unavailable for " + RootPath
            Return 0
        End If
        If Context.RootKinds(RootId) = NULL_STORAGE_ARRAY AndAlso _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "array-storage-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: null-storage array inputs are unavailable for " + RootPath
            Return 0
        End If
    Next RootId
    Return -1
End Function

Private Sub NullStorageQueueState(ByVal TargetSlot As LongInt, _
    ByVal EdgeState As UByte, ByRef Context As NullStorageContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt)
    If TargetSlot < 1 OrElse TargetSlot > Context.BlockCount Then Return
    Dim As UByte Joined = Context.Incoming(TargetSlot) Or EdgeState
    If Joined = Context.Incoming(TargetSlot) Then Return
    Context.Incoming(TargetSlot) = Joined
    If Context.Queued(TargetSlot) = 0 Then
        If QueueCount > Context.BlockCount Then WorkLeft = -1: Exit Sub
        Context.Queue(WriteIndex) = TargetSlot
        WriteIndex = (WriteIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount += 1: Context.Queued(TargetSlot) = 1
    End If
End Sub

Private Function NullStorageAnalyzeTarget(ByVal TargetId As LongInt, _
    ByRef Context As NullStorageContext, ByVal Publish As Integer, _
    ByRef ExitStates As UByte, ByRef WorkLeft As LongInt) As Integer
    ExitStates = 0
    If TargetId < 1 OrElse TargetId > Context.TargetCount Then Return 0
    Dim As LongInt RootId = Context.TargetRoots(TargetId)
    Dim As LongInt PhaseRow = Context.RootPhases(RootId)
    If Context.RootObserved(RootId) = 0 OrElse Context.RootUnsafe(RootId) OrElse _
       PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Context.UnknownPhases(PhaseRow) Then Return -1
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount Then Return 0
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Context.Incoming(EntrySlot) = NULL_STORAGE_UNKNOWN
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = NullStorageEvaluate(NodeId, TargetId, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, _
            WorkLeft, 0)
        If WorkLeft < 0 Then Return 0
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Dim As Integer HasSuccessor
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            Dim As UByte EdgeState = State
            If ContractNodes(NodeId).BranchTargetId > 0 Then
                If Schema27Value(EdgeRow, 4) = "conditional-label" Then _
                    EdgeState = TrueStates
                If Schema27Value(EdgeRow, 4) = "fallthrough" Then _
                    EdgeState = FalseStates
            End If
            If TargetSlot > 0 Then
                HasSuccessor = -1
                NullStorageQueueState TargetSlot, EdgeState, Context, _
                    WriteIndex, QueueCount, WorkLeft
            Else
                ExitStates Or= EdgeState
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
        If Context.Blocks(Slot).Terminates OrElse HasSuccessor = 0 Then _
            ExitStates Or= State
    Loop
    If WorkLeft < 0 Then Return 0
    If Publish = 0 Then Return -1
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = NullStorageEvaluate(NodeId, TargetId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    Return (WorkLeft >= 0)
End Function

Private Function NullStorageBuildFormalEffects(ByRef Context As NullStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractParameters(ParameterIndex)
            If .ModeText <> "byref" OrElse .SymbolId < 1 OrElse _
               .SymbolId > UBound(Context.FormalEffects) OrElse .VariableId < 1 OrElse _
               .VariableId > UBound(Context.RootKinds) OrElse _
               Context.RootKinds(.VariableId) <> NULL_STORAGE_FORMAL OrElse _
               Context.RootTargetCounts(.VariableId) <> 1 Then Continue For
            Dim As UByte ExitStates
            If NullStorageAnalyzeTarget(Context.RootFirstTargets(.VariableId), _
               Context, 0, ExitStates, WorkLeft) = 0 Then Return 0
            If TraceEnabled() Then TraceLog "null-storage formal=" + _
                LTrim(Str(.SymbolId)) + " variable=" + LTrim(Str(.VariableId)) + _
                " exits=" + LTrim(Str(ExitStates))
            Select Case ExitStates
            Case NULL_STORAGE_NULL, NULL_STORAGE_NONNULL, NULL_STORAGE_ALLOCATED
                Context.FormalEffects(.SymbolId) = ExitStates
            End Select
        End With
    Next ParameterIndex
    Return (WorkLeft >= 0)
End Function

Private Sub NullStoragePublish(ByRef RootPath As String, _
    ByRef Context As NullStorageContext)
    For NodeId As LongInt = 1 To UBound(Context.Findings)
        If Context.Findings(NodeId) And 1 Then _
            MemorySemanticReport RootPath, NodeId, "FBL-PTR-001", _
                "compiler control flow permits a null local pointer value at this dereference.", "ptr"
        If Context.Findings(NodeId) And 2 Then
            MemorySemanticReport RootPath, NodeId, "FBL-PTR-002", _
                "compiler control flow permits a null raw allocation result at this dereference.", "ptr"
            If Options.EnableStrict Then MemorySemanticReport RootPath, NodeId, _
                "FBL800", "compiler-selected raw allocation result is used before control flow establishes a non-null value."
        End If
    Next NodeId
    If Context.Arithmetic.Enabled = 0 Then Exit Sub
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        If Context.Arithmetic.Pending(RowIndex) Then _
            NumericSemanticReport RootPath, RowIndex, -1, "FBL-PTR-035", _
                "compiler control flow permits pointer arithmetic with a null local base and a nonzero or unknown offset; no valid array element can be addressed.", "ptr"
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Private Function PrepareNullStorageFlowChecks(ByRef RootPath As String, _
    ByRef Context As NullStorageContext, ByRef Ready As Integer) As Integer
    Ready = 0
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL-PTR-001", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL-PTR-002", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL-PTR-035", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL800", "memory") = 0) OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then Return -1
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    If NullStorageRequireModuleCapability(RootPath, _
           "procedure-linkage", WorkLeft) = 0 OrElse _
       NullStorageRequireModuleCapability(RootPath, _
           "source-call-bindings", WorkLeft) = 0 OrElse _
       NullStorageRequireModuleCapability(RootPath, _
           "selected-call-argument-inputs", WorkLeft) = 0 OrElse _
       NullStorageRequireModuleCapability(RootPath, _
           "function-result-inputs", WorkLeft) = 0 Then
        Return 0
    End If
    If NullStorageIndexAggregateRoots(Context, WorkLeft) = 0 OrElse _
       NullStorageIndexResults(Context, WorkLeft) = 0 OrElse _
       NullStorageIndexFormalRoots(Context, WorkLeft) = 0 OrElse _
       NullStorageIndexAliases(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: null-storage indexing budget exceeded for " + RootPath
        Return 0
    End If
    If NullStorageIndexFlow(Context, RootPath, WorkLeft) = 0 OrElse _
       NullStorageDiscoverPhases(Context, WorkLeft) = 0 OrElse _
       NullStorageBuildFormalEffects(Context, WorkLeft) = 0 OrElse _
       NullStorageIndexCallRoots(Context, WorkLeft) = 0 OrElse _
       NullStorageDiscoverPhases(Context, WorkLeft) = 0 Then
        If WorkLeft < 0 Then _
            RecordAnalysisFailure "fb-linter: null-storage preparation budget exceeded for " + RootPath
        Return 0
    End If
    Dim As Integer CheckArithmetic = RuleIsEnabled("FBL-PTR-035", "ptr")
    If NullStorageIndexArithmetic(Context, CheckArithmetic, WorkLeft) = 0 OrElse _
       NullStorageRootCapabilities(Context, RootPath) = 0 Then
        If WorkLeft < 0 Then _
            RecordAnalysisFailure "fb-linter: null-storage arithmetic indexing budget exceeded for " + RootPath
        Return 0
    End If
    For TargetId As LongInt = 1 To Context.TargetCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt RootId = Context.TargetRoots(TargetId)
        If Context.RootReportable(RootId) = 0 OrElse _
           Context.RootKinds(RootId) = NULL_STORAGE_FORMAL Then Continue For
        Dim As UByte ExitStates
        If NullStorageAnalyzeTarget(TargetId, Context, -1, _
           ExitStates, WorkLeft) = 0 Then Exit For
    Next TargetId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: null-storage value-flow budget exceeded for " + RootPath
        Return 0
    End If
    Ready = -1
    Return -1
End Function

' The scalar provider also owns "FBL-PTR-003" in this combined dispatch.
' Both analyses contribute to the same public pointer rules. Keep their
' results private until both have finished so a missing compiler fact or a
' work-limit refusal cannot leave either rule with a partial result.
Sub RunCombinedPointerFlowChecks(ByRef RootPath As String)
    Dim As UByte Findings()
    Dim As PointerFlowArithmeticContext Arithmetic
    Dim As NullStorageContext Context
    Dim As Integer PointerReady, StorageReady

    If PreparePointerFlowChecks(RootPath, Findings(), Arithmetic, PointerReady) = 0 Then Exit Sub
    If PrepareNullStorageFlowChecks(RootPath, Context, StorageReady) = 0 Then Exit Sub

    If PointerReady <> 0 Then PointerFlowPublish RootPath, Findings(), Arithmetic
    If StorageReady <> 0 Then NullStoragePublish RootPath, Context
End Sub

#EndIf
' end of fb_linter_null_storage_flow_rules.bi
