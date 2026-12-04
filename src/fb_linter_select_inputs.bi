' Project: fb-linter compiler model consumers
' File: fb_linter_select_inputs.bi
' Purpose: Index complete accepted SELECT CASE grammar observations.
' Responsibilities: Ownership, original operands, clause order and bounded work.
' This file intentionally does NOT parse source or infer comparison coverage.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SELECT_INPUTS_BI
#Define FB_LINTER_SELECT_INPUTS_BI

' Five receipt sweeps share this finite visit budget with lowering checks.
' Use the model row ceiling so provenance-heavy GUI units can complete the
' same validation, while pathological receipt graphs still stop at a limit.
Const SELECT_INPUT_WORK_LIMIT As LongInt = 8 * SCHEMA27_ROW_LIMIT
Const SELECT_INPUT_SELECT_TOKEN As LongInt = 270
Const SELECT_INPUT_CASE_TOKEN As LongInt = 271

Type SelectInputGroup
    PropertyRow As LongInt
    ConstructRow As LongInt
    HeaderRow As LongInt
    OwnerId As LongInt
    ModuleOrdinal As LongInt
    SelectorRow As LongInt
    StorageRow As LongInt
    IsConstant As Integer
    EndRow As LongInt
    ClauseCount As LongInt
    ObservedClauses As LongInt
    HasElse As Integer
    HasLowering As Integer
    TableRow As LongInt
    TableDtype As LongInt
    TableBias As ULongInt
    TableSpan As LongInt
    TableSlots As LongInt
    SlotOffset As LongInt
    ObservedSlots As LongInt
    InitialBias As ULongInt
    InitialBiasSeen As Integer
End Type

Type SelectInputClause
    PropertyRow As LongInt
    StatementRow As LongInt
    GroupSlot As LongInt
    Ordinal As LongInt
    AlternativeCount As LongInt
    ObservedAlternatives As LongInt
    IsElse As Integer
    NextOrdinalHash As LongInt
End Type

Type SelectInputAlternative
    PropertyRow As LongInt
    ClauseSlot As LongInt
    Ordinal As LongInt
    ' Grammar kinds: zero is a value, one a range, two an IS relation.
    Kind As Integer
    Operation As Integer
    FirstRow As LongInt
    LastRow As LongInt
    IsLast As Integer
    FirstComparisonRow As LongInt
    LastComparisonRow As LongInt
    ConstantRow As LongInt
End Type

Private Function SelectInputInteger(ByRef TextValue As String, ByRef Result As LongInt, _
    ByVal Minimum As LongInt = 0) As Integer
    If Schema20Decimal(TextValue, 0) = 0 OrElse FblintParseSemanticInteger(TextValue, Result) = 0 Then Return 0
    Return Result >= Minimum
End Function

Private Function SelectInputFields(ByVal RowIndex As LongInt, Fields() As String, ByVal Count As Integer) As Integer
    Dim As String Payload = Schema27Value(RowIndex, 4)
    If FblintTsvFieldCount(Payload) <> Count Then Return 0
    For Position As Integer = 0 To Count - 1
        Fields(Position) = FblintTsvField(Payload, Position)
    Next Position
    Return -1
End Function

Private Function SelectInputSubject(ByVal RowIndex As LongInt) As Integer
    If Schema27Value(RowIndex, 1) <> "symbol" Then Return 0
    Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
    If OwnerRow = 0 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Dim As LongInt OwnerClass = Schema27Number(OwnerRow, 3)
    If OwnerClass <> 3 AndAlso OwnerClass <> 8 Then Return 0
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "select-case-inputs"), 3) = "available"
End Function

Private Function SelectInputOwnedExpression(ByRef Identity As String, ByRef StatementId As String, _
    ByVal ModuleOrdinal As LongInt) As LongInt
    Dim As LongInt ExpressionRow = Schema27Find("E", Identity)
    If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Value(Schema27Find("OWN", "expression", Identity), 3) <> StatementId Then Return 0
    Return ExpressionRow
