' Project: fb-linter
' File: fb_linter_file_session_rules.bi
' Purpose: Review selected FreeFile and Dir calls that share runtime state.
' Responsibilities: Local result identities, native predecessors and dominance.
' This file intentionally does NOT infer sessions from spelling or variable names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_SESSION_RULES_BI
#Define FB_LINTER_FILE_SESSION_RULES_BI

' Each accepted root owns this scratch context. Dynamic fields release their
' storage on return; findings are published only after the work budget passes.
Type FileSessionContext
    Blocks(Any) As CompilerControlBlock
    Predecessors(Any) As LongInt
    Incoming(Any) As UByte
    Events(Any) As LongInt
    Targets(Any) As LongInt
    Kinds(Any) As UByte
    UnknownSlots(Any) As UByte
    OpaquePhases(Any) As UByte
    InitialSearches(Any) As LongInt
    OtherWrites(Any) As UByte
    Pending(Any) As UByte
    Queue(Any) As LongInt
    Marks(Any) As LongInt
    Stamp As LongInt
End Type

#Include Once "fb_linter_file_session_flow.bi"

' -------------------------------------------------------------------------
' Direct local result storage
' -------------------------------------------------------------------------

Private Function FileSessionLocal(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 Then Return 0
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then _
        NodeId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
    If NodeId < 1 OrElse ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .OriginText <> "source" OrElse .StorageText <> "local" OrElse .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC)) <> 0 Then Return 0
        If (.DataTypeId And &H1E0) <> 0 OrElse .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(.OwnerId).BodyHasOpaqueCode Then Return 0
    End With
    Return SymbolId
End Function

Private Function FileSessionTargetFits(ByVal SymbolId As LongInt, ByVal KindValue As Integer) As Integer
    If SymbolId < 1 Then Return 0
    Dim As Integer TypeId = CInt(ContractSymbols(SymbolId).DataTypeId And &H1FF)
    If KindValue <> 1 Then Return (TypeId = 17)
    ' FreeFile returns an ordinary unit in the runtime's 1..255 domain.
    ' These integer types preserve that domain; Boolean and signed Byte do not.
    Select Case TypeId
    Case 3, 5, 6, 8, 9, 11 To 14: Return -1
    End Select
    Return 0
End Function

