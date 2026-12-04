' Project: fb-linter
' File: fb_linter_taint_storage_rules.bi
' Purpose: Extend taint analysis to compiler-proven storage places and calls.
' Responsibilities: Scalar fields, fixed arrays, direct aliases and bounded call transfer.
' This file intentionally does NOT infer source names, dynamic-array elements,
' union members, arbitrary aliases or effects of unresolved callees.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - direct scalar flow, which remains in fb_linter_taint_rules.bi.
#Ifndef FB_LINTER_TAINT_STORAGE_RULES_BI
#Define FB_LINTER_TAINT_STORAGE_RULES_BI

Const TAINT_STORAGE_RECORD As UInteger = 1
Const TAINT_STORAGE_ARRAY As UInteger = 2
Const TAINT_STORAGE_SCALAR As UInteger = 3
Const TAINT_STORAGE_FORMAL As UInteger = 4
Const TAINT_STORAGE_FIELD_NODE As LongInt = 19
Const TAINT_STORAGE_INDEX_NODE As LongInt = 18
Const TAINT_STORAGE_TARGET_LIMIT As LongInt = 4096
Const TAINT_STORAGE_ARRAY_ELEMENT_LIMIT As LongInt = 256

' Trust, zero and range propositions share one state word. Keeping the domains
' independent matches the scalar engine: validation can prove a bound or a
' nonzero divisor without pretending that it sanitizes the value's origin.
Const TAINT_STORAGE_TAINTED As UInteger = &h0001
Const TAINT_STORAGE_CLEAN As UInteger = &h0002
Const TAINT_STORAGE_OPAQUE As UInteger = &h0004
Const TAINT_STORAGE_ZERO As UInteger = &h0008
Const TAINT_STORAGE_NONZERO As UInteger = &h0010
Const TAINT_STORAGE_NEGATIVE As UInteger = &h0020
Const TAINT_STORAGE_SMALL As UInteger = &h0040
Const TAINT_STORAGE_BOUNDED As UInteger = &h0080
Const TAINT_STORAGE_LARGE As UInteger = &h0100
Const TAINT_STORAGE_TRUST_MASK As UInteger = _
    TAINT_STORAGE_TAINTED Or TAINT_STORAGE_CLEAN Or TAINT_STORAGE_OPAQUE
Const TAINT_STORAGE_ZERO_MASK As UInteger = _
    TAINT_STORAGE_ZERO Or TAINT_STORAGE_NONZERO
Const TAINT_STORAGE_RANGE_MASK As UInteger = TAINT_STORAGE_NEGATIVE Or _
    TAINT_STORAGE_SMALL Or TAINT_STORAGE_BOUNDED Or TAINT_STORAGE_LARGE
Const TAINT_STORAGE_UNKNOWN As UInteger = TAINT_STORAGE_CLEAN Or _
    TAINT_STORAGE_ZERO_MASK Or TAINT_STORAGE_RANGE_MASK
Const TAINT_STORAGE_TAINT_UNKNOWN As UInteger = TAINT_STORAGE_TAINTED Or _
    TAINT_STORAGE_ZERO_MASK Or TAINT_STORAGE_RANGE_MASK
Const TAINT_STORAGE_ANY As UInteger = TAINT_STORAGE_TAINTED Or _
    TAINT_STORAGE_CLEAN Or TAINT_STORAGE_OPAQUE Or _
    TAINT_STORAGE_ZERO_MASK Or TAINT_STORAGE_RANGE_MASK

Type TaintStorageUseContext
    Heads(Any) As LongInt
    NextSites(Any) As LongInt
    ExpressionRows(Any) As LongInt
    DivisorNodes(Any) As LongInt
    GenericPending(Any) As UInteger
    AllocationPending(Any) As UInteger
    DivisionPending(Any) As UInteger
End Type

Type TaintStorageContext
    Blocks(Any) As CompilerControlBlock
    BlockCount As LongInt
    Heads(Any) As LongInt
    Tails(Any) As LongInt
    NextEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    UnknownPhases(Any) As UByte
    UnsafePhases(Any) As UByte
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
    ResultStates(Any) As UInteger
    ResultParameters(Any) As LongInt
    ResultKnown(Any) As UByte
    FormalEffects(Any) As UInteger
    Incoming(Any) As UInteger
    Queued(Any) As UByte
    Queue(Any) As LongInt
    Uses As TaintStorageUseContext
    Classifier As TaintContext
End Type

Declare Function TaintStorageEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UInteger, _
    ByRef Context As TaintStorageContext, ByRef TrueStates As UInteger, _
    ByRef FalseStates As UInteger, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As UInteger