End Function

' -------------------------------------------------------------------------
' Input headers and clause records
' -------------------------------------------------------------------------

Private Function SelectInputReadGroup(ByVal RowIndex As LongInt, ByRef Group As SelectInputGroup) As Integer
    Dim As String PropertyText = Schema27Value(RowIndex, 3), Fields(0 To 5)
    Dim As LongInt ConstructId, HeaderId, ExpressionId, StorageId
    If SelectInputInteger(Mid(PropertyText, Len("select-case-input:") + 1), ConstructId, 1) = 0 OrElse _
       SelectInputFields(RowIndex, Fields(), 4) = 0 OrElse _
       SelectInputInteger(Fields(0), HeaderId, 1) = 0 OrElse SelectInputInteger(Fields(1), ExpressionId, 1) = 0 OrElse _
       SelectInputInteger(Fields(2), StorageId, 1) = 0 OrElse Schema20Choice(Fields(3), "|normal|constant|") = 0 Then Return 0
    Group.PropertyRow = RowIndex
    Group.ConstructRow = Schema27Find("BLK", LTrim(Str(ConstructId)))
    Group.HeaderRow = Schema27Find("ST", Fields(0))
    Group.OwnerId = Schema27Number(RowIndex, 2)
    Group.ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    Group.StorageRow = Schema27Find("S", Fields(2))
    Group.SelectorRow = SelectInputOwnedExpression(Fields(1), Fields(0), Group.ModuleOrdinal)
    Group.IsConstant = (Fields(3) = "constant")
    If Group.ConstructRow = 0 OrElse Group.HeaderRow = 0 OrElse Group.StorageRow = 0 OrElse Group.SelectorRow = 0 Then Return 0
    If Schema27Rows(Group.ConstructRow).ModuleOrdinal <> Group.ModuleOrdinal OrElse _
       Schema27Rows(Group.HeaderRow).ModuleOrdinal <> Group.ModuleOrdinal OrElse Schema27Rows(Group.StorageRow).ModuleOrdinal <> Group.ModuleOrdinal OrElse _
       Schema27Value(Group.ConstructRow, 5) <> "select" OrElse Schema27Number(Group.ConstructRow, 3) <> HeaderId OrElse _
       Schema27Number(Group.HeaderRow, 9) <> SELECT_INPUT_SELECT_TOKEN OrElse Schema27Number(Group.StorageRow, 3) <> 1 Then Return 0
    Dim As LongInt BlockOwner = Schema27Number(Group.ConstructRow, 4)
    If Schema27Number(Group.HeaderRow, 4) <> BlockOwner Then Return 0
    If BlockOwner <> Group.OwnerId Then
        If BlockOwner <> 0 OrElse Schema27Number(Schema27Find("S", LTrim(Str(Group.OwnerId))), 3) <> 8 Then Return 0
    End If
    Return -1
End Function

