' Project: fb-linter original member declaration contracts
' File: fb_linter_member_name_inputs.bi
' Purpose: Establish complete native TYPE/UNION member spelling occurrences.
' Responsibilities: Field/constant receipts, static inputs and honest origins.
' This file intentionally does NOT parse TYPE bodies or choose a naming style.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MEMBER_NAME_INPUTS_BI
#Define FB_LINTER_MEMBER_NAME_INPUTS_BI

Const MEMBER_NAME_PREFIX As String = "member-declaration-spelling:"
Const MEMBER_NAME_COUNT_PREFIX As String = "accepted-member-name-count:"
Const MEMBER_NAME_FEATURE As String = "member-declaration-spellings"
' Accepted schema row passes scale with the index; nested spelling joins keep a fixed reserve.
Const MEMBER_NAME_EXPANSION_WORK_LIMIT As LongInt = 8000000

Function MemberNameOwner(ByVal SymbolRow As LongInt) As LongInt
    Dim As LongInt SymbolClass = Schema27Number(SymbolRow, 3)
    If SymbolClass <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD AndAlso _
       SymbolClass <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST AndAlso _
       SymbolClass <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then Return 0
    Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(SymbolRow, 1))
    If TypeRow = 0 OrElse Schema27Value(TypeRow, 18) <> "source" Then Return 0
    If SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST AndAlso _
       Schema27Find("K", "symbol", Schema27Value(SymbolRow, 1), "enum-element-input") > 0 Then Return 0
    ' Constant T snapshots deliberately have no storage owner. Their native
    ' S namespace remains authoritative; promoted anonymous fields use final T.
    Dim As String OwnerText = Schema27Value(TypeRow, 8)
    If SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST Then OwnerText = Schema27Value(SymbolRow, 11)
    Dim As LongInt OwnerRow = Schema27Subject("symbol", OwnerText)
    If Schema27Number(OwnerRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
       Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(SymbolRow).ModuleOrdinal Then Return 0
    Return OwnerRow
End Function

Function MemberNameCoverage(Inputs() As VariableDeclarationSpelling, ByVal InputCount As LongInt, _
    ByVal WithStatic As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As Long FirstInputs(), NextInputs(), Wanted()
    ReDim FirstInputs(0 To Schema27RowCount): ReDim Wanted(0 To Schema27RowCount)
    ReDim NextInputs(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        NextInputs(Slot) = FirstInputs(Inputs(Slot).SymbolRow)
        FirstInputs(Inputs(Slot).SymbolRow) = CLng(Slot)
    Next Slot
    Dim As LongInt RowIndex = Schema27First("S")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If MemberNameOwner(RowIndex) > 0 AndAlso _
           (WithStatic OrElse Schema27Number(RowIndex, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR) AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), MEMBER_NAME_FEATURE), 3) = "available" Then
            Wanted(RowIndex) = 1
            If FirstInputs(RowIndex) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Module totals alone cannot prove quiet coverage. Match each accepted
    ' declaration binding and each wholly generated declaration origin too.
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingOrdinal += 1
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
        If Schema27Value(RowIndex, 2) = "declaration" AndAlso Wanted(SymbolRow) Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            Dim As LongInt Slot = FirstInputs(SymbolRow)
            Dim As Integer Found
            Do While Slot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If LocationRow > 0 AndAlso Inputs(Slot).LocationRow > 0 Then
                    Found = -1
                    For FieldIndex As Integer = 4 To 10
                        If Schema27Value(LocationRow, FieldIndex) <> Schema27Value(Inputs(Slot).LocationRow, FieldIndex) Then Found = 0: Exit For
                    Next FieldIndex
                    If Found Then Exit Do
                End If
                Slot = NextInputs(Slot)
            Loop
            If Found = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 12) = "declaration-" AndAlso Wanted(SymbolRow) Then
            Dim As LongInt Slot = FirstInputs(SymbolRow)
            Dim As Integer Found
            Do While Slot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Inputs(Slot).MacroId = Schema27Number(RowIndex, 3) Then Found = -1: Exit Do
                Slot = NextInputs(Slot)
            Loop
            If Found = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function IndexNativeMemberSpellings(Inputs() As VariableDeclarationSpelling, _
    ByRef InputCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ReceiptCount, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Left(Schema27Value(RowIndex, 3), Len(MEMBER_NAME_PREFIX)) = MEMBER_NAME_PREFIX Then ReceiptCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ReceiptCount > VARIABLE_NAME_RECEIPT_LIMIT Then Return 0
    ReDim Inputs(0 To ReceiptCount)
    Dim As Long Counts(), Receipts(), Identities()
    ReDim Counts(0 To Schema27Count("M")): ReDim Receipts(0 To Schema27Count("M"))
    ReDim Identities(0 To Schema27RowCount)
    InputCount = 0: RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len(MEMBER_NAME_PREFIX)) = MEMBER_NAME_PREFIX Then
            Dim As LongInt Identity, StatementId, SourceId
            Dim As String Payload = Schema27Value(RowIndex, 4)
            WorkLeft -= Len(KeyText) + Len(Payload)
            If WorkLeft < 0 OrElse Len(KeyText) > 64 OrElse Len(Payload) > 256 OrElse _
               FblintTsvFieldCount(Payload) <> 4 OrElse _
               EnumInputInteger(Mid(KeyText, Len(MEMBER_NAME_PREFIX) + 1), Identity) = 0 OrElse Identity > Schema27RowCount OrElse _
               EnumInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 OrElse _
               EnumInputInteger(FblintTsvField(Payload, 1), SourceId) = 0 Then Return 0
            If Identities(Identity) Then Return 0
            Identities(Identity) = 1
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            Dim As String KindText = FblintTsvField(Payload, 2), WrittenName = FblintTsvField(Payload, 3)
            Dim As LongInt SymbolClass = Schema27Number(SymbolRow, 3)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse MemberNameOwner(SymbolRow) = 0 OrElse _
               (KindText = "field" AndAlso SymbolClass <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD) OrElse _
               (KindText = "constant" AndAlso SymbolClass <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST) OrElse _
               Schema20Choice(KindText, "|field|constant|") = 0 OrElse TypeSpellingIdentifier(WrittenName) = 0 OrElse _
               UCase(WrittenName) <> UCase(Schema27Value(SymbolRow, 2)) OrElse StatementRow = 0 OrElse SourceRow = 0 OrElse _
               Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(StatementRow, 5) <> SourceId OrElse _
               Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), MEMBER_NAME_FEATURE), 3) <> "available" OrElse _
               Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), KeyText) <> RowIndex Then Return 0
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(SourceId)), KeyText)
            Dim As LongInt OriginRow = Schema27Find("MR", "symbol", Schema27Value(RowIndex, 2), KeyText)
            If LocationRow = 0 AndAlso OriginRow = 0 Then Return 0
            If LocationRow > 0 AndAlso Schema27Value(LocationRow, 4) <> LTrim(Str(SourceId)) Then Return 0
            If OriginRow > 0 Then
                Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(OriginRow, 3))
                If MacroRow = 0 OrElse Schema27Value(MacroRow, 7) <> "normal" OrElse _
                   Schema27Rows(MacroRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            End If
            InputCount += 1: Counts(ModuleOrdinal) += 1
            With Inputs(InputCount)
                .PropertyRow = RowIndex: .SymbolRow = SymbolRow: .StatementRow = StatementRow
                .SourceId = SourceId: .LocationRow = LocationRow: .WrittenName = WrittenName
                If OriginRow > 0 Then .MacroId = Schema27Number(OriginRow, 3)
            End With
        ElseIf Left(KeyText, Len(MEMBER_NAME_COUNT_PREFIX)) = MEMBER_NAME_COUNT_PREFIX Then
            Dim As LongInt CountModule, CountValue
            If EnumInputInteger(Mid(KeyText, Len(MEMBER_NAME_COUNT_PREFIX) + 1), CountModule) = 0 OrElse _
               CountModule <> ModuleOrdinal OrElse CountModule > UBound(Counts) OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Number(Schema27Subject("symbol", Schema27Value(RowIndex, 2)), 3) <> 8 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), CountValue) = 0 OrElse CountValue < 0 OrElse _
               CountValue > VARIABLE_NAME_RECEIPT_LIMIT OrElse Receipts(CountModule) <> 0 OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), MEMBER_NAME_FEATURE), 3) <> "available" Then Return 0
            ' The count is exported at module completion, after all inputs.
            If CountValue <> Counts(CountModule) Then Return 0
            Receipts(CountModule) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To UBound(Counts)
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), MEMBER_NAME_FEATURE), 3) = "available" AndAlso _
           Receipts(ModuleOrdinal) <> 1 Then Return 0
    Next ModuleOrdinal
    Return MemberNameCoverage(Inputs(), InputCount, 0, WorkLeft)
