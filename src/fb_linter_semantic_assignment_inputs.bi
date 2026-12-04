' Project: fb-linter compiler integration
' File: fb_linter_semantic_assignment_inputs.bi
' Purpose: Validate original operands of accepted source assignments.
' Responsibilities: Complete statement counts, selected operators and ownership.
' This file intentionally does NOT recognize assignment syntax in source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_ASSIGNMENT_INPUTS_BI
#Define FB_LINTER_SEMANTIC_ASSIGNMENT_INPUTS_BI

Type AssignmentInput
    PropertyRow As LongInt
    StatementRow As LongInt
    CountRow As LongInt
    LeftRow As LongInt
    RightRow As LongInt
    TargetRow As LongInt
    LocationRow As LongInt
    MacroOriginRow As LongInt
    Ordinal As LongInt
    LetSlotRow As LongInt
    LetFieldSlot As LongInt
End Type

Declare Function IndexLetDestinationSlots(Inputs() As AssignmentInput, ByVal InputCount As LongInt, _
    Slots() As Long, LastSlots() As Long, ByRef WorkLeft As LongInt) As Integer

Private Function AssignmentInputDecimal(ByRef Text As String, ByVal Minimum As LongInt, ByRef Value As LongInt) As Integer
    If FblintParseSemanticInteger(Text, Value) = 0 OrElse Value < Minimum Then Return 0
    Return Text = LTrim(Str(Value))
End Function

Private Function AssignmentInputKey(ByVal Text As String, ByRef Kind As String, _
    ByRef Statement As LongInt, ByRef Ordinal As LongInt) As Integer
    Kind = "": Statement = 0: Ordinal = 0
    If Left(Text, 17) = "assignment-count:" Then
        Kind = "assignment-count"
    ElseIf Left(Text, 17) = "assignment-input:" Then
        Kind = "assignment-input"
    Else
        Return 0
    End If
    ' Canonical bounded keys prevent aliases and oversized split allocations.
    If Len(Text) > 96 Then Return -1
    For Position As Integer = 1 To Len(Text)
        If Mid(Text, Position, 1) = ":" Then Mid(Text, Position, 1) = Chr(9)
    Next Position
    If FblintTsvFieldCount(Text) <> IIf(Kind = "assignment-count", 2, 3) OrElse _
       AssignmentInputDecimal(FblintTsvField(Text, 1), 1, Statement) = 0 Then Return -1
    If Kind = "assignment-input" AndAlso AssignmentInputDecimal(FblintTsvField(Text, 2), 1, Ordinal) = 0 Then Return -1
    Return 1
End Function