Private Function SelectInputReadClause(ByVal RowIndex As LongInt, ByRef Clause As SelectInputClause, _
    Groups() As SelectInputGroup, RowSlots() As Long) As Integer
    Dim As String Fields(0 To 5), PropertyText = Schema27Value(RowIndex, 3)
    Dim As LongInt StatementId, ConstructId, ElseValue
    If SelectInputInteger(Mid(PropertyText, Len("select-case-clause:") + 1), StatementId, 1) = 0 OrElse _
       SelectInputFields(RowIndex, Fields(), 4) = 0 OrElse SelectInputInteger(Fields(0), ConstructId, 1) = 0 OrElse _
       SelectInputInteger(Fields(1), Clause.Ordinal, 1) = 0 OrElse SelectInputInteger(Fields(2), ElseValue) = 0 OrElse _
       SelectInputInteger(Fields(3), Clause.AlternativeCount) = 0 OrElse ElseValue > 1 Then Return 0
    Clause.StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
    Dim As LongInt ConstructRow = Schema27Find("BLK", Fields(0))
    If Clause.StatementRow = 0 OrElse ConstructRow = 0 Then Return 0
    Clause.GroupSlot = RowSlots(ConstructRow)
    If Clause.GroupSlot = 0 Then Return 0
    With Groups(Clause.GroupSlot)
        If Schema27Rows(RowIndex).ModuleOrdinal <> .ModuleOrdinal OrElse Schema27Number(RowIndex, 2) <> .OwnerId OrElse _
           Schema27Rows(Clause.StatementRow).ModuleOrdinal <> .ModuleOrdinal OrElse _
           Schema27Number(Clause.StatementRow, 4) <> Schema27Number(.ConstructRow, 4) OrElse _
           Schema27Number(Clause.StatementRow, 3) <> ConstructId OrElse Schema27Number(Clause.StatementRow, 9) <> SELECT_INPUT_CASE_TOKEN Then Return 0
        Dim As LongInt Maximum = 1024
        If .IsConstant Then Maximum = 8192
        If Clause.AlternativeCount > Maximum Then Return 0
    End With
    Clause.PropertyRow = RowIndex
    Clause.IsElse = (ElseValue <> 0)
    Return ((Clause.AlternativeCount = 0) = (Clause.IsElse <> 0))
End Function

Private Function SelectInputReadAlternative(ByVal RowIndex As LongInt, ByRef Alternative As SelectInputAlternative, _
    Groups() As SelectInputGroup, Clauses() As SelectInputClause, RowSlots() As Long) As Integer
    Dim As String Fields(0 To 5), PropertyText = Schema27Value(RowIndex, 3)
    Dim As LongInt Separator = InStr(Len("select-case-alternative:") + 1, PropertyText, ":")
    Dim As LongInt StatementId, ConstructId, OperationCode, FirstId, LastId, LastValue
    If Separator = 0 OrElse SelectInputInteger(Mid(PropertyText, Len("select-case-alternative:") + 1, _
       Separator - Len("select-case-alternative:") - 1), StatementId, 1) = 0 OrElse _
       SelectInputInteger(Mid(PropertyText, Separator + 1), Alternative.Ordinal, 1) = 0 OrElse _
       SelectInputFields(RowIndex, Fields(), 6) = 0 OrElse SelectInputInteger(Fields(0), ConstructId, 1) = 0 OrElse _
       SelectInputInteger(Fields(2), OperationCode) = 0 OrElse SelectInputInteger(Fields(3), FirstId, 1) = 0 OrElse _
       SelectInputInteger(Fields(4), LastId) = 0 OrElse SelectInputInteger(Fields(5), LastValue) = 0 Then Return 0
    Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
    If StatementRow = 0 Then Return 0
    Alternative.ClauseSlot = RowSlots(StatementRow)
    If Alternative.ClauseSlot = 0 Then Return 0
    With Clauses(Alternative.ClauseSlot)
        With Groups(.GroupSlot)
            If Schema27Number(.ConstructRow, 1) <> ConstructId OrElse Schema27Number(RowIndex, 2) <> .OwnerId OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> .ModuleOrdinal Then Return 0
            Dim As String StatementText = LTrim(Str(StatementId))
            Alternative.FirstRow = SelectInputOwnedExpression(Fields(3), StatementText, .ModuleOrdinal)
            If LastId > 0 Then Alternative.LastRow = SelectInputOwnedExpression(Fields(4), StatementText, .ModuleOrdinal)
            If .IsConstant AndAlso Fields(1) = "is" Then Return 0
        End With
        If Alternative.Ordinal > .AlternativeCount OrElse LastValue <> Abs(Alternative.Ordinal = .AlternativeCount) Then Return 0
    End With
    Select Case Fields(1)
    Case "value": Alternative.Kind = 0
    Case "range": Alternative.Kind = 1
    Case "is": Alternative.Kind = 2
    Case Else: Return 0
    End Select
    If (Alternative.Kind = 1) <> (LastId > 0) OrElse Alternative.FirstRow = 0 OrElse (LastId > 0 AndAlso Alternative.LastRow = 0) Then Return 0
    If OperationCode < 45 OrElse OperationCode > 50 OrElse (Alternative.Kind <> 2 AndAlso OperationCode <> 45) Then Return 0
    Alternative.Operation = CInt(OperationCode)
    Alternative.IsLast = (LastValue <> 0)
    Alternative.PropertyRow = RowIndex
    Return -1
