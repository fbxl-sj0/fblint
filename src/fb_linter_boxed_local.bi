'' Project: fb-linter allocation performance policy
'' File: fb_linter_boxed_local.bi
'' Purpose: Review local scalar New ownership that can use automatic storage.
'' Responsibilities: Exact ownership, escape, pointee layout and use closure.
'' This file intentionally does NOT rewrite declarations, infer ownership from
'' names, accept array allocation, or alter allocation-failure semantics.

#Ifndef FB_LINTER_BOXED_LOCAL_BI
#Define FB_LINTER_BOXED_LOCAL_BI

#Include Once "fb_linter_heap_lifetime_rules.bi"
#Include Once "fb_linter_native_lifetime.bi"

'' Clippy uses 200 bytes as its default too-large-for-stack boundary. This is
'' an advisory cutoff, not a platform stack limit. The existing stack-storage
'' checks continue to own whole-frame and large-array policy.
Const BOXED_LOCAL_STACK_LIMIT As LongInt = 200
Const BOXED_LOCAL_WORK_LIMIT As LongInt = 64000000
Const BOXED_LOCAL_FINDING_LIMIT As LongInt = 100000
Const BOXED_LOCAL_MEMBER_NODE As LongInt = 19
Const BOXED_LOCAL_INDEX_NODE As LongInt = 18
Const BOXED_LOCAL_ARGUMENT_NODE As LongInt = 22

Type BoxedLocalFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

'' -------------------------------------------------------------------------
'' Complete compiler-owned allocation inputs
'' -------------------------------------------------------------------------

Private Function BoxedLocalPropertyNumber(ByVal SymbolId As LongInt, _
    ByRef KeyText As String, ByRef NumberValue As LongInt, _
    ByRef ModuleOrdinal As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt RowIndex = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), KeyText)
    If RowIndex = 0 Then
        FailureText = "boxed-local allocation property is unavailable: " + KeyText
        Return 0
    End If
    Dim As String ValueText = Schema27Value(RowIndex, 4)
    If Schema20Decimal(ValueText, 0) = 0 OrElse _
       FblintParseSemanticInteger(ValueText, NumberValue) = 0 Then
        FailureText = "boxed-local allocation property is invalid: " + KeyText
        Return 0
    End If
    ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Return -1
End Function

Private Function BoxedLocalAllocationSymbol(ByVal AllocationNode As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt

    If AllocationNode < 1 OrElse AllocationNode > UBound(ContractNodes) OrElse _
       ContractNodes(AllocationNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
        FailureText = "boxed-local allocation assignment is unavailable"
        Return 0
    End If
    Dim As LongInt ValueNode = MemoryFamilyValue(ContractNodes(AllocationNode).RightId, WorkLeft)
    If WorkLeft < 0 OrElse ValueNode < 1 OrElse ValueNode > UBound(ContractNodes) OrElse _
       ContractNodes(ValueNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        FailureText = "boxed-local New result identity is unavailable"
        Return 0
    End If
    Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(ValueNode).SymbolId)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "boxed-local New result symbol is unavailable"
        Return 0
    End If
    Return SymbolId
End Function

Private Function BoxedLocalPrimitiveSize(ByVal ModuleOrdinal As LongInt, _
    ByVal DataTypeId As LongInt, ByRef SizeBytes As LongInt, _
    ByRef TypeName As String, ByRef FailureText As String) As Integer

    If DataTypeId < 0 OrElse _
       (DataTypeId And (FBLINT_SEMANTIC_FBC_DATATYPE_REFERENCE_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK)) <> 0 Then Return 0
    Dim As LongInt PointerDepth = (DataTypeId And _
        FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) Shr _
        FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION
    If PointerDepth > FBLINT_SEMANTIC_FBC_DATATYPE_MAX_POINTER_LEVELS Then Return 0
    If PointerDepth > 0 Then
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
        If TargetRow = 0 Then
            FailureText = "boxed-local target ABI is unavailable"
            Return 0
        End If
        SizeBytes = Schema27Number(TargetRow, 6)
        If SizeBytes < 1 Then
            FailureText = "boxed-local target pointer size is invalid"
            Return 0
        End If
        TypeName = "pointer value"
        Return -1
    End If
    Dim As LongInt BaseType = DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(BaseType)))
    If TypeRow = 0 Then
        FailureText = "boxed-local primitive ABI is unavailable"
        Return 0
    End If
    If Schema27Value(TypeRow, 3) <> "integer" AndAlso _
       Schema27Value(TypeRow, 3) <> "float" Then Return 0
    ' Character buffers and vector pseudo-types do not have scalar value
    ' semantics even when the ABI describes their storage as integral.
    Select Case Schema27Value(TypeRow, 2)
    Case "boolean", "byte", "ubyte", "short", "ushort", "integer", "uinteger", _
         "enum", "long", "ulong", "longint", "ulongint", "integer128", "uinteger128", _
         "single", "double"
    Case Else
        Return 0
    End Select
    SizeBytes = Schema27Number(TypeRow, 4)
    If SizeBytes < 1 Then
        FailureText = "boxed-local primitive size is invalid"
        Return 0
    End If
    TypeName = Schema27Value(TypeRow, 2)
    Return -1
