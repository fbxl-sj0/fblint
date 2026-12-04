' Project: fb-linter common branch statements
' File: fb_linter_shared_branch_inputs.bi
' Purpose: Index complete native IF and SELECT arm statement sequences.
' Responsibilities: Ordered membership, pre-load roots and declaration ownership.
' This file intentionally does NOT recover blocks from indentation or spelling.
#Ifndef FB_LINTER_SHARED_BRANCH_INPUTS_BI
#Define FB_LINTER_SHARED_BRANCH_INPUTS_BI

Const SHARED_BRANCH_WORK_LIMIT As LongInt = 96000000
Const SHARED_BRANCH_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const SHARED_BRANCH_KEY_LIMIT As LongInt = 16 * 1024 * 1024
Const SHARED_BRANCH_FINDING_LIMIT As LongInt = 100000

Type SharedBranchGroup
    BlockRow As LongInt
    HeaderRow As LongInt
    FirstArm As LongInt
    LastArm As LongInt
    ArmCount As LongInt
    HasElse As Integer
    IsSelect As Integer
    PrefixSafe As Integer
    TailSafe As Integer
End Type

Type SharedBranchArm
    GroupSlot As LongInt
    HeaderRow As LongInt
    Ordinal As LongInt
    FirstStatement As LongInt
    LastStatement As LongInt
    Count As LongInt
    NextArm As LongInt
End Type

Private Function SharedBranchAddArm(ByVal GroupSlot As LongInt, ByVal HeaderRow As LongInt, ByVal Ordinal As LongInt, _
    Groups() As SharedBranchGroup, Arms() As SharedBranchArm, ByRef ArmCount As LongInt) As LongInt
    ArmCount += 1
    If ArmCount > UBound(Arms) Then ReDim Preserve Arms(0 To (UBound(Arms) + 1) * 2 - 1)
    With Arms(ArmCount)
        .GroupSlot = GroupSlot: .HeaderRow = HeaderRow: .Ordinal = Ordinal
    End With
    With Groups(GroupSlot)
        If .LastArm Then Arms(.LastArm).NextArm = ArmCount Else .FirstArm = ArmCount
        .LastArm = ArmCount: .ArmCount += 1
    End With
    Return ArmCount
End Function

Private Function SharedBranchAddMember(ByVal ArmSlot As LongInt, ByVal StatementRow As LongInt, Arms() As SharedBranchArm, _
    Membership() As Long, NextStatement() As Long, PreviousStatement() As Long) As Integer
    If ArmSlot < 1 OrElse StatementRow < 1 OrElse Membership(StatementRow) Then Return 0
    Membership(StatementRow) = CLng(ArmSlot)
    With Arms(ArmSlot)
        PreviousStatement(StatementRow) = CLng(.LastStatement)
        If .LastStatement Then NextStatement(.LastStatement) = CLng(StatementRow) Else .FirstStatement = StatementRow
        .LastStatement = StatementRow: .Count += 1
    End With
    Return -1
End Function

