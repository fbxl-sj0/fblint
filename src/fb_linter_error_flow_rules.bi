' Project: fb-linter error flow policies
' File: fb_linter_error_flow_rules.bi
' Purpose: Review error observations and snapshots along native procedure paths.
' Responsibilities: Selected handler entries, ERR stores, I/O and output effects.
' This file intentionally does NOT guess handler roles or logging calls from names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ERROR_FLOW_RULES_BI
#Define FB_LINTER_ERROR_FLOW_RULES_BI

' Snapshot alternatives describe whether a handler has stored the original ERR
' before an observed output/cleanup operation. They do not prove that callers
' subsequently use that saved value. Union preserves an unsaved branch at joins.
Const ERROR_SNAPSHOT_FRESH As UByte = 1
Const ERROR_SNAPSHOT_SAVED As UByte = 2
Const ERROR_SNAPSHOT_CLOBBERED As UByte = 4

' ERR context alternatives combine handler scope with the immediate I/O window.
' Ordinary entry starts stale. Installing/clearing a handler is a native SOP;
' another executable root expires the I/O window, while labels/debug do not.
Const ERROR_CONTEXT_STALE As UByte = 1
Const ERROR_CONTEXT_IO As UByte = 2
Const ERROR_CONTEXT_HANDLER As UByte = 4
Const ERROR_CONTEXT_HANDLER_IO As UByte = 8

Private Function ErrorFlowFilesystem(ByRef RuntimeText As String) As Integer
    Return Left(RuntimeText, 11) = "fb_FileOpen" OrElse Left(RuntimeText, 10) = "fb_FileGet" OrElse _
        Left(RuntimeText, 10) = "fb_FilePut" OrElse Left(RuntimeText, 12) = "fb_FileInput" OrElse _
        Left(RuntimeText, 16) = "fb_FileLineInput" OrElse Schema20Choice(RuntimeText, _
        "|fb_FileClose|fb_FileCloseAll|fb_FileKill|fb_FileRename|fb_RmDir|fb_MkDir|fb_ChDir|")
End Function

