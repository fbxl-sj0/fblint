' Project: fb-linter common branch statements
' File: fb_linter_shared_branch_context.bi
' Purpose: Preserve selection, macro boundaries and structured exit behavior.
' Responsibilities: Bound predicates, physical invocation groups and native exits.
' This file intentionally does NOT treat a missing branch target as harmless.
#Ifndef FB_LINTER_SHARED_BRANCH_CONTEXT_BI
#Define FB_LINTER_SHARED_BRANCH_CONTEXT_BI

Type SharedBranchPredicate
    ExpressionRow As LongInt
    StatementRow As LongInt
    NextPredicate As LongInt
End Type

Private Sub SharedBranchAddPredicate(ByVal GroupSlot As LongInt, ByVal ExpressionRow As LongInt, ByVal StatementRow As LongInt, _
    Predicates() As SharedBranchPredicate, ByRef Count As LongInt, Heads() As Long)
    Count += 1
    If Count > UBound(Predicates) Then ReDim Preserve Predicates(0 To (UBound(Predicates) + 1) * 2 - 1)
    With Predicates(Count)
        .ExpressionRow = ExpressionRow: .StatementRow = StatementRow: .NextPredicate = Heads(GroupSlot)
    End With
    Heads(GroupSlot) = CLng(Count)
End Sub

