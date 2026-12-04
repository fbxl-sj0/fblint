' Project: fb-linter compiler integration
' File: fb_linter_control_flow.bi
' Purpose: Index the compiler's observed procedure control-flow graph.
' Responsibilities: Typed edges, resolved labels, receipt closure and bounded queries.
' This file intentionally does NOT infer source syntax, condition values or
' interprocedural and arbitrary indirect-transfer destinations.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONTROL_FLOW_BI
#Define FB_LINTER_CONTROL_FLOW_BI

Const CONTROL_FLOW_NODE_LIMIT As LongInt = 1000000
' Parser-owned receipt walks scale with the accepted model. This remains a
' finite per-root ceiling while allowing large generated and GUI-heavy units.
Const CONTROL_FLOW_WORK_LIMIT As LongInt = 16 * SCHEMA27_ROW_LIMIT

Type CompilerControlBlock
    RowIndex As LongInt
    NodeRow As LongInt
    PhaseRow As LongInt
    OwnerRow As LongInt
    NextBlock As LongInt
    FirstEdge As LongInt
    EdgeCount As LongInt
    CaseCount As LongInt
    LastCaseValue As LongInt
    EmbeddedTable As LongInt
    EmbeddedBound As LongInt
    EmbeddedJump As LongInt
    EmbeddedFlows As LongInt
    TableDefault As LongInt
    TerminalTarget As LongInt
    TailBranchRow As LongInt
    HasOpaqueFlow As Integer
    HasEmbeddedAssembly As Integer
    Terminates As Integer
    KindText As String
    BranchText As String
End Type

#Include Once "fb_linter_control_flow_cache.bi"

' -------------------------------------------------------------------------
' Observed edge receipts and label resolution
' -------------------------------------------------------------------------

Function ControlFlowLabelBlock(ByRef PhaseIdentity As String, ByRef LabelIdentity As String) As LongInt
    Dim As LongInt LabelRow = Schema27Find("CL", PhaseIdentity, LabelIdentity)
    Dim As LongInt BlockRow = Schema27Find("CB", Schema27Value(LabelRow, 3))
    Return Schema27Rows(BlockRow).WorkOrdinal
End Function

Function ValidateControlTableCases(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    ByRef WorkLeft As LongInt, KeywordNames() As String) As Integer
    Dim As LongInt TableNode, BlockRow, OwnerRow, LabelRow, PreviousSlot, PairRow, SpanValue
    Dim As String PhaseIdentity, TableId
    For Slot As LongInt = 1 To BlockCount
        TableNode = Blocks(Slot).EmbeddedTable
        If Blocks(Slot).KindText = "jump-table" Then TableNode = Blocks(Slot).NodeRow
        If TableNode = 0 Then Continue For
        TableId = Schema27Value(TableNode, 1)
        Dim As String SpanText = Schema27Property(TableId, "jump-span")
        If FblintParseSemanticInteger(SpanText, SpanValue) = 0 Then Return 0
        If Blocks(Slot).LastCaseValue <> SpanValue Then Return 0
        OwnerRow = Blocks(Slot).OwnerRow
        BlockRow = Schema27Find("BLK", Schema27Value(OwnerRow, 3))
        If Schema27Value(BlockRow, 5) <> "select" Then Continue For
        ' One SELECT owns one table. Every parsed CASE body must have a
        ' table destination, even when a corrupted export drops matching
        ' J and CE records together. The CASE entry label precedes its scope;
        ' optional debug roots do not change that compiler structure.
        If Schema27Rows(BlockRow).WorkOrdinal < 0 Then Return 0
        Schema27Rows(BlockRow).WorkOrdinal = -TableNode
        LabelRow = Schema27Find("T", Schema27Value(Schema27Rows(TableNode).WorkValue, 4))
        If LabelRow = 0 Then Return 0
        Schema27Rows(LabelRow).WorkCount = TableNode
        PairRow = Schema27Rows(TableNode).WorkCount
        Do While PairRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            LabelRow = Schema27Find("T", Schema27Value(PairRow, 4))
            If LabelRow = 0 Then Return 0
            Schema27Rows(LabelRow).WorkCount = TableNode
            PairRow = Schema27Rows(PairRow).WorkOrdinal
        Loop
    Next Slot
    For Slot As LongInt = 1 To BlockCount
        If Blocks(Slot).KindText <> "scope-begin" Then Continue For
        OwnerRow = Blocks(Slot).OwnerRow
        If EmptyBodyKeyword(OwnerRow, KeywordNames()) <> "CASE" Then Continue For
        BlockRow = Schema27Find("BLK", Schema27Value(OwnerRow, 3))
        TableNode = -Schema27Rows(BlockRow).WorkOrdinal
        If TableNode < 1 Then Continue For
        ' The SELECT's own scope belongs to its opening header, not a CASE.
        If Schema27Value(BlockRow, 3) = Schema27Value(OwnerRow, 1) Then Continue For
        PreviousSlot = Slot - 1
        Do While PreviousSlot > 0 AndAlso Blocks(PreviousSlot).KindText = "debug"
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            PreviousSlot -= 1
        Loop
        If PreviousSlot < 1 OrElse Blocks(PreviousSlot).PhaseRow <> Blocks(Slot).PhaseRow OrElse _
           Blocks(PreviousSlot).KindText <> "label" Then Return 0
        LabelRow = Schema27Find("T", Schema27Value(Blocks(PreviousSlot).NodeRow, 9))
        If Schema27Rows(LabelRow).WorkCount <> TableNode Then Return 0
    Next Slot
    Return -1