Private Function ErrorFlowSnapshotStore(ByVal RootId As LongInt, Pending() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt PendingCount, CurrentId = RootId
    Do
        If CurrentId = 0 Then
            If PendingCount = 0 Then Exit Do
            PendingCount -= 1
            CurrentId = Pending(PendingCount)
        End If
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If CurrentId < 1 OrElse CurrentId > UBound(ContractNodes) Then
            CurrentId = 0
            Continue Do
        End If
        ' DIM initialization is a LINK of the declaration and its typed store.
        ' Both LINK children execute. Conditional expression arms do not prove a
        ' snapshot on every path and are deliberately left to the graph joins.
        If ContractNodes(CurrentId).ClassId = 15 Then
            Dim As LongInt LeftId = ContractNodes(CurrentId).LeftId
            Dim As LongInt RightId = ContractNodes(CurrentId).RightId
            If RightId > 0 Then
                If PendingCount > UBound(Pending) Then
                    Dim As LongInt Capacity = UBound(Pending) + 1
                    Dim As LongInt MaximumCount = UBound(ContractNodes) + 1
                    If Capacity >= MaximumCount Then WorkLeft = -1: Return 0
                    Dim As LongInt NewCount = Capacity * 2
                    If NewCount > MaximumCount Then NewCount = MaximumCount
                    If PendingCount >= NewCount Then WorkLeft = -1: Return 0
                    ReDim Preserve Pending(0 To NewCount - 1)
                End If
                Pending(PendingCount) = RightId
                PendingCount += 1
            End If
            CurrentId = LeftId
            Continue Do
        End If
        If ContractNodes(CurrentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt TargetId = MemorySemanticUnwrap(ContractNodes(CurrentId).LeftId, WorkLeft)
            Dim As LongInt ValueId = MemorySemanticUnwrap(ContractNodes(CurrentId).RightId, WorkLeft)
            If TargetId > 0 AndAlso TargetId <= UBound(ContractNodes) AndAlso _
               ValueId > 0 AndAlso ValueId <= UBound(ContractNodes) AndAlso _
               ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt SymbolId = ContractNodes(TargetId).SymbolId
                If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) AndAlso _
                   ContractSymbols(SymbolId).OriginText = "source" AndAlso _
                   FileCallRuntime(ValueId) = "fb_ErrorGetNum" Then Return -1
            End If
        End If
        CurrentId = 0
    Loop
    Return 0
End Function

' The ring holds at most one pending item per block. Incoming alternatives
' only grow; each of the seven state bits can cause at most one new visit.
Private Sub ErrorFlowQueue(ByVal Slot As LongInt, ByVal SnapshotBits As UByte, ByVal ContextBits As UByte, _
    Snapshots() As UByte, Contexts() As UByte, Queued() As UByte, Queue() As LongInt, _
    ByRef Head As LongInt, ByRef Tail As LongInt, ByRef WorkLeft As LongInt)
    WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
    If Slot < 1 OrElse Slot > UBound(Snapshots) Then Exit Sub
    If (Snapshots(Slot) Or SnapshotBits) = Snapshots(Slot) AndAlso _
       (Contexts(Slot) Or ContextBits) = Contexts(Slot) Then Exit Sub
    Snapshots(Slot) Or= SnapshotBits: Contexts(Slot) Or= ContextBits
    If Queued(Slot) Then Exit Sub
    Dim As LongInt NextTail = Tail + 1
    If NextTail > UBound(Queue) Then NextTail = 0
    If NextTail = Head Then WorkLeft = -1: Exit Sub
    Queue(Tail) = Slot: Tail = NextTail: Queued(Slot) = 1
End Sub

Private Function ErrorFlowContext(ByVal Bits As UByte, ByVal OperationKind As UByte, _
    ByVal HasIo As Integer, ByVal IsTransparent As Integer) As UByte
    If OperationKind = HANDLER_OPERATION_ERROR Then
        Bits = IIf(Bits And (ERROR_CONTEXT_STALE Or ERROR_CONTEXT_HANDLER), ERROR_CONTEXT_HANDLER, 0) Or _
            IIf(Bits And (ERROR_CONTEXT_IO Or ERROR_CONTEXT_HANDLER_IO), ERROR_CONTEXT_HANDLER_IO, 0)
    ElseIf OperationKind = HANDLER_OPERATION_OTHER Then
        ' The caller passes this operation only for on-error-clear.
        Bits = IIf(Bits And (ERROR_CONTEXT_STALE Or ERROR_CONTEXT_HANDLER), ERROR_CONTEXT_STALE, 0) Or _
            IIf(Bits And (ERROR_CONTEXT_IO Or ERROR_CONTEXT_HANDLER_IO), ERROR_CONTEXT_IO, 0)
    End If
    If IsTransparent Then Return Bits
    Dim As UByte ResultBits
    If Bits And (ERROR_CONTEXT_STALE Or ERROR_CONTEXT_IO) Then _
        ResultBits Or= IIf(HasIo, ERROR_CONTEXT_IO, ERROR_CONTEXT_STALE)
    If Bits And (ERROR_CONTEXT_HANDLER Or ERROR_CONTEXT_HANDLER_IO) Then _
        ResultBits Or= IIf(HasIo, ERROR_CONTEXT_HANDLER_IO, ERROR_CONTEXT_HANDLER)
    Return ResultBits
End Function

Sub RunSemanticErrorFlowChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse (RuleIsEnabled("FBL613", "control-flow") = 0 AndAlso _
        RuleIsEnabled("FBL-ERR-003", "err") = 0 AndAlso RuleIsEnabled("FBL-ERR-010", "err") = 0) Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: error flow requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, WorkLeft
    Dim As String FailureText, FailureStage = "control-flow indexing"
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: error flow " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Operations(), Targets(), Clears()
    FailureStage = "handler input indexing"
    If IndexHandlerOperations(Operations(), WorkLeft) = 0 OrElse _
        IndexHandlerTargets(Blocks(), BlockCount, Operations(), Targets(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: error flow handler inputs are incomplete for " + RootPath: Exit Sub
    End If
    ReDim Clears(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("SOP")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "on-error-clear" Then Clears(Schema27Find("ST", Schema27Value(RowIndex, 1))) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As UByte Snapshots(), Contexts(), Queued(), Saved(), Io(), Stops(), EmptyRoots()
    Dim As LongInt Queue(), Reads(), Outputs(), Cleanup(), NodeBlocks()
    Dim As LongInt SnapshotStack()
    ReDim SnapshotStack(0 To 15)
    ReDim Snapshots(0 To BlockCount), Contexts(0 To BlockCount), Queued(0 To BlockCount)
    ReDim Saved(0 To BlockCount), Io(0 To BlockCount), Stops(0 To BlockCount), EmptyRoots(0 To BlockCount)
    ReDim Queue(0 To BlockCount), Reads(0 To BlockCount), Outputs(0 To BlockCount), Cleanup(0 To BlockCount)
    ReDim NodeBlocks(0 To UBound(ContractNodes))
    FailureStage = "native call indexing"
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        NodeBlocks(NodeId) = Slot
        If Slot < 1 OrElse ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        If RuntimeText = "fb_ErrorGetNum" AndAlso FileStatusDiscarded(NodeId, WorkLeft) = 0 Then Reads(Slot) = NodeId
        If Left(RuntimeText, 8) = "fb_Print" OrElse Left(RuntimeText, 8) = "fb_Write" Then Outputs(Slot) = NodeId
        If RuntimeText = "fb_FileClose" OrElse RuntimeText = "fb_FileCloseAll" Then Cleanup(Slot) = NodeId
        If ErrorFlowFilesystem(RuntimeText) Then Io(Slot) = 1
        If Schema20Choice(RuntimeText, "|fb_ErrorResume|fb_ErrorResumeNext|fb_End|") Then Stops(Slot) = 1
    Next NodeId
    Dim As LongInt Head, Tail
    FailureStage = "snapshot indexing"
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Schema27Number(Blocks(Slot).PhaseRow, 4) <> 1 Then Continue For
        Select Case Blocks(Slot).KindText
        Case "debug", "label", "scope-begin", "scope-end", "declaration": EmptyRoots(Slot) = 1
        End Select
        Saved(Slot) = Abs(ErrorFlowSnapshotStore(Schema27Number(Blocks(Slot).NodeRow, 1), _
            SnapshotStack(), WorkLeft))
        If Schema27Number(Blocks(Slot).RowIndex, 3) = 0 Then _
            ErrorFlowQueue Slot, 0, ERROR_CONTEXT_STALE, Snapshots(), Contexts(), Queued(), Queue(), Head, Tail, WorkLeft
        If Blocks(Slot).KindText = "label" Then
            Dim As LongInt SymbolId = Schema27Number(Blocks(Slot).NodeRow, 9)
            If SymbolId > 0 AndAlso SymbolId <= UBound(Targets) AndAlso (Targets(SymbolId) And HANDLER_FALLTHROUGH_ERROR) Then _
                ErrorFlowQueue Slot, ERROR_SNAPSHOT_FRESH, ERROR_CONTEXT_HANDLER, Snapshots(), Contexts(), Queued(), Queue(), Head, Tail, WorkLeft
        End If
    Next Slot
    ' Propagation completes before findings are staged. A later incoming path
    ' may add an unsaved/stale alternative that was absent at the first visit.
    FailureStage = "path propagation"
    Do While Head <> Tail AndAlso WorkLeft >= 0
        Dim As LongInt Slot = Queue(Head)
        Head += 1: If Head > UBound(Queue) Then Head = 0
        Queued(Slot) = 0
        Dim As UByte SnapshotBits = Snapshots(Slot), ContextBits = Contexts(Slot)
        If Saved(Slot) AndAlso Outputs(Slot) = 0 AndAlso Cleanup(Slot) = 0 AndAlso (SnapshotBits And ERROR_SNAPSHOT_FRESH) Then _
            SnapshotBits = (SnapshotBits And Not ERROR_SNAPSHOT_FRESH) Or ERROR_SNAPSHOT_SAVED
        If (Outputs(Slot) > 0 OrElse Cleanup(Slot) > 0) AndAlso (SnapshotBits And ERROR_SNAPSHOT_FRESH) Then _
            SnapshotBits = (SnapshotBits And Not ERROR_SNAPSHOT_FRESH) Or ERROR_SNAPSHOT_CLOBBERED
        Dim As UByte OperationKind = 0
        If Operations(Blocks(Slot).OwnerRow) = HANDLER_OPERATION_ERROR Then OperationKind = HANDLER_OPERATION_ERROR
        If Clears(Blocks(Slot).OwnerRow) Then OperationKind = HANDLER_OPERATION_OTHER
        ContextBits = ErrorFlowContext(ContextBits, OperationKind, Io(Slot), EmptyRoots(Slot))
        If Stops(Slot) OrElse Blocks(Slot).Terminates OrElse Blocks(Slot).HasOpaqueFlow OrElse Blocks(Slot).HasEmbeddedAssembly Then Continue Do
        If Blocks(Slot).EmbeddedTable > 0 Then
            ErrorFlowQueue Blocks(Slot).TableDefault, SnapshotBits, ContextBits, Snapshots(), Contexts(), Queued(), Queue(), Head, Tail, WorkLeft
            Dim As LongInt CaseRow = Schema27Rows(Blocks(Slot).EmbeddedTable).WorkCount
            Do While CaseRow > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                ErrorFlowQueue Schema27Rows(CaseRow).WorkValue, SnapshotBits, ContextBits, Snapshots(), Contexts(), Queued(), Queue(), Head, Tail, WorkLeft
                CaseRow = Schema27Rows(CaseRow).WorkOrdinal
            Loop
        End If
        Dim As LongInt EdgeRow = Blocks(Slot).FirstEdge
        Do While EdgeRow > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso Blocks(TargetSlot).PhaseRow = Blocks(Slot).PhaseRow Then _
                ErrorFlowQueue TargetSlot, SnapshotBits, ContextBits, Snapshots(), Contexts(), Queued(), Queue(), Head, Tail, WorkLeft
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: error flow " + FailureStage + _
        " traversal budget exceeded for " + RootPath: Exit Sub
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For CallSlot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(CallSlot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(NodeBlocks) Then Continue For
        Dim As LongInt Slot = NodeBlocks(NodeId)
        If Slot < 1 Then Continue For
        Dim As String RuleId, MessageText
        If Reads(Slot) = NodeId AndAlso (Contexts(Slot) And ERROR_CONTEXT_STALE) Then
            RuleId = "FBL613": MessageText = "Selected ERR read has a native path without an active handler or an immediate filesystem operation."
        ElseIf (Snapshots(Slot) And (ERROR_SNAPSHOT_FRESH Or ERROR_SNAPSHOT_CLOBBERED)) Then
            If Outputs(Slot) = NodeId Then
                RuleId = "FBL-ERR-003": MessageText = "Selected handler output has a native path without an earlier store of the original ERR; capture error metadata before output."
            ElseIf Cleanup(Slot) = NodeId Then
                RuleId = "FBL-ERR-010": MessageText = "Selected handler CLOSE has a native path without an earlier store of the original ERR; cleanup can replace error state."
            End If
        End If
        Dim As String CategoryText = IIf(RuleId = "FBL613", "control-flow", "err")
        If Len(RuleId) = 0 OrElse RuleIsEnabled(RuleId, CategoryText) = 0 Then Continue For
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Calls, CallSlot, LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
    Next CallSlot
    If WorkLeft < 0 Then FailureText = "error flow publication budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: error flow publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = IIf(.RuleId = "FBL613", "control-flow", "err")
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_error_flow_rules.bi
