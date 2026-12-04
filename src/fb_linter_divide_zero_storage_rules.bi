' Project: fb-linter
' File: fb_linter_divide_zero_storage_rules.bi
' Purpose: Extend divide-by-zero analysis to compiler-proven storage places and calls.
' Responsibilities: Integer fields, fixed arrays, direct aliases and bounded call transfer.
' This file intentionally does NOT infer source names, dynamic-array elements,
' union members, arbitrary aliases or effects of unresolved callees.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - direct scalar flow, which remains in fb_linter_divide_zero_rules.bi.
#Ifndef FB_LINTER_DIVIDE_ZERO_STORAGE_RULES_BI
#Define FB_LINTER_DIVIDE_ZERO_STORAGE_RULES_BI

Const DIVIDE_STORAGE_RECORD As UByte = 1
Const DIVIDE_STORAGE_ARRAY As UByte = 2
Const DIVIDE_STORAGE_SCALAR As UByte = 3
Const DIVIDE_STORAGE_FORMAL As UByte = 4
Const DIVIDE_STORAGE_FIELD_NODE As LongInt = 19
Const DIVIDE_STORAGE_INDEX_NODE As LongInt = 18
Const DIVIDE_STORAGE_TARGET_LIMIT As LongInt = 4096
Const DIVIDE_STORAGE_ARRAY_ELEMENT_LIMIT As LongInt = 256

' The three bits distinguish proof from uncertainty. A finding is published
' only when every reaching alternative is the exact zero state.
Const DIVIDE_STORAGE_ZERO As UByte = 1
Const DIVIDE_STORAGE_NONZERO As UByte = 2
Const DIVIDE_STORAGE_OPAQUE As UByte = 4
Const DIVIDE_STORAGE_UNKNOWN As UByte = _
    DIVIDE_STORAGE_ZERO Or DIVIDE_STORAGE_NONZERO
Const DIVIDE_STORAGE_ANY As UByte = _
    DIVIDE_STORAGE_UNKNOWN Or DIVIDE_STORAGE_OPAQUE

Type DivideStorageUseContext
    Heads(Any) As LongInt
    NextSites(Any) As LongInt
    ExpressionRows(Any) As LongInt
    DivisorNodes(Any) As LongInt
    Pending(Any) As UByte
End Type

Type DivideStorageContext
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
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
    Uses As DivideStorageUseContext
End Type

Declare Function DivideStorageEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DivideStorageContext, ByRef TrueStates As UByte, _
    ByRef FalseStates As UByte, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UByte

' -------------------------------------------------------------------------
' Candidate storage layout
' -------------------------------------------------------------------------

Private Function DivideStorageRejectedAttributes() As LongInt
    Return FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
End Function

