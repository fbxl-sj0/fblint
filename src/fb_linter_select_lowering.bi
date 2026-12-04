' Project: fb-linter compiler model consumers
' File: fb_linter_select_lowering.bi
' Purpose: Validate compiler-selected CASE comparison and table observations.
' Responsibilities: Selected input ownership, complete bounds and bounded slots.
' This file intentionally does NOT infer promotions or parse BASIC source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SELECT_LOWERING_BI
#Define FB_LINTER_SELECT_LOWERING_BI

Const SELECT_LOWERING_TABLE_SLOTS As LongInt = 8192
Const SELECT_LOWERING_U64_MAX As ULongInt = &HFFFFFFFFFFFFFFFFULL

' Wire identities remain 32-bit. Converted AS CONST values are unsigned
' 64-bit bit patterns, including sign-extended negative compiler constants.
' Validate each digit before multiplication so malformed input cannot wrap.
Private Function SelectLoweringUnsigned(ByRef TextValue As String, ByRef Result As ULongInt) As Integer
    Result = 0
    If Len(TextValue) > 20 OrElse Schema20Decimal(TextValue, 0) = 0 Then Return 0
    For Position As Integer = 1 To Len(TextValue)
        Dim As UInteger Digit = Asc(TextValue, Position) - Asc("0")
        If Result > SELECT_LOWERING_U64_MAX \ 10 OrElse _
           (Result = SELECT_LOWERING_U64_MAX \ 10 AndAlso Digit > SELECT_LOWERING_U64_MAX Mod 10) Then Return 0
        Result = Result * 10 + Digit
    Next Position
    Return -1
End Function

Private Function SelectLoweringKey(ByVal RowIndex As LongInt, ByRef Prefix As String, _
    ByVal Count As Integer, Keys() As String) As Integer
    Dim As String KeyText = Schema27Value(RowIndex, 3)
    Dim As Integer Position = Len(Prefix) + 1
    For KeyIndex As Integer = 0 To Count - 1
        Dim As Integer Separator = InStr(Position, KeyText, ":")
        If KeyIndex = Count - 1 Then
            If Separator <> 0 Then Return 0
            Keys(KeyIndex) = Mid(KeyText, Position)
        Else
            If Separator = 0 Then Return 0
            Keys(KeyIndex) = Mid(KeyText, Position, Separator - Position)
            Position = Separator + 1
        End If
        Dim As LongInt Identity
        If SelectInputInteger(Keys(KeyIndex), Identity, 1) = 0 Then Return 0
    Next KeyIndex
    Return -1
End Function

Private Function SelectLoweringType(ByRef TextValue As String, ByVal ModuleOrdinal As LongInt, _
    ByRef Result As LongInt) As Integer
    If SelectInputInteger(TextValue, Result, 1) = 0 Then Return 0
    Return Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(Result And 31))) > 0
End Function

' String codes use FBC's Y vocabulary: 4 ZString, 7 WString, 17 String,
' 18 fixed String and 26 UString. Pointer depth occupies bits 5 through 8.
' Check route compatibility without reproducing operand coercion decisions.
Private Function SelectLoweringRouteType(ByRef Kind As String, ByVal DtypeValue As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    Dim As LongInt BaseType = DtypeValue And 31
    If Kind = "scalar" Then
        If (DtypeValue And &H1E0) <> 0 Then Return -1
        Return Schema20Choice(Schema27Value(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(BaseType))), 3), "|integer|float|")
    End If
    If (DtypeValue And &H1E0) <> 0 Then Return 0
    If Kind = "unicode" Then Return BaseType = 26
    If Kind = "wide" AndAlso BaseType = 7 Then Return -1
    Return BaseType = 4 OrElse BaseType = 17 OrElse BaseType = 18
End Function