Function IndexAssignmentInputs(Inputs() As AssignmentInput, ByRef InputCount As LongInt, _
    ByVal WorkBudget As LongInt = 4 * SCHEMA27_ROW_LIMIT) As Integer
    InputCount = 0
    ReDim Inputs(0 To 31)
    If WorkBudget < Schema27RowCount Then Return 0
    Dim As Long CountRows(), Counts(), Seen(), Slots()
    Dim As UByte Related(), Marked()
    ReDim CountRows(0 To Schema27RowCount), Counts(0 To Schema27RowCount)
    ReDim Seen(0 To Schema27RowCount), Slots(0 To Schema27RowCount)
    ReDim Related(0 To Schema27RowCount), Marked(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = WorkBudget
    ' Index closure counts first. All mutable scratch belongs to this call;
    ' other consumers' shared row, alias and string-pool fields stay intact.
    For Phase As Integer = 0 To 1
        Dim As LongInt RowIndex = Schema27First("K")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As String Key = Schema27Value(RowIndex, 3), Kind
            Dim As LongInt Statement, Ordinal
            Dim As Integer KeyResult = AssignmentInputKey(Key, Kind, Statement, Ordinal)
            If KeyResult < 0 Then Return 0
            If KeyResult > 0 Then
                Dim As String Payload = Schema27Value(RowIndex, 4), Owner = Schema27Value(RowIndex, 2)
                WorkLeft -= Len(Key) + Len(Payload): If WorkLeft < 0 Then Return 0
                Related(RowIndex) = 1
                Dim As LongInt OwnerRow = Schema27Find("S", Owner), StatementRow = Schema27Find("ST", LTrim(Str(Statement)))
                Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse Schema27Number(OwnerRow, 3) <> 3 OrElse _
                   StatementRow = 0 OrElse Schema27Value(StatementRow, 4) <> Owner OrElse _
                   Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-assignment-inputs"), 3) <> "available" OrElse _
                   Schema27Value(Schema27Find("STE", LTrim(Str(Statement))), 1) <> LTrim(Str(Statement)) Then Return 0
                If Phase = 0 AndAlso Kind = "assignment-count" Then
                    Dim As LongInt Count
                    If AssignmentInputDecimal(Payload, 0, Count) = 0 OrElse Count > Schema27RowCount OrElse _
                       Count > 2097152 OrElse CountRows(StatementRow) <> 0 Then Return 0
                    CountRows(StatementRow) = CLng(RowIndex): Counts(StatementRow) = CLng(Count)
                ElseIf Phase = 1 AndAlso Kind = "assignment-input" Then
                    If CountRows(StatementRow) = 0 OrElse RowIndex >= CountRows(StatementRow) OrElse _
                       Ordinal <> Seen(StatementRow) + 1 OrElse Ordinal > Counts(StatementRow) OrElse _
                       FblintTsvFieldCount(Payload) <> 6 OrElse _
                       Schema27Value(Schema27Find("STE", LTrim(Str(Statement))), 3) <> "parsed" Then Return 0
                    Dim As LongInt LeftId, RightId, TargetId
                    If AssignmentInputDecimal(FblintTsvField(Payload, 0), 1, LeftId) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, RightId) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 5), 0, TargetId) = 0 Then Return 0
                    Dim As String AssignmentKind = FblintTsvField(Payload, 2), Code = FblintTsvField(Payload, 3)
                    Dim As String Selection = FblintTsvField(Payload, 4)
                    If Schema20Choice(AssignmentKind, "|copy|compound|initializer|let|") = 0 OrElse _
                       ((AssignmentKind = "copy" OrElse AssignmentKind = "initializer" OrElse AssignmentKind = "let") AndAlso Code <> "assign") OrElse _
                       (AssignmentKind = "let" AndAlso (Schema27Value(Schema27Find("STE", LTrim(Str(Statement))), 2) <> "pointer-or-assignment" OrElse _
                        Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "let-destination-inputs"), 3) <> "available")) OrElse _
                       (AssignmentKind = "initializer" AndAlso (Selection <> "builtin" OrElse TargetId <> 0 OrElse _
                        Schema27Value(Schema27Find("STE", LTrim(Str(Statement))), 2) <> "declaration" OrElse _
                        Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "assignment-initializers"), 3) <> "available")) OrElse _
                       (AssignmentKind = "compound" AndAlso Schema20Choice(Code, _
                        "|add|subtract|multiply|divide|integer-divide|modulo|and|or|logical-and|logical-or|xor|equivalence|implication|shift-left|shift-right|power|concatenate|") = 0) OrElse _
                       Schema20Choice(Selection, "|builtin|overloaded|") = 0 OrElse (Selection = "builtin" AndAlso TargetId <> 0) Then Return 0
                    Dim As LongInt TargetRow
                    If Selection = "overloaded" Then
                        TargetRow = Schema27Find("S", LTrim(Str(TargetId)))
                        If TargetRow = 0 OrElse Schema27Value(Schema27Find("F", LTrim(Str(TargetId))), 2) <> "operator" OrElse _
                           Schema27Rows(TargetRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                    End If
                    Dim As LongInt LeftRow = Schema27Find("E", LTrim(Str(LeftId))), RightRow = Schema27Find("E", LTrim(Str(RightId)))
                    If LeftRow = 0 OrElse RightRow = 0 OrElse Schema27Number(LeftRow, 1) <> LeftId OrElse Schema27Number(RightRow, 1) <> RightId OrElse _
                       Schema27Rows(LeftRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(RightRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                       Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(LeftId))), 3) <> LTrim(Str(Statement)) OrElse _
                       Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(RightId))), 3) <> LTrim(Str(Statement)) Then Return 0
                    Seen(StatementRow) += 1
                    InputCount += 1
                    If InputCount > UBound(Inputs) Then ReDim Preserve Inputs(0 To (UBound(Inputs) + 1) * 2 - 1)
                    Slots(RowIndex) = CLng(InputCount)
                    With Inputs(InputCount)
                        .PropertyRow = RowIndex: .StatementRow = StatementRow: .CountRow = CountRows(StatementRow)
                        .LeftRow = LeftRow: .RightRow = RightRow: .TargetRow = TargetRow: .Ordinal = Ordinal
                    End With
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Phase
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Role = Schema27Value(RowIndex, 5), Key
        If Role = "assignment-count" Then Key = Role + ":" + Schema27Value(RowIndex, 6)
        If Left(Role, 17) = "assignment-input:" Then Key = "assignment-input:" + Schema27Value(RowIndex, 6) + ":" + Mid(Role, 18)
        If Len(Key) Then
            WorkLeft -= Len(Key): If WorkLeft < 0 Then Return 0
            Dim As String Kind, Owner = Schema27Value(RowIndex, 2)
            Dim As LongInt Statement, Ordinal
            If AssignmentInputKey(Key, Kind, Statement, Ordinal) <> 1 Then Return 0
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
    For Phase As Integer = 0 To 1
        Dim As String Tag = IIf(Phase = 0, "LOC", "MR")
        Dim As Integer RoleField = IIf(Phase = 0, 3, 4)
        RowIndex = Schema27First(Tag)
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As String Role = Schema27Value(RowIndex, RoleField)
            If Left(Role, 20) = "assignment-operator:" Then
                Dim As LongInt Ordinal, StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
                If Schema27Value(RowIndex, 1) <> "statement" OrElse StatementRow = 0 OrElse _
                   AssignmentInputDecimal(Mid(Role, 21), 1, Ordinal) = 0 Then Return 0
                Dim As String Key = "assignment-input:" + Schema27Value(RowIndex, 2) + ":" + LTrim(Str(Ordinal))
                Dim As LongInt PropertyRow = Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), Key)
                If PropertyRow = 0 OrElse Slots(PropertyRow) = 0 Then Return 0
                Dim As LongInt Slot = Slots(PropertyRow), SourceRow
                If Phase = 0 Then
                    SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
                    If Inputs(Slot).LocationRow <> 0 Then Return 0
                    Inputs(Slot).LocationRow = RowIndex
                Else
                    Dim As LongInt InvocationRow = Schema27Find("MI", Schema27Value(RowIndex, 3))
                    If InvocationRow = 0 OrElse Inputs(Slot).MacroOriginRow <> 0 Then Return 0
                    SourceRow = Schema27Find("SRC", Schema27Value(InvocationRow, 4))
                    Inputs(Slot).MacroOriginRow = RowIndex
                End If
                If Schema27Number(SourceRow, 4) <> Schema27Rows(StatementRow).ModuleOrdinal OrElse _
                   Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then Return 0
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Phase
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).LocationRow = 0 AndAlso Inputs(Slot).MacroOriginRow = 0 Then Return 0
    Next Slot
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "source-assignment-inputs"), 3) = "available" Then
            If CountRows(RowIndex) = 0 OrElse Seen(RowIndex) <> Counts(RowIndex) Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return IndexLetDestinationSlots(Inputs(), InputCount, Slots(), Seen(), WorkLeft)
