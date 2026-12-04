' Project: fb-linter
' File: fb_linter_file_buffer_rules.bi
' Purpose: Review filesystem-sized String allocation and empty GET storage.
' Responsibilities: Native size contributions, local descriptors and predecessors.
' This file intentionally does NOT infer buffer capacity from variable names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_BUFFER_RULES_BI
#Define FB_LINTER_FILE_BUFFER_RULES_BI

Type FileBufferContext
    Blocks(Any) As CompilerControlBlock
    Predecessors(Any) As LongInt
    Incoming(Any) As UByte
    FirstNodes(Any) As LongInt
    NextNodes(Any) As LongInt
    Escapes(Any) As UByte
    Pending(Any) As UByte
End Type

' -------------------------------------------------------------------------
' Allocation count contribution
' -------------------------------------------------------------------------

Private Function FileBufferSize(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            Return (FileCallRuntime(NodeId) = "fb_FileSize")
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Dim As ConversionNumericType SelectedType
            Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
            ' A selected integer of at most sixteen bits bounds the request
            ' to at most 65535 characters. Larger conversions retain the
            ' uncapped file-size policy; allocation success remains unknown.
            If NumericSemanticType(.DataTypeId, .SubTypeId, SelectedType, Schema27Rows(NodeRow).ModuleOrdinal) Then
                If SelectedType.IsFloating = 0 AndAlso SelectedType.BitWidth <= 16 Then Return 0
            End If
            Return FileBufferSize(.LeftId, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            Select Case .OperatorText
            Case "add", "subtract", "multiply", "divide", "integer-divide"
            Case Else: Return 0
            End Select
            If .OperatorText = "multiply" Then
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                If MemorySizeInteger(MemorySemanticUnwrap(.LeftId, WorkLeft), Magnitude, NegativeValue) AndAlso Magnitude = 0 Then Return 0
                If MemorySizeInteger(MemorySemanticUnwrap(.RightId, WorkLeft), Magnitude, NegativeValue) AndAlso Magnitude = 0 Then Return 0
            End If
            If FileBufferSize(.LeftId, WorkLeft, Depth + 1) Then Return -1
            Return FileBufferSize(.RightId, WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Private Function FileBufferGet(ByRef RuntimeText As String) As Integer
    Select Case RuntimeText
    Case "fb_FileGetStr", "fb_FileGetStrLarge", "fb_FileGetStrIOB", "fb_FileGetStrLargeIOB": Return -1
    End Select
    Return 0
End Function

Private Function FileBufferKnownRuntime(ByRef RuntimeText As String) As Integer
    If FileBufferGet(RuntimeText) Then Return -1
    Select Case RuntimeText
    Case "fb_StrInit", "fb_StrAssign", "fb_StrDelete", "fb_StrSwap", "fb_StrAssignMid", "fb_StrLeftSelf", _
         "fb_StrConcatAssign", "fb_StrConcatByref", "fb_WstrAssignToA", "fb_WstrAssignToA_Init", _
         "fb_StrAllocTempDescZEx", "fb_StrAllocTempDescF", "fb_StrAllocTempDescV", "fb_StrConcat", _
         "fb_StrLen", "fb_StrCompare", "fb_WstrToStr", "fb_StrToWstr", "fb_WstrDelete", _
         "fb_SPACE", "fb_WstrSpace", "fb_StrFill1", "fb_StrFill2", "fb_WstrFill1", "fb_WstrFill2", _
         "fb_FileSize", "fb_ErrorGetNum", "fb_ErrorSetNum", "fb_PrintString", "fb_PrintWstr": Return -1
    End Select
    Return 0
End Function

' DECL's actual descriptor zero-fill establishes an empty dynamic String.
' DIM spelling alone does not: constructor inputs, aliases and static storage
' have different lifetime and initialization contracts.
Private Function FileBufferDeclaration(ByVal NodeId As LongInt, ByVal OwnerId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If ContractNodes(NodeId).ClassId <> 24 OrElse ContractNodes(NodeId).SymbolId <> OwnerId Then Return 0
    Dim As LongInt MemoryId = ContractNodes(NodeId).LeftId
    If MemoryId < 1 OrElse ContractNodes(MemoryId).ClassId <> 12 OrElse _
       ContractNodes(MemoryId).MemoryOperation <> "fill" OrElse ContractNodes(MemoryId).FillByte <> 0 Then Return 0
    If StringStorageDescriptor(ContractNodes(MemoryId).LeftId, WorkLeft) <> OwnerId Then Return 0
    Dim As ULongInt ByteCount
    Dim As Integer NegativeValue
    Return (MemorySizeInteger(MemorySemanticUnwrap(ContractNodes(MemoryId).RightId, WorkLeft), ByteCount, NegativeValue) AndAlso _
        NegativeValue = 0 AndAlso ByteCount = CULngInt(ContractSymbols(OwnerId).ElementBytes) AndAlso ByteCount > 0)
End Function

' -------------------------------------------------------------------------
' Unique predecessor and descriptor-write proof
' -------------------------------------------------------------------------

Private Sub FileBufferIndex(ByRef Context As FileBufferContext, ByRef WorkLeft As LongInt)
    ReDim Context.Predecessors(0 To UBound(Context.Blocks)): ReDim Context.Incoming(0 To UBound(Context.Blocks))
    ReDim Context.FirstNodes(0 To UBound(Context.Blocks)): ReDim Context.NextNodes(0 To UBound(ContractNodes))
    ReDim Context.Escapes(0 To UBound(ContractSymbols)): ReDim Context.Pending(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("CE")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt SourceSlot = Schema27Rows(Schema27Find("CB", Schema27Value(RowIndex, 2))).WorkOrdinal
        Dim As LongInt TargetSlot = Schema27Rows(RowIndex).WorkValue
        If SourceSlot > 0 AndAlso TargetSlot > 0 Then
            If Context.Incoming(TargetSlot) = 0 Then
                Context.Incoming(TargetSlot) = 1: Context.Predecessors(TargetSlot) = SourceSlot
            ElseIf Context.Predecessors(TargetSlot) <> SourceSlot Then
                Context.Incoming(TargetSlot) = 2
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 Then Continue For
        Context.NextNodes(NodeId) = Context.FirstNodes(Slot): Context.FirstNodes(Slot) = NodeId
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Continue For
        Dim As LongInt OwnerId = StringStorageDescriptor(NodeId, WorkLeft)
        If OwnerId < 1 OrElse ArrayLoopInitializationAddress(NodeId, OwnerId) Then Continue For
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            WorkLeft -= 1
            If WorkLeft < 0 OrElse ParentId < 1 Then Exit For
            Select Case ContractNodes(ParentId).ClassId
            Case 5, 22: ParentId = ContractNodes(ParentId).ParentId
            Case Else: Exit For
            End Select
        Next Depth
        Dim As String RuntimeText = FileCallRuntime(ParentId)
        If FileBufferKnownRuntime(RuntimeText) = 0 Then Context.Escapes(OwnerId) = 1
    Next NodeId
End Sub

Private Function FileBufferWritesOwner(ByVal NodeId As LongInt, ByVal OwnerId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer MutationKind = StringStorageRuntime(NodeId)
    If MutationKind = 0 Then Return 0
    If StringStorageDescriptor(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft) = OwnerId Then Return -1
    ' fb_StrSwap's second descriptor is ordinal three, after the first
    ' descriptor's size/fill arguments. Both sides can replace empty storage.
    If MutationKind = 2 Then Return (StringStorageDescriptor(MemorySizeArgument(NodeId, 3, WorkLeft), WorkLeft) = OwnerId)
    Return 0
End Function

' Return one only for a proved empty descriptor. Unknown writes, retained
' addresses and opaque/merged flow stop the proof. GET does not resize a
' descriptor: file_getstr.c rejects an empty destination instead of allocating.
Private Function FileBufferEmpty(ByVal Slot As LongInt, ByVal OwnerId As LongInt, _
    ByRef Context As FileBufferContext, ByRef WorkLeft As LongInt) As Integer
    If Context.Escapes(OwnerId) Then Return 0
    If ContractSymbols(OwnerId).OwnerId < 1 OrElse ContractSymbols(ContractSymbols(OwnerId).OwnerId).BodyHasOpaqueCode Then Return 0
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Incoming(Slot) <> 1 Then Return 0
        Dim As LongInt PreviousSlot = Context.Predecessors(Slot)
        If PreviousSlot < 1 OrElse Context.Blocks(PreviousSlot).PhaseRow <> Context.Blocks(Slot).PhaseRow OrElse _
           Context.Blocks(PreviousSlot).HasOpaqueFlow Then Return 0
        Slot = PreviousSlot
        Dim As Integer EmptyWrite, UnknownWrite
        Dim As LongInt NodeId = Context.FirstNodes(Slot)
        Do While NodeId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If FileBufferDeclaration(NodeId, OwnerId, WorkLeft) Then EmptyWrite = -1
            If ContractNodes(NodeId).ClassId = 12 AndAlso _
               StringStorageDescriptor(ContractNodes(NodeId).LeftId, WorkLeft) = OwnerId Then
                Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
                If ParentId < 1 OrElse FileBufferDeclaration(ParentId, OwnerId, WorkLeft) = 0 Then UnknownWrite = -1
            End If
            Dim As String RuntimeText = FileCallRuntime(NodeId)
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                If FileBufferKnownRuntime(RuntimeText) = 0 Then UnknownWrite = -1
                If FileBufferWritesOwner(NodeId, OwnerId, WorkLeft) Then
                    Dim As String Contents
                    If (RuntimeText = "fb_StrInit" OrElse RuntimeText = "fb_StrAssign" OrElse RuntimeText = "fb_WstrAssignToA" OrElse _
                        RuntimeText = "fb_WstrAssignToA_Init") AndAlso FileCallAsciiArgument(NodeId, 2, Contents, WorkLeft) AndAlso Len(Contents) = 0 Then
                        EmptyWrite = -1
                    Else
                        UnknownWrite = -1
                    End If
                End If
            End If
            NodeId = Context.NextNodes(NodeId)
        Loop
        If UnknownWrite Then Return 0
        If EmptyWrite Then Return -1
    Next Depth
    Return 0
End Function

Sub RunFileBufferChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-IO-010", "io") = 0 AndAlso RuleIsEnabled("FBL-IO-011", "io") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected file buffer inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As FileBufferContext Context
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: file buffer " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: file buffer reachability is incomplete for " + RootPath: Exit Sub
    End If
    FileBufferIndex Context, WorkLeft
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 OrElse (Reachable(Slot) = 0 AndAlso UnknownPhases(PhaseRow) = 0) Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Select Case RuntimeText
        Case "fb_SPACE", "fb_WstrSpace", "fb_StrFill1", "fb_StrFill2", "fb_WstrFill1", "fb_WstrFill2"
            If FileBufferSize(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft) Then Context.Pending(NodeId) = 1
        Case Else
            If FileBufferGet(RuntimeText) = 0 Then Continue For
            Dim As LongInt OwnerId = StringStorageDescriptor(MemorySizeArgument(NodeId, 2, WorkLeft), WorkLeft)
            If OwnerId < 1 OrElse (ContractSymbols(OwnerId).DataTypeId And &H1FF) <> 17 Then Continue For
            If Slot > 0 AndAlso FileBufferEmpty(Slot, OwnerId, Context, WorkLeft) Then Context.Pending(NodeId) = 2
        End Select
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: file buffer traversal budget exhausted for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Context.Pending)
        If Context.Pending(NodeId) = 1 Then MemorySemanticReport RootPath, NodeId, "FBL-IO-010", _
            "selected String allocation count includes the file's uncapped size; review a bounded read policy.", "io"
        If Context.Pending(NodeId) = 2 Then MemorySemanticReport RootPath, NodeId, "FBL-IO-011", _
            "selected GET destination is a compiler-proved empty dynamic String; size the destination before reading.", "io"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_buffer_rules.bi
