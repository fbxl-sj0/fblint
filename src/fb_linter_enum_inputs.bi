' Project: fb-linter compiler enum declarations
' File: fb_linter_enum_inputs.bi
' Purpose: Validate and index native enum members and original initializers.
' Responsibilities: Complete ordered groups, statement roles and module closure.
' This file intentionally does NOT infer membership from names or source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ENUM_INPUTS_BI
#Define FB_LINTER_ENUM_INPUTS_BI

Type EnumDeclarationInput
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    Count As LongInt
    Offset As LongInt
End Type

Type EnumElementInput
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    InitializerRow As LongInt
    ExplicitInitializer As Integer
End Type

Function EnumDeclarationInputsAvailable(ByVal ModuleOrdinal As LongInt) As Integer
    Return Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "enum-declaration-inputs"), 3) = "available"
End Function

Private Function EnumInputInteger(ByRef TextValue As String, ByRef Result As LongInt, _
    ByVal Minimum As LongInt = 1) As Integer
    If Schema20Decimal(TextValue, 0) = 0 OrElse FblintParseSemanticInteger(TextValue, Result) = 0 Then Return 0
    Return Result >= Minimum AndAlso Result <= Schema27RowCount
End Function

' Member counts are checked before allocation. Prefix offsets provide a dense
' ordinal table, so a missing or repeated member cannot hide behind a matching
' total. All arrays belong to this invocation and hold row identities only.
Function IndexEnumDeclarations(Groups() As EnumDeclarationInput, ByRef GroupCount As LongInt, _
    Inputs() As EnumElementInput, ByRef InputCount As LongInt) As Integer
    GroupCount = 0: InputCount = 0
    Dim As Long GroupSlots(), StatementSlots(), EnumConstructs()
    ReDim GroupSlots(0 To Schema27RowCount)
    ReDim StatementSlots(0 To Schema27RowCount)
    ReDim EnumConstructs(0 To Schema27RowCount)
    ReDim Groups(0 To Schema27Count("U"))
    Dim As LongInt WorkLeft = 4 * SCHEMA27_ROW_LIMIT
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "enum" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If StatementRow = 0 OrElse EnumConstructs(StatementRow) <> 0 OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            EnumConstructs(StatementRow) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "enum-declaration-input" Then
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt StatementId, CountValue
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse _
               Schema27Number(OwnerRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM OrElse GroupSlots(OwnerRow) <> 0 OrElse _
               Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse EnumDeclarationInputsAvailable(ModuleOrdinal) = 0 OrElse _
               FblintTsvFieldCount(Payload) <> 2 Then Return 0
            If EnumInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 OrElse _
               EnumInputInteger(FblintTsvField(Payload, 1), CountValue) = 0 OrElse _
               CountValue > Schema27Count("K") - InputCount Then Return 0
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt LayoutRow = Schema27Find("U", Schema27Value(RowIndex, 2))
            Dim As LongInt EndingRow = Schema27Find("STE", LTrim(Str(StatementId)))
            If StatementRow = 0 OrElse LayoutRow = 0 OrElse EndingRow = 0 Then Return 0
            ' PUBLIC/PRIVATE can precede ENUM in the statement's first token.
            ' The parser's native construct kind identifies the accepted enum.
            If StatementSlots(StatementRow) <> 0 OrElse EnumConstructs(StatementRow) = 0 OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(LayoutRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema20Choice(Schema27Value(EndingRow, 2), "|declaration|aggregate-member|") = 0 OrElse _
               Schema27Value(EndingRow, 3) <> "parsed" OrElse _
               Schema27Value(LayoutRow, 2) <> "enum" OrElse Schema27Number(LayoutRow, 9) <> CountValue Then Return 0
            GroupCount += 1: If GroupCount > UBound(Groups) Then Return 0
            With Groups(GroupCount)
                .PropertyRow = RowIndex: .SymbolRow = OwnerRow: .StatementRow = StatementRow
                .Count = CountValue: .Offset = InputCount
            End With
            GroupSlots(OwnerRow) = CLng(GroupCount): StatementSlots(StatementRow) = CLng(GroupCount)
            InputCount += CountValue
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Inputs(0 To InputCount)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "enum-element-input" Then
            Dim As LongInt MemberRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt OwnerId, Ordinal, StatementId, InitializerId
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse MemberRow = 0 OrElse _
               EnumDeclarationInputsAvailable(ModuleOrdinal) = 0 OrElse FblintTsvFieldCount(Payload) <> 5 Then Return 0
            If EnumInputInteger(FblintTsvField(Payload, 0), OwnerId) = 0 OrElse _
               EnumInputInteger(FblintTsvField(Payload, 1), Ordinal) = 0 OrElse _
               EnumInputInteger(FblintTsvField(Payload, 2), StatementId) = 0 OrElse _
               EnumInputInteger(FblintTsvField(Payload, 4), InitializerId, 0) = 0 Then Return 0
            Dim As LongInt OwnerRow = Schema27Subject("symbol", LTrim(Str(OwnerId)))
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt EndingRow = Schema27Find("STE", LTrim(Str(StatementId)))
            If OwnerRow = 0 OrElse StatementRow = 0 OrElse EndingRow = 0 Then Return 0
            Dim As LongInt GroupSlot = GroupSlots(OwnerRow)
            If GroupSlot = 0 Then Return 0
            Dim As String ExplicitText = FblintTsvField(Payload, 3)
            If Schema20Choice(ExplicitText, "|0|1|") = 0 OrElse (ExplicitText = "1") <> (InitializerId > 0) Then Return 0
            If Schema27Number(MemberRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST OrElse _
               Schema27Number(MemberRow, 4) <> FBLINT_SEMANTIC_FBC_DATATYPE_ENUM OrElse Schema27Number(MemberRow, 5) <> OwnerId OrElse _
               Schema27Rows(MemberRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(EndingRow, 2) <> "enumerator" OrElse Schema27Value(EndingRow, 3) <> "parsed" Then Return 0
            With Groups(GroupSlot)
                If Ordinal > .Count OrElse Schema27Value(StatementRow, 2) <> Schema27Value(.StatementRow, 1) OrElse _
                   Schema27Value(StatementRow, 3) <> Schema27Value(EnumConstructs(.StatementRow), 1) Then Return 0
                Dim As LongInt InputSlot = .Offset + Ordinal
                If Inputs(InputSlot).PropertyRow <> 0 Then Return 0
                With Inputs(InputSlot)
                    .PropertyRow = RowIndex: .SymbolRow = MemberRow: .StatementRow = StatementRow
                    .ExplicitInitializer = (ExplicitText = "1")
                    If InitializerId > 0 Then
                        .InitializerRow = Schema27Subject("expression", LTrim(Str(InitializerId)))
                        If .InitializerRow = 0 OrElse Schema27Number(.InitializerRow, 8) <> 16 OrElse _
                           Schema27Rows(.InitializerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                           Schema27Find("C", "expression", LTrim(Str(InitializerId))) = 0 OrElse _
                           Schema27Value(Schema27Find("OWN", "expression", LTrim(Str(InitializerId))), 3) <> LTrim(Str(StatementId)) Then Return 0
                    End If
                End With
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).PropertyRow = 0 Then Return 0
    Next Slot
    RowIndex = Schema27First("S")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Subject("symbol", Schema27Value(RowIndex, 1)) = RowIndex AndAlso _
           Schema27Number(RowIndex, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM AndAlso _
           EnumDeclarationInputsAvailable(Schema27Rows(RowIndex).ModuleOrdinal) AndAlso GroupSlots(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If EnumConstructs(RowIndex) <> 0 AndAlso EnumDeclarationInputsAvailable(Schema27Rows(RowIndex).ModuleOrdinal) Then
            Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
            If Schema20Choice(Schema27Value(EndingRow, 2), "|declaration|aggregate-member|") AndAlso _
               Schema27Value(EndingRow, 3) = "parsed" AndAlso _
               StatementSlots(RowIndex) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateEnumDeclarations() As Integer
    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput Inputs()
    Dim As LongInt GroupCount, InputCount
    Return IndexEnumDeclarations(Groups(), GroupCount, Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_enum_inputs.bi