End Function

Function IndexLetDestinationSlots(Inputs() As AssignmentInput, ByVal InputCount As LongInt, _
    Slots() As Long, LastSlots() As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As UByte Marked()
    ReDim Marked(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        LastSlots(Inputs(Slot).StatementRow) = 0
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Key = Schema27Value(RowIndex, 3)
        If Left(Key, 9) = "let-slot:" Then
            If Len(Key) > 96 Then Return 0
            Dim As String Parts = Key
            For Position As Integer = 1 To Len(Parts)
                If Mid(Parts, Position, 1) = ":" Then Mid(Parts, Position, 1) = Chr(9)
            Next Position
            Dim As LongInt Statement, Ordinal
            If FblintTsvFieldCount(Parts) <> 3 OrElse _
               AssignmentInputDecimal(FblintTsvField(Parts, 1), 1, Statement) = 0 OrElse _
               AssignmentInputDecimal(FblintTsvField(Parts, 2), 1, Ordinal) = 0 Then Return 0
            Dim As String Owner = Schema27Value(RowIndex, 2)
            Dim As LongInt InputRow = Schema27Find("K", "symbol", Owner, "assignment-input:" + LTrim(Str(Statement)) + ":" + LTrim(Str(Ordinal)))
            If InputRow = 0 Then Return 0
            Dim As LongInt Slot = Slots(InputRow)
            If Slot < 1 OrElse Slot > InputCount Then Return 0
            With Inputs(Slot)
                Dim As String Payload = Schema27Value(RowIndex, 4)
                Dim As LongInt FieldSlot, FieldId
                WorkLeft -= Len(Key) + Len(Payload): If WorkLeft < 0 Then Return 0
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse .LetSlotRow <> 0 OrElse _
                   Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(.StatementRow).ModuleOrdinal OrElse _
                   FblintTsvField(Schema27Value(.PropertyRow, 4), 2) <> "let" OrElse RowIndex >= .CountRow OrElse _
                   FblintTsvFieldCount(Payload) <> 2 OrElse _
                   AssignmentInputDecimal(FblintTsvField(Payload, 0), 1, FieldSlot) = 0 OrElse FieldSlot > 65536 OrElse _
                   AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, FieldId) = 0 Then Return 0
                Dim As LongInt FieldRow = Schema27Find("S", LTrim(Str(FieldId)))
                If FieldRow = 0 OrElse Schema27Number(FieldRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
                   Schema27Rows(FieldRow).ModuleOrdinal <> Schema27Rows(.StatementRow).ModuleOrdinal OrElse _
                   Schema27Number(.RightRow, 8) <> 19 OrElse Schema27Number(.RightRow, 13) <> FieldId OrElse _
                   FieldSlot <= LastSlots(.StatementRow) Then Return 0
                LastSlots(.StatementRow) = CLng(FieldSlot)
                .LetSlotRow = RowIndex: .LetFieldSlot = FieldSlot
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Role = Schema27Value(RowIndex, 5)
        If Left(Role, 9) = "let-slot:" Then
            Dim As LongInt Statement, Ordinal
            If AssignmentInputDecimal(Mid(Role, 10), 1, Ordinal) = 0 OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 6), 1, Statement) = 0 Then Return 0
            Dim As String Owner = Schema27Value(RowIndex, 2)
            Dim As LongInt InputRow = Schema27Find("K", "symbol", Owner, "assignment-input:" + LTrim(Str(Statement)) + ":" + LTrim(Str(Ordinal)))
            If InputRow = 0 Then Return 0
            Dim As LongInt Slot = Slots(InputRow)
            If Slot < 1 OrElse Slot > InputCount Then Return 0
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               Schema27Value(RowIndex, 4) <> Owner OrElse Inputs(Slot).LetSlotRow = 0 OrElse Marked(Slot) <> 0 OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(Inputs(Slot).StatementRow).ModuleOrdinal Then Return 0
            Marked(Slot) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To InputCount
        If FblintTsvField(Schema27Value(Inputs(Slot).PropertyRow, 4), 2) = "let" AndAlso _
           (Inputs(Slot).LetSlotRow = 0 OrElse Marked(Slot) = 0) Then Return 0
    Next Slot
    Return -1
End Function

Function Schema27ValidateAssignmentInputs() As Integer
    Dim As AssignmentInput Inputs()
    Dim As LongInt InputCount
    Return IndexAssignmentInputs(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_semantic_assignment_inputs.bi