Private Function SelectLoweringReadTable(ByVal RowIndex As LongInt, ByRef Group As SelectInputGroup) As Integer
    Dim As String Fields(0 To 7)
    Dim As LongInt StoredType
    Dim As ULongInt SpanValue
    If Group.IsConstant = 0 OrElse Group.TableRow <> 0 OrElse SelectInputFields(RowIndex, Fields(), 5) = 0 OrElse _
       SelectLoweringType(Fields(0), Group.ModuleOrdinal, Group.TableDtype) = 0 OrElse _
       SelectLoweringType(Fields(1), Group.ModuleOrdinal, StoredType) = 0 OrElse _
       SelectLoweringUnsigned(Fields(2), Group.TableBias) = 0 OrElse SelectLoweringUnsigned(Fields(3), SpanValue) = 0 OrElse _
       SelectInputInteger(Fields(4), Group.TableSlots) = 0 Then Return 0
    If Group.TableDtype > 31 OrElse Schema27Value(Schema27Find("Y", LTrim(Str(Group.ModuleOrdinal)), Fields(0)), 3) <> "integer" Then Return 0
    If (StoredType And &H1FF) <> 9 AndAlso (StoredType And &H1FF) <> 12 AndAlso (StoredType And &H1FF) <> 14 Then Return 0
    If StoredType <> Schema27Number(Group.StorageRow, 4) OrElse SpanValue >= SELECT_LOWERING_TABLE_SLOTS OrElse _
       Group.TableSlots > SELECT_LOWERING_TABLE_SLOTS Then Return 0
    Group.TableRow = RowIndex
    Group.TableSpan = CLngInt(SpanValue)
    Return -1
End Function

Private Function SelectLoweringReadComparison(ByVal RowIndex As LongInt, Keys() As String, _
    ByRef Alternative As SelectInputAlternative, ByRef Group As SelectInputGroup, ByRef StatementId As String) As Integer
    Dim As String Fields(0 To 7)
    Dim As LongInt Bound, OperationCode, ExpectedOperation = Alternative.Operation
    If SelectInputInteger(Keys(2), Bound, 1) = 0 OrElse Bound > 2 OrElse Group.IsConstant OrElse _
       SelectInputFields(RowIndex, Fields(), 8) = 0 OrElse SelectInputInteger(Fields(1), OperationCode) = 0 Then Return 0
    Dim As String Direction = "jump"
    If Alternative.Kind = 1 Then
        If Bound = 1 Then
            ExpectedOperation = 47: Direction = "fallthrough"
        ElseIf Alternative.IsLast Then
            ExpectedOperation = 46: Direction = "fallthrough"
        Else
            ExpectedOperation = 50
        End If
    Else
        If Bound <> 1 Then Return 0
        If Alternative.IsLast Then
            Direction = "fallthrough"
            Select Case Alternative.Operation
            Case 45: ExpectedOperation = 48
            Case 48: ExpectedOperation = 45
            Case 46: ExpectedOperation = 50
            Case 50: ExpectedOperation = 46
            Case 47: ExpectedOperation = 49
            Case 49: ExpectedOperation = 47
            End Select
        End If
    End If
    If OperationCode <> ExpectedOperation OrElse Fields(2) <> Direction Then Return 0
    If Fields(3) = "unclassified" Then
        For FieldIndex As Integer = 4 To 7
            If Fields(FieldIndex) <> "0" Then Return 0
        Next FieldIndex
    Else
        If Schema20Choice(Fields(3), "|scalar|narrow|wide|unicode|") = 0 Then Return 0
        Dim As Integer HasWideOperand
        For SideIndex As Integer = 0 To 1
            Dim As LongInt DtypeValue, ExpressionId
            If SelectLoweringType(Fields(4 + SideIndex), Group.ModuleOrdinal, DtypeValue) = 0 OrElse _
               SelectInputInteger(Fields(6 + SideIndex), ExpressionId, 1) = 0 OrElse _
               SelectLoweringRouteType(Fields(3), DtypeValue, Group.ModuleOrdinal) = 0 Then Return 0
            If (DtypeValue And 31) = 7 Then HasWideOperand = -1
            Dim As LongInt ExpressionRow = SelectInputOwnedExpression(Fields(6 + SideIndex), StatementId, Group.ModuleOrdinal)
            If ExpressionRow = 0 OrElse Schema27Number(ExpressionRow, 2) <> 0 Then Return 0
        Next SideIndex
        If Fields(3) = "wide" AndAlso HasWideOperand = 0 Then Return 0
    End If
    If Bound = 1 Then
        If Alternative.FirstComparisonRow <> 0 Then Return 0
        Alternative.FirstComparisonRow = RowIndex
    Else
        If Alternative.LastComparisonRow <> 0 Then Return 0
        Alternative.LastComparisonRow = RowIndex
    End If
    Return -1
