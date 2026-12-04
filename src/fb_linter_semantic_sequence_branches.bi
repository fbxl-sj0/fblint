' Project: fb-linter compiler integration
' File: fb_linter_semantic_sequence_branches.bi
' Purpose: Validate observed conditional tails of native cleanup sequences.
' Responsibilities: Right-child evaluation, phased labels and complete CE receipts.
' This file intentionally does NOT infer arbitrary nested transfers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_SEQUENCE_BRANCHES_BI
#Define FB_LINTER_SEMANTIC_SEQUENCE_BRANCHES_BI

' Native LINK evaluates both children, in order. Only its final right-child
' chain supplies this contract. Conditional expressions and earlier transfers
' cannot be substituted for that guaranteed evaluation path.
Private Function Schema27SequenceTail(ByVal NodeRow As LongInt, RightNodes() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If Schema27Number(NodeRow, 4) <> 15 Then Return 0
    For Depth As LongInt = 0 To 65536 ' FBC's bounded phase-tree depth.
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeRow = 0 Then Return 0
        If Schema27Number(NodeRow, 4) <> 15 Then
            If Schema27Number(NodeRow, 4) = 3 OrElse Schema27Number(NodeRow, 4) = 4 Then Return NodeRow
            Return 0
        End If
        Dim As LongInt ChildRow = RightNodes(NodeRow)
        If ChildRow = 0 Then Return 0
        If Schema27Value(Schema27Find("EV", Schema27Value(NodeRow, 1), Schema27Value(ChildRow, 1)), 4) <> "always" Then WorkLeft = -1: Return 0
        NodeRow = ChildRow
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Function Schema27ValidateSequenceBranches() As Integer
    Dim As LongInt RightNodes(), Targets(), BranchEdges(), NodeRow, RowIndex
    ReDim RightNodes(0 To Schema27RowCount)
    ReDim Targets(0 To Schema27RowCount)
    ReDim BranchEdges(0 To Schema27RowCount)
    ' Two whole-model N passes plus one H, CE and K pass fit inside twice the
    ' accepted row count. Keep a separate fixed allowance for nested tail walks.
    Const SEQUENCE_TAIL_WORK_LIMIT As LongInt = 4000000
    Dim As LongInt WorkLeft = Schema27RowCount * 2 + SEQUENCE_TAIL_WORK_LIMIT
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 3) = "right" Then RightNodes(Schema27Find("N", Schema27Value(RowIndex, 2))) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso Schema27Value(RowIndex, 5) = "branch-target" Then
            NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            If Targets(NodeRow) Then Return 0
            Targets(NodeRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CE")
    Do While RowIndex > 0
        WorkLeft -= 1
        NodeRow = Schema27Find("N", Schema27Value(Schema27Find("CN", Schema27Value(RowIndex, 2)), 2))
        If Schema27Number(NodeRow, 4) = 15 AndAlso Schema27Value(RowIndex, 4) = "conditional-label" Then
            If BranchEdges(NodeRow) Then Return 0
            BranchEdges(NodeRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Left(Schema27Value(RowIndex, 3), 21) = "sequence-tail-branch-" AndAlso Schema27Value(RowIndex, 3) <> "sequence-tail-branch-node" Then Return 0
        If Schema27Value(RowIndex, 3) = "sequence-tail-branch-node" Then
            NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "node" OrElse Schema27Value(NodeRow, 3) <> "root" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "sequence-tail-branch-contracts"), 3) <> "available" Then Return 0
            Dim As LongInt TailRow = Schema27SequenceTail(NodeRow, RightNodes(), WorkLeft)
            Dim As String PhaseText = Schema27Value(Schema27Find("NP", Schema27Value(NodeRow, 1)), 2)
            Dim As String LabelText = Schema27Value(Targets(TailRow), 4)
            If TailRow = 0 OrElse Schema27Value(TailRow, 1) <> Schema27Value(RowIndex, 4) OrElse Targets(TailRow) = 0 OrElse _
               Schema27Rows(TailRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("NP", Schema27Value(TailRow, 1)), 2) <> PhaseText OrElse _
               Schema27Find("CL", PhaseText, LabelText) = 0 OrElse BranchEdges(NodeRow) = 0 OrElse _
               Schema27Value(BranchEdges(NodeRow), 5) <> LabelText OrElse Schema27Value(BranchEdges(NodeRow), 1) <> PhaseText Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If BranchEdges(RowIndex) AndAlso Schema27Find("K", "node", Schema27Value(RowIndex, 1), "sequence-tail-branch-node") = 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "root" AndAlso Schema27Number(RowIndex, 4) = 15 AndAlso Schema27Find("NP", Schema27Value(RowIndex, 1)) > 0 AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "sequence-tail-branch-contracts"), 3) = "available" Then
            Dim As LongInt TailRow = Schema27SequenceTail(RowIndex, RightNodes(), WorkLeft)
            Dim As String PhaseText = Schema27Value(Schema27Find("NP", Schema27Value(RowIndex, 1)), 2)
            If Targets(TailRow) AndAlso Schema27Find("CL", PhaseText, Schema27Value(Targets(TailRow), 4)) > 0 AndAlso _
               Schema27Find("K", "node", Schema27Value(RowIndex, 1), "sequence-tail-branch-node") = 0 Then Return 0
            If BranchEdges(RowIndex) AndAlso Targets(TailRow) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return WorkLeft >= 0
End Function

#EndIf
' end of fb_linter_semantic_sequence_branches.bi