End Function

#Include Once "fb_linter_select_lowering.bi"

' -------------------------------------------------------------------------
' Complete, order-independent per-root index
' -------------------------------------------------------------------------

Function IndexSelectInputs(Groups() As SelectInputGroup, ByRef GroupCount As LongInt, _
    Clauses() As SelectInputClause, ByRef ClauseCount As LongInt, _
    Alternatives() As SelectInputAlternative, ByRef AlternativeCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    GroupCount = 0: ClauseCount = 0: AlternativeCount = 0
    Erase Groups: Erase Clauses: Erase Alternatives
    ' The model row budget bounds allocation; WorkLeft separately bounds
    ' visits to CASE receipts and their lowering records. Most GUI rows are
    ' macro/source provenance and do not consume this consumer's work budget.
    If Schema27RowCount > SCHEMA27_ROW_LIMIT OrElse WorkLeft < 0 Then Return 0
    Dim As Long RowSlots()
    ' This four-byte row map is bounded before allocation. The larger typed
    ' records grow only for actual SELECT/CASE observations, not all AST rows.
    ReDim RowSlots(0 To Schema27RowCount)
    ReDim Groups(0 To 15): ReDim Clauses(0 To 15): ReDim Alternatives(0 To 15)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, 12) = "select-case-" Then
            If SelectInputSubject(RowIndex) = 0 Then Return 0
            If Left(PropertyText, Len("select-case-input:")) = "select-case-input:" Then
                GroupCount += 1
                If GroupCount > UBound(Groups) Then ReDim Preserve Groups(0 To (UBound(Groups) + 1) * 2 - 1)
                If SelectInputReadGroup(RowIndex, Groups(GroupCount)) = 0 Then Return 0
                Dim As LongInt BlockRow = Groups(GroupCount).ConstructRow
                If RowSlots(BlockRow) <> 0 Then Return 0
                RowSlots(BlockRow) = CLng(GroupCount)
            ElseIf Left(PropertyText, Len("select-case-clause:")) <> "select-case-clause:" AndAlso _
                   Left(PropertyText, Len("select-case-alternative:")) <> "select-case-alternative:" AndAlso _
                   Left(PropertyText, Len("select-case-comparison:")) <> "select-case-comparison:" AndAlso _
                   Left(PropertyText, Len("select-case-constant:")) <> "select-case-constant:" AndAlso _
                   Left(PropertyText, Len("select-case-table:")) <> "select-case-table:" AndAlso _
                   Left(PropertyText, Len("select-case-end:")) <> "select-case-end:" Then
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Long OrdinalHeads(0 To SCHEMA27_HASH_SIZE - 1)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Left(Schema27Value(RowIndex, 3), Len("select-case-clause:")) = "select-case-clause:" Then
            ClauseCount += 1
            If ClauseCount > UBound(Clauses) Then ReDim Preserve Clauses(0 To (UBound(Clauses) + 1) * 2 - 1)
            If SelectInputReadClause(RowIndex, Clauses(ClauseCount), Groups(), RowSlots()) = 0 Then Return 0
            With Clauses(ClauseCount)
                If RowSlots(.StatementRow) <> 0 Then Return 0
                RowSlots(.StatementRow) = CLng(ClauseCount)
                Dim As Integer Bucket = Schema27Bucket(LTrim(Str(.GroupSlot)) + ":" + LTrim(Str(.Ordinal)))
                Dim As LongInt PreviousSlot = OrdinalHeads(Bucket)
                Do While PreviousSlot > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1
                    If Clauses(PreviousSlot).GroupSlot = .GroupSlot AndAlso Clauses(PreviousSlot).Ordinal = .Ordinal Then Return 0
                    PreviousSlot = Clauses(PreviousSlot).NextOrdinalHash
                Loop
                .NextOrdinalHash = OrdinalHeads(Bucket)
                OrdinalHeads(Bucket) = CLng(ClauseCount)
                Groups(.GroupSlot).ObservedClauses += 1
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, Len("select-case-alternative:")) = "select-case-alternative:" Then
            AlternativeCount += 1
            If AlternativeCount > UBound(Alternatives) Then ReDim Preserve Alternatives(0 To (UBound(Alternatives) + 1) * 2 - 1)
            If SelectInputReadAlternative(RowIndex, Alternatives(AlternativeCount), Groups(), Clauses(), RowSlots()) = 0 Then Return 0
            If RowSlots(RowIndex) <> 0 Then Return 0
            RowSlots(RowIndex) = CLng(AlternativeCount)
            Clauses(Alternatives(AlternativeCount).ClauseSlot).ObservedAlternatives += 1
        ElseIf Left(PropertyText, Len("select-case-end:")) = "select-case-end:" Then
            Dim As LongInt ConstructId, ElseValue
            Dim As String Fields(0 To 5)
            If SelectInputInteger(Mid(PropertyText, Len("select-case-end:") + 1), ConstructId, 1) = 0 OrElse _
               SelectInputFields(RowIndex, Fields(), 2) = 0 Then Return 0
            Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(ConstructId)))
            If BlockRow = 0 OrElse RowSlots(BlockRow) = 0 Then Return 0
            With Groups(RowSlots(BlockRow))
                If .EndRow <> 0 OrElse .OwnerId <> Schema27Number(RowIndex, 2) OrElse .ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                If SelectInputInteger(Fields(0), .ClauseCount, 1) = 0 OrElse SelectInputInteger(Fields(1), ElseValue) = 0 OrElse ElseValue > 1 Then Return 0
                .EndRow = RowIndex: .HasElse = (ElseValue <> 0)
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For GroupSlot As LongInt = 1 To GroupCount
        With Groups(GroupSlot)
            If .EndRow = 0 OrElse .ClauseCount <> .ObservedClauses Then Return 0
            Dim As LongInt PreviousStatement = Schema27Number(.HeaderRow, 1), ElseCount
            For Ordinal As LongInt = 1 To .ClauseCount
                Dim As Integer Bucket = Schema27Bucket(LTrim(Str(GroupSlot)) + ":" + LTrim(Str(Ordinal)))
                Dim As LongInt ClauseSlot = OrdinalHeads(Bucket)
                Do While ClauseSlot > 0 AndAlso WorkLeft >= 0
                    WorkLeft -= 1
                    If Clauses(ClauseSlot).GroupSlot = GroupSlot AndAlso Clauses(ClauseSlot).Ordinal = Ordinal Then Exit Do
                    ClauseSlot = Clauses(ClauseSlot).NextOrdinalHash
                Loop
                If ClauseSlot = 0 Then Return 0
                With Clauses(ClauseSlot)
                    Dim As LongInt StatementId = Schema27Number(.StatementRow, 1)
                    If StatementId <= PreviousStatement OrElse .ObservedAlternatives <> .AlternativeCount Then Return 0
                    If .IsElse AndAlso Ordinal <> Groups(GroupSlot).ClauseCount Then Return 0
                    PreviousStatement = StatementId
                    ElseCount += Abs(.IsElse <> 0)
                End With
            Next Ordinal
            If ElseCount <> Abs(.HasElse <> 0) Then Return 0
        End With
    Next GroupSlot
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "select" AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "select-case-inputs"), 3) = "available" Then
            If RowSlots(RowIndex) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then Return 0
    Return IndexSelectLowering(Groups(), GroupCount, Clauses(), Alternatives(), AlternativeCount, RowSlots(), WorkLeft)
End Function

#EndIf
' end of fb_linter_select_inputs.bi