End Function

Function IndexMemberNameSpellings(Inputs() As VariableDeclarationSpelling, _
    ByRef InputCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    If IndexNativeMemberSpellings(Inputs(), InputCount, WorkLeft) = 0 Then Return 0
    Dim As VariableDeclarationSpelling Variables()
    Dim As LongInt VariableCount
    If IndexVariableDeclarationSpellings(Variables(), VariableCount) = 0 Then Return 0
    ReDim Preserve Inputs(0 To InputCount + VariableCount)
    For Slot As LongInt = 1 To VariableCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If MemberNameOwner(Variables(Slot).SymbolRow) = 0 Then Continue For
        InputCount += 1
        If InputCount > VARIABLE_NAME_RECEIPT_LIMIT Then Return 0
        Inputs(InputCount) = Variables(Slot)
    Next Slot
    Return MemberNameCoverage(Inputs(), InputCount, -1, WorkLeft)
End Function

Function Schema27ValidateMemberDeclarationSpellings() As Integer
    Dim As VariableDeclarationSpelling Inputs()
    Dim As LongInt InputCount, WorkLeft = Schema27Count("K") * 2 + _
        Schema27Count("S") + Schema27Count("B") + Schema27Count("MR") + _
        Schema27Count("M") + VARIABLE_NAME_RECEIPT_LIMIT * 320 + _
        MEMBER_NAME_EXPANSION_WORK_LIMIT
    Return IndexNativeMemberSpellings(Inputs(), InputCount, WorkLeft)
End Function

#EndIf
' end of fb_linter_member_name_inputs.bi
