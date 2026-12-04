' Project: fb-linter
' File: fb_linter_file_user_path_rules.bi
' Purpose: Review external String contents used as selected filesystem paths.
' Responsibilities: Actual input calls, descriptor writes and native predecessors.
' This file intentionally does NOT infer trust from names or certify sanitizers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_USER_PATH_RULES_BI
#Define FB_LINTER_FILE_USER_PATH_RULES_BI

Type FileUserPathContext
    Flow As FileBufferContext
    Aliases(Any) As LongInt
    Origins(Any) As LongInt
    NextOrigins(Any) As LongInt
End Type

' These runtime calls expose process arguments, environment values or stream
' input. Knowing their source does not prove an exploit or an invalid path.
' The diagnostic asks for an explicit validation or authorization policy.
Private Function FileUserPathInput(ByRef RuntimeText As String) As Integer
    Select Case RuntimeText
    Case "fb_Command", "fb_GetEnviron", "fb_FileStrInput", "fb_FileWstrInput": Return -1
    End Select
    Return 0
End Function

Private Function FileUserPathOutput(ByRef RuntimeText As String) As Integer
    Select Case RuntimeText
    Case "fb_InputString", "fb_InputWstr": Return 0
    Case "fb_LineInput", "fb_LineInputWstr", "fb_FileLineInput", "fb_FileLineInputWstr": Return 1
    End Select
    If FileBufferGet(RuntimeText) Then Return 2
    Return -1
End Function

Private Function FileUserPathKnown(ByVal NodeId As LongInt) As Integer
    Dim As String RuntimeText = FileCallRuntime(NodeId)
    If FileModePreserves(NodeId) OrElse FileUserPathInput(RuntimeText) OrElse FileUserPathOutput(RuntimeText) >= 0 Then Return -1
    If FilePathArgument(RuntimeText, 0) >= 0 Then Return -1
    Select Case RuntimeText
    Case "fb_FileClose", "fb_FileCloseAll", "fb_FileReset", "fb_FileResetEx", _
         "fb_WstrConcat", "fb_WstrConcatWA", "fb_WstrConcatAW", "fb_UStrConcat", _
         "fb_UStrInit", "fb_UStrAssign", "fb_UStrConcatAssign": Return -1
    End Select
    Return 0
End Function

Declare Function FileUserPathPrevious(ByVal Slot As LongInt, ByVal OwnerId As LongInt, _
    ByRef Context As FileUserPathContext, ByRef WorkLeft As LongInt, ByVal Depth As Integer) As Integer

