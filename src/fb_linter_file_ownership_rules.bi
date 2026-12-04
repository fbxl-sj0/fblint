' Project: fb-linter
' File: fb_linter_file_ownership_rules.bi
' Purpose: Review local file ownership on native successful OPEN paths.
' Responsibilities: Actual unit values, known effects and compiler routine exits.
' This file intentionally does NOT certify callees or infer aliases by spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_OWNERSHIP_RULES_BI
#Define FB_LINTER_FILE_OWNERSHIP_RULES_BI

' Each block has four states: known zero OPEN status and returned unit value.
' Bound allocation before multiplying block/edge counts. The work budget also
' bounds repeated OPEN traversals; incomplete passes publish no partial findings.
Const FILE_OWNERSHIP_STATE_LIMIT As LongInt = 1000000

Type FileOwnershipContext
    Mode As FileModeContext
    Results(Any) As LongInt
    ExitNodes(Any) As LongInt
    Reused(Any) As UByte
    Unmatched(Any) As UByte
    Early(Any) As UByte
    LeakingBlocks(Any) As UByte
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    Queue(Any) As LongInt
    BackQueue(Any) As LongInt
    Marks(Any) As LongInt
    Leaks(Any) As UByte
    Heads(Any) As LongInt
    Sources(Any) As LongInt
    NextEdges(Any) As LongInt
    Stamp As LongInt
    Count As LongInt
    EdgeCount As LongInt
End Type

#Include Once "fb_linter_file_ownership_effects.bi"
#Include Once "fb_linter_file_ownership_flow.bi"

' -------------------------------------------------------------------------
' Compiler result storage and early routine exit identities
' -------------------------------------------------------------------------