End Function

' All subtraction here deliberately uses unsigned modulo arithmetic, matching
' the parser's bias representation. Only validated small offsets become array
' indices. A single byte map covers actual table spans across this model.
Private Function SelectLoweringReadConstant(ByVal RowIndex As LongInt, ByRef Alternative As SelectInputAlternative, _
    ByRef Clause As SelectInputClause, ByRef Group As SelectInputGroup, Slots() As UByte, ByRef WorkLeft As LongInt) As Integer
    Dim As String Fields(0 To 7)
    Dim As LongInt DtypeValue
    Dim As ULongInt FirstValue, LastValue, BiasValue
    If Group.IsConstant = 0 OrElse Group.TableRow = 0 OrElse Alternative.ConstantRow <> 0 OrElse _
       SelectInputFields(RowIndex, Fields(), 5) = 0 OrElse SelectLoweringType(Fields(1), Group.ModuleOrdinal, DtypeValue) = 0 OrElse _
       SelectLoweringUnsigned(Fields(2), FirstValue) = 0 OrElse SelectLoweringUnsigned(Fields(3), LastValue) = 0 OrElse _
       SelectLoweringUnsigned(Fields(4), BiasValue) = 0 OrElse DtypeValue <> Group.TableDtype Then Return 0
    If Group.InitialBiasSeen AndAlso Group.InitialBias <> BiasValue Then Return 0
    Group.InitialBias = BiasValue: Group.InitialBiasSeen = -1
    If Clause.Ordinal = 1 AndAlso Alternative.Ordinal = 1 Then
        If BiasValue <> FirstValue - CULngInt(SELECT_LOWERING_TABLE_SLOTS) Then Return 0
    End If
    Dim As ULongInt LowerValue = FirstValue - BiasValue, UpperValue = LastValue - BiasValue
    If LowerValue > UpperValue OrElse UpperValue >= SELECT_LOWERING_TABLE_SLOTS * 2 OrElse _
       (Alternative.Kind <> 1 AndAlso FirstValue <> LastValue) Then Return 0
    LowerValue = FirstValue - Group.TableBias: UpperValue = LastValue - Group.TableBias
    If LowerValue > UpperValue OrElse UpperValue > CULngInt(Group.TableSpan) Then Return 0
    WorkLeft -= CLngInt(UpperValue - LowerValue + 1)
    If WorkLeft < 0 Then Return 0
    For SlotIndex As LongInt = CLngInt(LowerValue) To CLngInt(UpperValue)
        If Slots(Group.SlotOffset + SlotIndex) <> 0 Then Return 0
        Slots(Group.SlotOffset + SlotIndex) = 1
        Group.ObservedSlots += 1
    Next SlotIndex
    Alternative.ConstantRow = RowIndex
    Return -1
End Function

Private Function SelectLoweringComplete(Groups() As SelectInputGroup, ByVal GroupCount As LongInt, _
    Clauses() As SelectInputClause, Alternatives() As SelectInputAlternative, ByVal AlternativeCount As LongInt, _
    Slots() As UByte, ByRef WorkLeft As LongInt) As Integer
    For AlternativeSlot As LongInt = 1 To AlternativeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Alternatives(AlternativeSlot)
            Dim As LongInt GroupSlot = Clauses(.ClauseSlot).GroupSlot
            If Groups(GroupSlot).HasLowering Then
                If Groups(GroupSlot).IsConstant Then
                    If .ConstantRow = 0 Then Return 0
                Else
                    If .FirstComparisonRow = 0 OrElse (.Kind = 1 AndAlso .LastComparisonRow = 0) Then Return 0
                End If
            End If
        End With
    Next AlternativeSlot
    For GroupSlot As LongInt = 1 To GroupCount
        With Groups(GroupSlot)
            If .HasLowering AndAlso .IsConstant Then
                If .ObservedSlots <> .TableSlots Then Return 0
                If .TableSlots = 0 Then
                    If .TableBias <> 0 OrElse .TableSpan <> 0 Then Return 0
                ElseIf Slots(.SlotOffset) = 0 OrElse Slots(.SlotOffset + .TableSpan) = 0 Then
                    Return 0
                End If
            End If
        End With
    Next GroupSlot
    Dim As LongInt RowIndex = Schema27First("CAP")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "select-case-lowering-inputs" AndAlso Schema27Value(RowIndex, 3) = "available" Then
            If Schema27Value(Schema27Find("CAP", Schema27Value(RowIndex, 1), "select-case-inputs"), 3) <> "available" Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return WorkLeft >= 0