Private Function SharedBranchIndexArms(Groups() As SharedBranchGroup, ByRef GroupCount As LongInt, _
    Arms() As SharedBranchArm, ByRef ArmCount As LongInt, BlockSlots() As Long, Membership() As Long, _
    NextStatement() As Long, PreviousStatement() As Long, Conditions() As IfConditionInput, ByRef ConditionCount As LongInt, _
    SelectGroups() As SelectInputGroup, ByRef SelectCount As LongInt, Alternatives() As SelectInputAlternative, _
    ByRef AlternativeCount As LongInt, Clauses() As SelectInputClause, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As IfArmInput IfArms()
    Dim As LongInt IfCount, ClauseCount
    If IndexIfArmInputs(IfArms(), IfCount) = 0 OrElse IndexIfConditionInputs(Conditions(), ConditionCount) = 0 OrElse _
       IndexSelectInputs(SelectGroups(), SelectCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        FailureText = "shared branch original arm observations are incomplete": Return 0
    End If
    ReDim Groups(0 To 31): ReDim Arms(0 To 31)
    ReDim BlockSlots(0 To Schema27RowCount): ReDim Membership(0 To Schema27RowCount)
    ReDim NextStatement(0 To Schema27RowCount): ReDim PreviousStatement(0 To Schema27RowCount)
    Dim As Long IfSlots(), Expected(), CurrentArm(), ClauseSlots()
    ReDim IfSlots(0 To Schema27RowCount): ReDim Expected(0 To Schema27RowCount)
    ReDim CurrentArm(0 To Schema27RowCount): ReDim ClauseSlots(0 To Schema27RowCount)
    For Slot As LongInt = 1 To IfCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt BlockRow = IfArms(Slot).ConstructRow, GroupSlot = BlockSlots(BlockRow)
        If GroupSlot = 0 Then
            GroupCount += 1: GroupSlot = GroupCount
            If GroupCount > UBound(Groups) Then ReDim Preserve Groups(0 To (UBound(Groups) + 1) * 2 - 1)
            BlockSlots(BlockRow) = CLng(GroupSlot)
            With Groups(GroupSlot)
                .BlockRow = BlockRow: .HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
                .PrefixSafe = -1: .TailSafe = -1
            End With
        End If
        Dim As LongInt ArmSlot = SharedBranchAddArm(GroupSlot, IfArms(Slot).HeaderRow, IfArms(Slot).Ordinal, Groups(), Arms(), ArmCount)
        IfSlots(IfArms(Slot).PropertyRow) = CLng(ArmSlot)
        Expected(IfArms(Slot).PropertyRow) = CLng(IfArms(Slot).ItemCount)
        If FblintTsvField(Schema27Value(IfArms(Slot).PropertyRow, 4), 0) = "else" Then Groups(GroupSlot).HasElse = -1
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, 17) = "if-arm-statement:" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt ArmRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), _
                "if-arm:" + FblintTsvField(Payload, 0) + ":" + FblintTsvField(Payload, 1))
            Dim As LongInt ArmSlot = IfSlots(ArmRow), StatementRow = Schema27Find("ST", Mid(PropertyText, 18))
            If SharedBranchAddMember(ArmSlot, StatementRow, Arms(), Membership(), NextStatement(), PreviousStatement()) = 0 Then
                FailureText = "shared branch IF membership is incomplete": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To IfCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ArmSlot = IfSlots(IfArms(Slot).PropertyRow)
        ' Inline GOTO arms have a separate compiler transfer receipt and no
        ' ordinary ST member. They are valid but cannot share movable code.
        If Arms(ArmSlot).Count <> Expected(IfArms(Slot).PropertyRow) Then
            If IfArms(Slot).FirstStatementRow <> 0 Then FailureText = "shared branch IF count disagrees": Return 0
            Groups(Arms(ArmSlot).GroupSlot).PrefixSafe = 0: Groups(Arms(ArmSlot).GroupSlot).TailSafe = 0
        End If
    Next Slot
    For Slot As LongInt = 1 To SelectCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        GroupCount += 1
        If GroupCount > UBound(Groups) Then ReDim Preserve Groups(0 To (UBound(Groups) + 1) * 2 - 1)
        With Groups(GroupCount)
            .BlockRow = SelectGroups(Slot).ConstructRow: .HeaderRow = SelectGroups(Slot).HeaderRow
            .IsSelect = -1: .HasElse = SelectGroups(Slot).HasElse: .PrefixSafe = -1: .TailSafe = -1
            BlockSlots(.BlockRow) = CLng(GroupCount)
        End With
    Next Slot
    For Slot As LongInt = 1 To ClauseCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt GroupSlot = BlockSlots(SelectGroups(Clauses(Slot).GroupSlot).ConstructRow)
        Dim As LongInt ArmSlot = SharedBranchAddArm(GroupSlot, Clauses(Slot).StatementRow, Clauses(Slot).Ordinal, Groups(), Arms(), ArmCount)
        ClauseSlots(Clauses(Slot).StatementRow) = CLng(ArmSlot)
    Next Slot
    ' ST order is parser order. Accepted CASE receipts identify every clause;
    ' direct BLK ownership distinguishes its body from nested constructs.
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3)), GroupSlot = BlockSlots(BlockRow)
        If GroupSlot > 0 AndAlso Groups(GroupSlot).IsSelect Then
            If ClauseSlots(RowIndex) Then
                CurrentArm(GroupSlot) = ClauseSlots(RowIndex)
            ElseIf Schema27Value(Schema27Find("BEND", Schema27Value(BlockRow, 1)), 2) <> Schema27Value(RowIndex, 1) Then
                If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) <> "parsed" OrElse _
                   SharedBranchAddMember(CurrentArm(GroupSlot), RowIndex, Arms(), Membership(), NextStatement(), PreviousStatement()) = 0 Then
                    FailureText = "shared branch CASE membership is incomplete": Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Groups(Slot).ArmCount < 2 OrElse Groups(Slot).HasElse = 0 Then
            Groups(Slot).PrefixSafe = 0: Groups(Slot).TailSafe = 0
        End If
    Next Slot
    Return -1