Private Sub FileOwnershipIndex(ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt)
    Dim As LongInt AliasLinks(), ProcedureResults()
    ReDim AliasLinks(0 To UBound(ContractSymbols)): ReDim ProcedureResults(0 To UBound(ContractSymbols))
    ReDim Context.Results(0 To Schema27RowCount): ReDim Context.ExitNodes(0 To UBound(Context.Mode.Flow.Blocks))
    ReDim Context.Reused(0 To UBound(ContractNodes)): ReDim Context.Early(0 To UBound(ContractNodes))
    ReDim Context.Unmatched(0 To UBound(ContractNodes))
    ReDim Context.LeakingBlocks(0 To UBound(Context.Mode.Flow.Blocks))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            AliasLinks(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "result-variable" Then
            Dim As LongInt ProcedureId = ContractResolveSymbol(Schema27Number(RowIndex, 2), AliasLinks(), WorkLeft)
            Dim As LongInt ResultId = ContractResolveSymbol(Schema27Number(RowIndex, 4), AliasLinks(), WorkLeft)
            If ProcedureId > 0 Then ProcedureResults(ProcedureId) = ResultId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To UBound(Context.Mode.Flow.Blocks)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt PhaseRow = Context.Mode.Flow.Blocks(Slot).PhaseRow
        Dim As String ProcedureText = Schema27Value(PhaseRow, 2)
        Dim As LongInt ProcedureId = ContractResolveSymbol(Schema27Number(PhaseRow, 2), AliasLinks(), WorkLeft)
        If ProcedureId > 0 Then Context.Results(PhaseRow) = ProcedureResults(ProcedureId)
        Dim As LongInt ExitRow = Schema27Alias(Schema27Key("procedure-exit-label", ProcedureText))
        Dim As LongInt EdgeRow = Context.Mode.Flow.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If Schema27Value(EdgeRow, 4) = "label" AndAlso Schema27Value(EdgeRow, 5) = Schema27Value(ExitRow, 4) Then
                Dim As LongInt NodeId = Context.Mode.Flow.FirstNodes(Slot)
                Do While NodeId > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1
                    If ContractNodes(NodeId).ClassId = 7 Then Context.ExitNodes(Slot) = NodeId
                    NodeId = Context.Mode.Flow.NextNodes(NodeId)
                Loop
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
End Sub

' Collect before reporting so a consumer combining files with another resource
' domain can reject incomplete input without retaining half of its findings.
Function CollectFileOwnership(ByRef Context As FileOwnershipContext, ByRef RootPath As String, _
    ByRef WorkLeft As LongInt) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-exit-labels"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: compiler file ownership inputs are unavailable for " + RootPath
            Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Mode.Flow.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: file ownership " + FailureText + " for " + RootPath: Return 0
    If BlockCount > (FILE_OWNERSHIP_STATE_LIMIT - 4) \ 4 OrElse Schema27Count("CE") > (FILE_OWNERSHIP_STATE_LIMIT - 4) \ 4 Then _
        RecordAnalysisFailure "fb-linter: file ownership state limit exceeded for " + RootPath: Return 0
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Mode.Flow.Blocks(), BlockCount, Context.Reachable(), Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: file ownership reachability is incomplete for " + RootPath: Return 0
    FileBufferIndex Context.Mode.Flow, WorkLeft
    FileModeEscapes Context.Mode, WorkLeft
    FileModeTemporaries Context.Mode, WorkLeft
    FileOwnershipIndex Context, WorkLeft
    Dim As LongInt StateCount = BlockCount * 4 + 3
    Dim As LongInt EdgeCount = Schema27Count("CE") * 4 + 4
    ReDim Context.Queue(0 To StateCount): ReDim Context.BackQueue(0 To StateCount)
    ReDim Context.Marks(0 To StateCount): ReDim Context.Leaks(0 To StateCount): ReDim Context.Heads(0 To StateCount)
    ReDim Context.Sources(0 To EdgeCount): ReDim Context.NextEdges(0 To EdgeCount)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Dim As Integer Ordinal = FileModeUnitOrdinal(RuntimeText)
        If Ordinal < 0 AndAlso RuntimeText <> "fb_FileClose" Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 Then Continue For
        Dim As LongInt PhaseRow = Context.Mode.Flow.Blocks(Slot).PhaseRow
        If Schema27Number(PhaseRow, 4) <> 1 OrElse Context.UnknownPhases(PhaseRow) OrElse Context.Reachable(Slot) = 0 OrElse _
           Context.Mode.Flow.Blocks(Slot).HasOpaqueFlow OrElse FileEofAlwaysRoot(NodeId, WorkLeft) = 0 Then Continue For
        If Ordinal < 0 Then Ordinal = 0
        Dim As LongInt OwnerId
        Dim As String UnitKey = FileModeUnit(Context.Mode, MemorySizeArgument(NodeId, Ordinal, WorkLeft), OwnerId, WorkLeft)
        If Len(UnitKey) = 0 OrElse Context.Mode.Flow.Escapes(OwnerId) Then Continue For
        If OwnerId > 0 AndAlso ContractSymbols(ContractSymbols(OwnerId).OwnerId).BodyHasOpaqueCode Then Continue For
        If RuntimeText = "fb_FileClose" Then
            If FileModeCurrentEffects(Slot, NodeId, OwnerId, Context.Mode, WorkLeft) = 0 AndAlso _
               FileOwnershipClosedBefore(Slot, UnitKey, OwnerId, Context, WorkLeft) Then Context.Unmatched(NodeId) = 1
            Continue For
        End If
        Dim As LongInt StatusOwner = FileSessionDestination(NodeId, WorkLeft)
        Dim As Integer StableDomain = FileOwnershipStableUnit(Slot, OwnerId, Context, WorkLeft)
        If FileOwnershipLeaks(Slot, NodeId, UnitKey, OwnerId, StatusOwner, StableDomain, Context, WorkLeft) Then Context.Mode.Flow.Pending(NodeId) = 1
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: file ownership traversal budget exhausted for " + RootPath: Return 0
    Return -1
End Function

Sub RunFileOwnershipChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If RuleIsEnabled("FBL-IO-003", "io") = 0 AndAlso RuleIsEnabled("FBL-IO-004", "io") = 0 AndAlso RuleIsEnabled("FBL318", "resources") = 0 Then Exit Sub
    Dim As FileOwnershipContext Context
    Dim As LongInt WorkLeft
    If CollectFileOwnership(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    For NodeId As LongInt = 1 To UBound(Context.Mode.Flow.Pending)
        If Context.Mode.Flow.Pending(NodeId) Then
            MemorySemanticReport RootPath, NodeId, "FBL-IO-003", "a possible successful disk OPEN reaches a routine exit without a known CLOSE or returned unit.", "io"
            If Context.Reused(NodeId) = 0 Then _
                MemorySemanticReport RootPath, NodeId, "FBL318", "local disk file ownership can reach a routine exit without a known CLOSE or transfer.", "resources"
        End If
        If Context.Early(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL-IO-004", "routine exit can leave a successfully opened local disk unit unclosed.", "io"
        If Context.Reused(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL318", "disk OPEN can reuse a unit still owned by a preceding successful OPEN.", "resources"
        If Context.Unmatched(NodeId) Then MemorySemanticReport RootPath, NodeId, "FBL318", "CLOSE targets a unit whose known local predecessor path leaves it unopened or already closed.", "resources"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_ownership_rules.bi
