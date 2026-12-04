' Project: fb-linter TCP transfer policies
' File: fb_linter_tcp_transfer_rules.bi
' Purpose: Associate actual transfers with a preceding TCP OPEN request.
' Responsibilities: Typed file units, native predecessors, timeout and integer storage.
' This file intentionally does NOT infer OPEN success or identify handles by spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TCP_TRANSFER_RULES_BI
#Define FB_LINTER_TCP_TRANSFER_RULES_BI

' Reuse disk-transfer unit identities, including selected conversion layers.
' A request can use the same numeric unit as a different variable, so an
' unrelated variable OPEN is a barrier. Distinct constant units are disjoint.
Private Function TcpTransferOpenOrdinal(ByRef RuntimeText As String) As Integer
    If RuntimeText = "fb_FileOpenTcp" OrElse RuntimeText = "fb_FileOpenTcpServer" Then Return 4
    Return FileModeUnitOrdinal(RuntimeText)
End Function

Private Function TcpTransferPreviousOpen(ByVal Slot As LongInt, ByRef UnitKey As String, ByVal OwnerId As LongInt, _
    ByRef Context As FileModeContext, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Flow.Incoming(Slot) <> 1 Then Return 0
        Dim As LongInt PreviousSlot = Context.Flow.Predecessors(Slot)
        If PreviousSlot < 1 OrElse Context.Flow.Blocks(PreviousSlot).PhaseRow <> Context.Flow.Blocks(Slot).PhaseRow OrElse _
           Context.Flow.Blocks(PreviousSlot).HasOpaqueFlow Then Return 0
        Slot = PreviousSlot
        Dim As LongInt OpenId, NodeId = Context.Flow.FirstNodes(Slot)
        Dim As Integer UnknownEffect
        Do While NodeId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If FileModeWrites(NodeId, OwnerId, WorkLeft) Then UnknownEffect = -1
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As String RuntimeText = FileCallRuntime(NodeId)
                Dim As Integer Ordinal = TcpTransferOpenOrdinal(RuntimeText)
                If Ordinal >= 0 Then
                    Dim As LongInt OtherOwner
                    Dim As String OtherKey = FileModeUnit(Context, MemorySizeArgument(NodeId, Ordinal, WorkLeft), OtherOwner, WorkLeft)
                    If OtherKey = UnitKey AndAlso OpenId = 0 Then
                        OpenId = NodeId
                    ElseIf Left(UnitKey, 9) <> "constant:" OrElse Left(OtherKey, 9) <> "constant:" OrElse OtherKey = UnitKey Then
                        UnknownEffect = -1
                    End If
                ElseIf FileModePreserves(NodeId) = 0 Then
                    UnknownEffect = -1
                End If
            End If
            NodeId = Context.Flow.NextNodes(NodeId)
        Loop
        If UnknownEffect Then Return 0
        If OpenId > 0 Then Return OpenId
    Next Depth
    Return 0
End Function

' PUT keeps the original typed operand before its Any pointer conversion.
' Multi-byte integers, including integer fields in inline records, expose
' native byte order. Byte buffers and strings carry no such integer storage.
Private Function TcpTransferIntegerLayout(ByVal DataTypeId As LongInt, ByVal TypeId As LongInt, _
    ByVal ModuleOrdinal As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If (DataTypeId And &H1E0) <> 0 Then Return 0
    Dim As ConversionNumericType ValueType
    If NumericSemanticType(DataTypeId, TypeId, ValueType, ModuleOrdinal) Then _
        Return (ValueType.IsFloating = 0 AndAlso ValueType.BitWidth > 8)
    If (DataTypeId And 31) <> 20 OrElse TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(TypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
        If .BaseTypeId > 0 AndAlso TcpTransferIntegerLayout(20, .BaseTypeId, ModuleOrdinal, WorkLeft, Depth + 1) Then Return -1
        Dim As LongInt FieldId = .FirstField, VisitedCount
        Do While FieldId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1: VisitedCount += 1
            If FieldId > UBound(ContractSymbols) OrElse VisitedCount > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
            With ContractSymbols(FieldId)
                If .ArrayIsRuntime = 0 AndAlso TcpTransferIntegerLayout(.DataTypeId, .SubTypeId, ModuleOrdinal, WorkLeft, Depth + 1) Then Return -1
                FieldId = .NextField
            End With
        Loop
    End With
    Return 0
End Function

Private Function TcpTransferNativePut(ByVal ExpressionId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As String ExpressionText = LTrim(Str(ExpressionId))
    If Schema27Value(Schema27Find("K", "expression", ExpressionText, "file-transfer-kind"), 4) <> "put" Then Return 0
    Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", ExpressionText, "file-transfer-operand"), 4))
    If InputRow < 1 Then Return 0
    Return TcpTransferIntegerLayout(Schema27Number(InputRow, 12), Schema27Number(InputRow, 14), _
        Schema27Rows(InputRow).ModuleOrdinal, WorkLeft)
End Function

' -------------------------------------------------------------------------
' Bounded native graph traversal and atomic publication
' -------------------------------------------------------------------------

Sub RunSemanticTcpTransferChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL704", "networking") = 0 AndAlso RuleIsEnabled("FBL705", "networking") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "file-transfer-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: TCP transfer inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ' A discarded builtin PUT has a void selected CALL but retains its
    ' original Long result in E. The general call projection requires equal
    ' result types, so use the validated file-transfer projection instead.
    Dim As LongInt Aliases(), MaxExpressionId, TransferExpressions()
    Dim As UByte LiveTransfers()
    BinaryIoTransferIndex Aliases(), LiveTransfers(), MaxExpressionId, WorkLeft
    ReDim TransferExpressions(0 To UBound(ContractNodes))
    Dim As LongInt RelationRow = Schema27First("H")
    Do While RelationRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RelationRow, 1) = "node" AndAlso Schema27Value(RelationRow, 3) = "expression" AndAlso _
           Schema27Value(RelationRow, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RelationRow, 2), ExpressionId = Schema27Number(RelationRow, 4)
            If NodeId > 0 AndAlso NodeId <= UBound(TransferExpressions) AndAlso ExpressionId > 0 AndAlso _
               ExpressionId <= UBound(LiveTransfers) AndAlso LiveTransfers(ExpressionId) Then
                If TransferExpressions(NodeId) > 0 AndAlso TransferExpressions(NodeId) <> ExpressionId Then
                    RecordAnalysisFailure "fb-linter: TCP PUT original operand is ambiguous for " + RootPath: Exit Sub
                End If
                TransferExpressions(NodeId) = ExpressionId
            End If
        End If
        RelationRow = Schema27Rows(RelationRow).NextTag
    Loop
    Dim As FileModeContext Context
    Dim As LongInt BlockCount, FlowWork
    If IndexCompilerControlFlow(Context.Flow.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: TCP transfer " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Flow.Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: TCP transfer reachability is incomplete for " + RootPath: Exit Sub
    End If
    FileBufferIndex Context.Flow, WorkLeft
    FileModeEscapes Context, WorkLeft
    FileModeTemporaries Context, WorkLeft
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For CallSlot As LongInt = 1 To Snapshot.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt NodeId = Schema27Number(Snapshot.Nodes(CallSlot).RowIndex, 1)
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As Integer UnitOrdinal, Direction = FileModeDirection(NodeId, UnitOrdinal)
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        Dim As String RuleId, MessageText
        If Direction = 1 AndAlso RuleIsEnabled("FBL704", "networking") Then
            RuleId = "FBL704"
        ElseIf Direction = 2 AndAlso RuleIsEnabled("FBL705", "networking") AndAlso _
            TcpTransferNativePut(TransferExpressions(NodeId), WorkLeft) Then
            RuleId = "FBL705"
        Else
            Continue For
        End If
        Dim As LongInt OwnerId
        Dim As String UnitKey = FileModeUnit(Context, MemorySizeArgument(NodeId, UnitOrdinal, WorkLeft), OwnerId, WorkLeft)
        If Len(UnitKey) = 0 OrElse Context.Flow.Escapes(OwnerId) Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 OrElse (Reachable(Slot) = 0 AndAlso UnknownPhases(PhaseRow) = 0) Then Continue For
        If FileModeCurrentEffects(Slot, NodeId, OwnerId, Context, WorkLeft) Then Continue For
        Dim As LongInt OpenId = TcpTransferPreviousOpen(Slot, UnitKey, OwnerId, Context, WorkLeft)
        Dim As String OpenRuntime = FileCallRuntime(OpenId)
        ' Listener handles accept connections through a different API. Retain
        ' the existing policy for connected client file handles only.
        If OpenRuntime <> "fb_FileOpenTcp" Then Continue For
        If RuleId = "FBL704" Then
            Dim As TcpRuntimeOptions Values
            If TcpOptionsForCall(OpenId, OpenRuntime, Values, WorkLeft) AndAlso Values.TimeoutValue > 0 Then Continue For
            MessageText = "Selected TCP read follows an OPEN request without a compiler-proved positive timeout for this file unit."
        Else
            MessageText = "Selected TCP PUT transfers multi-byte integer storage in native byte order; define the protocol encoding explicitly."
        End If
        If Snapshot.Nodes(CallSlot).SourceAmbiguous Then FailureText = "TCP transfer has ambiguous source observations": Exit For
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Snapshot, CallSlot, LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
    Next CallSlot
    If WorkLeft < 0 Then FailureText = "TCP transfer traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: TCP transfer publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "networking"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_tcp_transfer_rules.bi