End Function

Function ControlFlowAlwaysChild(ByVal ParentRow As LongInt, ByVal ChildRow As LongInt) As Integer
    If ParentRow = 0 OrElse ChildRow = 0 Then Return 0
    Dim As String ParentId = Schema27Value(ParentRow, 1)
    Dim As String ChildId = Schema27Value(ChildRow, 1)
    Return (Schema27Value(ChildRow, 2) = ParentId AndAlso _
        Schema27Value(Schema27Find("EV", ParentId, ChildId), 4) = "always")
End Function

' The GAS backend's astBuildJMPTB emits a sequence containing the bounds
' branch and indexed indirect jump, followed by the table data. CE describes
' the sequence root, not its nested actions. Accept only that exact observed
' shape, including the same table symbol and four unconditional EV receipts.
' Its J/default labels describe all destinations of that always-transferring
' sequence. The generic CE root fallthrough does not describe those nested
' jumps and is excluded from queries. Other nested transfers remain opaque.
Function ControlFlowEmbeddedTable(ByVal Slot As LongInt, Blocks() As CompilerControlBlock) As Integer
    With Blocks(Slot)
        If .HasEmbeddedAssembly Then Return 0
        If .KindText <> "sequence" OrElse .EmbeddedTable = 0 OrElse .EmbeddedFlows <> 2 OrElse _
           .EmbeddedBound = 0 OrElse .EmbeddedJump = 0 Then Return 0
        Dim As LongInt SequenceRow = Schema27Find("N", Schema27Value(.EmbeddedBound, 2))
        Dim As LongInt IndexRow = Schema27Rows(.EmbeddedJump).WorkCount
        Dim As String TableSymbol = Schema27Value(.EmbeddedTable, 9)
        If Schema27Property(Schema27Value(SequenceRow, 1), "kind") <> "sequence" OrElse _
           Schema27Value(.EmbeddedJump, 2) <> Schema27Value(SequenceRow, 1) OrElse _
           Schema27Value(.EmbeddedTable, 3) <> "right" OrElse _
           Schema27Value(SequenceRow, 3) <> "left" OrElse _
           Schema27Value(.EmbeddedBound, 3) <> "left" OrElse Schema27Value(.EmbeddedJump, 3) <> "right" OrElse _
           Schema27Property(Schema27Value(IndexRow, 1), "kind") <> "index" OrElse _
           TableSymbol = "0" OrElse Schema27Value(IndexRow, 9) <> TableSymbol Then Return 0
        Dim As LongInt BoundRelation = Schema27Rows(.EmbeddedBound).WorkValue
        Dim As LongInt TableRelation = Schema27Rows(.EmbeddedTable).WorkValue
        If BoundRelation = 0 OrElse TableRelation = 0 OrElse _
           Schema27Value(BoundRelation, 4) <> Schema27Value(TableRelation, 4) Then Return 0
        Return (ControlFlowAlwaysChild(.NodeRow, SequenceRow) <> 0 AndAlso _
            ControlFlowAlwaysChild(.NodeRow, .EmbeddedTable) <> 0 AndAlso _
            ControlFlowAlwaysChild(SequenceRow, .EmbeddedBound) <> 0 AndAlso _
            ControlFlowAlwaysChild(SequenceRow, .EmbeddedJump) <> 0 AndAlso _
            ControlFlowAlwaysChild(.EmbeddedJump, IndexRow) <> 0)
    End With
