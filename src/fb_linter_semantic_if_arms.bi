' Project: fb-linter compiler integration
' File: fb_linter_semantic_if_arms.bi
' Purpose: Validate accepted IF arm roles and direct statement membership.
' Responsibilities: Complete constructs, independent markers, counts and owners.
' This file intentionally does NOT infer arm boundaries from source ranges.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_IF_ARMS_BI
#Define FB_LINTER_SEMANTIC_IF_ARMS_BI

Type IfArmInput
    PropertyRow As LongInt
    ConstructRow As LongInt
    HeaderRow As LongInt
    ModeRow As LongInt
    ClosingRow As LongInt
    LocationRow As LongInt
    MacroOriginRow As LongInt
    Ordinal As LongInt
    ItemCount As LongInt
    FirstStatementRow As LongInt
End Type

Private Function IfArmDecimal(ByRef Text As String, ByVal Minimum As LongInt, ByRef Value As LongInt) As Integer
    If FblintParseSemanticInteger(Text, Value) = 0 OrElse Value < Minimum Then Return 0
    Return Text = LTrim(Str(Value))
End Function

' Property keys use at most three colon-separated identities. Restrict their
' spelling before splitting so large or malformed keys cannot allocate indexes.
Private Function IfArmKey(ByVal Text As String, ByRef Kind As String, ByRef Identity As LongInt, _
    ByRef Ordinal As LongInt, ByRef Item As LongInt) As Integer
    Kind = "": Identity = 0: Ordinal = 0: Item = 0
    Dim As Integer Separator = Instr(Text, ":")
    If Separator = 0 Then Return 0
    Kind = Left(Text, Separator - 1)
    If Schema20Choice(Kind, "|if-construct|if-arm|if-arm-end|if-arm-statement|if-arm-transfer|if-end|") = 0 Then Return 0
    If Len(Text) > 128 Then Return -1
    For Position As Integer = 1 To Len(Text)
        If Mid(Text, Position, 1) = ":" Then Mid(Text, Position, 1) = Chr(9)
    Next Position
    Dim As Integer Count = 2
    If Kind = "if-arm" OrElse Kind = "if-arm-end" Then Count = 3
    If Kind = "if-arm-transfer" Then Count = 4
    If FblintTsvFieldCount(Text) <> Count OrElse IfArmDecimal(FblintTsvField(Text, 1), 1, Identity) = 0 Then Return -1
    If Count >= 3 AndAlso IfArmDecimal(FblintTsvField(Text, 2), 1, Ordinal) = 0 Then Return -1
    If Count = 4 AndAlso IfArmDecimal(FblintTsvField(Text, 3), 1, Item) = 0 Then Return -1
    Return 1
End Function