End Function

Private Function IndexSelectLowering(Groups() As SelectInputGroup, ByVal GroupCount As LongInt, _
    Clauses() As SelectInputClause, Alternatives() As SelectInputAlternative, ByVal AlternativeCount As LongInt, _
    RowSlots() As Long, ByRef WorkLeft As LongInt) As Integer
    For GroupSlot As LongInt = 1 To GroupCount
        With Groups(GroupSlot)
            .HasLowering = (Schema27Value(Schema27Find("CAP", LTrim(Str(.ModuleOrdinal)), "select-case-lowering-inputs"), 3) = "available")
        End With
    Next GroupSlot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyText = Schema27Value(RowIndex, 3), Keys(0 To 2)
        If Left(PropertyText, Len("select-case-table:")) = "select-case-table:" Then
            If SelectLoweringKey(RowIndex, "select-case-table:", 1, Keys()) = 0 Then Return 0
            Dim As LongInt BlockRow = Schema27Find("BLK", Keys(0))
            If BlockRow = 0 OrElse RowSlots(BlockRow) = 0 Then Return 0
            With Groups(RowSlots(BlockRow))
                If .HasLowering = 0 OrElse .OwnerId <> Schema27Number(RowIndex, 2) OrElse _
                   .ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse SelectLoweringReadTable(RowIndex, Groups(RowSlots(BlockRow))) = 0 Then Return 0
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt SlotCount
    For GroupSlot As LongInt = 1 To GroupCount
        With Groups(GroupSlot)
            If .HasLowering AndAlso .IsConstant Then
                If .TableRow = 0 Then Return 0
                .SlotOffset = SlotCount
                SlotCount += .TableSpan + 1
                If SlotCount > SELECT_INPUT_WORK_LIMIT Then Return 0
            End If
        End With
    Next GroupSlot
    Dim As UByte Slots()
    ReDim Slots(0 To SlotCount)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyText = Schema27Value(RowIndex, 3), Keys(0 To 2), Fields(0 To 7)
        Dim As Integer IsComparison = (Left(PropertyText, Len("select-case-comparison:")) = "select-case-comparison:")
        Dim As Integer IsConstant = (Left(PropertyText, Len("select-case-constant:")) = "select-case-constant:")
        If IsComparison OrElse IsConstant Then
            Dim As String Prefix = "select-case-constant:"
            Dim As Integer KeyCount = 2, FieldCount = 5
            If IsComparison Then Prefix = "select-case-comparison:": KeyCount = 3: FieldCount = 8
            If SelectLoweringKey(RowIndex, Prefix, KeyCount, Keys()) = 0 OrElse SelectInputFields(RowIndex, Fields(), FieldCount) = 0 Then Return 0
            Dim As LongInt AlternativeRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "select-case-alternative:" + Keys(0) + ":" + Keys(1))
            If AlternativeRow = 0 OrElse RowSlots(AlternativeRow) = 0 Then Return 0
            Dim As LongInt AlternativeSlot = RowSlots(AlternativeRow), ClauseSlot = Alternatives(AlternativeSlot).ClauseSlot
            Dim As LongInt GroupSlot = Clauses(ClauseSlot).GroupSlot
            With Groups(GroupSlot)
                If .HasLowering = 0 OrElse .OwnerId <> Schema27Number(RowIndex, 2) OrElse .ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Fields(0) <> Schema27Value(.ConstructRow, 1) Then Return 0
            End With
            If IsComparison Then
                If SelectLoweringReadComparison(RowIndex, Keys(), Alternatives(AlternativeSlot), Groups(GroupSlot), Keys(0)) = 0 Then Return 0
            Else
                If SelectLoweringReadConstant(RowIndex, Alternatives(AlternativeSlot), Clauses(ClauseSlot), Groups(GroupSlot), Slots(), WorkLeft) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then Return 0
    Return SelectLoweringComplete(Groups(), GroupCount, Clauses(), Alternatives(), AlternativeCount, Slots(), WorkLeft)
End Function

#EndIf
' end of fb_linter_select_lowering.bi