Declare Function TaintStorageValueState(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UInteger, _
    ByRef Context As TaintStorageContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As UInteger

' -------------------------------------------------------------------------
' Candidate storage layout
' -------------------------------------------------------------------------

Private Function TaintStorageRejectedAttributes() As LongInt
    Return FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
End Function

Private Function TaintStorageScalarDataType(ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt) As Integer
    If (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then Return -1
    Dim As Integer TypeIndex = CInt(DataTypeId And 31)
    Select Case TypeIndex
    Case 1 To 3, 5, 6, 8 To 14, 17, 18, 26
    Case Else: Return 0
    End Select
    Return (SubTypeId = 0 OrElse TypeIndex = 10)
End Function

Private Function TaintStorageScalarType(ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt, ByVal ElementBytes As LongInt) As Integer
    Return (ElementBytes >= 1 AndAlso ElementBytes <= 4096 AndAlso _
        TaintStorageScalarDataType(DataTypeId, SubTypeId))
End Function

Private Function TaintStorageLocalRoot(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
            .ElementBytes > 0 AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
            (.Attributes And TaintStorageRejectedAttributes()) = 0)
    End With
End Function

Private Function TaintStorageScalarRoot(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse .ElementBytes < 1 OrElse _
           TaintStorageScalarType(.DataTypeId, .SubTypeId, .ElementBytes) = 0 OrElse _
           (.Attributes And TaintStorageRejectedAttributes()) <> 0 Then Return 0
        Return ((.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) <> 0)
    End With
End Function

Private Function TaintStorageRecordHeader(ByVal TypeId As LongInt) As Integer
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

Private Function TaintStorageAppendTarget(ByRef Context As TaintStorageContext, _
    ByVal RootId As LongInt, ByVal OffsetBytes As LongInt, _
    ByVal LengthBytes As LongInt, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse RootId < 1 OrElse RootId > UBound(ContractSymbols) OrElse _
       OffsetBytes < 0 OrElse LengthBytes < 1 Then Return 0
    Context.TargetCount += 1
    If Context.TargetCount > TAINT_STORAGE_TARGET_LIMIT Then Return 0
    Context.TargetRoots(Context.TargetCount) = RootId
    Context.TargetOffsets(Context.TargetCount) = OffsetBytes
    Context.TargetBytes(Context.TargetCount) = LengthBytes
    If Context.RootFirstTargets(RootId) = 0 Then _
        Context.RootFirstTargets(RootId) = Context.TargetCount
    Context.RootTargetCounts(RootId) += 1
    Return -1
End Function

Private Function TaintStorageAppendRecordScalars(ByRef Context As TaintStorageContext, _
    ByVal RootId As LongInt, ByVal TypeId As LongInt, _
    ByVal BaseOffset As LongInt, TypeStack() As UInteger, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       TaintStorageRecordHeader(TypeId) = 0 OrElse TypeStack(TypeId) Then Return 0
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
        If TaintStorageScalarType(ContractSymbols(FieldId).DataTypeId, _
           ContractSymbols(FieldId).SubTypeId, FieldBytes) Then
            If TaintStorageAppendTarget(Context, RootId, BaseOffset + FieldOffset, _
               FieldBytes, WorkLeft) = 0 Then TypeStack(TypeId) = 0: Return 0
        ElseIf (ContractSymbols(FieldId).DataTypeId And 31) = 20 AndAlso _
               ContractSymbols(FieldId).SubTypeId > 0 Then
            If TaintStorageAppendRecordScalars(Context, RootId, _
               ContractSymbols(FieldId).SubTypeId, BaseOffset + FieldOffset, _
               TypeStack(), WorkLeft, Depth + 1) = 0 Then _
                TypeStack(TypeId) = 0: Return 0
        End If
    Next FieldOrdinal
    TypeStack(TypeId) = 0
    Return -1
End Function

Private Function TaintStorageEnsureScalarRoot(ByRef Context As TaintStorageContext, _
    ByVal RootId As LongInt, ByVal Reportable As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If RootId < 1 OrElse RootId > UBound(Context.RootKinds) Then Return 0
    If Context.RootKinds(RootId) <> 0 Then
        If Reportable Then Context.RootReportable(RootId) = 1
        Return -1
    End If
    If TaintStorageScalarRoot(RootId) = 0 Then Return 0
    Context.RootKinds(RootId) = TAINT_STORAGE_SCALAR
    Context.RootBytes(RootId) = ContractSymbols(RootId).ElementBytes
    Context.RootReportable(RootId) = IIf(Reportable, 1, 0)
    If TaintStorageAppendTarget(Context, RootId, 0, _
       Context.RootBytes(RootId), WorkLeft) = 0 Then _
        Context.RootKinds(RootId) = 0: Return 0
    Return -1
End Function

Private Function TaintStorageIndexAggregateRoots(ByRef Context As TaintStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.RootKinds(0 To UBound(ContractSymbols))
    ReDim Context.RootReportable(0 To UBound(ContractSymbols))
    ReDim Context.RootFirstTargets(0 To UBound(ContractSymbols))
    ReDim Context.RootTargetCounts(0 To UBound(ContractSymbols))
    ReDim Context.RootBytes(0 To UBound(ContractSymbols))
    ReDim Context.RootPhases(0 To UBound(ContractSymbols))
    ReDim Context.RootUnsafe(0 To UBound(ContractSymbols))
    ReDim Context.RootObserved(0 To UBound(ContractSymbols))
    ReDim Context.TargetRoots(0 To TAINT_STORAGE_TARGET_LIMIT)
    ReDim Context.TargetOffsets(0 To TAINT_STORAGE_TARGET_LIMIT)
    ReDim Context.TargetBytes(0 To TAINT_STORAGE_TARGET_LIMIT)
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If TaintStorageLocalRoot(SymbolId) = 0 Then Continue For
        With ContractSymbols(SymbolId)
            If .ArrayRank > 0 AndAlso .ArrayIsRuntime = 0 AndAlso _
               TaintStorageScalarType(.DataTypeId, .SubTypeId, .ElementBytes) Then
                Dim As LongInt ElementCount = Schema27Number(Schema27Find("K", _
                    "symbol", LTrim(Str(SymbolId)), "array-elements"), 4)
                If ElementCount < 1 OrElse _
                   ElementCount > TAINT_STORAGE_ARRAY_ELEMENT_LIMIT OrElse _
                   ElementCount > 2147483647 \ .ElementBytes Then Continue For
                Context.RootKinds(SymbolId) = TAINT_STORAGE_ARRAY
                Context.RootReportable(SymbolId) = 1
                Context.RootBytes(SymbolId) = ElementCount * .ElementBytes
                For ElementIndex As LongInt = 0 To ElementCount - 1
                    If TaintStorageAppendTarget(Context, SymbolId, _
                       ElementIndex * .ElementBytes, .ElementBytes, WorkLeft) = 0 Then Return 0
                Next ElementIndex
            ElseIf .ArrayRank = 0 AndAlso (.DataTypeId And 31) = 20 AndAlso _
                   .SubTypeId > 0 AndAlso .SubTypeId <= UBound(ContractSymbols) AndAlso _
                   .ElementBytes = ContractSymbols(.SubTypeId).ElementBytes Then
                Dim As LongInt FirstTarget = Context.TargetCount + 1
                Dim As UInteger TypeStack(0 To UBound(ContractSymbols))
                Context.RootKinds(SymbolId) = TAINT_STORAGE_RECORD
                Context.RootReportable(SymbolId) = 1
                Context.RootBytes(SymbolId) = .ElementBytes
                If TaintStorageAppendRecordScalars(Context, SymbolId, .SubTypeId, _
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
            If Context.RootKinds(SymbolId) <> 0 AndAlso TraceEnabled() Then _
                TraceLog "taint storage root=" + LTrim(Str(SymbolId)) + _
                    " kind=" + LTrim(Str(Context.RootKinds(SymbolId))) + _
                    " targets=" + LTrim(Str(Context.RootTargetCounts(SymbolId)))
        End With
    Next SymbolId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Exact storage and direct alias resolution
' -------------------------------------------------------------------------

Private Function TaintStorageResolve(ByVal NodeId As LongInt, _
    ByRef Context As TaintStorageContext, ByRef RootId As LongInt, _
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
            Case TAINT_STORAGE_FIELD_NODE
                If .RightId <> 0 OrElse .SymbolId < 1 OrElse _
                   .SymbolId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(.SymbolId).ClassId <> _
                       FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
                If LengthBytes = 0 Then LengthBytes = ContractSymbols(.SymbolId).ElementBytes
                NodeId = .LeftId
            Case TAINT_STORAGE_INDEX_NODE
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
                   Context.RootKinds(AliasId) = TAINT_STORAGE_FORMAL Then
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
                    If Context.RootKinds(RootId) = TAINT_STORAGE_ARRAY Then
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

Private Function TaintStorageBaseVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse _
           NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
                 TAINT_STORAGE_FIELD_NODE
                NodeId = .LeftId
            Case TAINT_STORAGE_INDEX_NODE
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

Private Function TaintStorageIndexAliases(ByRef Context As TaintStorageContext, _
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
            Dim As LongInt BaseId = TaintStorageBaseVariable(StorageNode, WorkLeft)
            If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                TaintStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
            Dim As LongInt RootId, OffsetBytes, LengthBytes
            Dim As Integer ExactPlace
            If TaintStorageResolve(StorageNode, Context, RootId, OffsetBytes, _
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

Private Function TaintStorageTargetApplies(ByRef Context As TaintStorageContext, _
    ByVal TargetId As LongInt, ByVal RootId As LongInt, _
    ByVal OffsetBytes As LongInt, ByVal LengthBytes As LongInt, _
    ByVal ExactPlace As Integer) As Integer
    If TargetId < 1 OrElse TargetId > Context.TargetCount OrElse _
       RootId <> Context.TargetRoots(TargetId) Then Return 0
    If ExactPlace = 0 Then Return (Context.RootKinds(RootId) = TAINT_STORAGE_ARRAY)
    Dim As LongInt TargetOffset = Context.TargetOffsets(TargetId)
    Dim As LongInt TargetBytes = Context.TargetBytes(TargetId)
    If OffsetBytes < 0 OrElse LengthBytes < 1 OrElse TargetOffset < 0 OrElse _
       TargetBytes < 1 Then Return 0
    Return (OffsetBytes < TargetOffset + TargetBytes AndAlso _
        TargetOffset < OffsetBytes + LengthBytes)
End Function

Private Function TaintStoragePackState(ByVal TrustState As UInteger, _
    ByVal ZeroState As UInteger, ByVal RangeState As UInteger) As UInteger
    Return (TrustState And TAINT_STORAGE_TRUST_MASK) Or _
        (ZeroState And TAINT_STORAGE_ZERO_MASK) Or _
        (RangeState And TAINT_STORAGE_RANGE_MASK)
End Function

Private Function TaintStorageConstantState(ByVal NodeId As LongInt, _
    ByVal ModuleOrdinal As LongInt) As UInteger
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) = 0 Then Return 0
    Dim As UInteger ZeroState = IIf(Magnitude = 0, _
        TAINT_STORAGE_ZERO, TAINT_STORAGE_NONZERO)
    Dim As ULongInt AllocationMax = TaintAllocationMaximum(ModuleOrdinal)
    Dim As ULongInt FactorMax = TaintAllocationFactorMaximum(ModuleOrdinal)
    Dim As UInteger RangeState
    If NegativeValue Then
        RangeState = TAINT_STORAGE_NEGATIVE
    ElseIf Magnitude <= FactorMax Then
        RangeState = TAINT_STORAGE_SMALL
    ElseIf Magnitude <= AllocationMax Then
        RangeState = TAINT_STORAGE_BOUNDED
    Else
        RangeState = TAINT_STORAGE_LARGE
    End If
    Return TaintStoragePackState(TAINT_STORAGE_CLEAN, ZeroState, RangeState)
End Function

Private Function TaintStorageTainted(ByVal State As UInteger) As Integer
    Return ((State And TAINT_STORAGE_TAINTED) <> 0 AndAlso _
        (State And TAINT_STORAGE_OPAQUE) = 0)
End Function

Private Function TaintStorageAllocationSafe(ByVal State As UInteger) As Integer
    Dim As UInteger RangeState = State And TAINT_STORAGE_RANGE_MASK
    If RangeState = 0 Then Return 0
    Return ((RangeState And (TAINT_STORAGE_NEGATIVE Or _
        TAINT_STORAGE_LARGE)) = 0)
End Function

Private Function TaintStorageProductFactorSafe(ByVal State As UInteger) As Integer
    Dim As UInteger RangeState = State And TAINT_STORAGE_RANGE_MASK
    If RangeState = 0 Then Return 0
    Return ((RangeState And (TAINT_STORAGE_NEGATIVE Or _
        TAINT_STORAGE_BOUNDED Or TAINT_STORAGE_LARGE)) = 0)
End Function

Private Function TaintStorageNonzero(ByVal State As UInteger) As Integer
    Return ((State And TAINT_STORAGE_ZERO_MASK) = TAINT_STORAGE_NONZERO)
End Function

' -------------------------------------------------------------------------
' Evidence gates and bounded call summaries
' -------------------------------------------------------------------------

Private Function TaintStorageRequireModuleCapability(ByRef RootPath As String, _
    ByVal FeatureText As String, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ModuleRow = Schema27First("M"), ModuleCount
    Do While ModuleRow > 0
        WorkLeft -= 1: ModuleCount += 1
        If WorkLeft < 0 OrElse ModuleCount > SCHEMA27_ROW_LIMIT Then
            WorkLeft = -1
            RecordAnalysisFailure "fb-linter: taint storage capability scan budget exceeded for " + RootPath
            Return 0
        End If
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ModuleOrdinal < 1 OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               FeatureText), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: taint storage " + FeatureText + _
                " evidence is unavailable for " + RootPath
            Return 0
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If ModuleCount = 0 Then
        RecordAnalysisFailure "fb-linter: taint storage module evidence is unavailable for " + RootPath
        Return 0
    End If
    Return -1
End Function

Private Function TaintStorageIndexClassifier(ByRef Context As TaintStorageContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt) As Integer
    Dim As String FailureText, FailureReason
    ReDim Context.Classifier.PhaseSources(0 To Schema27RowCount)
    ReDim Context.Classifier.PhaseSinks(0 To Schema27RowCount)
    ReDim Context.Classifier.UnsafePhases(0 To Schema27RowCount)
    If SemanticCallIndexBuild(Context.Classifier.Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: taint storage " + FailureText + _
            " for " + RootPath
        Return 0
    End If
    TaintIndexCalls Context.Classifier, WorkLeft, FailureText
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: taint storage call classification failed for " + _
            RootPath
        Return 0
    End If
    TaintIndexDivisors Context.Classifier, WorkLeft, FailureReason
    If WorkLeft < 0 Then
        If Len(FailureReason) Then
            RecordAnalysisFailure "fb-linter: " + FailureReason + " for " + RootPath
        Else
            RecordAnalysisFailure "fb-linter: taint storage divisor indexing failed for " + _
                RootPath
        End If
        Return 0
    End If
    Return -1
End Function

Private Function TaintStorageFormalForVariable(ByVal ProcedureId As LongInt, _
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

Private Function TaintStorageResultExpression(ByVal ExpressionId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef State As UInteger, _
    ByRef ParameterId As LongInt, ByRef Context As TaintStorageContext, _
    ByRef WorkLeft As LongInt, _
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
    If SemanticExpressionPredecessor(Fact, Previous) AndAlso _
       SemanticExpressionSameType(Fact, Previous) AndAlso _
       Previous.ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Fact = Previous
        ExpressionId = Fact.Identity
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(Fact.RowIndex, Magnitude, NegativeValue) Then
        Dim As UInteger ZeroState = IIf(Magnitude = 0, _
            TAINT_STORAGE_ZERO, TAINT_STORAGE_NONZERO)
        Dim As ULongInt AllocationMax = TaintAllocationMaximum(Fact.ModuleOrdinal)
        Dim As ULongInt FactorMax = TaintAllocationFactorMaximum(Fact.ModuleOrdinal)
        Dim As UInteger RangeState
        If NegativeValue Then
            RangeState = TAINT_STORAGE_NEGATIVE
        ElseIf Magnitude <= FactorMax Then
            RangeState = TAINT_STORAGE_SMALL
        ElseIf Magnitude <= AllocationMax Then
            RangeState = TAINT_STORAGE_BOUNDED
        Else
            RangeState = TAINT_STORAGE_LARGE
        End If
        State = TaintStoragePackState(TAINT_STORAGE_CLEAN, ZeroState, RangeState)
        Return -1
    End If
    Select Case Fact.ClassId
    Case FBLINT_SEMANTIC_NODE_CLASS_VAR
        ParameterId = TaintStorageFormalForVariable(ProcedureId, _
            Fact.SymbolId, 0, WorkLeft)
        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
           TaintStorageScalarType(ContractSymbols(ParameterId).DataTypeId, _
               ContractSymbols(ParameterId).SubTypeId, _
               ContractSymbols(ParameterId).ElementBytes) = 0 Then _
            ParameterId = 0: Return 0
        Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_CONV
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Fact, Operation) = 0 OrElse _
           Operation.OriginalLeft.Identity < 1 Then Return 0
        Dim As UInteger OriginalState
        If TaintStorageResultExpression(Operation.OriginalLeft.Identity, _
           ProcedureId, OriginalState, ParameterId, Context, WorkLeft, _
           Depth + 1) = 0 Then Return 0
        State = OriginalState
        Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_IIF
        Dim As String IdentityText = LTrim(Str(ExpressionId))
        Dim As LongInt ConditionId, TrueId, FalseId
        If ExpressionReceiptIIfArguments(IdentityText, Fact.RowIndex, ConditionId, _
           TrueId, FalseId) = 0 Then Return 0
        Dim As UInteger TrueState, FalseState
        Dim As LongInt TrueParameter, FalseParameter
        If TaintStorageResultExpression(TrueId, ProcedureId, TrueState, _
           TrueParameter, Context, WorkLeft, Depth + 1) = 0 OrElse _
           TaintStorageResultExpression(FalseId, ProcedureId, FalseState, _
           FalseParameter, Context, WorkLeft, Depth + 1) = 0 Then Return 0
        If TrueParameter > 0 OrElse FalseParameter > 0 Then
            If TrueParameter < 1 OrElse TrueParameter <> FalseParameter OrElse _
               TrueState <> 0 OrElse FalseState <> 0 Then Return 0
            ParameterId = TrueParameter
        Else
            State = TrueState Or FalseState
        End If
        Return -1
    Case FBLINT_SEMANTIC_NODE_CLASS_CALL
        For CallSlot As LongInt = 1 To Context.Classifier.Calls.NodeCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Context.Classifier.Calls.Nodes(CallSlot).ExpressionId <> _
               ExpressionId Then Continue For
            Dim As LongInt NodeId = Schema27Number( _
                Context.Classifier.Calls.Nodes(CallSlot).RowIndex, 1)
            If NodeId < 1 OrElse NodeId > UBound(Context.Classifier.CallKinds) Then _
                Return 0
            If (Context.Classifier.CallKinds(NodeId) And _
               TAINT_CALL_SOURCE_RETURN) Then
                State = TAINT_STORAGE_TAINT_UNKNOWN
                Return -1
            End If
            Return 0
        Next CallSlot
    End Select
    Return 0
End Function

Private Function TaintStorageIndexResults(ByRef Context As TaintStorageContext, _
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
               TaintStorageScalarDataType( _
                   ContractSymbols(.ProcedureId).DataTypeId, _
                   ContractSymbols(.ProcedureId).SubTypeId) = 0 Then Continue For
            Dim As UInteger State
            Dim As LongInt ParameterId
            If .ExpressionId < 1 OrElse _
               TaintStorageResultExpression(.ExpressionId, .ProcedureId, State, _
               ParameterId, Context, WorkLeft) = 0 Then
                Context.ResultKnown(.ProcedureId) = 2
                Context.ResultStates(.ProcedureId) = TAINT_STORAGE_UNKNOWN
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
                        Context.ResultStates(.ProcedureId) = TAINT_STORAGE_UNKNOWN
                        Context.ResultParameters(.ProcedureId) = 0
                    End If
                Else
                    Context.ResultStates(.ProcedureId) Or= State
                End If
            End If
            If TraceEnabled() Then TraceLog "taint storage result procedure=" + _
                LTrim(Str(.ProcedureId)) + " state=" + _
                LTrim(Str(Context.ResultStates(.ProcedureId))) + " formal=" + _
                LTrim(Str(Context.ResultParameters(.ProcedureId))) + " known=" + _
                LTrim(Str(Context.ResultKnown(.ProcedureId)))
        End With
    Next StatementRow
    Return (WorkLeft >= 0)
End Function

Private Function TaintStorageIndexFormalRoots(ByRef Context As TaintStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.FormalEffects(0 To UBound(ContractSymbols))
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractParameters(ParameterIndex)
            If .ModeText <> "byref" OrElse .SymbolId < 1 OrElse _
               .SymbolId > UBound(ContractSymbols) OrElse .VariableId < 1 OrElse _
               .VariableId > UBound(ContractSymbols) OrElse _
               TaintStorageScalarType(ContractSymbols(.SymbolId).DataTypeId, _
                   ContractSymbols(.SymbolId).SubTypeId, _
                   ContractSymbols(.SymbolId).ElementBytes) = 0 OrElse _
               Context.RootKinds(.VariableId) <> 0 Then Continue For
            Context.RootKinds(.VariableId) = TAINT_STORAGE_FORMAL
            Context.RootBytes(.VariableId) = ContractSymbols(.VariableId).ElementBytes
            If Context.RootBytes(.VariableId) < 1 OrElse _
               TaintStorageAppendTarget(Context, .VariableId, 0, _
               Context.RootBytes(.VariableId), WorkLeft) = 0 Then Return 0
        End With
    Next ParameterIndex
    Return (WorkLeft >= 0)
End Function

Private Function TaintStorageCallTarget(ByVal CallId As LongInt) As LongInt
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    If ContractNodes(CallId).CallKind = "direct" Then _
        Return ContractNodes(CallId).SymbolId
    Return 0
End Function

Private Function TaintStorageIndexCallRoots(ByRef Context As TaintStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
                If ValueId > 0 AndAlso _
                   ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                    Dim As LongInt ProcedureId = TaintStorageCallTarget(ValueId)
                    If ProcedureId > 0 AndAlso ProcedureId <= UBound(Context.ResultKnown) AndAlso _
                       Context.ResultKnown(ProcedureId) = 1 Then
                        Dim As LongInt BaseId = TaintStorageBaseVariable(.LeftId, WorkLeft)
                        If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                            TaintStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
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
                        Dim As LongInt BaseId = TaintStorageBaseVariable( _
                            ContractNodes(ArgumentId).LeftId, WorkLeft)
                        If BaseId > 0 AndAlso Context.RootKinds(BaseId) = 0 Then _
                            TaintStorageEnsureScalarRoot Context, BaseId, -1, WorkLeft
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
' Security-sensitive use sites
' -------------------------------------------------------------------------

Private Function TaintStorageIndexUses(ByRef Context As TaintStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Context.Uses.GenericPending(0 To UBound(ContractNodes))
    ReDim Context.Uses.AllocationPending(0 To UBound(ContractNodes))
    ReDim Context.Uses.DivisionPending(0 To Schema27RowCount)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If NodeId > UBound(Context.Classifier.CallKinds) Then Continue For
        Dim As UInteger KindValue = Context.Classifier.CallKinds(NodeId)
        If (KindValue And (TAINT_CALL_GENERIC_SINK Or _
           TAINT_CALL_ALLOC_SINK)) = 0 AndAlso _
           (NodeId > UBound(Context.Classifier.DivisorExpressions) OrElse _
            Context.Classifier.DivisorExpressions(NodeId) = 0) Then Continue For
    Next NodeId
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Integer values, calls and ordered node effects
' -------------------------------------------------------------------------

Private Function TaintStorageCombineValues(ByVal LeftState As UInteger, _
    ByVal RightState As UInteger) As UInteger
    Dim As UInteger TrustState = (LeftState Or RightState) And _
        TAINT_STORAGE_TRUST_MASK
    If (TrustState And TAINT_STORAGE_TAINTED) Then
        TrustState = TAINT_STORAGE_TAINTED
    ElseIf (TrustState And TAINT_STORAGE_OPAQUE) Then
        TrustState = TAINT_STORAGE_OPAQUE
    Else
        TrustState = TAINT_STORAGE_CLEAN
    End If
    Return TaintStoragePackState(TrustState, TAINT_STORAGE_ZERO_MASK, _
        TAINT_STORAGE_RANGE_MASK)
End Function

Private Function TaintStorageCallState(ByVal CallId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UInteger, _
    ByRef Context As TaintStorageContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As UInteger
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       CallId < 1 OrElse CallId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return TAINT_STORAGE_OPAQUE
    Dim As UInteger KindValue
    If CallId <= UBound(Context.Classifier.CallKinds) Then _
        KindValue = Context.Classifier.CallKinds(CallId)
    If (KindValue And TAINT_CALL_SOURCE_RETURN) Then
        Dim As UInteger RangeState = TAINT_STORAGE_RANGE_MASK
        If (KindValue And TAINT_CALL_RESULT_SMALL) Then _
            RangeState = TAINT_STORAGE_SMALL
        Return TaintStoragePackState(TAINT_STORAGE_TAINTED, _
            TAINT_STORAGE_ZERO_MASK, RangeState)
    End If
    If (KindValue And TAINT_CALL_PROPAGATE) Then
        Dim As UInteger StateA = TaintStorageValueState( _
            Context.Classifier.CallValueA(CallId), TargetId, Incoming, _
            Context, WorkLeft, Depth + 1)
        Dim As UInteger StateB = TaintStoragePackState( _
            TAINT_STORAGE_CLEAN, TAINT_STORAGE_ZERO_MASK, _
            TAINT_STORAGE_RANGE_MASK)
        If Context.Classifier.CallValueB(CallId) > 0 Then _
            StateB = TaintStorageValueState( _
                Context.Classifier.CallValueB(CallId), TargetId, Incoming, _
                Context, WorkLeft, Depth + 1)
        Dim As UInteger ResultState = TaintStorageCombineValues(StateA, StateB)
        If (KindValue And TAINT_CALL_RESULT_SMALL) Then
            ResultState And= Not TAINT_STORAGE_RANGE_MASK
            ResultState Or= TAINT_STORAGE_SMALL
        End If
        Return ResultState
    End If
    Dim As LongInt ProcedureId = TaintStorageCallTarget(CallId)
    If ProcedureId < 1 OrElse ProcedureId > UBound(Context.ResultKnown) OrElse _
       Context.ResultKnown(ProcedureId) <> 1 Then Return TAINT_STORAGE_OPAQUE
    If Context.ResultParameters(ProcedureId) > 0 Then
        Dim As LongInt ActualId = ContractCallArgument(CallId, _
            Context.ResultParameters(ProcedureId), WorkLeft)
        If ActualId < 1 Then Return TAINT_STORAGE_OPAQUE
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If TaintStorageResolve(ActualId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) AndAlso _
           TaintStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) Then Return Incoming
        Return TaintStorageValueState(ActualId, TargetId, Incoming, _
            Context, WorkLeft, Depth + 1)
    End If
    Return Context.ResultStates(ProcedureId)
End Function

Private Function TaintStorageValueState(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UInteger, _
    ByRef Context As TaintStorageContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer) As UInteger
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return TAINT_STORAGE_OPAQUE
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return TAINT_STORAGE_OPAQUE
    Dim As LongInt RootId, OffsetBytes, LengthBytes
    Dim As Integer ExactPlace
    If TaintStorageResolve(NodeId, Context, RootId, OffsetBytes, LengthBytes, _
       ExactPlace, WorkLeft) AndAlso TaintStorageTargetApplies(Context, TargetId, _
       RootId, OffsetBytes, LengthBytes, ExactPlace) Then Return Incoming
    Dim As LongInt ModuleOrdinal
    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
    If PhaseRow > 0 Then ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
    Dim As UInteger ConstantState = TaintStorageConstantState(NodeId, ModuleOrdinal)
    If ConstantState Then Return ConstantState
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            Return TaintStorageCallState(NodeId, TargetId, Incoming, Context, _
                WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
            Return TaintStorageValueState(.RightId, TargetId, Incoming, Context, _
                WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, _
             FBLINT_SEMANTIC_NODE_CLASS_UOP, _
             FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
             FBLINT_SEMANTIC_NODE_CLASS_DEREF, _
             FBLINT_SEMANTIC_NODE_CLASS_OFFSET, TAINT_ARGUMENT_NODE
            Dim As UInteger ChildState = TaintStorageValueState(.LeftId, _
                TargetId, Incoming, Context, WorkLeft, Depth + 1)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_UOP OrElse _
               .ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET Then
                ChildState And= Not (TAINT_STORAGE_ZERO_MASK Or _
                    TAINT_STORAGE_RANGE_MASK)
                ChildState Or= TAINT_STORAGE_ZERO_MASK Or _
                    TAINT_STORAGE_RANGE_MASK
            End If
            Return ChildState
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If .OperatorText = "assign" Then _
                Return TaintStorageValueState(.RightId, TargetId, Incoming, _
                    Context, WorkLeft, Depth + 1)
            Dim As UInteger LeftState = TaintStorageValueState(.LeftId, _
                TargetId, Incoming, Context, WorkLeft, Depth + 1)
            Dim As UInteger RightState = TaintStorageValueState(.RightId, _
                TargetId, Incoming, Context, WorkLeft, Depth + 1)
            Return TaintStorageCombineValues(LeftState, RightState)
        Case FBLINT_SEMANTIC_NODE_CLASS_IIF, 15
            Dim As UInteger ResultState
            Dim As LongInt EdgeRow = Context.Heads(NodeId)
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return TAINT_STORAGE_OPAQUE
                Dim As String RoleText = Schema27Value(EdgeRow, 4)
                If .ClassId = 15 OrElse RoleText = "true" OrElse _
                   RoleText = "false" OrElse RoleText = "result" Then
                    Dim As UInteger EdgeState = TaintStorageValueState( _
                        Schema27Number(EdgeRow, 2), TargetId, Incoming, _
                        Context, WorkLeft, Depth + 1)
                    If ResultState = 0 Then
                        ResultState = EdgeState
                    Else
                        ResultState = TaintStorageCombineValues( _
                            ResultState, EdgeState)
                    End If
                End If
                EdgeRow = Context.NextEdges(EdgeRow)
            Loop
            If ResultState Then Return ResultState
        End Select
    End With
    Return TAINT_STORAGE_OPAQUE
End Function

Private Function TaintStorageWriteState(ByVal Incoming As UInteger, _
    ByVal Written As UInteger, ByVal ExactPlace As Integer) As UInteger
    If ExactPlace Then Return Written
    Return Incoming Or Written
End Function

Private Function TaintStorageRestrictComparison(ByVal State As UInteger, _
    ByRef OperatorText As String, ByVal Magnitude As ULongInt, _
    ByVal NegativeValue As Integer, ByVal ModuleOrdinal As LongInt) As UInteger
    Dim As UInteger ZeroMask = TAINT_STORAGE_ZERO_MASK
    Dim As UInteger RangeMask = TAINT_STORAGE_RANGE_MASK
    Dim As ULongInt AllocationMax = TaintAllocationMaximum(ModuleOrdinal)
    Dim As ULongInt FactorMax = TaintAllocationFactorMaximum(ModuleOrdinal)
    Dim As UInteger NonnegativeMask = TAINT_STORAGE_SMALL Or _
        TAINT_STORAGE_BOUNDED Or TAINT_STORAGE_LARGE
    Select Case OperatorText
    Case "equal"
        ZeroMask = IIf(Magnitude = 0 AndAlso NegativeValue = 0, _
            TAINT_STORAGE_ZERO, TAINT_STORAGE_NONZERO)
        If NegativeValue Then
            RangeMask = TAINT_STORAGE_NEGATIVE
        ElseIf Magnitude <= FactorMax Then
            RangeMask = TAINT_STORAGE_SMALL
        ElseIf Magnitude <= AllocationMax Then
            RangeMask = TAINT_STORAGE_BOUNDED
        Else
            RangeMask = TAINT_STORAGE_LARGE
        End If
    Case "not-equal"
        If Magnitude = 0 AndAlso NegativeValue = 0 Then _
            ZeroMask = TAINT_STORAGE_NONZERO
    Case "greater-or-equal"
        If NegativeValue = 0 AndAlso Magnitude = 0 Then
            RangeMask = NonnegativeMask
        ElseIf NegativeValue = 0 AndAlso Magnitude <= FactorMax Then
            RangeMask = NonnegativeMask: ZeroMask = TAINT_STORAGE_NONZERO
        ElseIf NegativeValue = 0 AndAlso Magnitude <= AllocationMax Then
            RangeMask = TAINT_STORAGE_BOUNDED Or TAINT_STORAGE_LARGE
            ZeroMask = TAINT_STORAGE_NONZERO
        ElseIf NegativeValue = 0 Then
            RangeMask = TAINT_STORAGE_LARGE: ZeroMask = TAINT_STORAGE_NONZERO
        End If
    Case "greater-than"
        If NegativeValue AndAlso Magnitude = 1 Then
            RangeMask = NonnegativeMask
        ElseIf NegativeValue = 0 AndAlso Magnitude < FactorMax Then
            RangeMask = NonnegativeMask: ZeroMask = TAINT_STORAGE_NONZERO
        ElseIf NegativeValue = 0 AndAlso Magnitude < AllocationMax Then
            RangeMask = TAINT_STORAGE_BOUNDED Or TAINT_STORAGE_LARGE
            ZeroMask = TAINT_STORAGE_NONZERO
        ElseIf NegativeValue = 0 Then
            RangeMask = TAINT_STORAGE_LARGE: ZeroMask = TAINT_STORAGE_NONZERO
        End If
    Case "less-or-equal"
        If NegativeValue Then
            RangeMask = TAINT_STORAGE_NEGATIVE: ZeroMask = TAINT_STORAGE_NONZERO
        ElseIf Magnitude <= FactorMax Then
            RangeMask = TAINT_STORAGE_NEGATIVE Or TAINT_STORAGE_SMALL
        ElseIf Magnitude <= AllocationMax Then
            RangeMask = TAINT_STORAGE_NEGATIVE Or TAINT_STORAGE_SMALL Or _
                TAINT_STORAGE_BOUNDED
        End If
    Case "less-than"
        If NegativeValue OrElse (NegativeValue = 0 AndAlso Magnitude = 0) Then
            RangeMask = TAINT_STORAGE_NEGATIVE: ZeroMask = TAINT_STORAGE_NONZERO
        ElseIf Magnitude <= FactorMax + 1ull Then
            RangeMask = TAINT_STORAGE_NEGATIVE Or TAINT_STORAGE_SMALL
        ElseIf Magnitude <= AllocationMax + 1ull Then
            RangeMask = TAINT_STORAGE_NEGATIVE Or TAINT_STORAGE_SMALL Or _
                TAINT_STORAGE_BOUNDED
        End If
    End Select
    Dim As UInteger CurrentZero = State And TAINT_STORAGE_ZERO_MASK
    Dim As UInteger CurrentRange = State And TAINT_STORAGE_RANGE_MASK
    If CurrentZero = 0 Then CurrentZero = TAINT_STORAGE_ZERO_MASK
    If CurrentRange = 0 Then CurrentRange = TAINT_STORAGE_RANGE_MASK
    Return (State And TAINT_STORAGE_TRUST_MASK) Or _
        (CurrentZero And ZeroMask) Or (CurrentRange And RangeMask)
End Function

Private Function TaintStorageGuardStates(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal State As UInteger, _
    ByRef Context As TaintStorageContext, ByRef TrueState As UInteger, _
    ByRef FalseState As UInteger, ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Return 0
        Dim As String OperatorText = .OperatorText
        If Schema20Choice(OperatorText, _
           "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|") = 0 Then _
            Return 0
        Dim As LongInt StorageId = .LeftId, ConstantId = .RightId
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If TaintStorageResolve(StorageId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) = 0 OrElse ExactPlace = 0 OrElse _
           TaintStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
           LengthBytes, ExactPlace) = 0 Then
            StorageId = .RightId: ConstantId = .LeftId
            OperatorText = TaintReverseComparison(OperatorText)
            If TaintStorageResolve(StorageId, Context, RootId, OffsetBytes, _
               LengthBytes, ExactPlace, WorkLeft) = 0 OrElse ExactPlace = 0 OrElse _
               TaintStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
               LengthBytes, ExactPlace) = 0 Then Return 0
        End If
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(ConstantId, Magnitude, NegativeValue) = 0 Then Return 0
        Dim As LongInt PhaseRow = Context.RootPhases(RootId)
        Dim As LongInt ModuleOrdinal
        If PhaseRow > 0 Then ModuleOrdinal = Schema27Rows(PhaseRow).ModuleOrdinal
        TrueState = TaintStorageRestrictComparison(State, OperatorText, _
            Magnitude, NegativeValue, ModuleOrdinal)
        Dim As String FalseOperator = TaintNegateComparison(OperatorText)
        If Len(FalseOperator) = 0 Then Return 0
        FalseState = TaintStorageRestrictComparison(State, FalseOperator, _
            Magnitude, NegativeValue, ModuleOrdinal)
        If TraceEnabled() Then TraceLog "taint storage guard node=" + _
            LTrim(Str(NodeId)) + " target=" + LTrim(Str(TargetId)) + _
            " operator=" + OperatorText
        Return -1
    End With
End Function

Private Function TaintStorageApplyCall(ByVal CallId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UInteger, _
    ByRef Context As TaintStorageContext, ByRef WorkLeft As LongInt) As UInteger
    Dim As UInteger State = Incoming
    Dim As LongInt SourceOutputActual
    If CallId > 0 AndAlso CallId <= UBound(Context.Classifier.CallKinds) AndAlso _
       (Context.Classifier.CallKinds(CallId) And TAINT_CALL_SOURCE_OUTPUT) Then
        Dim As String AliasText = TaintRuntimeAlias(CallId)
        Dim As Integer OutputOrdinal = TaintOutputOrdinal(AliasText)
        If OutputOrdinal >= 0 Then _
            SourceOutputActual = MemorySizeArgument(CallId, OutputOrdinal, WorkLeft)
    End If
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
        If TaintStorageResolve(ActualId, Context, RootId, OffsetBytes, LengthBytes, _
           ExactPlace, WorkLeft) AndAlso TaintStorageTargetApplies(Context, TargetId, _
           RootId, OffsetBytes, LengthBytes, ExactPlace) Then
            If SourceOutputActual > 0 AndAlso _
               MemorySemanticUnwrap(ActualId, WorkLeft) = _
                   MemorySemanticUnwrap(SourceOutputActual, WorkLeft) Then
                State = TaintStorageWriteState(State, _
                    TAINT_STORAGE_TAINT_UNKNOWN, ExactPlace)
                ArgumentId = ContractNodes(ArgumentId).RightId
                Continue Do
            End If
            Dim As LongInt FormalId = ContractNodes(ArgumentId).SymbolId
            Dim As UInteger EffectState
            If FormalId > 0 AndAlso FormalId <= UBound(Context.FormalEffects) Then _
                EffectState = Context.FormalEffects(FormalId)
            If EffectState Then
                State = TaintStorageWriteState(State, EffectState, ExactPlace)
            ElseIf MemorySemanticByValue(ArgumentId, CallId, WorkLeft) = 0 Then
                State = TaintStorageWriteState(State, TAINT_STORAGE_OPAQUE, ExactPlace)
            End If
        End If
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return State
End Function

Private Function TaintStorageApplyMemory(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UInteger, _
    ByRef Context As TaintStorageContext, ByRef WorkLeft As LongInt) As UInteger
    Dim As LongInt DestinationId, ValueId, BytesId
    Dim As Integer ZeroFill
    Dim As Integer RawOperation = MemoryRawOperation(NodeId)
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            ValueId = .RightId
            ZeroFill = (.IsZeroFill AndAlso .FillByte = 0)
        ElseIf RawOperation > 0 Then
            DestinationId = MemorySemanticUnwrap( _
                MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            ValueId = MemorySizeArgument(NodeId, 1, WorkLeft)
            BytesId = MemorySizeArgument(NodeId, 2, WorkLeft)
            ZeroFill = (RawOperation <= 2 AndAlso _
                PointerFlowZero(ValueId, WorkLeft))
        Else
            Return Incoming
        End If
    End With
    If DestinationId < 1 OrElse DestinationId > UBound(ContractNodes) OrElse _
       ContractNodes(DestinationId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
        Return Incoming
    End If
    Dim As LongInt RootId, OffsetBytes, LengthBytes
    Dim As Integer ExactPlace
    If TaintStorageResolve(ContractNodes(DestinationId).LeftId, Context, RootId, _
       OffsetBytes, LengthBytes, ExactPlace, WorkLeft) = 0 OrElse _
       TaintStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
       LengthBytes, ExactPlace) = 0 Then
        Return Incoming
    End If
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
    Dim As UInteger ResultState = TaintStorageWriteState(Incoming, _
        IIf(ZeroFill, TaintStoragePackState(TAINT_STORAGE_CLEAN, _
            TAINT_STORAGE_ZERO, TAINT_STORAGE_SMALL), _
            TAINT_STORAGE_OPAQUE), ExactPlace)
    Return ResultState
End Function

Private Sub TaintStorageObserveUse(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal State As UInteger, _
    ByVal Publish As Integer, ByRef Context As TaintStorageContext, _
    ByRef WorkLeft As LongInt)
    If Publish = 0 Then Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    If NodeId <= UBound(Context.Classifier.CallKinds) Then
        Dim As UInteger KindValue = Context.Classifier.CallKinds(NodeId)
        If (KindValue And TAINT_CALL_GENERIC_SINK) Then
            Dim As Integer HasTaintedInput
            If (KindValue And TAINT_CALL_GENERIC_ARGUMENTS) Then
                Dim As LongInt ArgumentId = ContractNodes(NodeId).RightId, Seen
                Do While ArgumentId > 0
                    WorkLeft -= 1: Seen += 1
                    If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse _
                       Seen > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS + 1 OrElse _
                       ContractNodes(ArgumentId).ClassId <> TAINT_ARGUMENT_NODE Then _
                        WorkLeft = -1: Exit Sub
                    Dim As UInteger ArgumentState = TaintStorageValueState( _
                        ContractNodes(ArgumentId).LeftId, TargetId, State, _
                        Context, WorkLeft)
                    If TaintStorageTainted(ArgumentState) Then HasTaintedInput = -1
                    ArgumentId = ContractNodes(ArgumentId).RightId
                Loop
            Else
                Dim As UInteger GenericFirstState = TaintStorageValueState( _
                    Context.Classifier.CallValueA(NodeId), TargetId, State, _
                    Context, WorkLeft)
                HasTaintedInput = TaintStorageTainted(GenericFirstState)
                If HasTaintedInput = 0 AndAlso _
                   Context.Classifier.CallValueB(NodeId) > 0 Then
                    Dim As UInteger GenericSecondState = TaintStorageValueState( _
                        Context.Classifier.CallValueB(NodeId), TargetId, State, _
                        Context, WorkLeft)
                    HasTaintedInput = TaintStorageTainted(GenericSecondState)
                End If
            End If
            If HasTaintedInput Then Context.Uses.GenericPending(NodeId) = 1
        End If
        If (KindValue And TAINT_CALL_ALLOC_SINK) Then
            Dim As UInteger FirstState = TaintStorageValueState( _
                Context.Classifier.CallValueA(NodeId), TargetId, State, _
                Context, WorkLeft)
            Dim As Integer UnsafeAllocation
            If Context.Classifier.CallValueB(NodeId) > 0 Then
                Dim As UInteger SecondState = TaintStorageValueState( _
                    Context.Classifier.CallValueB(NodeId), TargetId, State, _
                    Context, WorkLeft)
                Dim As Integer TaintedProduct = TaintStorageTainted(FirstState) Or _
                    TaintStorageTainted(SecondState)
                Dim As Integer SafeProduct = _
                    ((FirstState And TAINT_STORAGE_ZERO_MASK) = TAINT_STORAGE_ZERO) OrElse _
                    ((SecondState And TAINT_STORAGE_ZERO_MASK) = TAINT_STORAGE_ZERO) OrElse _
                    (TaintStorageProductFactorSafe(FirstState) AndAlso _
                     TaintStorageProductFactorSafe(SecondState)) OrElse _
                    (TaintConstantOne(Context.Classifier.CallValueA(NodeId)) AndAlso _
                     TaintStorageAllocationSafe(SecondState)) OrElse _
                    (TaintConstantOne(Context.Classifier.CallValueB(NodeId)) AndAlso _
                     TaintStorageAllocationSafe(FirstState))
                UnsafeAllocation = TaintedProduct AndAlso (SafeProduct = 0)
            Else
                UnsafeAllocation = TaintStorageTainted(FirstState) AndAlso _
                    (TaintStorageAllocationSafe(FirstState) = 0)
            End If
            If UnsafeAllocation Then Context.Uses.AllocationPending(NodeId) = 1
        End If
    End If
    If NodeId <= UBound(Context.Classifier.DivisorExpressions) AndAlso _
       Context.Classifier.DivisorExpressions(NodeId) > 0 Then
        Dim As UInteger DivisorState = TaintStorageValueState( _
            Context.Classifier.DivisorValues(NodeId), TargetId, State, _
            Context, WorkLeft)
        If TaintStorageTainted(DivisorState) AndAlso _
           TaintStorageNonzero(DivisorState) = 0 Then
            Context.Uses.DivisionPending( _
                Context.Classifier.DivisorExpressions(NodeId)) = 1
        End If
    End If
End Sub

Private Function TaintStorageApplyNode(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UInteger, _
    ByRef Context As TaintStorageContext, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt) As UInteger
    Dim As UInteger State = Incoming
    TaintStorageObserveUse NodeId, TargetId, State, Publish, Context, WorkLeft
    If WorkLeft < 0 Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt RootId, OffsetBytes, LengthBytes
            Dim As Integer ExactPlace
            If TaintStorageResolve(.LeftId, Context, RootId, OffsetBytes, _
               LengthBytes, ExactPlace, WorkLeft) AndAlso _
               TaintStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
               LengthBytes, ExactPlace) Then
                State = TaintStorageWriteState(State, _
                    TaintStorageValueState(.RightId, TargetId, State, Context, _
                    WorkLeft), ExactPlace)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM OrElse _
               MemoryRawOperation(NodeId) > 0 Then
            State = TaintStorageApplyMemory(NodeId, TargetId, State, Context, WorkLeft)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            State = TaintStorageApplyCall(NodeId, TargetId, State, Context, WorkLeft)
        End If
    End With
    Return State
End Function

Private Function TaintStorageEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetId As LongInt, ByVal Incoming As UInteger, _
    ByRef Context As TaintStorageContext, ByRef TrueStates As UInteger, _
    ByRef FalseStates As UInteger, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer) As UInteger
    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    Dim As UInteger State = Incoming
    Dim As UInteger ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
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
        State = TaintStorageEvaluate(ConditionId, TargetId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        Dim As UInteger TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
               ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UInteger TrueOutput = TaintStorageEvaluate(TrueId, TargetId, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As UInteger FalseOutput = TaintStorageEvaluate(FalseId, TargetId, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = TaintStorageEvaluate(ChildId, TargetId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then _
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then _
            RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = TaintStorageApplyNode(NodeId, TargetId, State, Context, Publish, WorkLeft)
    TrueStates = State: FalseStates = State
    If TaintStorageGuardStates(NodeId, TargetId, State, Context, _
       TrueStates, FalseStates, WorkLeft) Then
        ' Trust provenance survives validation. Only the numeric propositions
        ' are narrowed by the comparison on each outgoing control-flow edge.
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
        If TaintStorageResolve(ContractNodes(NodeId).LeftId, Context, RootId, _
           OffsetBytes, LengthBytes, ExactPlace, WorkLeft) = 0 OrElse _
           TaintStorageTargetApplies(Context, TargetId, RootId, OffsetBytes, _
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

Private Function TaintStorageIndexFlow(ByRef Context As TaintStorageContext, _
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
        RecordAnalysisFailure "fb-linter: taint storage reachability is incomplete for " + RootPath
        Return 0
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.Tails(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.Incoming(0 To Context.BlockCount)
    ReDim Context.Queued(0 To Context.BlockCount)
    ReDim Context.Queue(0 To Context.BlockCount)
    PointerFlowIndexExecution Context.Blocks(), Context.BlockCount, _
        Context.Heads(), Context.Tails(), Context.NextEdges(), _
        Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.UnsafePhases) Then Return 0
        ' Observed-only private procedures are valid security-review input.
        ' Unknown emitted reachability, opaque operations, assembly and control
        ' edges whose meaning is not represented by the compiler packet are not.
        If (Schema27Number(PhaseRow, 4) = 1 AndAlso _
            Context.UnknownPhases(PhaseRow)) OrElse _
           Context.Blocks(Slot).HasOpaqueFlow OrElse _
           Context.Blocks(Slot).HasEmbeddedAssembly Then _
            Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    Return (WorkLeft >= 0)
End Function

Private Function TaintStorageDiscoverPhases(ByRef Context As TaintStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt StorageId = NodeId
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
            StorageId = ContractNodes(NodeId).LeftId
        Dim As LongInt RootId, OffsetBytes, LengthBytes
        Dim As Integer ExactPlace
        If TaintStorageResolve(StorageId, Context, RootId, OffsetBytes, _
           LengthBytes, ExactPlace, WorkLeft) = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If TaintPhaseEligible(PhaseRow) = 0 Then Continue For
        Context.RootObserved(RootId) = 1
        ' A variable array index can select more than one tracked element. This
        ' engine reports only exact places, so one uncertain access refuses the
        ' whole local root instead of manufacturing a cross-element finding.
        If ExactPlace = 0 Then Context.RootUnsafe(RootId) = 1
        If Context.RootPhases(RootId) = 0 Then
            Context.RootPhases(RootId) = PhaseRow
        ElseIf Context.RootPhases(RootId) <> PhaseRow Then
            Context.RootUnsafe(RootId) = 1
        End If
    Next NodeId
    Return (WorkLeft >= 0)
End Function

Private Function TaintStorageRootCapabilities(ByRef Context As TaintStorageContext, _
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
            RecordAnalysisFailure "fb-linter: taint storage assignment trees are unavailable for " + RootPath
            Return 0
        End If
        If Context.RootKinds(RootId) = TAINT_STORAGE_ARRAY AndAlso _
           Schema27Value(Schema27Find("CAP", ModuleText, _
           "array-storage-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: taint storage array inputs are unavailable for " + RootPath
            Return 0
        End If
    Next RootId
    Return -1
End Function

Private Sub TaintStorageQueueState(ByVal TargetSlot As LongInt, _
    ByVal EdgeState As UInteger, ByRef Context As TaintStorageContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt)
    If TargetSlot < 1 OrElse TargetSlot > Context.BlockCount Then Return
    Dim As UInteger Joined = Context.Incoming(TargetSlot) Or EdgeState
    If Joined = Context.Incoming(TargetSlot) Then Return
    Context.Incoming(TargetSlot) = Joined
    If Context.Queued(TargetSlot) = 0 Then
        If QueueCount > Context.BlockCount Then WorkLeft = -1: Exit Sub
        Context.Queue(WriteIndex) = TargetSlot
        WriteIndex = (WriteIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount += 1: Context.Queued(TargetSlot) = 1
    End If
End Sub

Private Function TaintStorageAnalyzeTarget(ByVal TargetId As LongInt, _
    ByRef Context As TaintStorageContext, ByVal Publish As Integer, _
    ByRef ExitStates As UInteger, ByRef WorkLeft As LongInt) As Integer
    ExitStates = 0
    If TargetId < 1 OrElse TargetId > Context.TargetCount Then Return 0
    Dim As LongInt RootId = Context.TargetRoots(TargetId)
    Dim As LongInt PhaseRow = Context.RootPhases(RootId)
    If Context.RootObserved(RootId) = 0 OrElse Context.RootUnsafe(RootId) OrElse _
       PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) OrElse _
       Context.UnsafePhases(PhaseRow) Then
        If TraceEnabled() Then TraceLog "taint storage target skipped root=" + _
            LTrim(Str(RootId)) + " observed=" + _
            LTrim(Str(Context.RootObserved(RootId))) + " unsafe=" + _
            LTrim(Str(Context.RootUnsafe(RootId))) + " phase=" + _
            LTrim(Str(PhaseRow))
        Return -1
    End If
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
    Context.Incoming(EntrySlot) = TAINT_STORAGE_UNKNOWN
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UInteger TrueStates, FalseStates
        Dim As UInteger State = TaintStorageEvaluate(NodeId, TargetId, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, _
            WorkLeft, 0)
        If WorkLeft < 0 Then Return 0
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Dim As Integer HasSuccessor
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            Dim As UInteger EdgeState = State
            If ContractNodes(NodeId).BranchTargetId > 0 Then
                If Schema27Value(EdgeRow, 4) = "conditional-label" Then _
                    EdgeState = TrueStates
                If Schema27Value(EdgeRow, 4) = "fallthrough" Then _
                    EdgeState = FalseStates
            End If
            If TargetSlot > 0 Then
                HasSuccessor = -1
                TaintStorageQueueState TargetSlot, EdgeState, Context, _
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
            Dim As UInteger TrueStates, FalseStates
            Dim As UInteger State = TaintStorageEvaluate(NodeId, TargetId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    Return (WorkLeft >= 0)
End Function

Private Function TaintStorageBuildFormalEffects(ByRef Context As TaintStorageContext, _
    ByRef WorkLeft As LongInt) As Integer
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractParameters(ParameterIndex)
            If .ModeText <> "byref" OrElse .SymbolId < 1 OrElse _
               .SymbolId > UBound(Context.FormalEffects) OrElse .VariableId < 1 OrElse _
               .VariableId > UBound(Context.RootKinds) OrElse _
               Context.RootKinds(.VariableId) <> TAINT_STORAGE_FORMAL OrElse _
               Context.RootTargetCounts(.VariableId) <> 1 Then Continue For
            Dim As UInteger ExitStates
            If TaintStorageAnalyzeTarget(Context.RootFirstTargets(.VariableId), _
               Context, 0, ExitStates, WorkLeft) = 0 Then Return 0
            If TraceEnabled() Then TraceLog "taint storage formal=" + _
                LTrim(Str(.SymbolId)) + " variable=" + LTrim(Str(.VariableId)) + _
                " exits=" + LTrim(Str(ExitStates))
            Dim As UInteger TrustState = ExitStates And TAINT_STORAGE_TRUST_MASK
            If ExitStates <> TAINT_STORAGE_UNKNOWN AndAlso _
               (TrustState = TAINT_STORAGE_TAINTED OrElse _
                TrustState = TAINT_STORAGE_CLEAN) Then _
                Context.FormalEffects(.SymbolId) = ExitStates
        End With
    Next ParameterIndex
    Return (WorkLeft >= 0)
End Function

Private Function TaintStorageObserveIndependentCalls( _
    ByRef Context As TaintStorageContext, ByRef WorkLeft As LongInt) As Integer
    ' Direct scalar call results remain owned by the original taint engine.
    ' This pass publishes only findings reached through an indexed aggregate
    ' target, so an independent second scan would duplicate established sites.
    WorkLeft -= 1
    Return (WorkLeft >= 0)
End Function

Private Function TaintStorageResolveFindings(ByRef Context As TaintStorageContext, _
    PendingLocations() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim PendingLocations(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "taint storage reporting budget exceeded": Return 0
        Dim As Integer NeedsCall = _
            (Context.Uses.GenericPending(NodeId) AndAlso _
             RuleIsEnabled("FBL-SEC-024", "sec")) OrElse _
            (Context.Uses.AllocationPending(NodeId) AndAlso _
             RuleIsEnabled("FBL-SEC-025", "sec"))
        If NeedsCall Then
            Dim As LongInt CallSlot = Context.Classifier.CallSlots(NodeId)
            Dim As Integer Generated
            If CallSlot < 1 OrElse NativeSecurityCallLocation( _
               Context.Classifier.Calls, CallSlot, PendingLocations(NodeId), _
               Generated, WorkLeft, FailureText) = 0 Then Return 0
        ElseIf NodeId <= UBound(Context.Classifier.DivisorExpressions) Then
            Dim As LongInt ExpressionRow = _
                Context.Classifier.DivisorExpressions(NodeId)
            If ExpressionRow > 0 AndAlso _
               Context.Uses.DivisionPending(ExpressionRow) AndAlso _
               RuleIsEnabled("FBL-SEC-026", "sec") Then
                If TaintExpressionLocation(ExpressionRow, _
                   PendingLocations(NodeId), WorkLeft) = 0 Then
                    FailureText = "taint storage divisor origin is unavailable"
                    Return 0
                End If
            End If
        End If
        If PendingLocations(NodeId) > 0 Then
            Dim As String SitePath
            Dim As LongInt SiteLine, SiteColumn
            If TaintLocation(PendingLocations(NodeId), SitePath, SiteLine, _
               SiteColumn) = 0 Then
                FailureText = "taint storage finding has no verified physical location"
                Return 0
            End If
        End If
    Next NodeId
    Return -1
End Function

Private Sub TaintStoragePublish(ByRef Context As TaintStorageContext, _
    PendingLocations() As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If PendingLocations(NodeId) = 0 Then Continue For
        Dim As String SitePath
        Dim As LongInt SiteLine, SiteColumn
        If TaintLocation(PendingLocations(NodeId), SitePath, SiteLine, _
           SiteColumn) = 0 Then Exit Sub
        If Context.Uses.GenericPending(NodeId) AndAlso _
           RuleIsEnabled("FBL-SEC-024", "sec") Then _
            ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-SEC-024", _
                "external input reaches this command, loader, or format-string sink without an explicit validation policy.", "sec"
        If Context.Uses.AllocationPending(NodeId) AndAlso _
           RuleIsEnabled("FBL-SEC-025", "sec") Then _
            ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-SEC-025", _
                "external input reaches this allocation extent without a compiler-proved safe bound.", "sec"
        Dim As LongInt ExpressionRow
        If NodeId <= UBound(Context.Classifier.DivisorExpressions) Then _
            ExpressionRow = Context.Classifier.DivisorExpressions(NodeId)
        If ExpressionRow > 0 AndAlso _
           Context.Uses.DivisionPending(ExpressionRow) AndAlso _
           RuleIsEnabled("FBL-SEC-026", "sec") Then _
            ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-SEC-026", _
                "external input reaches this integer divisor without a compiler-proved nonzero guard.", "sec"
    Next NodeId
End Sub

Sub RunTaintStorageChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    If RuleIsEnabled("FBL-SEC-024", "sec") = 0 AndAlso _
       RuleIsEnabled("FBL-SEC-025", "sec") = 0 AndAlso _
       RuleIsEnabled("FBL-SEC-026", "sec") = 0 Then Exit Sub
    Dim As TaintStorageContext Context
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    If TaintStorageRequireModuleCapability(RootPath, _
           "procedure-linkage", WorkLeft) = 0 OrElse _
       TaintStorageRequireModuleCapability(RootPath, _
           "source-call-bindings", WorkLeft) = 0 OrElse _
       TaintStorageRequireModuleCapability(RootPath, _
           "selected-call-argument-inputs", WorkLeft) = 0 OrElse _
       TaintStorageRequireModuleCapability(RootPath, _
           "source-assignment-targets", WorkLeft) = 0 OrElse _
       TaintStorageRequireModuleCapability(RootPath, _
           "function-result-inputs", WorkLeft) = 0 Then
        Exit Sub
    End If
    If TaintStorageIndexClassifier(Context, RootPath, WorkLeft) = 0 OrElse _
       TaintStorageIndexAggregateRoots(Context, WorkLeft) = 0 OrElse _
       TaintStorageIndexResults(Context, WorkLeft) = 0 OrElse _
       TaintStorageIndexFormalRoots(Context, WorkLeft) = 0 OrElse _
       TaintStorageIndexAliases(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: taint storage indexing budget exceeded for " + RootPath
        Exit Sub
    End If
    If TaintStorageIndexFlow(Context, RootPath, WorkLeft) = 0 OrElse _
       TaintStorageDiscoverPhases(Context, WorkLeft) = 0 OrElse _
       TaintStorageBuildFormalEffects(Context, WorkLeft) = 0 OrElse _
       TaintStorageIndexCallRoots(Context, WorkLeft) = 0 OrElse _
       TaintStorageDiscoverPhases(Context, WorkLeft) = 0 Then
        If WorkLeft < 0 Then _
            RecordAnalysisFailure "fb-linter: taint storage preparation budget exceeded for " + RootPath
        Exit Sub
    End If
    If TaintStorageIndexUses(Context, WorkLeft) = 0 OrElse _
       TaintStorageRootCapabilities(Context, RootPath) = 0 Then
        If WorkLeft < 0 Then _
            RecordAnalysisFailure "fb-linter: taint storage use indexing budget exceeded for " + RootPath
        Exit Sub
    End If
    For TargetId As LongInt = 1 To Context.TargetCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt RootId = Context.TargetRoots(TargetId)
        If Context.RootReportable(RootId) = 0 OrElse _
           Context.RootKinds(RootId) = TAINT_STORAGE_FORMAL OrElse _
           Context.RootKinds(RootId) = TAINT_STORAGE_SCALAR Then Continue For
        Dim As UInteger ExitStates
        If TaintStorageAnalyzeTarget(TargetId, Context, -1, _
           ExitStates, WorkLeft) = 0 Then Exit For
    Next TargetId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: taint storage value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    If TaintStorageObserveIndependentCalls(Context, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: taint storage direct-call budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As LongInt PendingLocations()
    Dim As String FailureText
    If TaintStorageResolveFindings(Context, PendingLocations(), WorkLeft, _
       FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    TaintStoragePublish Context, PendingLocations()
End Sub

#EndIf
' end of fb_linter_taint_storage_rules.bi