End Function

Function ControlFlowReceiptMatches(ByVal EdgeRow As LongInt, ByVal NodeRow As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As String EdgeText = Schema27Value(EdgeRow, 4)
    Dim As LongInt RelationRow, PairRow
    Select Case EdgeText
    Case "label", "conditional-label", "subroutine-call", "default-label"
        Dim As LongInt TailRow = Schema27Find("N", Schema27Property(Schema27Value(NodeRow, 1), "sequence-tail-branch-node"))
        If TailRow > 0 Then NodeRow = TailRow
        RelationRow = Schema27Rows(NodeRow).WorkValue
        If EdgeText = "subroutine-call" AndAlso RelationRow = 0 Then _
            Return (Schema27Value(EdgeRow, 5) = "0")
        Return (RelationRow > 0 AndAlso Schema27Value(EdgeRow, 5) = Schema27Value(RelationRow, 4))
    Case "case-label"
        ' Each J pair has one observed CE receipt, including several values
        ' sharing a label. Consume pairs separately, not as a set of labels.
        PairRow = Schema27Rows(NodeRow).WorkCount
        Do While PairRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Schema27Rows(PairRow).WorkValue = 0 AndAlso _
               Schema27Value(PairRow, 4) = Schema27Value(EdgeRow, 5) Then
                Schema27Rows(PairRow).WorkValue = 1
                Return -1
            End If
            PairRow = Schema27Rows(PairRow).WorkOrdinal
        Loop
        Return 0
    End Select
    Return -1
End Function

' Read the producer's named flag instead of assuming compiler flag numbers.
Function ControlFlowNoReturnMask(ByVal ModuleOrdinal As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal AndAlso _
           Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 3), 16) = "flag-definition:" Then
            Dim As String Details = Schema27Value(RowIndex, 4)
            If FblintTsvField(Details, 0) = "status" AndAlso _
               FblintTsvField(Details, 1) = "no-return" AndAlso _
               FblintTsvField(Details, 3) = "procedure" Then
                Dim As String MaskText = FblintTsvField(Details, 2)
                Dim As LongInt Mask = ValLng(MaskText)
                If Mask > 0 AndAlso LTrim(Str(Mask)) = MaskText AndAlso _
                   (Mask And (Mask - 1)) = 0 Then Return Mask
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Function ValidateControlFlowReceipts(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt EdgeRow, FallCount, LabelCount, CaseCount, DefaultCount, UnknownCount, ExitCount
    Dim As LongInt ExpectedFall, ExpectedExit, ExpectedLabels, ExpectedUnknown, ExpectedDefault
    Dim As String EdgeText, WantedLabel, WantedUnknown
    For Slot As LongInt = 1 To BlockCount
        FallCount = 0: LabelCount = 0: CaseCount = 0: DefaultCount = 0: UnknownCount = 0: ExitCount = 0
        ExpectedLabels = 0: ExpectedUnknown = 0: ExpectedDefault = 0
        WantedLabel = "": WantedUnknown = ""
        With Blocks(Slot)
            FailureText = "compiler control-flow receipts are incomplete at node " + _
                Schema27Value(.NodeRow, 1) + " (" + .KindText + ")"
            ExpectedFall = Abs(.NextBlock > 0)
            ExpectedExit = Abs(.NextBlock = 0)
            ' END calls the runtime terminator even when unreachable source
            ' statements follow it. Verify the selected runtime symbol too.
            Dim As String StopReason = Schema27Property(Schema27Value(.NodeRow, 1), "root-flow-stop")
            If Len(StopReason) > 0 Then
                Dim As LongInt ModuleOrdinal = Schema27Rows(.NodeRow).ModuleOrdinal
                Dim As LongInt Capability = Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
                    "preload-root-transfer-policies")
                If Schema27Value(Capability, 3) <> "available" Then Return 0
                Select Case StopReason
                Case "runtime-end"
                    If .KindText <> "call" Then Return 0
                    Dim As LongInt StopType = Schema27Find("T", Schema27Value(.NodeRow, 9))
                    If Schema27Value(StopType, 15) <> "fb_End" OrElse _
                       Schema27Value(StopType, 18) <> "runtime" Then Return 0
                Case "known-no-return"
                    If .KindText <> "call" Then Return 0
                    Dim As LongInt StopType = Schema27Find("T", Schema27Value(.NodeRow, 9))
                    Dim As LongInt StopMask = ControlFlowNoReturnMask(ModuleOrdinal, WorkLeft)
                    If StopMask = 0 OrElse (Schema27Number(StopType, 12) And StopMask) = 0 Then Return 0
                Case "return-value"
                    If .KindText <> "load" OrElse _
                       Schema27Property(Schema27Value(.NodeRow, 1), "result-load") <> "1" Then Return 0
                Case Else
                    Return 0
                End Select
                ExpectedFall = 0
                ExpectedExit = 1
            End If
            If .KindText = "branch" Then
                Select Case .BranchText
                Case "unconditional"
                    WantedLabel = "label": ExpectedLabels = 1
                    ExpectedFall = 0: ExpectedExit = 0
                Case "conditional", "equal", "not-equal", "greater-than", "less-than", "greater-or-equal", "less-or-equal"
                    WantedLabel = "conditional-label": ExpectedLabels = 1
                Case "subroutine-call", "indirect-call"
                    WantedLabel = "subroutine-call": ExpectedLabels = 1
                Case "indirect"
                    WantedUnknown = "unknown-indirect": ExpectedUnknown = 1
                    ExpectedFall = 0: ExpectedExit = 0
                Case "subroutine-return"
                    WantedUnknown = "subroutine-return": ExpectedUnknown = 1
                    ExpectedFall = 0: ExpectedExit = 0
                Case Else
                    Return 0
                End Select
            ElseIf .KindText = "jump-table" Then
                ExpectedDefault = 1: ExpectedFall = 0: ExpectedExit = 0
            ElseIf .KindText = "assembly" Then
                WantedUnknown = "unknown-assembly": ExpectedUnknown = 1
            ElseIf .TailBranchRow > 0 Then
                WantedLabel = "conditional-label": ExpectedLabels = 1
            ElseIf Schema27Rows(.NodeRow).WorkValue > 0 Then
                If .KindText <> "binary-operator" AndAlso .KindText <> "unary-operator" Then Return 0
                WantedLabel = "conditional-label": ExpectedLabels = 1
            End If
            EdgeRow = .FirstEdge
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                EdgeText = Schema27Value(EdgeRow, 4)
                Select Case EdgeText
                Case "fallthrough"
                    FallCount += 1
                    If Schema27Rows(EdgeRow).WorkValue <> .NextBlock Then Return 0
                Case "procedure-exit"
                    ExitCount += 1
                Case "case-label"
                    CaseCount += 1
                    If .KindText <> "jump-table" Then Return 0
                Case "default-label"
                    DefaultCount += 1
                    If .KindText <> "jump-table" Then Return 0
                Case "unknown-indirect", "subroutine-return", "unknown-assembly"
                    UnknownCount += 1
                    If EdgeText <> WantedUnknown Then Return 0
                Case Else
                    LabelCount += 1
                    If EdgeText <> WantedLabel Then Return 0
                End Select
                If ControlFlowReceiptMatches(EdgeRow, .NodeRow, WorkLeft) = 0 Then Return 0
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
            If FallCount <> ExpectedFall OrElse ExitCount <> ExpectedExit OrElse _
               LabelCount <> ExpectedLabels OrElse UnknownCount <> ExpectedUnknown OrElse _
               DefaultCount <> ExpectedDefault Then Return 0
            If .KindText = "jump-table" Then
                If CaseCount <> .CaseCount Then Return 0
            ElseIf CaseCount <> 0 Then
                Return 0
            End If
        End With
    Next Slot
    FailureText = ""
    Return -1