End Function

' An escaping address prevents proving that a prefix call cannot change a
' condition local through an earlier alias. Mark actual address/ByRef inputs,
' independently of whether the particular call currently writes its formal.
Private Function SharedBranchMarkEscape(ByVal NodeId As LongInt, Escaped() As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId = 0 Then Return -1
    With ContractNodes(NodeId)
        If .ClassId = 17 OrElse .ClassId = 23 Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(.SymbolId)
            If SymbolId > 0 Then Escaped(SymbolId) = 1
        End If
        If SharedBranchMarkEscape(.LeftId, Escaped(), WorkLeft, Depth + 1) = 0 Then Return 0
        Return SharedBranchMarkEscape(.RightId, Escaped(), WorkLeft, Depth + 1)
    End With
End Function

Private Function SharedBranchNativeIndex(Heads() As LongInt, Links() As LongInt, Escaped() As UByte, Active() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Heads(0 To Schema27RowCount): ReDim Links(0 To UBound(ContractNodes))
    ReDim Escaped(0 To UBound(ContractSymbols))
    Dim As LongInt Tails()
    Dim As String FormalModes()
    Dim As UByte Seen()
    ReDim Tails(0 To Schema27RowCount): ReDim Active(0 To UBound(ContractNodes)): ReDim Seen(0 To UBound(ContractNodes))
    ReDim FormalModes(0 To UBound(ContractSymbols))
    For Slot As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With ContractParameters(Slot)
            If .SymbolId > 0 Then FormalModes(.SymbolId) = .ModeText
        End With
    Next Slot
    Dim As LongInt RowIndex = Schema27First("NP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(Schema27Find("PH", Schema27Value(RowIndex, 2)), 3) = "pre-load" Then Active(Schema27Number(RowIndex, 1)) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If Active(NodeId) AndAlso Seen(NodeId) = 0 Then
            Seen(NodeId) = 1
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
            If Schema27Value(RowIndex, 3) = "root" AndAlso StatementRow > 0 Then
                If Heads(StatementRow) = 0 Then Heads(StatementRow) = NodeId Else Links(Tails(StatementRow)) = NodeId
                Tails(StatementRow) = NodeId
            End If
            With ContractNodes(NodeId)
                If .ClassId = 6 Then
                    If SharedBranchMarkEscape(.LeftId, Escaped(), WorkLeft) = 0 Then Return 0
                ElseIf .ClassId = 23 Then
                    If SharedBranchMarkEscape(NodeId, Escaped(), WorkLeft) = 0 Then Return 0
                ElseIf .ClassId = 22 Then
                    Dim As String ModeText = Schema27Value(Schema27Find("K", "node", LTrim(Str(NodeId)), "passing-mode"), 4)
                    If Schema20Choice(ModeText, "|byval|byref|bydesc|default|") = 0 Then
                        FailureText = "shared branch argument mode is unavailable": Return 0
                    End If
                    ' ARG records a written override. Default passing uses
                    ' the selected G formal, including compiler RTL calls.
                    If ModeText = "default" AndAlso .SymbolId > 0 Then
                        ModeText = FormalModes(.SymbolId)
                        If Schema20Choice(ModeText, "|byval|byref|bydesc|") = 0 Then
                            FailureText = "shared branch selected formal mode is unavailable": Return 0
                        End If
                    End If
                    If ModeText <> "byval" AndAlso SharedBranchMarkEscape(.LeftId, Escaped(), WorkLeft) = 0 Then Return 0
                End If
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_shared_branch_inputs.bi