Private Function FileSessionDestination(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt ChildId = CallId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ChildId < 1 Then Return 0
        Dim As LongInt ParentId = ContractNodes(ChildId).ParentId
        If ParentId < 1 Then Return 0
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, 22 ' AST_NODECLASS_ARG chains retain the selected parent call.
                ChildId = ParentId
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                If .RightId <> ChildId Then Return 0
                Return FileSessionLocal(.LeftId, WorkLeft)
            Case FBLINT_SEMANTIC_NODE_CLASS_CALL
                Dim As String RuntimeText = FileCallRuntime(ParentId)
                If RuntimeText <> "fb_StrAssign" AndAlso RuntimeText <> "fb_StrInit" Then Return 0
                If MemorySemanticUnwrap(MemorySizeArgument(ParentId, 2, WorkLeft), WorkLeft) <> CallId Then Return 0
                Return FileSessionLocal(MemorySizeArgument(ParentId, 0, WorkLeft), WorkLeft)
            Case Else: Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function FileSessionKind(ByVal CallId As LongInt, ByRef RuntimeText As String, _
    ByRef WorkLeft As LongInt) As Integer
    Select Case RuntimeText
    Case "fb_FileFree": Return 1
    Case "fb_DirNext", "fb_DirNext64": Return 3
    Case "fb_Dir", "fb_Dir64"
        Dim As LongInt ValueRow = NumericSemanticValue(MemorySemanticArgumentExpression(CallId, 0, WorkLeft))
        Dim As String KindText = Schema27Value(ValueRow, 3)
        If KindText <> "bytes" AndAlso KindText <> "wide-units" Then Return 4
        If Len(Schema27Value(ValueRow, 4)) = 0 Then Return 3
        Return 2
    End Select
    Return 0
End Function

' -------------------------------------------------------------------------
' Executable events and native graph queries
' -------------------------------------------------------------------------

Private Sub FileSessionIndex(ByRef Context As FileSessionContext, ByRef WorkLeft As LongInt)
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
    For Slot As LongInt = 1 To UBound(Context.Blocks)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        FileSessionIncoming Slot, Context.Blocks(Slot).TerminalTarget, Context
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 Then Continue For
        If Context.Blocks(Slot).HasOpaqueFlow Then Context.OpaquePhases(PhaseRow) = 1
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Dim As Integer KindValue = FileSessionKind(NodeId, RuntimeText, WorkLeft)
        If KindValue Then
            Dim As LongInt TargetId = FileSessionDestination(NodeId, WorkLeft)
            If Context.Events(Slot) > 0 OrElse FileSessionTargetFits(TargetId, KindValue) = 0 Then
                Context.UnknownSlots(Slot) = 1
            Else
                Context.Events(Slot) = NodeId: Context.Kinds(Slot) = CUByte(KindValue): Context.Targets(Slot) = TargetId
                If KindValue = 2 Then
                    If Context.InitialSearches(TargetId) = 0 Then Context.InitialSearches(TargetId) = Slot Else Context.InitialSearches(TargetId) = -1
                End If
            End If
        ElseIf Left(RuntimeText, 6) <> "fb_Str" AndAlso Left(RuntimeText, 7) <> "fb_Wstr" AndAlso _
               Left(RuntimeText, 7) <> "fb_UStr" AndAlso Left(RuntimeText, 8) <> "fb_Print" AndAlso _
               RuntimeText <> "fb_ErrorGetNum" AndAlso RuntimeText <> "fb_ErrorSetNum" AndAlso _
               RuntimeText <> "fb_ErrorThrowAt" Then
            Context.UnknownSlots(Slot) = 1
            ' Source/indirect calls may replace a thread's directory context.
            ' No interprocedural effect summary is assumed for them.
            If Len(RuntimeText) = 0 Then Context.OpaquePhases(PhaseRow) = 1
        End If
    Next NodeId
End Sub

' A later ordinary String assignment changes the meaning of a reused result
' variable. Keep the directory recommendation on locals written only by the
' observed search and continuation calls, rather than guessing their intent.
Private Sub FileSessionOtherWrites(ByRef Context As FileSessionContext, ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Select Case RuntimeText
        Case "fb_StrAssign", "fb_StrInit", "fb_StrConcatAssign", "fb_StrConcatByref", "fb_WstrAssignToA", "fb_WstrAssignToA_Init"
            Dim As LongInt TargetId = FileSessionLocal(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            If TargetId < 1 OrElse Context.InitialSearches(TargetId) < 1 Then Continue For
            Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
            If Slot < 1 Then Continue For
            If Context.Targets(Slot) = TargetId AndAlso (Context.Kinds(Slot) = 2 OrElse Context.Kinds(Slot) = 3) AndAlso _
               MemorySemanticUnwrap(MemorySizeArgument(NodeId, 2, WorkLeft), WorkLeft) = Context.Events(Slot) Then Continue For
            Context.OtherWrites(TargetId) = 1
        End Select
    Next NodeId
End Sub

Private Function FileSessionPrevious(ByVal Slot As LongInt, ByRef Context As FileSessionContext, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot < 1 OrElse Context.Incoming(Slot) <> 1 Then Return 0
        Slot = Context.Predecessors(Slot)
        If Context.UnknownSlots(Slot) Then Return 0
        If Context.Events(Slot) > 0 Then Return Slot
    Next Depth
    Return 0
End Function

' A search assignment dominates a later event when removing that assignment
' makes the later event unreachable from the native procedure entry. Marking
' the omitted block before queueing successors also handles loop back edges.
Private Function FileSessionDominates(ByVal SearchSlot As LongInt, ByVal UseSlot As LongInt, _
    ByRef Context As FileSessionContext, ByRef WorkLeft As LongInt) As Integer
    If SearchSlot < 1 OrElse UseSlot < 1 OrElse SearchSlot = UseSlot Then Return 0
    Dim As LongInt PhaseRow = Context.Blocks(UseSlot).PhaseRow
    If Context.Blocks(SearchSlot).PhaseRow <> PhaseRow OrElse Context.OpaquePhases(PhaseRow) Then Return 0
    Dim As LongInt EntrySlot = SearchSlot
    Do While EntrySlot > 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Blocks(EntrySlot - 1).PhaseRow <> PhaseRow Then Exit Do
        EntrySlot -= 1
    Loop
    Context.Stamp += 1
    If CompilerControlReaches(Context.Blocks(), EntrySlot, UseSlot, Context.Queue(), Context.Marks(), _
        Context.Stamp, WorkLeft) <> 1 Then Return 0
    Context.Stamp += 1
    Context.Marks(SearchSlot) = Context.Stamp
    If SearchSlot = EntrySlot Then Return -1
    Dim As LongInt Count, ReadIndex
    Dim As Integer HasUnknown
    ControlFlowQueue EntrySlot, Context.Queue(), Context.Marks(), Context.Stamp, Count, WorkLeft
    Do While ReadIndex < Count AndAlso WorkLeft >= 0
        Dim As LongInt Slot = Context.Queue(ReadIndex): ReadIndex += 1
        If Context.Blocks(Slot).PhaseRow <> PhaseRow Then Continue Do
        If Slot = UseSlot Then Return 0
        If QueueCompilerControlSuccessors(Context.Blocks(), Slot, Context.Queue(), Context.Marks(), _
            Context.Stamp, Count, HasUnknown, WorkLeft) = 0 Then Return 0
    Loop
    Return (WorkLeft >= 0 AndAlso HasUnknown = 0)
End Function

Sub RunFileSessionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-IO-017", "io") = 0 AndAlso RuleIsEnabled("FBL-IO-018", "io") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected file-session inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As FileSessionContext Context
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt FlowWork, BlockCount
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: file-session " + FailureText + " for " + RootPath
        Exit Sub
    End If
    WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
    FileSessionTerminalBranches Context, WorkLeft
    ReDim Context.Predecessors(0 To BlockCount): ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Events(0 To BlockCount): ReDim Context.Targets(0 To BlockCount): ReDim Context.Kinds(0 To BlockCount)
    ReDim Context.UnknownSlots(0 To BlockCount): ReDim Context.OpaquePhases(0 To Schema27RowCount)
    ReDim Context.InitialSearches(0 To UBound(ContractSymbols)): ReDim Context.Pending(0 To UBound(ContractNodes))
    ReDim Context.OtherWrites(0 To UBound(ContractSymbols))
    ReDim Context.Queue(0 To BlockCount): ReDim Context.Marks(0 To BlockCount)
    FileSessionIndex Context, WorkLeft
    FileSessionOtherWrites Context, WorkLeft
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.UnknownSlots(Slot) OrElse Context.OpaquePhases(Context.Blocks(Slot).PhaseRow) Then Continue For
        If Context.Kinds(Slot) <> 1 AndAlso Context.Kinds(Slot) <> 3 Then Continue For
        Dim As LongInt PreviousSlot = FileSessionPrevious(Slot, Context, WorkLeft)
        If PreviousSlot < 1 OrElse Context.Targets(PreviousSlot) = Context.Targets(Slot) Then Continue For
        If Context.Kinds(Slot) = 1 AndAlso Context.Kinds(PreviousSlot) = 1 Then
            Context.Pending(Context.Events(Slot)) = 1
        ElseIf Context.Kinds(Slot) = 3 AndAlso Context.Kinds(PreviousSlot) = 2 AndAlso Context.OtherWrites(Context.Targets(Slot)) = 0 Then
            If FileSessionDominates(Context.InitialSearches(Context.Targets(Slot)), PreviousSlot, Context, WorkLeft) Then Context.Pending(Context.Events(Slot)) = 2
        End If
    Next Slot
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: file-session traversal budget exhausted for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Context.Pending)
        If Context.Pending(NodeId) = 1 Then MemorySemanticReport RootPath, NodeId, "FBL-IO-017", _
            "consecutive selected FreeFile results are stored in different locals without reserving a file unit; both can receive the same number.", "io"
        If Context.Pending(NodeId) = 2 Then MemorySemanticReport RootPath, NodeId, "FBL-IO-018", _
            "selected Dir continuation is stored in an earlier search's local after another mask replaced the thread's directory search.", "io"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_session_rules.bi