End Function

Private Function ControlFlowIndexNestedActions(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex, NodeRow, RelatedRow, Slot
    Dim As String EdgeText
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 5), "|branch-target|default-target|") <> 0 Then
            NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            FailureText = "compiler control-flow target reflections are incomplete at node " + Schema27Value(RowIndex, 2)
            If Schema27Rows(NodeRow).WorkValue <> 0 Then Return 0
            Schema27Rows(NodeRow).WorkValue = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Associate nested actions with their observed enclosing CB. Serializer
    ' visitation emits the parent before its children, independent of IDs.
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler control-flow budget exceeded": Return 0
        If Schema27Value(RowIndex, 3) <> "root" Then
            RelatedRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Slot = Schema27Rows(RelatedRow).WorkOrdinal
            Schema27Rows(RowIndex).WorkOrdinal = Slot
            If Schema27Value(RowIndex, 3) = "left" Then Schema27Rows(RelatedRow).WorkCount = RowIndex
            If Slot > 0 Then
                EdgeText = Schema27Property(Schema27Value(RowIndex, 1), "kind")
                If EdgeText = "jump-table" Then
                    If Blocks(Slot).EmbeddedTable > 0 Then Return 0
                    Blocks(Slot).EmbeddedTable = RowIndex
                ElseIf EdgeText = "branch" OrElse Schema27Rows(RowIndex).WorkValue > 0 Then
                    Blocks(Slot).EmbeddedFlows += 1
                    Blocks(Slot).HasOpaqueFlow = -1
                    If EdgeText = "binary-operator" OrElse EdgeText = "unary-operator" Then
                        Blocks(Slot).EmbeddedBound = RowIndex
                    ElseIf EdgeText = "branch" AndAlso _
                        Schema27Property(Schema27Value(RowIndex, 1), "branch-kind") = "indirect" Then
                        Blocks(Slot).EmbeddedJump = RowIndex
                    End If
                ElseIf EdgeText = "assembly" Then
                    Blocks(Slot).HasEmbeddedAssembly = -1
                    Blocks(Slot).HasOpaqueFlow = -1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 1 To BlockCount
        Blocks(Slot).TailBranchRow = Schema27Find("N", Schema27Property(Schema27Value(Blocks(Slot).NodeRow, 1), "sequence-tail-branch-node"))
        ' The accepted model proves the right-child tail and its native CE.
        ' Additional nested transfers still invalidate ordinary flow proofs.
        If Blocks(Slot).TailBranchRow > 0 AndAlso Blocks(Slot).EmbeddedFlows = 1 AndAlso _
           Blocks(Slot).EmbeddedBound = Blocks(Slot).TailBranchRow AndAlso Blocks(Slot).HasEmbeddedAssembly = 0 Then Blocks(Slot).HasOpaqueFlow = 0
        If Blocks(Slot).EmbeddedTable > 0 Then
            If ControlFlowEmbeddedTable(Slot, Blocks()) <> 0 Then
                Blocks(Slot).HasOpaqueFlow = 0
            Else
                Blocks(Slot).HasOpaqueFlow = -1
            End If
            ' Table children have finished supplying their structural links.
            Schema27Rows(Blocks(Slot).EmbeddedTable).WorkCount = 0
        ElseIf Blocks(Slot).KindText = "jump-table" Then
            Schema27Rows(Blocks(Slot).NodeRow).WorkCount = 0
        End If
    Next Slot
    Return -1