Private Function SharedBranchPredicates(Groups() As SharedBranchGroup, ByVal GroupCount As LongInt, _
    Arms() As SharedBranchArm, ByVal ArmCount As LongInt, BlockSlots() As Long, _
    Conditions() As IfConditionInput, ByVal ConditionCount As LongInt, SelectGroups() As SelectInputGroup, _
    ByVal SelectCount As LongInt, Clauses() As SelectInputClause, Alternatives() As SelectInputAlternative, _
    ByVal AlternativeCount As LongInt, Predicates() As SharedBranchPredicate, Heads() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Long HeaderGroups()
    ReDim HeaderGroups(0 To Schema27RowCount): ReDim Heads(0 To GroupCount): ReDim Predicates(0 To 31)
    Dim As LongInt Count
    For Slot As LongInt = 1 To ArmCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Groups(Arms(Slot).GroupSlot).IsSelect = 0 AndAlso Arms(Slot).HeaderRow > 0 Then HeaderGroups(Arms(Slot).HeaderRow) = CLng(Arms(Slot).GroupSlot)
    Next Slot
    For Slot As LongInt = 1 To ConditionCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt GroupSlot = HeaderGroups(Conditions(Slot).StatementRow)
        If GroupSlot < 1 Then FailureText = "shared branch condition has no arm owner": Return 0
        SharedBranchAddPredicate GroupSlot, Conditions(Slot).ExpressionRow, Conditions(Slot).StatementRow, Predicates(), Count, Heads()
    Next Slot
    For Slot As LongInt = 1 To SelectCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        SharedBranchAddPredicate BlockSlots(SelectGroups(Slot).ConstructRow), SelectGroups(Slot).SelectorRow, _
            SelectGroups(Slot).HeaderRow, Predicates(), Count, Heads()
    Next Slot
    For Slot As LongInt = 1 To AlternativeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ClauseSlot = Alternatives(Slot).ClauseSlot
        Dim As LongInt GroupSlot = BlockSlots(SelectGroups(Clauses(ClauseSlot).GroupSlot).ConstructRow)
        SharedBranchAddPredicate GroupSlot, Alternatives(Slot).FirstRow, Clauses(ClauseSlot).StatementRow, Predicates(), Count, Heads()
        If Alternatives(Slot).LastRow > 0 Then SharedBranchAddPredicate GroupSlot, Alternatives(Slot).LastRow, _
            Clauses(ClauseSlot).StatementRow, Predicates(), Count, Heads()
    Next Slot
    Return -1
End Function

Private Function SharedBranchMacroRoot(ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt MacroRow = Schema27Find("MR", "statement", Schema27Value(StatementRow, 1), "start")
    If MacroRow = 0 Then Return 0
    Dim As LongInt Identity = Schema27Number(MacroRow, 3)
    If Identity < 1 Then FailureText = "shared branch macro identity is unavailable": Return 0
    Dim As LongInt RootId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Identity = 0 Then Return RootId
        RootId = Identity
        Dim As LongInt Invocation = Schema27Find("MI", LTrim(Str(Identity)))
        If Invocation = 0 Then FailureText = "shared branch macro ancestry is unavailable": Return 0
        Identity = Schema27Number(Invocation, 2)
    Next Depth
    FailureText = "shared branch macro ancestry exceeds its depth limit": Return 0
End Function

Private Function SharedBranchGuards(Groups() As SharedBranchGroup, ByVal GroupCount As LongInt, BlockSlots() As Long, _
    Active() As UByte, MacroRoots() As Long, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As UByte Operations(), UnsafeProcedure()
    If IndexHandlerOperations(Operations(), WorkLeft) = 0 Then FailureText = "shared branch control operations are unavailable": Return 0
    ReDim UnsafeProcedure(0 To UBound(ContractSymbols)): ReDim MacroRoots(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) <> "procedure-return" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 1))
            UnsafeProcedure(Schema27Number(StatementRow, 4)) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        MacroRoots(RowIndex) = CLng(SharedBranchMacroRoot(RowIndex, WorkLeft, FailureText))
        If Len(FailureText) Then Return 0
        Dim As String RoleText = Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2)
        If RoleText = "label" OrElse RoleText = "assembly-line" Then UnsafeProcedure(Schema27Number(RowIndex, 4)) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Long ClosingGroups(), LabelGroups()
    Dim As UByte Closed()
    ReDim ClosingGroups(0 To Schema27RowCount): ReDim LabelGroups(0 To UBound(ContractSymbols)): ReDim Closed(0 To GroupCount)
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Groups(Slot)
            If UnsafeProcedure(Schema27Number(.HeaderRow, 4)) Then .PrefixSafe = 0: .TailSafe = 0
            If .IsSelect Then
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("BEND", Schema27Value(.BlockRow, 1)), 2))
                If StatementRow = 0 Then FailureText = "shared branch SELECT closure is unavailable": Return 0
                ClosingGroups(StatementRow) = CLng(Slot)
            End If
        End With
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Active(NodeId) = 0 OrElse ContractNodes(NodeId).ClassId <> 21 OrElse ContractNodes(NodeId).ParentId > 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        Dim As LongInt GroupSlot = ClosingGroups(StatementRow)
        If GroupSlot > 0 Then
            Dim As LongInt LabelId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            If LabelId < 1 Then FailureText = "shared branch SELECT closing label is unavailable": Return 0
            LabelGroups(LabelId) = CLng(GroupSlot): Closed(GroupSlot) = 1
        End If
    Next NodeId
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Groups(Slot).IsSelect AndAlso Closed(Slot) = 0 Then FailureText = "shared branch SELECT closing owner is unavailable": Return 0
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Active(NodeId) = 0 OrElse ContractNodes(NodeId).ClassId <> 7 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(ContractNodes(NodeId).RootId))), 3))
        If Schema27Number(StatementRow, 9) <> 277 Then Continue For
        If ContractNodes(NodeId).BranchKind <> "unconditional" OrElse ContractNodes(NodeId).BranchTargetId < 1 Then
            FailureText = "shared branch EXIT target is unavailable": Return 0
        End If
        Dim As LongInt TargetGroup = LabelGroups(EnumCanonicalSymbolId(ContractNodes(NodeId).BranchTargetId))
        If TargetGroup > 0 Then Groups(TargetGroup).TailSafe = 0
    Next NodeId
    Return -1
End Function

#EndIf
' end of fb_linter_shared_branch_context.bi
