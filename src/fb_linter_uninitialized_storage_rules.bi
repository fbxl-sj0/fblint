' Project: fb-linter
' File: fb_linter_uninitialized_storage_rules.bi
' Purpose: Extend definite-initialization analysis to compiler-proven storage places.
' Responsibilities: Record leaves, fixed-array elements, direct aliases and bounded flow.
' This file intentionally does NOT infer source names, dynamic-array ownership,
' union members, bit fields, pointer targets or effects of opaque callees.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the scalar engine, which remains in fb_linter_definite_initialization_rules.bi.
#Ifndef FB_LINTER_UNINITIALIZED_STORAGE_RULES_BI
#Define FB_LINTER_UNINITIALIZED_STORAGE_RULES_BI

Const UNINITIALIZED_STORAGE_RECORD As UByte = 1
Const UNINITIALIZED_STORAGE_ARRAY As UByte = 2
Const UNINITIALIZED_STORAGE_ALIAS_SCALAR As UByte = 3
Const UNINITIALIZED_STORAGE_FIELD_NODE As LongInt = 19
Const UNINITIALIZED_STORAGE_INDEX_NODE As LongInt = 18
Const UNINITIALIZED_STORAGE_TARGET_LIMIT As LongInt = 4096
Const UNINITIALIZED_STORAGE_ARRAY_ELEMENT_LIMIT As LongInt = 256

Type UninitializedStorageContext
    Flow As DefiniteInitializationContext
    RootKinds(Any) As UByte
    RootFirstTargets(Any) As LongInt
    RootTargetCounts(Any) As LongInt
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
End Type

' -------------------------------------------------------------------------
' Candidate storage layout
' -------------------------------------------------------------------------

Private Function UninitializedStorageRejectedAttributes() As LongInt
    Return FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
End Function

Private Function UninitializedStorageLocalAny(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
            .ElementBytes > 0 AndAlso _
            (.StatusFlags And DEFINITE_INIT_STATUS_DONTINIT) <> 0 AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
            (.Attributes And UninitializedStorageRejectedAttributes()) = 0)
    End With
End Function

Private Function UninitializedStorageScalarType(ByVal DataTypeId As LongInt) As Integer
    If (DataTypeId And &H1E0) <> 0 OrElse (DataTypeId And 31) = 24 Then Return -1
    Select Case CInt(DataTypeId And 31)
    Case 1 To 3, 5, 6, 8 To 16
        Return -1
    End Select
    Return 0
End Function

Private Function UninitializedStorageRecordHeader(ByVal TypeId As LongInt) As Integer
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