End Function

Private Function ControlFlowIndexTableTargets(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, KeywordNames() As String) As Integer
    Dim As LongInt RowIndex, NodeRow, Slot, TargetSlot
    Dim As String PhaseIdentity, IdentityText
    ' Reset only the derived SELECT/label marks used by this closure proof.
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "select" Then Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("T")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "label" Then Schema27Rows(RowIndex).WorkCount = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ValidateControlTableCases(Blocks(), BlockCount, WorkLeft, KeywordNames()) = 0 Then
        FailureText = "compiler control-flow table destinations are incomplete"
        If WorkLeft < 0 Then FailureText = "compiler control-flow budget exceeded"
        Return 0
    End If
    RowIndex = Schema27First("J")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler control-flow budget exceeded": Return 0
        NodeRow = Schema27Find("N", Schema27Value(RowIndex, 1))
        Slot = Schema27Rows(NodeRow).WorkOrdinal
        PhaseIdentity = Schema27Value(Blocks(Slot).RowIndex, 2)
        IdentityText = Schema27Value(RowIndex, 4)
        TargetSlot = ControlFlowLabelBlock(PhaseIdentity, IdentityText)
        If TargetSlot < 1 OrElse Blocks(TargetSlot).PhaseRow <> Blocks(Slot).PhaseRow Then Return 0
        Schema27Rows(RowIndex).WorkValue = TargetSlot
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 1 To BlockCount
        NodeRow = Blocks(Slot).EmbeddedTable
        If NodeRow = 0 OrElse Blocks(Slot).HasOpaqueFlow <> 0 Then Continue For
        PhaseIdentity = Schema27Value(Blocks(Slot).RowIndex, 2)
        IdentityText = Schema27Value(Schema27Rows(NodeRow).WorkValue, 4)
        TargetSlot = ControlFlowLabelBlock(PhaseIdentity, IdentityText)
        If TargetSlot < 1 OrElse Blocks(TargetSlot).PhaseRow <> Blocks(Slot).PhaseRow Then Return 0
        Blocks(Slot).TableDefault = TargetSlot
    Next Slot
    Return -1