' Follow native values, not text spelling. Only actual String concatenation
' and descriptor wrappers propagate this small input domain. An arbitrary
' source call or an unclassified transformation supplies no content proof.
Private Function FileUserPathValue(ByVal NodeId As LongInt, ByVal Slot As LongInt, _
    ByRef Context As FileUserPathContext, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    Dim As LongInt OwnerId = StringStorageDescriptor(NodeId, WorkLeft)
    If OwnerId > 0 AndAlso (ContractSymbols(OwnerId).DataTypeId And &H1FF) = 17 Then _
        Return FileUserPathPrevious(Slot, OwnerId, Context, WorkLeft, Depth + 1)
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then _
        Return FileUserPathValue(ContractNodes(NodeId).LeftId, Slot, Context, WorkLeft, Depth + 1)
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return FileUserPathValue(ContractNodes(NodeId).RightId, Slot, Context, WorkLeft, Depth + 1)
    Dim As String RuntimeText = FileCallRuntime(NodeId)
    If FileUserPathInput(RuntimeText) Then Return -1
    Select Case RuntimeText
    Case "fb_StrConcat"
        ' StrConcat has a destination descriptor followed by two source/size
        ' pairs. Source values occupy ordinals one and three, not the sizes.
        If FileUserPathValue(MemorySizeArgument(NodeId, 1, WorkLeft), Slot, Context, WorkLeft, Depth + 1) Then Return -1
        Return FileUserPathValue(MemorySizeArgument(NodeId, 3, WorkLeft), Slot, Context, WorkLeft, Depth + 1)
    Case "fb_StrAllocTempDescZEx", "fb_StrAllocTempDescF", "fb_StrAllocTempDescV", "fb_StrToWstr", "fb_WstrToStr"
        Return FileUserPathValue(MemorySizeArgument(NodeId, 0, WorkLeft), Slot, Context, WorkLeft, Depth + 1)
    Case "fb_UStrFromWstr", "fb_UStrFromBytes", "fb_UStrToStr", "fb_UStrToWstr"
        Return FileUserPathValue(MemorySizeArgument(NodeId, 0, WorkLeft), Slot, Context, WorkLeft, Depth + 1)
    Case "fb_WstrConcat", "fb_WstrConcatWA", "fb_WstrConcatAW"
        ' The mixed narrow/wide interfaces place a size after the narrow
        ' input. AW's wide source is ordinal two; WA's narrow source is one.
        Dim As Integer RightOrdinal = 1
        If RuntimeText = "fb_WstrConcatAW" Then RightOrdinal = 2
        If FileUserPathValue(MemorySizeArgument(NodeId, 0, WorkLeft), Slot, Context, WorkLeft, Depth + 1) Then Return -1
        Return FileUserPathValue(MemorySizeArgument(NodeId, RightOrdinal, WorkLeft), Slot, Context, WorkLeft, Depth + 1)
    End Select
    Return 0
End Function

' NAME can copy a String expression into a compiler temporary before passing
' its character pointer. The ARG receipt retains the original typed input;
' no guessed temporary lifetime or alias is needed to recover that input.
Private Function FileUserPathExpression(ByVal ExpressionRow As LongInt, ByVal Slot As LongInt, _
    ByRef Context As FileUserPathContext, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, Context.Origins(), Context.NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow < 1 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Context.Aliases(), WorkLeft)
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso SymbolId > 0 AndAlso _
       Schema27Value(OperandRow, 2) <> "binary" Then
        If ContractSymbols(SymbolId).OriginText = "runtime" Then
            Dim As String RuntimeText = ContractSymbols(SymbolId).AliasText
            Return FileUserPathInput(RuntimeText)
        End If
        Return 0
    End If
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
       StringStorageOwner(SymbolId) AndAlso (ContractSymbols(SymbolId).DataTypeId And &H1FF) = 17 Then _
        Return FileUserPathPrevious(Slot, SymbolId, Context, WorkLeft, Depth + 1)
    If Schema27Value(OperandRow, 2) <> "binary" OrElse Schema27Value(OperandRow, 3) <> "add" OrElse _
       (Schema27Number(ExpressionRow, 12) And &H1E0) <> 0 Then Return 0
    Select Case Schema27Number(ExpressionRow, 12) And &H1FF
    Case 4, 7, 17, 18, 26
    Case Else: Return 0
    End Select
    For FieldIndex As Integer = 4 To 5
        If FileUserPathExpression(Schema27Find("E", Schema27Value(OperandRow, FieldIndex)), _
            Slot, Context, WorkLeft, Depth + 1) Then Return -1
    Next FieldIndex
    Return 0
End Function

' A unique native predecessor chain supplies the most recent descriptor
' write. Merges, opaque flow, unknown calls and escaped descriptors leave it
' unknown. An ordinary literal reassignment ends the earlier input source.
' Depth is shared with value recursion so cyclic copies cannot recurse forever.
Function FileUserPathPrevious(ByVal Slot As LongInt, ByVal OwnerId As LongInt, _
    ByRef Context As FileUserPathContext, ByRef WorkLeft As LongInt, ByVal Depth As Integer) As Integer
    Dim As LongInt ProcedureId = ContractSymbols(OwnerId).OwnerId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    If Context.Flow.Escapes(OwnerId) OrElse ContractSymbols(ProcedureId).BodyHasOpaqueCode Then Return 0
    For StepIndex As Integer = Depth To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Flow.Incoming(Slot) <> 1 Then Return 0
        Dim As LongInt PreviousSlot = Context.Flow.Predecessors(Slot)
        If PreviousSlot < 1 OrElse Context.Flow.Blocks(PreviousSlot).PhaseRow <> Context.Flow.Blocks(Slot).PhaseRow OrElse _
           Context.Flow.Blocks(PreviousSlot).HasOpaqueFlow Then Return 0
        Slot = PreviousSlot
        Dim As LongInt WriteId
        Dim As Integer InputWrite, UnknownWrite
        Dim As LongInt NodeId = Context.Flow.FirstNodes(Slot)
        Do While NodeId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If FileBufferDeclaration(NodeId, OwnerId, WorkLeft) Then Return 0
            If ContractNodes(NodeId).ClassId = 12 AndAlso _
               StringStorageDescriptor(ContractNodes(NodeId).LeftId, WorkLeft) = OwnerId Then UnknownWrite = -1
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As String RuntimeText = FileCallRuntime(NodeId)
                If FileUserPathKnown(NodeId) = 0 Then UnknownWrite = -1
                Dim As Integer Ordinal = FileUserPathOutput(RuntimeText)
                If Ordinal >= 0 AndAlso StringStorageDescriptor(MemorySizeArgument(NodeId, Ordinal, WorkLeft), WorkLeft) = OwnerId Then InputWrite = -1
                If FileBufferWritesOwner(NodeId, OwnerId, WorkLeft) Then
                    If WriteId > 0 Then UnknownWrite = -1
                    WriteId = NodeId
                End If
            End If
            NodeId = Context.Flow.NextNodes(NodeId)
        Loop
        If UnknownWrite OrElse (InputWrite AndAlso WriteId > 0) Then Return 0
        If InputWrite Then Return -1
        If WriteId > 0 Then
            Dim As String RuntimeText = FileCallRuntime(WriteId)
            Select Case RuntimeText
            Case "fb_StrAssign", "fb_StrInit", "fb_WstrAssignToA", "fb_WstrAssignToA_Init"
                Return FileUserPathValue(MemorySizeArgument(WriteId, 2, WorkLeft), Slot, Context, WorkLeft, StepIndex + 1)
            Case "fb_StrConcatAssign", "fb_StrConcatByref"
                If FileUserPathValue(MemorySizeArgument(WriteId, 2, WorkLeft), Slot, Context, WorkLeft, StepIndex + 1) Then Return -1
                Return FileUserPathPrevious(Slot, OwnerId, Context, WorkLeft, StepIndex + 1)
            Case Else: Return 0
            End Select
        End If
    Next StepIndex
    Return 0
End Function

' The sink's own immutable descriptor argument is allowed. A local descriptor
' retained by another interface can change outside the observed predecessor
' chain, so no source is attributed to that storage afterward.
Private Sub FileUserPathEscapes(ByRef Context As FileUserPathContext, ByRef WorkLeft As LongInt)
    For OwnerId As LongInt = 0 To UBound(Context.Flow.Escapes)
        Context.Flow.Escapes(OwnerId) = 0
    Next OwnerId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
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
        If FileUserPathKnown(ParentId) = 0 Then Context.Flow.Escapes(OwnerId) = 1
    Next NodeId
End Sub

Sub RunFileUserPathChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-IO-013", "io") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: filesystem input provenance is unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As FileUserPathContext Context
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Flow.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: filesystem input flow " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Flow.Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: filesystem input reachability is incomplete for " + RootPath: Exit Sub
    FileBufferIndex Context.Flow, WorkLeft
    FileUserPathEscapes Context, WorkLeft
    Dim As LongInt MaxExpressionId
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), Context.Origins(), Context.NextOrigins(), WorkLeft
    ReDim Context.Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Context.Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 OrElse (Reachable(Slot) = 0 AndAlso UnknownPhases(PhaseRow) = 0) Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        For PathIndex As Integer = 0 To 1
            Dim As Integer Ordinal = FilePathArgument(RuntimeText, PathIndex)
            If Ordinal < 0 Then Exit For
            If FileUserPathExpression(MemorySemanticArgumentExpression(NodeId, Ordinal, WorkLeft), Slot, Context, WorkLeft) OrElse _
               FileUserPathValue(MemorySizeArgument(NodeId, Ordinal, WorkLeft), Slot, Context, WorkLeft) Then Context.Flow.Pending(NodeId) = 1
        Next PathIndex
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: filesystem input traversal budget exhausted for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Context.Flow.Pending)
        If Context.Flow.Pending(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL-IO-013", _
            "process or stream input contributes to a selected filesystem path; review path validation and authorization policy.", "io"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_user_path_rules.bi