Private Function UninitializedStorageAppendTarget( _
    ByRef Context As UninitializedStorageContext, ByVal RootId As LongInt, _
    ByVal OffsetBytes As LongInt, ByVal LengthBytes As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse RootId < 1 OrElse RootId > UBound(ContractSymbols) OrElse _
       OffsetBytes < 0 OrElse LengthBytes < 1 Then Return 0
    Context.TargetCount += 1
    If Context.TargetCount > UNINITIALIZED_STORAGE_TARGET_LIMIT Then Return 0
    Context.TargetRoots(Context.TargetCount) = RootId
    Context.TargetOffsets(Context.TargetCount) = OffsetBytes
    Context.TargetBytes(Context.TargetCount) = LengthBytes
    If Context.RootFirstTargets(RootId) = 0 Then _
        Context.RootFirstTargets(RootId) = Context.TargetCount
    Context.RootTargetCounts(RootId) += 1
    Return -1
End Function

Private Function UninitializedStorageAppendRecordLeaves( _
    ByRef Context As UninitializedStorageContext, ByVal RootId As LongInt, _
    ByVal TypeId As LongInt, ByVal BaseOffset As LongInt, _
    TypeStack() As UByte, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       UninitializedStorageRecordHeader(TypeId) = 0 OrElse TypeStack(TypeId) Then Return 0
    TypeStack(TypeId) = 1
    Dim As LongInt PreviousEnd
    For FieldOrdinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
        WorkLeft -= 1
        If WorkLeft < 0 Then TypeStack(TypeId) = 0: Return 0
        Dim As LongInt FieldProperty = Schema27Find("K", "symbol", _
            LTrim(Str(TypeId)), "declared-field:" + LTrim(Str(FieldOrdinal)))
        Dim As LongInt FieldId = Schema27Number(FieldProperty, 4)
        If FieldProperty = 0 OrElse FieldId < 1 OrElse _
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
        If BaseOffset > ContractSymbols(ContractSymbols(RootId).SubTypeId).ElementBytes - _
           PreviousEnd Then TypeStack(TypeId) = 0: Return 0
        If UninitializedStorageScalarType(ContractSymbols(FieldId).DataTypeId) Then
            If UninitializedStorageAppendTarget(Context, RootId, _
               BaseOffset + FieldOffset, FieldBytes, WorkLeft) = 0 Then _
                TypeStack(TypeId) = 0: Return 0
        ElseIf (ContractSymbols(FieldId).DataTypeId And 31) = 20 AndAlso _
               ContractSymbols(FieldId).SubTypeId > 0 Then
            If UninitializedStorageAppendRecordLeaves(Context, RootId, _
               ContractSymbols(FieldId).SubTypeId, BaseOffset + FieldOffset, _
               TypeStack(), WorkLeft, Depth + 1) = 0 Then _
                TypeStack(TypeId) = 0: Return 0
        Else
            TypeStack(TypeId) = 0: Return 0
        End If
    Next FieldOrdinal
    TypeStack(TypeId) = 0
    Return -1
End Function

Private Function UninitializedStorageIndexRoots( _
    ByRef Context As UninitializedStorageContext, ByRef WorkLeft As LongInt) As Integer
    ReDim Context.RootKinds(0 To UBound(ContractSymbols))
    ReDim Context.RootFirstTargets(0 To UBound(ContractSymbols))
    ReDim Context.RootTargetCounts(0 To UBound(ContractSymbols))
    ReDim Context.RootPhases(0 To UBound(ContractSymbols))
    ReDim Context.RootUnsafe(0 To UBound(ContractSymbols))
    ReDim Context.RootObserved(0 To UBound(ContractSymbols))
    ReDim Context.TargetRoots(0 To UNINITIALIZED_STORAGE_TARGET_LIMIT)
    ReDim Context.TargetOffsets(0 To UNINITIALIZED_STORAGE_TARGET_LIMIT)
    ReDim Context.TargetBytes(0 To UNINITIALIZED_STORAGE_TARGET_LIMIT)
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If UninitializedStorageLocalAny(SymbolId) = 0 Then Continue For
        With ContractSymbols(SymbolId)
            If .ArrayRank > 0 AndAlso .ArrayIsRuntime = 0 AndAlso _
               UninitializedStorageScalarType(.DataTypeId) Then
                Dim As LongInt ElementCount = Schema27Number(Schema27Find("K", _
                    "symbol", LTrim(Str(SymbolId)), "array-elements"), 4)
                If ElementCount < 1 OrElse _
                   ElementCount > UNINITIALIZED_STORAGE_ARRAY_ELEMENT_LIMIT Then Continue For
                Context.RootKinds(SymbolId) = UNINITIALIZED_STORAGE_ARRAY
                For ElementIndex As LongInt = 0 To ElementCount - 1
                    If ElementIndex > (2147483647 \ .ElementBytes) Then Return 0
                    If UninitializedStorageAppendTarget(Context, SymbolId, _
                       ElementIndex * .ElementBytes, .ElementBytes, WorkLeft) = 0 Then Return 0
                Next ElementIndex
            ElseIf .ArrayRank = 0 AndAlso (.DataTypeId And 31) = 20 AndAlso _
                   .SubTypeId > 0 AndAlso .SubTypeId <= UBound(ContractSymbols) AndAlso _
                   .ElementBytes = ContractSymbols(.SubTypeId).ElementBytes Then
                Dim As LongInt FirstTarget = Context.TargetCount + 1
                Dim As UByte TypeStack(0 To UBound(ContractSymbols))
                Context.RootKinds(SymbolId) = UNINITIALIZED_STORAGE_RECORD
                If UninitializedStorageAppendRecordLeaves(Context, SymbolId, _
                   .SubTypeId, 0, TypeStack(), WorkLeft) = 0 OrElse _
                   Context.TargetCount < FirstTarget Then
                    Context.RootKinds(SymbolId) = 0
                    Context.RootFirstTargets(SymbolId) = 0
                    Context.RootTargetCounts(SymbolId) = 0
                    Context.TargetCount = FirstTarget - 1
                End If
            End If
        End With
    Next SymbolId
    Return (WorkLeft >= 0)
End Function

Private Function UninitializedStorageEnsureScalarAliasRoot( _
    ByRef Context As UninitializedStorageContext, ByVal RootId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If RootId < 1 OrElse RootId > UBound(Context.RootKinds) Then Return 0
    If Context.RootKinds(RootId) <> 0 Then Return -1
    If DefiniteInitializationCandidate(RootId) = 0 Then Return 0
    Context.RootKinds(RootId) = UNINITIALIZED_STORAGE_ALIAS_SCALAR
    If UninitializedStorageAppendTarget(Context, RootId, 0, _
       ContractSymbols(RootId).ElementBytes, WorkLeft) = 0 Then _
        Context.RootKinds(RootId) = 0: Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Exact storage and alias resolution
' -------------------------------------------------------------------------

Private Function UninitializedStorageTotalBytes( _
    ByRef Context As UninitializedStorageContext, ByVal RootId As LongInt) As LongInt
    If RootId < 1 OrElse RootId > UBound(Context.RootKinds) OrElse _
       Context.RootKinds(RootId) = 0 Then Return 0
    Dim As LongInt FirstTarget = Context.RootFirstTargets(RootId)
    Dim As LongInt TargetCount = Context.RootTargetCounts(RootId)
    If FirstTarget < 1 OrElse TargetCount < 1 Then Return 0
    Dim As LongInt LastTarget = FirstTarget + TargetCount - 1
    Return Context.TargetOffsets(LastTarget) + Context.TargetBytes(LastTarget)
End Function

Private Function UninitializedStorageResolve(ByVal NodeId As LongInt, _
    ByRef Context As UninitializedStorageContext, ByRef RootId As LongInt, _
    ByRef OffsetBytes As LongInt, ByRef LengthBytes As LongInt, _
    ByRef ExactPlace As Integer, ByRef WorkLeft As LongInt) As Integer
    RootId = 0: OffsetBytes = 0: LengthBytes = 0: ExactPlace = -1
    Dim As LongInt IndexOffset
    Dim As Integer HasIndex
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                If .RightId <> 0 Then Return 0
                NodeId = .LeftId
            Case UNINITIALIZED_STORAGE_FIELD_NODE
                If .RightId <> 0 OrElse .SymbolId < 1 OrElse _
                   .SymbolId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(.SymbolId).ClassId <> _
                       FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
                If LengthBytes = 0 Then LengthBytes = ContractSymbols(.SymbolId).ElementBytes
                NodeId = .LeftId
            Case UNINITIALIZED_STORAGE_INDEX_NODE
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
                    If Context.RootKinds(RootId) = UNINITIALIZED_STORAGE_ARRAY Then
                        LengthBytes = ContractSymbols(RootId).ElementBytes
                    Else
                        LengthBytes = UninitializedStorageTotalBytes(Context, RootId)
                    End If
                End If
                Exit Do
            Case Else
                Return 0
            End Select
        End With
    Loop
    If RootId < 1 OrElse LengthBytes < 1 Then Return 0
    Dim As LongInt TotalBytes = UninitializedStorageTotalBytes(Context, RootId)
    If TotalBytes < 1 OrElse OffsetBytes < 0 OrElse LengthBytes > TotalBytes OrElse _
       (ExactPlace AndAlso OffsetBytes > TotalBytes - LengthBytes) Then Return 0
    Return -1
End Function

Private Function UninitializedStorageTargetAt( _
    ByRef Context As UninitializedStorageContext, ByVal RootId As LongInt, _
    ByVal OffsetBytes As LongInt, ByVal LengthBytes As LongInt) As LongInt
    If RootId < 1 OrElse RootId > UBound(Context.RootKinds) Then Return 0
    Dim As LongInt FirstTarget = Context.RootFirstTargets(RootId)
    Dim As LongInt LastTarget = FirstTarget + Context.RootTargetCounts(RootId) - 1
    For TargetId As LongInt = FirstTarget To LastTarget
        If Context.TargetOffsets(TargetId) = OffsetBytes AndAlso _
           Context.TargetBytes(TargetId) = LengthBytes Then Return TargetId
    Next TargetId
    Return 0
End Function

Private Function UninitializedStorageIndexAliases( _
    ByRef Context As UninitializedStorageContext, ByRef WorkLeft As LongInt) As Integer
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
            Dim As LongInt LeftId = .LeftId, RightId = .RightId
            Do While LeftId > 0 AndAlso LeftId <= UBound(ContractNodes) AndAlso _
                     ContractNodes(LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                LeftId = ContractNodes(LeftId).LeftId
            Loop
            Do While RightId > 0 AndAlso RightId <= UBound(ContractNodes) AndAlso _
                     ContractNodes(RightId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                RightId = ContractNodes(RightId).LeftId
            Loop
            If LeftId < 1 OrElse LeftId > UBound(ContractNodes) OrElse _
               ContractNodes(LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               RightId < 1 OrElse RightId > UBound(ContractNodes) OrElse _
               ContractNodes(RightId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Continue For
            Dim As LongInt AliasId = ContractNodes(LeftId).SymbolId
            If AliasId < 1 OrElse AliasId > UBound(ContractSymbols) OrElse _
               (ContractSymbols(AliasId).Attributes And _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) = 0 Then Continue For
            Dim As LongInt StorageNode = ContractNodes(RightId).LeftId
            Dim As LongInt RootId, OffsetBytes, LengthBytes
            Dim As Integer ExactPlace
            If UninitializedStorageResolve(StorageNode, Context, RootId, OffsetBytes, _
               LengthBytes, ExactPlace, WorkLeft) = 0 Then
                Do While StorageNode > 0 AndAlso StorageNode <= UBound(ContractNodes) AndAlso _
                         ContractNodes(StorageNode).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
                    StorageNode = ContractNodes(StorageNode).LeftId
                Loop
                If StorageNode < 1 OrElse StorageNode > UBound(ContractNodes) OrElse _
                   ContractNodes(StorageNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
                RootId = ContractNodes(StorageNode).SymbolId
                If UninitializedStorageEnsureScalarAliasRoot(Context, RootId, WorkLeft) = 0 Then Continue For
                OffsetBytes = ContractNodes(StorageNode).ByteOffset
                LengthBytes = ContractSymbols(RootId).ElementBytes
                ExactPlace = -1
            End If
            If ExactPlace = 0 OrElse _
               UninitializedStorageTargetAt(Context, RootId, OffsetBytes, LengthBytes) = 0 Then Continue For
            If Context.AliasValid(AliasId) Then
                If Context.AliasRoots(AliasId) <> RootId OrElse _
                   Context.AliasOffsets(AliasId) <> OffsetBytes OrElse _
                   Context.AliasBytes(AliasId) <> LengthBytes Then Context.AliasUnsafe(AliasId) = 1
            Else
                Context.AliasRoots(AliasId) = RootId
                Context.AliasOffsets(AliasId) = OffsetBytes
                Context.AliasBytes(AliasId) = LengthBytes
                Context.AliasValid(AliasId) = 1
            End If
            Context.SafeAddressNodes(StorageNode) = 1
        End With
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Binding ownership and evaluation
' -------------------------------------------------------------------------

Private Function UninitializedStorageIndexNodeBindings( _
    ByRef Context As UninitializedStorageContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(Context.Flow.NodeBindings) OrElse _
               BindingId < 1 OrElse BindingId > UBound(Context.Flow.BindingRows) Then Return 0
            If Context.Flow.NodeBindings(NodeId) = 0 Then
                Context.Flow.NodeBindings(NodeId) = BindingId
            ElseIf Context.Flow.NodeBindings(NodeId) <> BindingId Then
                Dim As LongInt RootId, OffsetBytes, LengthBytes
                Dim As Integer ExactPlace
                If UninitializedStorageResolve(NodeId, Context, RootId, OffsetBytes, _
                   LengthBytes, ExactPlace, WorkLeft) Then Context.RootUnsafe(RootId) = 1
            End If
            Context.Flow.BindingMapped(BindingId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Sub UninitializedStorageRejectBindingSymbol( _
    ByRef Context As UninitializedStorageContext, ByVal SymbolId As LongInt)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Exit Sub
    If SymbolId <= UBound(Context.RootKinds) AndAlso _
       Context.RootKinds(SymbolId) Then Context.RootUnsafe(SymbolId) = 1
    If SymbolId <= UBound(Context.AliasValid) AndAlso Context.AliasValid(SymbolId) Then _
        Context.RootUnsafe(Context.AliasRoots(SymbolId)) = 1
    If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
        ' A missing field destination cannot be assigned to one local instance.
        ' Reject every candidate record rather than guessing an owner by name.
        For RootId As LongInt = 1 To UBound(Context.RootKinds)
            If Context.RootKinds(RootId) = UNINITIALIZED_STORAGE_RECORD Then _
                Context.RootUnsafe(RootId) = 1
        Next RootId
    End If
End Sub

Private Function UninitializedStorageValidateBindings( _
    ByRef Context As UninitializedStorageContext, ByRef WorkLeft As LongInt) As Integer
    For BindingId As LongInt = 1 To UBound(Context.Flow.BindingRows)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt BindingRow = Context.Flow.BindingRows(BindingId)
        If BindingRow = 0 OrElse Schema27Value(BindingRow, 2) <> "reference" Then Continue For
        Dim As UByte RoleCode = Context.Flow.BindingRoles(BindingId)
        If RoleCode = 0 OrElse RoleCode = DEFINITE_INIT_ACCESS_INVALID Then
            UninitializedStorageRejectBindingSymbol Context, _
                Context.Flow.BindingSymbols(BindingId)
        ElseIf RoleCode <> DEFINITE_INIT_ACCESS_READ AndAlso _
               Context.Flow.BindingMapped(BindingId) = 0 Then
            ' An omitted read only reduces coverage. An omitted write or escape
            ' can invalidate every later state, so its possible roots are refused.
            UninitializedStorageRejectBindingSymbol Context, _
                Context.Flow.BindingSymbols(BindingId)
        End If
    Next BindingId
    Return -1
End Function

Private Function UninitializedStorageStructuralBase(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return -1
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
    Select Case ContractNodes(ParentId).ClassId
    Case UNINITIALIZED_STORAGE_FIELD_NODE
        Return (ContractNodes(ParentId).LeftId = NodeId)
    Case UNINITIALIZED_STORAGE_INDEX_NODE
        Return (ContractNodes(ParentId).RightId = NodeId)
    Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
        Return (ContractNodes(ParentId).LeftId = NodeId)
    End Select
    Return 0
End Function

Private Function UninitializedStorageConstCallInput(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt CurrentId = NodeId
    Dim As Integer Depth
    Do While CurrentId > 0 AndAlso CurrentId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        Dim As LongInt ParentId = ContractNodes(CurrentId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
        If ContractNodes(ParentId).ClassId = 22 Then
            Dim As LongInt FormalId = ContractNodes(ParentId).SymbolId
            Dim As LongInt CallId = ContractNodes(ParentId).ParentId
            If FormalId < 1 OrElse FormalId > UBound(ContractSymbols) OrElse _
               CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
               ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               ContractNodes(CallId).CallKind <> "direct" Then Return 0
            Return ((ContractSymbols(FormalId).DataTypeId And &H200) <> 0)
        End If
        Select Case ContractNodes(ParentId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            CurrentId = ParentId
        Case Else
            Return 0
        End Select
    Loop
    Return 0
End Function

Private Function UninitializedStorageRangesOverlap(ByVal LeftOffset As LongInt, _
    ByVal LeftBytes As LongInt, ByVal RightOffset As LongInt, _
    ByVal RightBytes As LongInt) As Integer
    If LeftOffset < 0 OrElse RightOffset < 0 OrElse _
       LeftBytes < 1 OrElse RightBytes < 1 Then Return 0
    Return (LeftOffset < RightOffset + RightBytes AndAlso _
        RightOffset < LeftOffset + LeftBytes)
End Function

Private Function UninitializedStorageApplyNode(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As UninitializedStorageContext, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt) As UByte
    If NodeId < 1 OrElse NodeId > UBound(Context.Flow.NodeBindings) OrElse _
       TargetId < 1 OrElse TargetId > Context.TargetCount Then _
        WorkLeft = -1: Return 0
    Dim As LongInt BindingId = Context.Flow.NodeBindings(NodeId)
    If BindingId = 0 OrElse UninitializedStorageStructuralBase(NodeId) Then Return Incoming

    Dim As LongInt RootId, OffsetBytes, LengthBytes
    Dim As Integer ExactPlace
    If UninitializedStorageResolve(NodeId, Context, RootId, OffsetBytes, _
       LengthBytes, ExactPlace, WorkLeft) = 0 OrElse _
       RootId <> Context.TargetRoots(TargetId) Then Return Incoming
    Context.RootObserved(RootId) = 1
    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
    If PhaseRow = 0 Then Context.RootUnsafe(RootId) = 1: Return Incoming
    If Context.RootPhases(RootId) = 0 Then
        Context.RootPhases(RootId) = PhaseRow
    ElseIf Context.RootPhases(RootId) <> PhaseRow Then
        Context.RootUnsafe(RootId) = 1: Return Incoming
    End If

    Dim As Integer Applies
    If ExactPlace Then
        Applies = UninitializedStorageRangesOverlap(OffsetBytes, LengthBytes, _
            Context.TargetOffsets(TargetId), Context.TargetBytes(TargetId))
    ElseIf Context.RootKinds(RootId) = UNINITIALIZED_STORAGE_ARRAY Then
        Applies = -1
    End If
    If Applies = 0 Then Return Incoming
    If BindingId < 1 OrElse BindingId > UBound(Context.Flow.BindingRoles) Then _
        Context.RootUnsafe(RootId) = 1: Return Incoming
    Dim As UByte RoleCode = Context.Flow.BindingRoles(BindingId)
    If RoleCode = 0 OrElse RoleCode = DEFINITE_INIT_ACCESS_INVALID Then _
        Context.RootUnsafe(RootId) = 1: Return Incoming
    If NodeId <= UBound(Context.SafeAddressNodes) AndAlso _
       Context.SafeAddressNodes(NodeId) Then Return Incoming

    Select Case RoleCode
    Case DEFINITE_INIT_ACCESS_READ
        If Publish AndAlso (Incoming And DEFINITE_INIT_UNINITIALIZED) Then _
            Context.Flow.Findings(BindingId) = 1
    Case DEFINITE_INIT_ACCESS_WRITE
        If ExactPlace Then Return DEFINITE_INIT_INITIALIZED
        Return Incoming Or DEFINITE_INIT_INITIALIZED
    Case DEFINITE_INIT_ACCESS_READ_WRITE
        If Publish AndAlso (Incoming And DEFINITE_INIT_UNINITIALIZED) Then _
            Context.Flow.Findings(BindingId) = 1
        If ExactPlace Then Return DEFINITE_INIT_INITIALIZED
        Return Incoming Or DEFINITE_INIT_INITIALIZED
    Case DEFINITE_INIT_ACCESS_ADDRESS, DEFINITE_INIT_ACCESS_BYREF
        If UninitializedStorageConstCallInput(NodeId, WorkLeft) Then
            If Publish AndAlso (Incoming And DEFINITE_INIT_UNINITIALIZED) Then _
                Context.Flow.Findings(BindingId) = 1
        Else
            Return DEFINITE_INIT_ESCAPED
        End If
    Case Else
        Context.RootUnsafe(RootId) = 1
    End Select
    Return Incoming
End Function

Private Function UninitializedStorageEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As UninitializedStorageContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal Depth As Integer = 0) As UByte
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    Dim As UByte State = Incoming
    Dim As UByte ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow = Context.Flow.Heads(NodeId)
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
            EdgeRow = Context.Flow.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then _
            WorkLeft = -1: Return 0
        State = UninitializedStorageEvaluate(ConditionId, TargetId, State, _
            Context, ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
               ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = UninitializedStorageEvaluate(TrueId, TargetId, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = UninitializedStorageEvaluate(FalseId, TargetId, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = UninitializedStorageEvaluate(ChildId, TargetId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        EdgeRow = Context.Flow.NextEdges(EdgeRow)
    Loop
    State = UninitializedStorageApplyNode(NodeId, TargetId, State, Context, _
        Publish, WorkLeft)
    TrueStates = State: FalseStates = State
    If ContractNodes(NodeId).BranchTargetId > 0 AndAlso _
       NodeId <> ContractNodes(NodeId).RootId AndAlso _
       Context.Flow.IIfConditions(NodeId) = 0 Then
        TrueStates = 0: FalseStates = 0: Return 0
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
    End If
    Return State
End Function

' -------------------------------------------------------------------------
' Flow convergence and publication
' -------------------------------------------------------------------------

Private Sub UninitializedStorageAnalyzeTarget(ByVal TargetId As LongInt, _
    ByRef Context As UninitializedStorageContext, ByRef WorkLeft As LongInt)
    Dim As LongInt RootId = Context.TargetRoots(TargetId)
    Dim As LongInt PhaseRow = Context.RootPhases(RootId)
    If Context.RootObserved(RootId) = 0 OrElse Context.RootUnsafe(RootId) OrElse _
       PhaseRow < 1 OrElse PhaseRow > UBound(Context.Flow.FirstBlocks) OrElse _
       Context.Flow.UnsafePhases(PhaseRow) Then Exit Sub
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Context.Flow.Blocks) Then Exit Sub
    Dim As LongInt Slot = Context.Flow.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.Flow.Incoming(Slot) = 0: Context.Flow.Queued(Slot) = 0
        Slot = Context.Flow.NextBlocks(Slot)
    Loop
    Context.Flow.Incoming(EntrySlot) = DEFINITE_INIT_UNINITIALIZED
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Flow.Queue(0) = EntrySlot: Context.Flow.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Flow.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Flow.Queue) + 1)
        QueueCount -= 1: Context.Flow.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Flow.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = UninitializedStorageEvaluate(NodeId, TargetId, _
            Context.Flow.Incoming(Slot), Context, TrueStates, FalseStates, WorkLeft, 0)
        DefiniteInitializationFollowEdges Slot, State, TrueStates, FalseStates, _
            Context.Flow, WriteIndex, QueueCount, WorkLeft
    Loop
    If WorkLeft < 0 Then Exit Sub
    Slot = Context.Flow.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Flow.Incoming(Slot) Then
            Dim As LongInt NodeId = Schema27Number(Context.Flow.Blocks(Slot).NodeRow, 1)
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = UninitializedStorageEvaluate(NodeId, TargetId, _
                Context.Flow.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.Flow.NextBlocks(Slot)
    Loop
End Sub

Private Function UninitializedStorageCapabilities(ByVal RootId As LongInt, _
    ByVal PhaseRow As LongInt) As Integer
    If DefiniteInitializationCapabilities(PhaseRow) = 0 Then Return 0
    Dim As String ModuleText = LTrim(Str(Schema27Rows(PhaseRow).ModuleOrdinal))
    If Schema27Value(Schema27Find("CAP", ModuleText, _
       "assignment-storage-trees"), 3) <> "available" Then Return 0
    If ContractSymbols(RootId).ArrayRank > 0 AndAlso _
       Schema27Value(Schema27Find("CAP", ModuleText, _
       "array-storage-inputs"), 3) <> "available" Then Return 0
    Return -1
End Function

Sub RunUninitializedStorageChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL-INIT-001", "init") = 0 AndAlso _
        RuleIsEnabled("FBL312", "data-flow") = 0) OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    Dim As UninitializedStorageContext Context
    Dim As LongInt WorkLeft
    If DefiniteInitializationIndex(Context.Flow, RootPath, WorkLeft) = 0 Then Exit Sub
    If UninitializedStorageIndexRoots(Context, WorkLeft) = 0 OrElse _
       UninitializedStorageIndexAliases(Context, WorkLeft) = 0 OrElse _
       UninitializedStorageIndexNodeBindings(Context, WorkLeft) = 0 OrElse _
       UninitializedStorageValidateBindings(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: uninitialized-storage indexing budget exceeded for " + RootPath
        Exit Sub
    End If
    TraceLog "uninitialized-storage indexed " + _
        LTrim(Str(Context.TargetCount)) + " compiler storage targets"

    ' One discovery pass assigns compiler procedure phases before any target is
    ' analyzed. It also rejects roots whose storage identity is contradictory.
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.Flow.NodeBindings(NodeId) = 0 OrElse _
           UninitializedStorageStructuralBase(NodeId) Then Continue For
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If UninitializedStorageResolve(NodeId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) Then
            Context.RootObserved(RootId) = 1
            Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
            TraceLog "uninitialized-storage observed root " + _
                LTrim(Str(RootId)) + " at node " + LTrim(Str(NodeId)) + _
                " in phase row " + LTrim(Str(PhaseRow))
            If PhaseRow = 0 Then
                Context.RootUnsafe(RootId) = 1
            ElseIf Context.RootPhases(RootId) = 0 Then
                Context.RootPhases(RootId) = PhaseRow
            ElseIf Context.RootPhases(RootId) <> PhaseRow Then
                Context.RootUnsafe(RootId) = 1
            End If
        End If
    Next NodeId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: uninitialized-storage discovery budget exceeded for " + RootPath
        Exit Sub
    End If
    For RootId As LongInt = 1 To UBound(Context.RootKinds)
        If Context.RootObserved(RootId) AndAlso _
           UninitializedStorageCapabilities(RootId, Context.RootPhases(RootId)) = 0 Then _
            Context.RootUnsafe(RootId) = 1
        If Context.RootObserved(RootId) Then _
            TraceLog "uninitialized-storage root " + LTrim(Str(RootId)) + _
                " phase=" + LTrim(Str(Context.RootPhases(RootId))) + _
                " unsafe=" + LTrim(Str(Context.RootUnsafe(RootId)))
    Next RootId
    For TargetId As LongInt = 1 To Context.TargetCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        UninitializedStorageAnalyzeTarget TargetId, Context, WorkLeft
    Next TargetId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: uninitialized-storage value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    For BindingId As LongInt = 1 To UBound(Context.Flow.Findings)
        If Context.Flow.Findings(BindingId) Then _
            DefiniteInitializationReport RootPath, BindingId, Context.Flow
    Next BindingId
End Sub

#EndIf
' end of fb_linter_uninitialized_storage_rules.bi
