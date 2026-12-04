' Project: fb-linter
' File: fb_linter_file_status_rules.bi
' Purpose: Review discarded filesystem status and immediate ERR observations.
' Responsibilities: Selected runtime identities, result edges and native successors.
' This file intentionally does NOT treat existence tests as operation success.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_STATUS_RULES_BI
#Define FB_LINTER_FILE_STATUS_RULES_BI

' A LINK evaluates both children but only its selected edge supplies a value.
' Reaching an effect edge or an executable root discards the selected status.
' Other consumers, including FBC's automatic error branches, retain the result.
Private Function FileStatusDiscarded(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ChildId = CallId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ChildId < 1 Then Return 0
        Dim As LongInt ParentId = ContractNodes(ChildId).ParentId
        If ParentId = 0 Then Return -1
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                ChildId = ParentId
            Case 15 ' AST_NODECLASS_LINK
                If (.ResultEdge = "left" AndAlso .LeftId = ChildId) OrElse _
                   (.ResultEdge = "right" AndAlso .RightId = ChildId) Then
                    ChildId = ParentId
                Else
                    Return -1
                End If
            Case Else: Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function FileStatusRule(ByRef RuntimeText As String) As String
    Select Case RuntimeText
    Case "fb_FileOpen", "fb_FileOpenEncod", "fb_FileOpenShort": Return "FBL-IO-001"
    Case "fb_FileKill", "fb_FileRename": Return "FBL-IO-014"
    Case "fb_RmDir": Return "FBL761"
    End Select
    Return ""
End Function

Private Function FileStatusCategory(ByRef RuleId As String) As String
    If RuleId = "FBL761" Then Return "file-io"
    If RuleId = "FBL103" Then Return "reliability"
    Return "io"
End Function

' The general OPEN status policy takes precedence when both IDs are enabled.
' FBL103 retains its narrower output/append scope for standalone selection
' and lighter profiles. The mode is the compiler-selected runtime value.
Private Function FileStatusSelectedRule(ByVal CallId As LongInt, ByRef RuntimeText As String, ByRef WorkLeft As LongInt) As String
    Dim As String RuleId = FileStatusRule(RuntimeText)
    If RuleId <> "FBL-IO-001" OrElse RuleIsEnabled(RuleId, "io") Then Return RuleId
    If RuleIsEnabled("FBL103", "reliability") = 0 Then Return RuleId
    Dim As ULongInt ModeValue, AccessValue
    Dim As Integer UnitOrdinal
    If FileCallModes(CallId, RuntimeText, ModeValue, AccessValue, UnitOrdinal, WorkLeft) AndAlso _
       (ModeValue = 3 OrElse ModeValue = 4) Then Return "FBL103"
    Return ""
End Function

' Only a unique observed successor can establish the immediate ERR policy.
' Labels/debug/scope roots do not change ERR. A branching or opaque transfer
' or other executable root cannot establish a later read of this operation's
' error value. No source-line proximity or spelling is used.
Private Function FileStatusImmediateErr(ByVal Slot As LongInt, Blocks() As CompilerControlBlock, _
    ErrorReads() As UByte, OtherCalls() As UByte, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt PhaseRow = Blocks(Slot).PhaseRow
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Blocks(Slot).HasOpaqueFlow OrElse Blocks(Slot).Terminates Then Return 0
        Dim As LongInt EdgeRow = Blocks(Slot).FirstEdge
        Dim As LongInt TargetSlot
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Dim As LongInt Candidate = Schema27Rows(EdgeRow).WorkValue
            If Candidate < 1 Then Return 0
            If TargetSlot > 0 AndAlso TargetSlot <> Candidate Then Return 0
            TargetSlot = Candidate
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
        If TargetSlot < 1 OrElse Blocks(TargetSlot).PhaseRow <> PhaseRow Then Return 0
        Slot = TargetSlot
        If ErrorReads(Slot) AndAlso OtherCalls(Slot) = 0 Then Return -1
        Select Case Blocks(Slot).KindText
        Case "debug", "label", "scope-begin", "scope-end", "declaration"
        Case Else: Return 0
        End Select
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Sub RunFileStatusChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-IO-001", "io") = 0 AndAlso RuleIsEnabled("FBL-IO-014", "io") = 0 AndAlso _
        RuleIsEnabled("FBL761", "file-io") = 0 AndAlso RuleIsEnabled("FBL103", "reliability") = 0) Then Exit Sub
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt FlowWork, BlockCount
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: file status " + FailureText + " for " + RootPath
        Exit Sub
    End If
    WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: file status reachability is incomplete for " + RootPath
        Exit Sub
    End If
    Dim As UByte ErrorReads(), OtherCalls(), HandlerPhases(), Pending()
    ReDim ErrorReads(0 To UBound(Blocks)): ReDim OtherCalls(0 To UBound(Blocks))
    ReDim HandlerPhases(0 To UBound(Schema27Rows)): ReDim Pending(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 OrElse ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Select Case RuntimeText
        Case "fb_ErrorGetNum"
            If FileStatusDiscarded(NodeId, WorkLeft) = 0 Then ErrorReads(Slot) = 1
        Case "fb_ErrorSetHandler"
            ' The legacy handler's transfer may be indirect. Until its active
            ' interval is proved, preserve that alternative error policy.
            HandlerPhases(PhaseRow) = 1: OtherCalls(Slot) = 1
        Case Else: OtherCalls(Slot) = 1
        End Select
    Next NodeId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 OrElse HandlerPhases(PhaseRow) Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Dim As String RuleId = FileStatusSelectedRule(NodeId, RuntimeText, WorkLeft)
        Dim As String CategoryText = FileStatusCategory(RuleId)
        If Len(RuleId) = 0 OrElse RuleIsEnabled(RuleId, CategoryText) = 0 OrElse FileStatusDiscarded(NodeId, WorkLeft) = 0 Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot > 0 AndAlso Reachable(Slot) = 0 AndAlso UnknownPhases(PhaseRow) = 0 Then Continue For
        If Slot > 0 AndAlso FileStatusImmediateErr(Slot, Blocks(), ErrorReads(), OtherCalls(), WorkLeft) = 0 Then Pending(NodeId) = 1
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: file status traversal budget exhausted for " + RootPath: Exit Sub
    For NodeId As LongInt = 1 To UBound(Pending)
        If Pending(NodeId) = 0 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Dim As String RuleId = FileStatusSelectedRule(NodeId, RuntimeText, WorkLeft)
        Dim As String CategoryText = FileStatusCategory(RuleId)
        MemorySemanticReport RootPath, NodeId, RuleId, _
            "selected filesystem operation discards its status without an immediate compiler-observed ERR check; review failure handling.", CategoryText
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_status_rules.bi