End Function

Private Function BoxedLocalPointee(ByVal AllocationSymbol As LongInt, _
    ByVal PointerSymbol As LongInt, TypeStates() As UByte, _
    ByRef SizeBytes As LongInt, ByRef TypeName As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As String SymbolText = LTrim(Str(AllocationSymbol))
    If Schema27Value(Schema27Find("K", "symbol", SymbolText, "memory-new-kind"), 4) <> "scalar" Then Return 0
    Dim As LongInt NewDataType, NewSubtype, ElementCount, ClearFlag, PlacementFlag
    Dim As LongInt TypeModule, SubtypeModule, ElementsModule, ClearModule, PlacementModule
    If BoxedLocalPropertyNumber(AllocationSymbol, "memory-new-dtype", NewDataType, TypeModule, FailureText) = 0 OrElse _
       BoxedLocalPropertyNumber(AllocationSymbol, "memory-new-subtype", NewSubtype, SubtypeModule, FailureText) = 0 OrElse _
       BoxedLocalPropertyNumber(AllocationSymbol, "memory-new-elements", ElementCount, ElementsModule, FailureText) = 0 OrElse _
       BoxedLocalPropertyNumber(AllocationSymbol, "memory-new-clear", ClearFlag, ClearModule, FailureText) = 0 OrElse _
       BoxedLocalPropertyNumber(AllocationSymbol, "memory-new-placement", PlacementFlag, PlacementModule, FailureText) = 0 Then Return 0
    If TypeModule <> SubtypeModule OrElse TypeModule <> ElementsModule OrElse _
       TypeModule <> ClearModule OrElse TypeModule <> PlacementModule Then
        FailureText = "boxed-local allocation properties cross module ownership"
        Return 0
    End If
    If ElementCount <> 1 OrElse ClearFlag <> 1 OrElse PlacementFlag <> 0 Then Return 0

    Dim As LongInt PointerBase
    Dim As Integer PointerDepth
    If FblintSemanticCompilerPointerTypeInfo(ContractSymbols(PointerSymbol).DataTypeId, _
       PointerBase, PointerDepth) = 0 Then Return 0
    If NewDataType < 0 OrElse _
       (NewDataType And (FBLINT_SEMANTIC_FBC_DATATYPE_REFERENCE_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK Or _
        FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK)) <> 0 Then Return 0
    Dim As LongInt NewBase = NewDataType And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK
    Dim As LongInt NewDepth = (NewDataType And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) Shr _
        FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION
    If NewDepth < 0 OrElse NewDepth >= FBLINT_SEMANTIC_FBC_DATATYPE_MAX_POINTER_LEVELS OrElse _
       PointerBase <> NewBase OrElse PointerDepth <> NewDepth + 1 Then Return 0
    Dim As LongInt PointerSubtype = EnumCanonicalSymbolId(ContractSymbols(PointerSymbol).SubTypeId)
    Dim As LongInt PointeeSubtype = EnumCanonicalSymbolId(NewSubtype)
    If PointerSubtype <> PointeeSubtype Then Return 0

    Dim As LongInt NewTypeRow = Schema27Find("Y", LTrim(Str(TypeModule)), LTrim(Str(NewBase)))
    If NewTypeRow = 0 Then FailureText = "boxed-local allocation type is unavailable": Return 0
    If NewDepth > 0 OrElse Schema27Value(NewTypeRow, 2) <> "type" Then
        If BoxedLocalPrimitiveSize(TypeModule, NewDataType, SizeBytes, TypeName, FailureText) = 0 Then Return 0
    Else
        If PointeeSubtype < 1 OrElse PointeeSubtype > UBound(ContractSymbols) OrElse _
           ContractSymbols(PointeeSubtype).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           ContractSymbols(PointeeSubtype).IsUnion Then Return 0
        If Schema27Value(Schema27Find("K", "symbol", LTrim(Str(PointeeSubtype)), _
           "layout-finalized"), 4) <> "1" Then Return 0
        SizeBytes = ContractSymbols(PointeeSubtype).ElementBytes
        If SizeBytes < 1 Then
            FailureText = "boxed-local aggregate size is invalid"
            Return 0
        End If
        Dim As String LifetimeFailure
        If NativeLifetimeNontrivialType(PointeeSubtype, TypeStates(), WorkLeft, LifetimeFailure) Then Return 0
        If Len(LifetimeFailure) Then
            FailureText = LifetimeFailure
            Return 0
        End If
        TypeName = ContractSymbols(PointeeSubtype).NameText
        If Len(TypeName) = 0 Then TypeName = "anonymous aggregate"
    End If
    Return (SizeBytes <= BOXED_LOCAL_STACK_LIMIT)
End Function

'' -------------------------------------------------------------------------
'' Raw owner use and escape closure
'' -------------------------------------------------------------------------

Private Function BoxedLocalCallId(ByVal ArgumentId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt CallId = ContractNodes(ArgumentId).ParentId
    Do While CallId > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse CallId > UBound(ContractNodes) Then Return 0
        If ContractNodes(CallId).ClassId <> BOXED_LOCAL_ARGUMENT_NODE Then Exit Do
        CallId = ContractNodes(CallId).ParentId
    Loop
    Return CallId
End Function

Private Function BoxedLocalPointeeUse(ByVal DereferenceId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt NodeId = DereferenceId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId = 0 Then Return -1
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then WorkLeft = -1: Return 0
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case BOXED_LOCAL_MEMBER_NODE
                Dim As LongInt MemberId = EnumCanonicalSymbolId(.SymbolId)
                If .LeftId <> NodeId OrElse MemberId < 1 OrElse MemberId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(MemberId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return 0
            Case BOXED_LOCAL_INDEX_NODE
                If .LeftId <> NodeId Then Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                If (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP, _
                 FBLINT_SEMANTIC_NODE_CLASS_IIF
                If (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                If .RightId = NodeId Then
                    Dim As LongInt TargetId = PointerFlowVariable(.LeftId, WorkLeft)
                    If TargetId > 0 AndAlso TargetId <= UBound(ContractSymbols) AndAlso _
                       (ContractSymbols(TargetId).Attributes And _
                        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) <> 0 Then Return 0
                End If
                Return -1
            Case BOXED_LOCAL_ARGUMENT_NODE
                Dim As LongInt CallId = BoxedLocalCallId(ParentId, WorkLeft)
                If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
                Return MemorySemanticByValue(ParentId, CallId, WorkLeft)
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF, FBLINT_SEMANTIC_NODE_CLASS_MEM, _
                 FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_CALL
                Return 0
            Case Else
                Return 0
            End Select
        End With
        NodeId = ParentId
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function BoxedLocalUsesClosed(ByVal PointerSymbol As LongInt, _
    ByVal AllocationNode As LongInt, ByRef Context As HeapLifetimeContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt InitializerLeft = ContractNodes(AllocationNode).LeftId
    If InitializerLeft < 1 OrElse InitializerLeft > UBound(ContractNodes) OrElse _
       PointerFlowVariable(InitializerLeft, WorkLeft) <> PointerSymbol Then
        FailureText = "boxed-local initializer target is unavailable"
        Return 0
    End If
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
           PointerFlowVariable(NodeId, WorkLeft) <> PointerSymbol Then Continue For
        If NodeId = InitializerLeft Then Continue For
        Dim As LongInt StatementRow = HeapLifetimeNodeStatement(NodeId)
        If StatementRow > 0 AndAlso StatementRow <= UBound(Context.ReleaseStatements) AndAlso _
           Context.ReleaseStatements(StatementRow) = HEAP_LIFETIME_RELEASE_STATEMENT_KNOWN Then Continue For
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) OrElse _
           ContractNodes(ParentId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF OrElse _
           ContractNodes(ParentId).ByteOffset <> 0 OrElse _
           ContractNodes(ParentId).LeftId <> NodeId OrElse _
           BoxedLocalPointeeUse(ParentId, WorkLeft) = 0 Then Return 0
    Next NodeId
    Return (WorkLeft >= 0)
End Function

Private Function BoxedLocalReleaseClosed(ByVal PointerSymbol As LongInt, _
    ByVal AllocationNode As LongInt, ByRef Context As HeapLifetimeContext, _
    ByRef WorkLeft As LongInt) As Integer

    If Context.LeakFindings(AllocationNode) Then Return 0
    Dim As LongInt ReleaseCount
    For NodeId As LongInt = 1 To UBound(Context.ReleaseTargets)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.ReleaseTargets(NodeId) <> PointerSymbol Then Continue For
        If Context.ReleaseFamilies(NodeId) <> MEMORY_FAMILY_SCALAR OrElse _
           Context.ReleaseFindings(NodeId) <> 0 Then Return 0
        Dim As LongInt RootId = ContractNodes(NodeId).RootId
        Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(RootId)))
        If NodeRow < 1 OrElse NodeRow > UBound(Schema27Rows) Then Return 0
        Dim As LongInt BlockSlot = Schema27Rows(NodeRow).WorkOrdinal
        If BlockSlot < 1 OrElse BlockSlot > UBound(Context.Reachable) Then Return 0
        If Context.Reachable(BlockSlot) Then ReleaseCount += 1
    Next NodeId
    Return (ReleaseCount > 0)
End Function

Private Function BoxedLocalOwner(ByVal PointerSymbol As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt

    With ContractSymbols(PointerSymbol)
        Dim As LongInt Excluded = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And Excluded) <> 0 OrElse .ArrayRank <> 0 Then Return 0
    End With
    Dim As String WriteText = Schema27Value(Schema27Find("K", "symbol", _
        LTrim(Str(PointerSymbol)), "direct-source-write"), 4)
    If Len(WriteText) = 0 Then
        FailureText = "boxed-local direct-write observation is unavailable"
        Return 0
    End If
    If WriteText <> "0" Then Return 0
    Dim As LongInt OwnerId = StackStorageOwner(PointerSymbol, WorkLeft)
    If OwnerId < 1 Then Return 0
    With ContractSymbols(OwnerId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" OrElse _
           .BodyStartLine < 1 OrElse .BodyHasOpaqueCode Then Return 0
    End With
    Return OwnerId
End Function

Private Function BoxedLocalMacroOwned(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As String SymbolText = LTrim(Str(SymbolId))
    Dim As LongInt RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Value(RowIndex, 2) = SymbolText Then Return -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Atomic collection and publication
'' -------------------------------------------------------------------------

Sub RunBoxedLocalChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-PERF-004"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "performance") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    If ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: boxed-local requires complete compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As String Required(0 To 7) = {"parsed-storage-families", "lowered-ast", _
        "direct-source-writes", "assignment-initializers", "variable-declaration-spellings", _
        "stable-primitive-type-abi-v1", "procedure-object-symbol-observations", _
        "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Required(Slot)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: complete boxed-local inputs are unavailable for " + RootPath
                Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal

    Dim As HeapLifetimeContext Context
    Dim As LongInt WorkLeft
    If CollectHeapLifetime(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    If WorkLeft > BOXED_LOCAL_WORK_LIMIT Then WorkLeft = BOXED_LOCAL_WORK_LIMIT
    Dim As UByte TypeStates()
    ReDim TypeStates(0 To UBound(ContractSymbols))
    Dim As BoxedLocalFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    Dim As String FailureText

    For AllocationNode As LongInt = 1 To UBound(Context.AllocationFamilies)
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Context.AllocationFamilies(AllocationNode) <> MEMORY_FAMILY_SCALAR Then Continue For
        Dim As LongInt PointerSymbol = PointerFlowVariable( _
            ContractNodes(AllocationNode).LeftId, WorkLeft)
        If PointerSymbol < 1 OrElse PointerSymbol > UBound(ContractSymbols) Then Continue For
        If ContractSymbols(PointerSymbol).InitializerAssignmentId <> AllocationNode Then Continue For
        If BoxedLocalOwner(PointerSymbol, WorkLeft, FailureText) = 0 Then Continue For
        If Len(FailureText) Then Exit For
        Dim As LongInt AllocationSymbol = BoxedLocalAllocationSymbol( _
            AllocationNode, WorkLeft, FailureText)
        If AllocationSymbol = 0 Then Exit For
        Dim As LongInt SizeBytes
        Dim As String TypeName
        If BoxedLocalPointee(AllocationSymbol, PointerSymbol, TypeStates(), _
           SizeBytes, TypeName, WorkLeft, FailureText) = 0 Then Continue For
        If Len(FailureText) Then Exit For
        If BoxedLocalUsesClosed(PointerSymbol, AllocationNode, Context, WorkLeft, FailureText) = 0 Then Continue For
        If Len(FailureText) Then Exit For
        If BoxedLocalReleaseClosed(PointerSymbol, AllocationNode, Context, WorkLeft) = 0 Then Continue For
        Dim As LongInt DeclarationIndex = ContractSymbols(PointerSymbol).FirstDeclaration - 1
        If DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount OrElse _
           ContractDeclarations(DeclarationIndex).NextDeclaration <> 0 Then
            ' Macro-created locals have no physical declaration boundary. Do
            ' not attribute the diagnostic to the invocation or macro body:
            ' either location would suggest an unsafe source-level rewrite.
            If BoxedLocalMacroOwned(PointerSymbol, WorkLeft) Then Continue For
            FailureText = "boxed-local declaration site is unavailable"
            Exit For
        End If
        If PendingCount >= BOXED_LOCAL_FINDING_LIMIT Then
            FailureText = "boxed-local finding limit exceeded"
            Exit For
        End If
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            .Path = ContractDeclarations(DeclarationIndex).SourcePath
            .LineNumber = ContractDeclarations(DeclarationIndex).LineNumber
            .ColumnNumber = ContractDeclarations(DeclarationIndex).StartColumn + 1
            .MessageText = "Local pointer '" + ContractSymbols(PointerSymbol).NameText + _
                "' owns one " + LTrim(Str(SizeBytes)) + "-byte compiler-trivial " + TypeName + _
                " value, is used only through that pointee, and is released without escape. " + _
                "Consider automatic storage to avoid the heap allocation; preserve initialization, " + _
                "allocation-failure, scope and release timing. No automatic rewrite is offered."
        End With
        PendingCount += 1
    Next AllocationNode
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "boxed-local work budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: boxed-local publication budget exceeded for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ContractReportAt RootPath, .Path, .LineNumber, .ColumnNumber - 1, _
                RuleId, "performance", .MessageText
        End With
    Next Slot
End Sub

#EndIf
'' end of fb_linter_boxed_local.bi