Function IndexIfArmInputs(Inputs() As IfArmInput, ByRef InputCount As LongInt, _
    ByVal WorkBudget As LongInt = 4 * SCHEMA27_ROW_LIMIT) As Integer
    InputCount = 0
    ReDim Inputs(0 To 31)
    If WorkBudget < Schema27RowCount Then Return 0
    Dim As Long ModeRows(), ArmSlots(), SeenItems(), EndRows(), EndCounts()
    Dim As UByte Related(), Marked(), Headers(), Members()
    ReDim ModeRows(0 To Schema27RowCount), ArmSlots(0 To Schema27RowCount)
    ReDim SeenItems(0 To Schema27RowCount), EndRows(0 To Schema27RowCount), EndCounts(0 To Schema27RowCount)
    ReDim Related(0 To Schema27RowCount), Marked(0 To Schema27RowCount)
    ReDim Headers(0 To Schema27RowCount), Members(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = WorkBudget
    ' Modes precede arms, which precede member/count validation. All scratch
    ' belongs to this call; other consumers' row and alias fields stay intact.
    For Phase As Integer = 0 To 2
        Dim As LongInt RowIndex = Schema27First("K")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As String Key = Schema27Value(RowIndex, 3), Kind
            Dim As LongInt Identity, Ordinal, Item
            Dim As Integer KeyResult = IfArmKey(Key, Kind, Identity, Ordinal, Item)
            If KeyResult < 0 Then Return 0
            If KeyResult > 0 Then
                WorkLeft -= Len(Key): If WorkLeft < 0 Then Return 0
                Related(RowIndex) = 1
                Dim As String Owner = Schema27Value(RowIndex, 2), Payload = Schema27Value(RowIndex, 4)
                Dim As LongInt OwnerRow = Schema27Find("S", Owner), ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse Schema27Number(OwnerRow, 3) <> 3 OrElse _
                   Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "if-arm-inputs"), 3) <> "available" Then Return 0
                Dim As LongInt BlockRow
                If Kind <> "if-arm-statement" Then
                    BlockRow = Schema27Find("BLK", LTrim(Str(Identity)))
                    If BlockRow = 0 OrElse Schema27Value(BlockRow, 5) <> "if" OrElse Schema27Value(BlockRow, 4) <> Owner OrElse _
                       Schema27Rows(BlockRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                End If
                If Phase = 0 AndAlso Kind = "if-construct" Then
                    Dim As LongInt HeaderId
                    If FblintTsvFieldCount(Payload) <> 2 OrElse IfArmDecimal(FblintTsvField(Payload, 0), 1, HeaderId) = 0 OrElse _
                       Schema20Choice(FblintTsvField(Payload, 1), "|inline|block|") = 0 OrElse ModeRows(BlockRow) <> 0 Then Return 0
                    Dim As LongInt HeaderRow = Schema27Find("ST", LTrim(Str(HeaderId)))
                    If HeaderRow = 0 OrElse Schema27Number(BlockRow, 3) <> HeaderId OrElse Schema27Number(HeaderRow, 9) <> 266 OrElse _
                       Schema27Value(HeaderRow, 4) <> Owner OrElse Schema27Rows(HeaderRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                       Schema27Value(Schema27Find("STE", LTrim(Str(HeaderId))), 2) <> "compound" OrElse _
                       Schema27Value(Schema27Find("STE", LTrim(Str(HeaderId))), 3) <> "parsed" Then Return 0
                    ModeRows(BlockRow) = CLng(RowIndex)
                ElseIf Phase = 1 AndAlso Kind = "if-arm" Then
                    If ModeRows(BlockRow) = 0 OrElse FblintTsvFieldCount(Payload) <> 2 Then Return 0
                    Dim As String Role = FblintTsvField(Payload, 0)
                    Dim As LongInt HeaderId, HeaderRow
                    If Schema20Choice(Role, "|then|elseif|else|") = 0 OrElse _
                       ((Ordinal = 1) <> (Role = "then")) OrElse IfArmDecimal(FblintTsvField(Payload, 1), 0, HeaderId) = 0 Then Return 0
                    Dim As String Mode = FblintTsvField(Schema27Value(ModeRows(BlockRow), 4), 1)
                    If Role = "then" Then
                        If HeaderId <> Schema27Number(BlockRow, 3) Then Return 0
                    ElseIf Mode = "inline" Then
                        If Role <> "else" OrElse HeaderId <> 0 Then Return 0
                    Else
                        HeaderRow = Schema27Find("ST", LTrim(Str(HeaderId)))
                        If HeaderRow = 0 OrElse Schema27Number(HeaderRow, 3) <> Identity OrElse _
                           Schema27Value(HeaderRow, 4) <> Owner OrElse Schema27Rows(HeaderRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                           Schema27Number(HeaderRow, 9) <> IIf(Role = "elseif", 269, 268) OrElse _
                           Schema27Value(Schema27Find("STE", LTrim(Str(HeaderId))), 2) <> "compound" OrElse _
                           Schema27Value(Schema27Find("STE", LTrim(Str(HeaderId))), 3) <> "parsed" OrElse Headers(HeaderRow) Then Return 0
                        Headers(HeaderRow) = 1
                    End If
                    If HeaderId > 0 Then HeaderRow = Schema27Find("ST", LTrim(Str(HeaderId)))
                    InputCount += 1
                    If InputCount > UBound(Inputs) Then ReDim Preserve Inputs(0 To (UBound(Inputs) + 1) * 2 - 1)
                    With Inputs(InputCount)
                        .PropertyRow = RowIndex: .ConstructRow = BlockRow: .HeaderRow = HeaderRow
                        .ModeRow = ModeRows(BlockRow): .Ordinal = Ordinal
                        .LocationRow = Schema27Find("LOC", "construct", LTrim(Str(Identity)), "if-arm:" + LTrim(Str(Ordinal)))
                        If .LocationRow > 0 Then
                            If Schema27Rows(.LocationRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(.LocationRow, 4))
                            If Schema27Number(SourceRow, 4) <> ModuleOrdinal Then Return 0
                        End If
                    End With
                    ArmSlots(RowIndex) = CLng(InputCount)
                ElseIf Phase = 2 Then
                    If Kind = "if-arm-statement" Then
                        Dim As LongInt ConstructId, ArmOrdinal, ItemOrdinal
                        If FblintTsvFieldCount(Payload) <> 3 OrElse IfArmDecimal(FblintTsvField(Payload, 0), 1, ConstructId) = 0 OrElse _
                           IfArmDecimal(FblintTsvField(Payload, 1), 1, ArmOrdinal) = 0 OrElse _
                           IfArmDecimal(FblintTsvField(Payload, 2), 1, ItemOrdinal) = 0 Then Return 0
                        BlockRow = Schema27Find("BLK", LTrim(Str(ConstructId)))
                        Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Identity)))
                        Dim As LongInt ArmRow = Schema27Find("K", "symbol", Owner, "if-arm:" + LTrim(Str(ConstructId)) + ":" + LTrim(Str(ArmOrdinal)))
                        If BlockRow = 0 OrElse StatementRow = 0 OrElse ArmRow = 0 Then Return 0
                        Dim As LongInt Slot = ArmSlots(ArmRow)
                        If Slot = 0 OrElse ModeRows(BlockRow) = 0 OrElse Headers(StatementRow) OrElse Members(StatementRow) OrElse _
                           Schema27Number(StatementRow, 3) <> ConstructId OrElse Schema27Value(StatementRow, 4) <> Owner OrElse _
                           Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                           Schema27Value(Schema27Find("STE", LTrim(Str(Identity))), 3) <> "parsed" Then Return 0
                        Dim As LongInt CloseRow = Schema27Find("K", "symbol", Owner, "if-arm-end:" + LTrim(Str(ConstructId)) + ":" + LTrim(Str(ArmOrdinal)))
                        If RowIndex <= ArmRow OrElse RowIndex >= CloseRow Then Return 0
                        SeenItems(Slot) += 1: If ItemOrdinal <> SeenItems(Slot) Then Return 0
                        Members(StatementRow) = 1
                        If ItemOrdinal = 1 Then Inputs(Slot).FirstStatementRow = StatementRow
                    ElseIf Kind = "if-arm-transfer" Then
                        Dim As LongInt TargetId
                        If FblintTsvFieldCount(Payload) <> 1 OrElse IfArmDecimal(Payload, 1, TargetId) = 0 OrElse Item <> 1 Then Return 0
                        Dim As LongInt TargetRow = Schema27Find("S", LTrim(Str(TargetId)))
                        Dim As LongInt ArmRow = Schema27Find("K", "symbol", Owner, "if-arm:" + LTrim(Str(Identity)) + ":" + LTrim(Str(Ordinal)))
                        Dim As LongInt Slot = ArmSlots(ArmRow)
                        Dim As LongInt CloseRow = Schema27Find("K", "symbol", Owner, "if-arm-end:" + LTrim(Str(Identity)) + ":" + LTrim(Str(Ordinal)))
                        If TargetRow = 0 OrElse Schema27Number(TargetRow, 3) <> 7 OrElse Schema27Rows(TargetRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                           ModeRows(BlockRow) = 0 OrElse FblintTsvField(Schema27Value(ModeRows(BlockRow), 4), 1) <> "inline" OrElse _
                           Slot = 0 OrElse SeenItems(Slot) <> 0 OrElse RowIndex <= ArmRow OrElse RowIndex >= CloseRow Then Return 0
                        SeenItems(Slot) = 1
                    ElseIf Kind = "if-arm-end" Then
                        Dim As LongInt Count
                        Dim As LongInt ArmRow = Schema27Find("K", "symbol", Owner, "if-arm:" + LTrim(Str(Identity)) + ":" + LTrim(Str(Ordinal)))
                        Dim As LongInt Slot = ArmSlots(ArmRow)
                        If Slot = 0 OrElse IfArmDecimal(Payload, 0, Count) = 0 OrElse Count > Schema27RowCount OrElse Inputs(Slot).ClosingRow <> 0 Then Return 0
                        Inputs(Slot).ClosingRow = RowIndex: Inputs(Slot).ItemCount = Count
                    ElseIf Kind = "if-end" Then
                        Dim As LongInt Count, HasElse
                        If ModeRows(BlockRow) = 0 OrElse FblintTsvFieldCount(Payload) <> 2 OrElse _
                           IfArmDecimal(FblintTsvField(Payload, 0), 1, Count) = 0 OrElse Count > Schema27RowCount OrElse _
                           IfArmDecimal(FblintTsvField(Payload, 1), 0, HasElse) = 0 OrElse HasElse > 1 OrElse EndRows(BlockRow) <> 0 Then Return 0
                        EndRows(BlockRow) = CLng(RowIndex): EndCounts(BlockRow) = CLng(Count)
                    End If
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Phase
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Role = Schema27Value(RowIndex, 5), Key, Identity = Schema27Value(RowIndex, 6)
        Select Case Role
        Case "if-construct", "if-end", "if-arm-statement": Key = Role + ":" + Identity
        Case Else
            If Left(Role, 7) = "if-arm:" Then Key = "if-arm:" + Identity + ":" + Mid(Role, 8)
            If Left(Role, 11) = "if-arm-end:" Then Key = "if-arm-end:" + Identity + ":" + Mid(Role, 12)
            If Left(Role, 16) = "if-arm-transfer:" Then Key = "if-arm-transfer:" + Identity + ":" + Mid(Role, 17)
        End Select
        If Len(Key) Then
            Dim As String Owner = Schema27Value(RowIndex, 2)
            Dim As LongInt PropertyRow = Schema27Find("K", "symbol", Owner, Key)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               Schema27Value(RowIndex, 4) <> Owner OrElse PropertyRow = 0 OrElse Related(PropertyRow) = 0 OrElse Marked(PropertyRow) OrElse _
               Schema27Rows(PropertyRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            Marked(PropertyRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For RowIndex = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Related(RowIndex) AndAlso Marked(RowIndex) = 0 Then Return 0
    Next RowIndex
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "construct" AndAlso Left(Schema27Value(RowIndex, 4), 7) = "if-arm:" Then
            Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 2))
            If BlockRow = 0 Then Return 0
            Dim As String Key = "if-arm:" + Schema27Value(RowIndex, 2) + ":" + Mid(Schema27Value(RowIndex, 4), 8)
            Dim As LongInt ArmRow = Schema27Find("K", "symbol", Schema27Value(BlockRow, 4), Key)
            If ArmRow = 0 OrElse ArmSlots(ArmRow) = 0 Then Return 0
            Dim As LongInt Slot = ArmSlots(ArmRow)
            Dim As LongInt InvocationRow = Schema27Find("MI", Schema27Value(RowIndex, 3))
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(InvocationRow, 4))
            If Inputs(Slot).MacroOriginRow <> 0 OrElse InvocationRow = 0 OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(BlockRow).ModuleOrdinal OrElse _
               Schema27Number(SourceRow, 4) <> Schema27Rows(BlockRow).ModuleOrdinal Then Return 0
            Inputs(Slot).MacroOriginRow = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To InputCount
        With Inputs(Slot)
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If (.LocationRow = 0 AndAlso .MacroOriginRow = 0) OrElse _
               .ClosingRow = 0 OrElse SeenItems(Slot) <> .ItemCount OrElse EndRows(.ConstructRow) = 0 OrElse _
               .ModeRow >= .PropertyRow OrElse .PropertyRow >= .ClosingRow OrElse _
               .ClosingRow >= EndRows(.ConstructRow) OrElse .Ordinal > EndCounts(.ConstructRow) Then Return 0
            If SeenItems(Slot) > 0 AndAlso .FirstStatementRow = 0 AndAlso .ItemCount <> 1 Then Return 0
        End With
    Next Slot
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "if" AndAlso Schema27Value(Schema27Find("CAP", _
            LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "if-arm-inputs"), 3) = "available" Then
            If ModeRows(RowIndex) = 0 OrElse EndRows(RowIndex) = 0 OrElse _
               Schema27Find("BEND", Schema27Value(RowIndex, 1)) = 0 Then Return 0
            Dim As String Owner = Schema27Value(RowIndex, 4), Construct = Schema27Value(RowIndex, 1)
            Dim As LongInt Count = EndCounts(RowIndex), HasElse
            If IfArmDecimal(FblintTsvField(Schema27Value(EndRows(RowIndex), 4), 1), 0, HasElse) = 0 Then Return 0
            Dim As String Mode = FblintTsvField(Schema27Value(ModeRows(RowIndex), 4), 1)
            If Mode = "inline" AndAlso Count > 2 Then Return 0
            For Ordinal As LongInt = 1 To Count
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt ArmRow = Schema27Find("K", "symbol", Owner, "if-arm:" + Construct + ":" + LTrim(Str(Ordinal)))
                If ArmRow = 0 OrElse ArmSlots(ArmRow) = 0 Then Return 0
                Dim As String Role = FblintTsvField(Schema27Value(ArmRow, 4), 0)
                If Role = "else" AndAlso Ordinal <> Count Then Return 0
                If Ordinal = Count AndAlso ((Role = "else") <> (HasElse <> 0)) Then Return 0
            Next Ordinal
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        If BlockRow > 0 AndAlso ModeRows(BlockRow) > 0 AndAlso Headers(RowIndex) = 0 Then
            Dim As String Statement = Schema27Value(RowIndex, 1)
            Dim As String Mode = FblintTsvField(Schema27Value(ModeRows(BlockRow), 4), 1)
            If Mode = "block" AndAlso Schema27Value(Schema27Find("BEND", Schema27Value(BlockRow, 1)), 2) = Statement Then
                If Members(RowIndex) Then Return 0
            ElseIf Schema27Value(Schema27Find("STE", Statement), 3) = "parsed" AndAlso Members(RowIndex) = 0 Then
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("LOC")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "construct" AndAlso Left(Schema27Value(RowIndex, 3), 7) = "if-arm:" Then
            Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 2))
            If BlockRow = 0 Then Return 0
            Dim As String Key = "if-arm:" + Schema27Value(RowIndex, 2) + ":" + Mid(Schema27Value(RowIndex, 3), 8)
            Dim As LongInt ArmRow = Schema27Find("K", "symbol", Schema27Value(BlockRow, 4), Key)
            If ArmRow = 0 OrElse ArmSlots(ArmRow) = 0 OrElse Inputs(ArmSlots(ArmRow)).LocationRow <> RowIndex Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateIfArms() As Integer
    Dim As IfArmInput Inputs()
    Dim As LongInt InputCount
    Return IndexIfArmInputs(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_semantic_if_arms.bi