Private Function DivideStorageIntegerDataType(ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt) As Integer
    If (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then Return 0
    Dim As Integer TypeIndex = CInt(DataTypeId And 31)
    Select Case TypeIndex
    Case 1 To 3, 5, 6, 8 To 14
    Case Else: Return 0
    End Select
    Return (SubTypeId = 0 OrElse TypeIndex = 10)
End Function

Private Function DivideStorageIntegerType(ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt, ByVal ElementBytes As LongInt) As Integer
    Return (ElementBytes >= 1 AndAlso ElementBytes <= 8 AndAlso _
        DivideStorageIntegerDataType(DataTypeId, SubTypeId))
End Function

Private Function DivideStorageLocalRoot(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
            .ElementBytes > 0 AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
            (.Attributes And DivideStorageRejectedAttributes()) = 0)
    End With
End Function

Private Function DivideStorageScalarRoot(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse .ElementBytes < 1 OrElse _
           DivideStorageIntegerType(.DataTypeId, .SubTypeId, .ElementBytes) = 0 OrElse _
           (.Attributes And DivideStorageRejectedAttributes()) <> 0 Then Return 0
        Return ((.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) <> 0)
    End With
End Function

Private Function DivideStorageRecordHeader(ByVal TypeId As LongInt) As Integer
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

Private Function DivideStorageAppendTarget(ByRef Context As DivideStorageContext, _
    ByVal RootId As LongInt, ByVal OffsetBytes As LongInt, _
    ByVal LengthBytes As LongInt, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse RootId < 1 OrElse RootId > UBound(ContractSymbols) OrElse _
       OffsetBytes < 0 OrElse LengthBytes < 1 Then Return 0
    Context.TargetCount += 1
    If Context.TargetCount > DIVIDE_STORAGE_TARGET_LIMIT Then Return 0
    Context.TargetRoots(Context.TargetCount) = RootId
    Context.TargetOffsets(Context.TargetCount) = OffsetBytes
    Context.TargetBytes(Context.TargetCount) = LengthBytes
    If Context.RootFirstTargets(RootId) = 0 Then _
        Context.RootFirstTargets(RootId) = Context.TargetCount
    Context.RootTargetCounts(RootId) += 1
    Return -1
End Function

Private Function DivideStorageAppendRecordIntegers(ByRef Context As DivideStorageContext, _
    ByVal RootId As LongInt, ByVal TypeId As LongInt, _
    ByVal BaseOffset As LongInt, TypeStack() As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       DivideStorageRecordHeader(TypeId) = 0 OrElse TypeStack(TypeId) Then Return 0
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
        If DivideStorageIntegerType(ContractSymbols(FieldId).DataTypeId, _
           ContractSymbols(FieldId).SubTypeId, FieldBytes) Then
            If DivideStorageAppendTarget(Context, RootId, BaseOffset + FieldOffset, _
               FieldBytes, WorkLeft) = 0 Then TypeStack(TypeId) = 0: Return 0
        ElseIf (ContractSymbols(FieldId).DataTypeId And 31) = 20 AndAlso _
               ContractSymbols(FieldId).SubTypeId > 0 Then
            If DivideStorageAppendRecordIntegers(Context, RootId, _
               ContractSymbols(FieldId).SubTypeId, BaseOffset + FieldOffset, _
               TypeStack(), WorkLeft, Depth + 1) = 0 Then _
                TypeStack(TypeId) = 0: Return 0
        End If
    Next FieldOrdinal
    TypeStack(TypeId) = 0
    Return -1
End Function

Private Function DivideStorageEnsureScalarRoot(ByRef Context As DivideStorageContext, _
    ByVal RootId As LongInt, ByVal Reportable As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If RootId < 1 OrElse RootId > UBound(Context.RootKinds) Then Return 0
    If Context.RootKinds(RootId) <> 0 Then
        If Reportable Then Context.RootReportable(RootId) = 1
        Return -1
    End If
    If DivideStorageScalarRoot(RootId) = 0 Then Return 0
    Context.RootKinds(RootId) = DIVIDE_STORAGE_SCALAR
    Context.RootBytes(RootId) = ContractSymbols(RootId).ElementBytes
    Context.RootReportable(RootId) = IIf(Reportable, 1, 0)
    If DivideStorageAppendTarget(Context, RootId, 0, _
       Context.RootBytes(RootId), WorkLeft) = 0 Then _
        Context.RootKinds(RootId) = 0: Return 0
    Return -1
End Function

Private Function DivideStorageIndexAggregateRoots(ByRef Context As DivideStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.RootKinds(0 To UBound(ContractSymbols))
    ReDim Context.RootReportable(0 To UBound(ContractSymbols))
    ReDim Context.RootFirstTargets(0 To UBound(ContractSymbols))
    ReDim Context.RootTargetCounts(0 To UBound(ContractSymbols))
    ReDim Context.RootBytes(0 To UBound(ContractSymbols))
    ReDim Context.RootPhases(0 To UBound(ContractSymbols))
    ReDim Context.RootUnsafe(0 To UBound(ContractSymbols))
    ReDim Context.RootObserved(0 To UBound(ContractSymbols))
    ReDim Context.TargetRoots(0 To DIVIDE_STORAGE_TARGET_LIMIT)
    ReDim Context.TargetOffsets(0 To DIVIDE_STORAGE_TARGET_LIMIT)
    ReDim Context.TargetBytes(0 To DIVIDE_STORAGE_TARGET_LIMIT)
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If DivideStorageLocalRoot(SymbolId) = 0 Then Continue For
        With ContractSymbols(SymbolId)
            If .ArrayRank > 0 AndAlso .ArrayIsRuntime = 0 AndAlso _
               DivideStorageIntegerType(.DataTypeId, .SubTypeId, .ElementBytes) Then
                Dim As LongInt ElementCount = Schema27Number(Schema27Find("K", _
                    "symbol", LTrim(Str(SymbolId)), "array-elements"), 4)
                If ElementCount < 1 OrElse _
                   ElementCount > DIVIDE_STORAGE_ARRAY_ELEMENT_LIMIT OrElse _
                   ElementCount > 2147483647 \ .ElementBytes Then Continue For
                Context.RootKinds(SymbolId) = DIVIDE_STORAGE_ARRAY
                Context.RootReportable(SymbolId) = 1
                Context.RootBytes(SymbolId) = ElementCount * .ElementBytes
                For ElementIndex As LongInt = 0 To ElementCount - 1
                    If DivideStorageAppendTarget(Context, SymbolId, _
                       ElementIndex * .ElementBytes, .ElementBytes, WorkLeft) = 0 Then Return 0
                Next ElementIndex
            ElseIf .ArrayRank = 0 AndAlso (.DataTypeId And 31) = 20 AndAlso _
                   .SubTypeId > 0 AndAlso .SubTypeId <= UBound(ContractSymbols) AndAlso _
                   .ElementBytes = ContractSymbols(.SubTypeId).ElementBytes Then
                Dim As LongInt FirstTarget = Context.TargetCount + 1
                Dim As UByte TypeStack(0 To UBound(ContractSymbols))
                Context.RootKinds(SymbolId) = DIVIDE_STORAGE_RECORD
                Context.RootReportable(SymbolId) = 1
                Context.RootBytes(SymbolId) = .ElementBytes
                If DivideStorageAppendRecordIntegers(Context, SymbolId, .SubTypeId, _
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

Private Function DivideStorageResolve(ByVal NodeId As LongInt, _
    ByRef Context As DivideStorageContext, ByRef RootId As LongInt, _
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
            Case DIVIDE_STORAGE_FIELD_NODE
                If .RightId <> 0 OrElse .SymbolId < 1 OrElse _
                   .SymbolId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(.SymbolId).ClassId <> _
                       FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
                If LengthBytes = 0 Then LengthBytes = ContractSymbols(.SymbolId).ElementBytes
                NodeId = .LeftId
            Case DIVIDE_STORAGE_INDEX_NODE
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
                   Context.RootKinds(AliasId) = DIVIDE_STORAGE_FORMAL Then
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
                    If Context.RootKinds(RootId) = DIVIDE_STORAGE_ARRAY Then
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

Private Function DivideStorageBaseVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse _
           NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
                 DIVIDE_STORAGE_FIELD_NODE
                NodeId = .LeftId
            Case DIVIDE_STORAGE_INDEX_NODE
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

Private Function DivideStorageIndexAliases(ByRef Context As DivideStorageContext, _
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
            Dim As LongInt BaseId = DivideStorageBaseVariable(StorageNode, WorkLeft)
            If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                DivideStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
            Dim As LongInt RootId, OffsetBytes, LengthBytes
            Dim As Integer ExactPlace
            If DivideStorageResolve(StorageNode, Context, RootId, OffsetBytes, _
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

Private Function DivideStorageTargetApplies(ByRef Context As DivideStorageContext, _
    ByVal TargetId As LongInt, ByVal RootId As LongInt, _
    ByVal OffsetBytes As LongInt, ByVal LengthBytes As LongInt, _
    ByVal ExactPlace As Integer) As Integer
    If TargetId < 1 OrElse TargetId > Context.TargetCount OrElse _
       RootId <> Context.TargetRoots(TargetId) Then Return 0
    If ExactPlace = 0 Then Return (Context.RootKinds(RootId) = DIVIDE_STORAGE_ARRAY)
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

Private Function DivideStorageRequireModuleCapability(ByRef RootPath As String, _
    ByVal FeatureText As String, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ModuleRow = Schema27First("M"), ModuleCount
    Do While ModuleRow > 0
        WorkLeft -= 1: ModuleCount += 1
        If WorkLeft < 0 OrElse ModuleCount > SCHEMA27_ROW_LIMIT Then
            WorkLeft = -1
            RecordAnalysisFailure "fb-linter: divide-zero storage capability scan budget exceeded for " + RootPath
            Return 0
        End If
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ModuleOrdinal < 1 OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               FeatureText), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: divide-zero storage " + FeatureText + _
                " evidence is unavailable for " + RootPath
            Return 0
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If ModuleCount = 0 Then
        RecordAnalysisFailure "fb-linter: divide-zero storage module evidence is unavailable for " + RootPath
        Return 0
    End If
    Return -1
End Function

Private Function DivideStorageFormalForVariable(ByVal ProcedureId As LongInt, _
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

Private Function DivideStorageResultExpression(ByVal ExpressionId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As UByte, _
    ByRef ParameterId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    State = 0: ParameterId = 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(ExpressionId, Fact) = 0 Then Return 0
    ' Function-result inputs may point at the assignment-converted expression.
    ' Follow the compiler-linked predecessor only for an IIF of the same type;
    ' general predecessor provenance is not value equality.
    Dim As SemanticExpressionFact Previous
    Dim As LongInt PredecessorDepth
    Do While SemanticExpressionPredecessor(Fact, Previous)
        WorkLeft -= 1: PredecessorDepth += 1
        If WorkLeft < 0 OrElse PredecessorDepth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        If SemanticExpressionSameType(Fact, Previous) = 0 OrElse _
           Previous.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_IIF Then Exit Do
        Fact = Previous
        ExpressionId = Fact.Identity
    Loop
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(Fact.RowIndex, Magnitude, NegativeValue) Then
        State = IIf(Magnitude = 0, DIVIDE_STORAGE_ZERO, DIVIDE_STORAGE_NONZERO)
        Return -1
    End If
    Select Case Fact.ClassId
    Case FBLINT_SEMANTIC_NODE_CLASS_VAR
        ParameterId = DivideStorageFormalForVariable(ProcedureId, _
            Fact.SymbolId, 0, WorkLeft)
        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
           DivideStorageIntegerType(ContractSymbols(ParameterId).DataTypeId, _
               ContractSymbols(ParameterId).SubTypeId, _
               ContractSymbols(ParameterId).ElementBytes) = 0 Then _
            ParameterId = 0: Return 0
        Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_CONV
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Fact, Operation) = 0 OrElse _
           Operation.OriginalLeft.Identity < 1 Then Return 0
        Dim As UByte OriginalState
        If DivideStorageResultExpression(Operation.OriginalLeft.Identity, _
           ProcedureId, OriginalState, ParameterId, WorkLeft, Depth + 1) = 0 Then Return 0
        ' Zero survives every integer conversion. A nonzero source may narrow
        ' to zero, so it is not a stable summary unless FBC folded the result.
        If ParameterId > 0 OrElse OriginalState = DIVIDE_STORAGE_ZERO Then
            State = OriginalState
            Return -1
        End If
        Return 0
    Case FBLINT_SEMANTIC_NODE_CLASS_IIF
        Dim As String IdentityText = LTrim(Str(ExpressionId))
        Dim As LongInt ConditionId, TrueId, FalseId
        If ExpressionReceiptIIfArguments(IdentityText, Fact.RowIndex, ConditionId, _
           TrueId, FalseId) = 0 Then Return 0
        Dim As UByte TrueState, FalseState
        Dim As LongInt TrueParameter, FalseParameter
        If DivideStorageResultExpression(TrueId, ProcedureId, TrueState, _
           TrueParameter, WorkLeft, Depth + 1) = 0 OrElse _
           DivideStorageResultExpression(FalseId, ProcedureId, FalseState, _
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

Private Function DivideStorageIndexResults(ByRef Context As DivideStorageContext, _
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
               DivideStorageIntegerDataType( _
                   ContractSymbols(.ProcedureId).DataTypeId, _
                   ContractSymbols(.ProcedureId).SubTypeId) = 0 Then Continue For
            Dim As UByte State
            Dim As LongInt ParameterId
            If .ExpressionId < 1 OrElse _
               DivideStorageResultExpression(.ExpressionId, .ProcedureId, State, _
               ParameterId, WorkLeft) = 0 Then
                Context.ResultKnown(.ProcedureId) = 2
                Context.ResultStates(.ProcedureId) = DIVIDE_STORAGE_UNKNOWN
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
                        Context.ResultStates(.ProcedureId) = DIVIDE_STORAGE_UNKNOWN
                        Context.ResultParameters(.ProcedureId) = 0
                    End If
                Else
                    Context.ResultStates(.ProcedureId) Or= State
                End If
            End If
            If TraceEnabled() Then TraceLog "divide-zero storage result procedure=" + _
                LTrim(Str(.ProcedureId)) + " state=" + _
                LTrim(Str(Context.ResultStates(.ProcedureId))) + " formal=" + _
                LTrim(Str(Context.ResultParameters(.ProcedureId))) + " known=" + _
                LTrim(Str(Context.ResultKnown(.ProcedureId)))
        End With
    Next StatementRow
    Return (WorkLeft >= 0)
End Function

Private Function DivideStorageIndexFormalRoots(ByRef Context As DivideStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.FormalEffects(0 To UBound(ContractSymbols))
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractParameters(ParameterIndex)
            If .ModeText <> "byref" OrElse .SymbolId < 1 OrElse _
               .SymbolId > UBound(ContractSymbols) OrElse .VariableId < 1 OrElse _
               .VariableId > UBound(ContractSymbols) OrElse _
               DivideStorageIntegerType(ContractSymbols(.SymbolId).DataTypeId, _
                   ContractSymbols(.SymbolId).SubTypeId, _
                   ContractSymbols(.SymbolId).ElementBytes) = 0 OrElse _
               Context.RootKinds(.VariableId) <> 0 Then Continue For
            Context.RootKinds(.VariableId) = DIVIDE_STORAGE_FORMAL
            Context.RootBytes(.VariableId) = ContractSymbols(.VariableId).ElementBytes
            If Context.RootBytes(.VariableId) < 1 OrElse _
               DivideStorageAppendTarget(Context, .VariableId, 0, _
               Context.RootBytes(.VariableId), WorkLeft) = 0 Then Return 0
        End With
    Next ParameterIndex
    Return (WorkLeft >= 0)
End Function

Private Function DivideStorageCallTarget(ByVal CallId As LongInt) As LongInt
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    If ContractNodes(CallId).CallKind = "direct" Then _
        Return ContractNodes(CallId).SymbolId
    Return 0
End Function

Private Function DivideStorageIndexCallRoots(ByRef Context As DivideStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
                If ValueId > 0 AndAlso _
                   ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                    Dim As LongInt ProcedureId = DivideStorageCallTarget(ValueId)
                    If ProcedureId > 0 AndAlso ProcedureId <= UBound(Context.ResultKnown) AndAlso _
                       Context.ResultKnown(ProcedureId) = 1 Then
                        Dim As LongInt BaseId = DivideStorageBaseVariable(.LeftId, WorkLeft)
                        If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                            DivideStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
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
                        Dim As LongInt BaseId = DivideStorageBaseVariable( _
                            ContractNodes(ArgumentId).LeftId, WorkLeft)
                        If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                            DivideStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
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
' Integer divisor sites
' -------------------------------------------------------------------------

Private Function DivideStorageIndexUses(ByRef Context As DivideStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.Uses.Heads(0 To UBound(ContractNodes))
    ReDim Context.Uses.NextSites(0 To Schema27RowCount)
    ReDim Context.Uses.ExpressionRows(0 To Schema27RowCount)
    ReDim Context.Uses.DivisorNodes(0 To Schema27RowCount)
    ReDim Context.Uses.Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("E")
    Dim As LongInt ExpressionRows(0 To Schema27RowCount)
    Do While RowIndex > 0
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId > 0 AndAlso ExpressionId <= Schema27RowCount AndAlso _
           Schema27Value(RowIndex, 11) = "builtin" AndAlso _
           (Schema27Value(RowIndex, 10) = "integer-divide" OrElse _
            Schema27Value(RowIndex, 10) = "modulo") Then _
            ExpressionRows(ExpressionId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
               ExpressionId > 0 AndAlso ExpressionId <= Schema27RowCount AndAlso _
               ExpressionRows(ExpressionId) > 0 Then
                With ContractNodes(NodeId)
                    If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
                       (.OperatorText = "integer-divide" OrElse _
                        .OperatorText = "modulo") Then
                        Context.Uses.NextSites(RowIndex) = Context.Uses.Heads(NodeId)
                        Context.Uses.Heads(NodeId) = RowIndex
                        Context.Uses.ExpressionRows(RowIndex) = ExpressionRows(ExpressionId)
                        Context.Uses.DivisorNodes(RowIndex) = .RightId
                    End If
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Integer values, calls and ordered node effects
' -------------------------------------------------------------------------

Private Function DivideStorageCallState(ByVal CallId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DivideStorageContext, ByRef WorkLeft As LongInt) As UByte
    Dim As LongInt ProcedureId = DivideStorageCallTarget(CallId)
    If ProcedureId < 1 OrElse ProcedureId > UBound(Context.ResultKnown) OrElse _
       Context.ResultKnown(ProcedureId) <> 1 Then Return DIVIDE_STORAGE_OPAQUE
    If Context.ResultParameters(ProcedureId) > 0 Then
        Dim As LongInt ActualId = ContractCallArgument(CallId, _
            Context.ResultParameters(ProcedureId), WorkLeft)
        If ActualId < 1 Then Return DIVIDE_STORAGE_OPAQUE
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If DivideStorageResolve(ActualId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) AndAlso _
           DivideStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) Then Return Incoming
        Dim As LongInt ValueId = MemorySemanticUnwrap(ActualId, WorkLeft)
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(ValueId, Magnitude, NegativeValue) Then _
            Return IIf(Magnitude = 0, DIVIDE_STORAGE_ZERO, DIVIDE_STORAGE_NONZERO)
        Return DIVIDE_STORAGE_OPAQUE
    End If
    Return Context.ResultStates(ProcedureId)
End Function

Private Function DivideStorageValueState(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DivideStorageContext, ByRef WorkLeft As LongInt) As UByte
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return DIVIDE_STORAGE_OPAQUE
    Dim As LongInt RootId, OffsetBytes, LengthBytes
    Dim As Integer ExactPlace
    If DivideStorageResolve(NodeId, Context, RootId, OffsetBytes, LengthBytes, _
       ExactPlace, WorkLeft) AndAlso DivideStorageTargetApplies(Context, TargetId, _
       RootId, OffsetBytes, LengthBytes, ExactPlace) Then Return Incoming
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then _
        Return IIf(Magnitude = 0, DIVIDE_STORAGE_ZERO, DIVIDE_STORAGE_NONZERO)
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Return DivideStorageCallState(NodeId, TargetId, Incoming, Context, WorkLeft)
    End With
    Return DIVIDE_STORAGE_OPAQUE
End Function

Private Function DivideStorageWriteState(ByVal Incoming As UByte, _
    ByVal Written As UByte, ByVal ExactPlace As Integer) As UByte
    If ExactPlace Then Return Written
    Return Incoming Or Written
End Function

Private Function DivideStorageGuard(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByRef Context As DivideStorageContext, _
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
        If DivideStorageResolve(StorageId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) = 0 OrElse ExactPlace = 0 OrElse _
           DivideStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) = 0 Then Return 0
        If TraceEnabled() Then TraceLog "divide-zero storage guard node=" + _
            LTrim(Str(NodeId)) + " target=" + LTrim(Str(TargetId)) + _
            " operator=" + .OperatorText
        Return IIf(.OperatorText = "equal", 1, -1)
    End With
End Function

Private Function DivideStorageApplyCall(ByVal CallId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DivideStorageContext, ByRef WorkLeft As LongInt) As UByte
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
        If DivideStorageResolve(ActualId, Context, RootId, OffsetBytes, LengthBytes, _
           ExactPlace, WorkLeft) AndAlso DivideStorageTargetApplies(Context, TargetId, _
           RootId, OffsetBytes, LengthBytes, ExactPlace) Then
            Dim As LongInt FormalId = ContractNodes(ArgumentId).SymbolId
            Dim As UByte EffectState
            If FormalId > 0 AndAlso FormalId <= UBound(Context.FormalEffects) Then _
                EffectState = Context.FormalEffects(FormalId)
            If EffectState Then
                State = DivideStorageWriteState(State, EffectState, ExactPlace)
            ElseIf MemorySemanticByValue(ArgumentId, CallId, WorkLeft) = 0 Then
                State = DivideStorageWriteState(State, DIVIDE_STORAGE_OPAQUE, ExactPlace)
            End If
        End If
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return State
End Function

Private Function DivideStorageApplyMemory(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DivideStorageContext, ByRef WorkLeft As LongInt) As UByte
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
    If DivideStorageResolve(ContractNodes(DestinationId).LeftId, Context, RootId, _
       OffsetBytes, LengthBytes, ExactPlace, WorkLeft) = 0 OrElse _
       DivideStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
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
    Return DivideStorageWriteState(Incoming, _
        IIf(ZeroFill, DIVIDE_STORAGE_ZERO, DIVIDE_STORAGE_OPAQUE), ExactPlace)
End Function

Private Sub DivideStorageObserveUse(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal State As UByte, _
    ByVal Publish As Integer, ByRef Context As DivideStorageContext, _
    ByRef WorkLeft As LongInt)
    If Publish = 0 Then Exit Sub
    Dim As LongInt SiteRow = Context.Uses.Heads(NodeId)
    Do While SiteRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt DivisorNode = Context.Uses.DivisorNodes(SiteRow)
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If DivideStorageResolve(DivisorNode, Context, _
           RootId, OffsetBytes, LengthBytes, ExactPlace, WorkLeft) AndAlso _
           DivideStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) Then
            Dim As LongInt ExpressionRow = Context.Uses.ExpressionRows(SiteRow)
            Context.Uses.Pending(ExpressionRow) Or= State
            If TraceEnabled() Then TraceLog "divide-zero storage use node=" + _
                LTrim(Str(NodeId)) + " target=" + LTrim(Str(TargetId)) + _
                " state=" + LTrim(Str(State)) + " row=" + _
                LTrim(Str(ExpressionRow))
        Else
            Dim As LongInt ValueNode = MemorySemanticUnwrap(DivisorNode, WorkLeft)
            If ValueNode > 0 AndAlso ValueNode <= UBound(ContractNodes) AndAlso _
               ContractNodes(ValueNode).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As UByte CallState = DivideStorageCallState( _
                    ValueNode, TargetId, State, Context, WorkLeft)
                If CallState <> DIVIDE_STORAGE_OPAQUE Then _
                    Context.Uses.Pending(Context.Uses.ExpressionRows(SiteRow)) Or= CallState
            End If
        End If
        SiteRow = Context.Uses.NextSites(SiteRow)
    Loop
End Sub

Private Function DivideStorageApplyNode(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DivideStorageContext, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt) As UByte
    Dim As UByte State = Incoming
    DivideStorageObserveUse NodeId, TargetId, State, Publish, Context, WorkLeft
    If WorkLeft < 0 Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt RootId, OffsetBytes, LengthBytes
            Dim As Integer ExactPlace
            If DivideStorageResolve(.LeftId, Context, RootId, OffsetBytes, _
               LengthBytes, ExactPlace, WorkLeft) AndAlso _
               DivideStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
               LengthBytes, ExactPlace) Then
                State = DivideStorageWriteState(State, _
                    DivideStorageValueState(.RightId, TargetId, State, Context, _
                    WorkLeft), ExactPlace)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            State = DivideStorageApplyCall(NodeId, TargetId, State, Context, WorkLeft)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM OrElse _
               MemoryRawOperation(NodeId) > 0 Then
            State = DivideStorageApplyMemory(NodeId, TargetId, State, Context, WorkLeft)
        End If
    End With
    Return State
End Function

Private Function DivideStorageEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As DivideStorageContext, ByRef TrueStates As UByte, _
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
        State = DivideStorageEvaluate(ConditionId, TargetId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
               ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = DivideStorageEvaluate(TrueId, TargetId, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UByte FalseOutput = DivideStorageEvaluate(FalseId, TargetId, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = DivideStorageEvaluate(ChildId, TargetId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then _
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then _
            RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = DivideStorageApplyNode(NodeId, TargetId, State, Context, Publish, WorkLeft)
    TrueStates = State: FalseStates = State
    Dim As Integer Guard = DivideStorageGuard(NodeId, TargetId, Context, WorkLeft)
    If Guard <> 0 Then
        ' An exact integer comparison establishes the value on each arm even
        ' when the earlier producer was opaque. Preserve only feasible arms
        ' for already-proved states; opacity itself does not survive the test.
        Dim As UByte ZeroStates = IIf( _
            State And (DIVIDE_STORAGE_ZERO Or DIVIDE_STORAGE_OPAQUE), _
            DIVIDE_STORAGE_ZERO, 0)
        Dim As UByte NonZeroStates = IIf( _
            State And (DIVIDE_STORAGE_NONZERO Or DIVIDE_STORAGE_OPAQUE), _
            DIVIDE_STORAGE_NONZERO, 0)
        TrueStates = IIf(Guard = 1, ZeroStates, NonZeroStates)
        FalseStates = IIf(Guard = 1, NonZeroStates, ZeroStates)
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
        If DivideStorageResolve(ContractNodes(NodeId).LeftId, Context, RootId, _
           OffsetBytes, LengthBytes, ExactPlace, WorkLeft) = 0 OrElse _
           DivideStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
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

Private Function DivideStorageIndexFlow(ByRef Context As DivideStorageContext, _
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
        RecordAnalysisFailure "fb-linter: divide-zero storage reachability is incomplete for " + RootPath
        Return 0
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.Tails(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)
    ReDim Context.Incoming(0 To Context.BlockCount)
    ReDim Context.Queued(0 To Context.BlockCount)
    ReDim Context.Queue(0 To Context.BlockCount)
    PointerFlowIndexExecution Context.Blocks(), Context.BlockCount, _
        Context.Heads(), Context.Tails(), Context.NextEdges(), _
        Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    Return (WorkLeft >= 0)
End Function

Private Function DivideStorageDiscoverPhases(ByRef Context As DivideStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt StorageId = NodeId
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
            StorageId = ContractNodes(NodeId).LeftId
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If DivideStorageResolve(StorageId, Context, RootId, OffsetBytes, _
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

Private Function DivideStorageRootCapabilities(ByRef Context As DivideStorageContext, _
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
            RecordAnalysisFailure "fb-linter: divide-zero storage assignment trees are unavailable for " + RootPath
            Return 0
        End If
        If Context.RootKinds(RootId) = DIVIDE_STORAGE_ARRAY AndAlso _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "array-storage-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: divide-zero storage array inputs are unavailable for " + RootPath
            Return 0
        End If
    Next RootId
    Return -1
End Function

Private Sub DivideStorageQueueState(ByVal TargetSlot As LongInt, _
    ByVal EdgeState As UByte, ByRef Context As DivideStorageContext, _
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

Private Function DivideStorageAnalyzeTarget(ByVal TargetId As LongInt, _
    ByRef Context As DivideStorageContext, ByVal Publish As Integer, _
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
    Context.Incoming(EntrySlot) = DIVIDE_STORAGE_UNKNOWN
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = DivideStorageEvaluate(NodeId, TargetId, _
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
                DivideStorageQueueState TargetSlot, EdgeState, Context, _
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
            Dim As UByte State = DivideStorageEvaluate(NodeId, TargetId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    Return (WorkLeft >= 0)
End Function

Private Function DivideStorageBuildFormalEffects(ByRef Context As DivideStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractParameters(ParameterIndex)
            If .ModeText <> "byref" OrElse .SymbolId < 1 OrElse _
               .SymbolId > UBound(Context.FormalEffects) OrElse .VariableId < 1 OrElse _
               .VariableId > UBound(Context.RootKinds) OrElse _
               Context.RootKinds(.VariableId) <> DIVIDE_STORAGE_FORMAL OrElse _
               Context.RootTargetCounts(.VariableId) <> 1 Then Continue For
            Dim As UByte ExitStates
            If DivideStorageAnalyzeTarget(Context.RootFirstTargets(.VariableId), _
               Context, 0, ExitStates, WorkLeft) = 0 Then Return 0
            If TraceEnabled() Then TraceLog "divide-zero storage formal=" + _
                LTrim(Str(.SymbolId)) + " variable=" + LTrim(Str(.VariableId)) + _
                " exits=" + LTrim(Str(ExitStates))
            Select Case ExitStates
            Case DIVIDE_STORAGE_ZERO, DIVIDE_STORAGE_NONZERO
                Context.FormalEffects(.SymbolId) = ExitStates
            End Select
        End With
    Next ParameterIndex
    Return (WorkLeft >= 0)
End Function

Private Function DivideStorageObserveIndependentCalls( _
    ByRef Context As DivideStorageContext, ByRef WorkLeft As LongInt) As Integer
    ' Constant result summaries do not depend on a tracked storage target.
    ' Evaluate them once so a file containing only a direct call divisor is
    ' still covered. Parameter summaries backed by storage remain target-led.
    For NodeId As LongInt = 1 To UBound(Context.Uses.Heads)
        Dim As LongInt SiteRow = Context.Uses.Heads(NodeId)
        Do While SiteRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Dim As LongInt DivisorNode = MemorySemanticUnwrap( _
                Context.Uses.DivisorNodes(SiteRow), WorkLeft)
            If DivisorNode > 0 AndAlso DivisorNode <= UBound(ContractNodes) AndAlso _
               ContractNodes(DivisorNode).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As UByte State = DivideStorageCallState(DivisorNode, 0, _
                    DIVIDE_STORAGE_UNKNOWN, Context, WorkLeft)
                If State <> DIVIDE_STORAGE_OPAQUE Then _
                    Context.Uses.Pending(Context.Uses.ExpressionRows(SiteRow)) Or= State
            End If
            SiteRow = Context.Uses.NextSites(SiteRow)
        Loop
    Next NodeId
    Return (WorkLeft >= 0)
End Function

Private Sub DivideStoragePublish(ByRef RootPath As String, _
    ByRef Context As DivideStorageContext)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        If Context.Uses.Pending(RowIndex) = DIVIDE_STORAGE_ZERO Then _
            NumericSemanticReport RootPath, RowIndex, -1, "FBL-NUM-046", _
                "compiler control flow proves that this built-in integer divisor is zero.", "num"
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub RunDivideStorageChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-NUM-046", "num") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    Dim As DivideStorageContext Context
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    If DivideStorageRequireModuleCapability(RootPath, _
           "procedure-linkage", WorkLeft) = 0 OrElse _
       DivideStorageRequireModuleCapability(RootPath, _
           "source-call-bindings", WorkLeft) = 0 OrElse _
       DivideStorageRequireModuleCapability(RootPath, _
           "selected-call-argument-inputs", WorkLeft) = 0 OrElse _
       DivideStorageRequireModuleCapability(RootPath, _
           "function-result-inputs", WorkLeft) = 0 Then
        Exit Sub
    End If
    If DivideStorageIndexAggregateRoots(Context, WorkLeft) = 0 OrElse _
       DivideStorageIndexResults(Context, WorkLeft) = 0 OrElse _
       DivideStorageIndexFormalRoots(Context, WorkLeft) = 0 OrElse _
       DivideStorageIndexAliases(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: divide-zero storage indexing budget exceeded for " + RootPath
        Exit Sub
    End If
    If DivideStorageIndexFlow(Context, RootPath, WorkLeft) = 0 OrElse _
       DivideStorageDiscoverPhases(Context, WorkLeft) = 0 OrElse _
       DivideStorageBuildFormalEffects(Context, WorkLeft) = 0 OrElse _
       DivideStorageIndexCallRoots(Context, WorkLeft) = 0 OrElse _
       DivideStorageDiscoverPhases(Context, WorkLeft) = 0 Then
        If WorkLeft < 0 Then _
            RecordAnalysisFailure "fb-linter: divide-zero storage preparation budget exceeded for " + RootPath
        Exit Sub
    End If
    If DivideStorageIndexUses(Context, WorkLeft) = 0 OrElse _
       DivideStorageRootCapabilities(Context, RootPath) = 0 Then
        If WorkLeft < 0 Then _
            RecordAnalysisFailure "fb-linter: divide-zero storage use indexing budget exceeded for " + RootPath
        Exit Sub
    End If
    For TargetId As LongInt = 1 To Context.TargetCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt RootId = Context.TargetRoots(TargetId)
        If Context.RootReportable(RootId) = 0 OrElse _
           Context.RootKinds(RootId) = DIVIDE_STORAGE_FORMAL Then Continue For
        Dim As UByte ExitStates
        If DivideStorageAnalyzeTarget(TargetId, Context, -1, _
           ExitStates, WorkLeft) = 0 Then Exit For
    Next TargetId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: divide-zero storage value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    If DivideStorageObserveIndependentCalls(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: divide-zero direct-call budget exceeded for " + RootPath
        Exit Sub
    End If
    DivideStoragePublish RootPath, Context
End Sub

#EndIf
' end of fb_linter_divide_zero_storage_rules.bi