End Function

Function IndexCompilerControlFlow(Blocks() As CompilerControlBlock, ByRef BlockCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    BlockCount = 0: WorkLeft = CONTROL_FLOW_WORK_LIMIT
    FailureText = "compiler control-flow receipts are incomplete"
    If Schema27FactsComplete = 0 Then Return 0
    If Schema27Count("N") > CONTROL_FLOW_NODE_LIMIT OrElse Schema27Count("CB") > CONTROL_FLOW_NODE_LIMIT OrElse _
       Schema27Count("CE") > CONTROL_FLOW_NODE_LIMIT * 4 OrElse Schema27Count("J") > CONTROL_FLOW_NODE_LIMIT OrElse _
       Schema27Count("H") > CONTROL_FLOW_NODE_LIMIT * 4 Then
        FailureText = "compiler control-flow budget exceeded"
        Return 0
    End If
    If ReplayControlFlowCache(Blocks(), BlockCount, WorkLeft) Then
        FailureText = ""
        Return -1
    End If
    ReDim Blocks(0 To Schema27Count("CB"))
    Dim As LongInt RowIndex = Schema27First("N")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkCount = 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CB")
    Dim As LongInt NodeRow, PhaseRow, RelatedRow, Slot, TargetSlot
    Dim As String IdentityText, PhaseIdentity, EdgeText
    Dim As String KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then Return 0
    Dim As Integer HasEndKeyword
    For KeywordSlot As Integer = 1 To UBound(KeywordNames)
        If KeywordNames(KeywordSlot) = "END" Then HasEndKeyword = -1
    Next KeywordSlot
    If HasEndKeyword = 0 Then
        FailureText = "compiler control-flow END keyword identity is incomplete"
        Return 0
    End If
    Do While RowIndex > 0
        BlockCount += 1
        Schema27Rows(RowIndex).WorkOrdinal = BlockCount
        NodeRow = Schema27Find("N", Schema27Value(Schema27Find("CN", Schema27Value(RowIndex, 1)), 2))
        PhaseRow = Schema27Find("PH", Schema27Value(RowIndex, 2))
        If NodeRow = 0 OrElse PhaseRow = 0 Then Return 0
        IdentityText = Schema27Value(NodeRow, 1)
        With Blocks(BlockCount)
            .RowIndex = RowIndex: .NodeRow = NodeRow: .PhaseRow = PhaseRow
            .OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", IdentityText), 3))
            .KindText = Schema27Property(IdentityText, "kind")
            .BranchText = Schema27Property(IdentityText, "branch-kind")
            If EmptyBodyKeyword(.OwnerRow, KeywordNames()) = "END" Then
                RelatedRow = Schema27Find("BEND", Schema27Value(.OwnerRow, 3))
                ' END terminates the program; END IF/SUB/etc. instead close
                ' the compiler's recorded block. STOP is not termination.
                If Schema27Value(RelatedRow, 2) <> Schema27Value(.OwnerRow, 1) Then .Terminates = -1
            End If
        End With
        Schema27Rows(NodeRow).WorkOrdinal = BlockCount
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 1 To BlockCount
        With Blocks(Slot)
            RelatedRow = Schema27Alias(Schema27Key("block-ordinal", Schema27Value(.RowIndex, 2), _
                LTrim(Str(Schema27Number(.RowIndex, 3) + 1))))
            .NextBlock = Schema27Rows(RelatedRow).WorkOrdinal
        End With
    Next Slot
    If ControlFlowIndexNestedActions(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then Return 0
    RowIndex = Schema27First("J")
    Do While RowIndex > 0
        FailureText = "compiler control-flow case receipts are incomplete at node " + Schema27Value(RowIndex, 1)
        NodeRow = Schema27Find("N", Schema27Value(RowIndex, 1))
        Slot = Schema27Rows(NodeRow).WorkOrdinal
        If Slot < 1 OrElse (Blocks(Slot).NodeRow <> NodeRow AndAlso Blocks(Slot).EmbeddedTable <> NodeRow) Then Return 0
        If Schema27Number(RowIndex, 2) <> Blocks(Slot).CaseCount Then Return 0
        RelatedRow = Schema27Number(RowIndex, 3)
        If RelatedRow < 0 OrElse (Blocks(Slot).CaseCount = 0 AndAlso RelatedRow <> 0) OrElse _
           (Blocks(Slot).CaseCount > 0 AndAlso RelatedRow <= Blocks(Slot).LastCaseValue) Then Return 0
        Blocks(Slot).LastCaseValue = RelatedRow
        Schema27Rows(RowIndex).WorkOrdinal = Schema27Rows(NodeRow).WorkCount
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(NodeRow).WorkCount = RowIndex
        Blocks(Slot).CaseCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CE")
    Do While RowIndex > 0
        FailureText = "compiler control-flow edge is incomplete at block " + Schema27Value(RowIndex, 2)
        RelatedRow = Schema27Find("CB", Schema27Value(RowIndex, 2))
        Slot = Schema27Rows(RelatedRow).WorkOrdinal
        If Slot < 1 Then Return 0
        EdgeText = Schema27Value(RowIndex, 4)
        TargetSlot = 0
        PhaseIdentity = Schema27Value(RowIndex, 1)
        If EdgeText = "fallthrough" Then
            TargetSlot = Schema27Rows(Schema27Find("CB", Schema27Value(RowIndex, 3))).WorkOrdinal
        ElseIf Schema20Choice(EdgeText, "|label|conditional-label|case-label|default-label|subroutine-call|") <> 0 AndAlso _
            Schema27Value(RowIndex, 5) <> "0" Then
            IdentityText = Schema27Value(RowIndex, 5)
            TargetSlot = ControlFlowLabelBlock(PhaseIdentity, IdentityText)
        End If
        If Schema20Choice(EdgeText, "|fallthrough|label|conditional-label|case-label|default-label|") <> 0 AndAlso _
           (TargetSlot < 1 OrElse Blocks(TargetSlot).PhaseRow <> Blocks(Slot).PhaseRow) Then Return 0
        Schema27Rows(RowIndex).WorkCount = Blocks(Slot).FirstEdge
        Schema27Rows(RowIndex).WorkValue = TargetSlot
        Blocks(Slot).FirstEdge = RowIndex
        Blocks(Slot).EdgeCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ValidateControlFlowReceipts(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        If WorkLeft < 0 Then FailureText = "compiler control-flow budget exceeded"
        Return 0
    End If
    If ControlFlowIndexTableTargets(Blocks(), BlockCount, WorkLeft, FailureText, KeywordNames()) = 0 Then Return 0
    FailureText = ""
    CaptureControlFlowCache Blocks(), BlockCount, WorkLeft
    Return -1
End Function

' -------------------------------------------------------------------------
' Conservative bounded reachability
' -------------------------------------------------------------------------

Sub ControlFlowQueue(ByVal Slot As LongInt, Queue() As LongInt, Marks() As LongInt, _
    ByVal Stamp As LongInt, ByRef Count As LongInt, ByRef WorkLeft As LongInt)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Slot < 1 OrElse Slot > UBound(Marks) Then Exit Sub
    If Marks(Slot) = Stamp Then Exit Sub
    If Count > UBound(Queue) Then
        WorkLeft = -1
        Exit Sub
    End If
    Marks(Slot) = Stamp
    Queue(Count) = Slot: Count += 1
End Sub

Function QueueCompilerControlSuccessors(Blocks() As CompilerControlBlock, ByVal Slot As LongInt, _
    Queue() As LongInt, Marks() As LongInt, ByVal Stamp As LongInt, ByRef Count As LongInt, _
    ByRef HasUnknown As Integer, ByRef WorkLeft As LongInt) As Integer
    If Slot < 1 OrElse Slot > UBound(Blocks) Then Return 0
    If Blocks(Slot).Terminates <> 0 Then Return -1
    Dim As LongInt PairRow, EdgeRow
    If Blocks(Slot).HasOpaqueFlow <> 0 Then
        HasUnknown = -1
    ElseIf Blocks(Slot).TerminalTarget > 0 Then
        ControlFlowQueue Blocks(Slot).TerminalTarget, Queue(), Marks(), Stamp, Count, WorkLeft
    ElseIf Blocks(Slot).EmbeddedTable > 0 Then
        ControlFlowQueue Blocks(Slot).TableDefault, Queue(), Marks(), Stamp, Count, WorkLeft
        PairRow = Schema27Rows(Blocks(Slot).EmbeddedTable).WorkCount
        Do While PairRow > 0
            ControlFlowQueue Schema27Rows(PairRow).WorkValue, Queue(), Marks(), Stamp, Count, WorkLeft
            If WorkLeft < 0 Then Return 0
            PairRow = Schema27Rows(PairRow).WorkOrdinal
        Loop
    End If
    EdgeRow = Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Select Case Schema27Value(EdgeRow, 4)
        Case "fallthrough"
            If Blocks(Slot).EmbeddedTable = 0 OrElse Blocks(Slot).HasOpaqueFlow <> 0 Then _
                ControlFlowQueue Schema27Rows(EdgeRow).WorkValue, Queue(), Marks(), Stamp, Count, WorkLeft
        Case "unknown-indirect", "unknown-assembly", "subroutine-return", "subroutine-call"
            HasUnknown = -1
        Case Else
            ControlFlowQueue Schema27Rows(EdgeRow).WorkValue, Queue(), Marks(), Stamp, Count, WorkLeft
        End Select
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
    Return (WorkLeft >= 0)
End Function

' Query results: 1 means the target is reachable, 0 means it is not, and -1
' means an observed unknown transfer or exhausted work prevents a proof.
' Unknown conditions retain all compiler edges. Cycles use one visit per
' block; no iteration count, constant folding or termination guess is made.
Function CompilerControlReaches(Blocks() As CompilerControlBlock, ByVal StartSlot As LongInt, _
    ByVal TargetSlot As LongInt, Queue() As LongInt, Marks() As LongInt, _
    ByVal Stamp As LongInt, ByRef WorkLeft As LongInt, _
    ByVal LowerBound As LongInt = 1, ByVal UpperBound As LongInt = 0) As Integer
    Dim As LongInt Count, ReadIndex, Slot, PhaseRow
    Dim As Integer HasUnknown
    If StartSlot < 1 OrElse TargetSlot < 1 OrElse StartSlot > UBound(Blocks) OrElse _
       TargetSlot > UBound(Blocks) Then Return -1
    If UpperBound = 0 Then UpperBound = CLngInt(UBound(Blocks))
    If LowerBound < 1 OrElse UpperBound > UBound(Blocks) OrElse LowerBound > UpperBound OrElse _
       TargetSlot < LowerBound OrElse TargetSlot > UpperBound Then Return -1
    PhaseRow = Blocks(StartSlot).PhaseRow
    If PhaseRow <> Blocks(TargetSlot).PhaseRow Then Return -1
    ControlFlowQueue StartSlot, Queue(), Marks(), Stamp, Count, WorkLeft
    Do While ReadIndex < Count AndAlso WorkLeft >= 0
        Slot = Queue(ReadIndex): ReadIndex += 1
        If Slot < LowerBound OrElse Slot > UpperBound Then Continue Do
        If Slot = TargetSlot Then Return 1
        If QueueCompilerControlSuccessors(Blocks(), Slot, Queue(), Marks(), Stamp, Count, HasUnknown, WorkLeft) = 0 Then Return -1
    Loop
    If WorkLeft < 0 OrElse HasUnknown <> 0 Then Return -1
    Return 0
End Function

#EndIf
' end of fb_linter_control_flow.bi
