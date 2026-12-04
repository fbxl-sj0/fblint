' Project: fb-linter original variable declaration contracts
' File: fb_linter_variable_name_inputs.bi
' Purpose: Validate native spelling occurrences before any naming policy runs.
' Responsibilities: Accepted inputs, source/macro ownership and complete module counts.
' This file intentionally does NOT tokenize declarations or choose a naming style.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_VARIABLE_NAME_INPUTS_BI
#Define FB_LINTER_VARIABLE_NAME_INPUTS_BI

Const VARIABLE_NAME_PREFIX As String = "variable-declaration-spelling:"
Const VARIABLE_NAME_COUNT_PREFIX As String = "accepted-variable-name-count:"
Const VARIABLE_NAME_FEATURE As String = "variable-declaration-spellings"
Const VARIABLE_NAME_RECEIPT_LIMIT As LongInt = 100000
Const VARIABLE_NAME_WORK_LIMIT As LongInt = 8000000
' Accepted receipt keys and payloads are capped at 64 and 256 bytes.
' Keep per-symbol searches under a separate fixed budget; full-table passes
' scale with the already bounded schema row count.
' FB_SYMBSTATS_MODLEVELPROC identifies the compiler's real module procedure.
' Ordinary DIM storage can belong to it instead of the global namespace.
Const VARIABLE_NAME_MODULE_PROC As LongInt = &H2000

Type VariableDeclarationSpelling
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    SourceId As LongInt
    LocationRow As LongInt
    MacroId As LongInt
    WrittenName As String
End Type

Function VariableNameGlobal(ByVal SymbolRow As LongInt) As Integer
    If Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then Return 0
    Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(SymbolRow, 1))
    If TypeRow = 0 OrElse Schema27Value(TypeRow, 18) <> "source" Then Return 0
    Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(TypeRow, 8))
    Select Case Schema27Number(OwnerRow, 3)
    Case 8: Return -1 ' The compiler namespace class includes the root namespace.
    Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
        Dim As LongInt OwnerType = Schema27Find("T", Schema27Value(OwnerRow, 1))
        If OwnerType = 0 Then Return 0
        Return ((Schema27Number(OwnerType, 12) And VARIABLE_NAME_MODULE_PROC) <> 0)
    End Select
    Return 0
End Function

Function IndexVariableDeclarationSpellings(Inputs() As VariableDeclarationSpelling, _
    ByRef InputCount As LongInt) As Integer
    Dim As LongInt WorkLeft = Schema27Count("K") * 3 + _
        Schema27Count("S") + Schema27Count("B") * 8 + _
        Schema27Count("MR") + Schema27Count("M") + _
        VARIABLE_NAME_RECEIPT_LIMIT * 320
    Dim As LongInt NestedWorkLeft = VARIABLE_NAME_WORK_LIMIT
    Dim As LongInt ReceiptCount, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Left(Schema27Value(RowIndex, 3), Len(VARIABLE_NAME_PREFIX)) = VARIABLE_NAME_PREFIX Then ReceiptCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ReceiptCount > VARIABLE_NAME_RECEIPT_LIMIT Then Return 0
    ReDim Inputs(0 To ReceiptCount)
    Dim As Long FirstInputs(), NextInputs(), Counts(), Receipts()
    ReDim FirstInputs(0 To Schema27RowCount): ReDim NextInputs(0 To ReceiptCount)
    ReDim Counts(0 To Schema27Count("M")): ReDim Receipts(0 To Schema27Count("M"))
    InputCount = 0: RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len(VARIABLE_NAME_PREFIX)) = VARIABLE_NAME_PREFIX Then
            Dim As LongInt Identity, StatementId, SourceId
            Dim As String Payload = Schema27Value(RowIndex, 4)
            WorkLeft -= Len(KeyText) + Len(Payload)
            If WorkLeft < 0 OrElse Len(KeyText) > 64 OrElse Len(Payload) > 256 OrElse _
               FblintTsvFieldCount(Payload) <> 4 OrElse _
               EnumInputInteger(Mid(KeyText, Len(VARIABLE_NAME_PREFIX) + 1), Identity) = 0 OrElse _
               Identity > Schema27RowCount OrElse _
               EnumInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 OrElse _
               EnumInputInteger(FblintTsvField(Payload, 1), SourceId) = 0 Then Return 0
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(SymbolRow, 1))
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            Dim As String KindText = FblintTsvField(Payload, 2), WrittenName = FblintTsvField(Payload, 3)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               TypeRow = 0 OrElse StatementRow = 0 OrElse SourceRow = 0 OrElse TypeSpellingIdentifier(WrittenName) = 0 OrElse _
               UCase(WrittenName) <> UCase(Schema27Value(SymbolRow, 2)) OrElse _
               Schema20Choice(KindText, "|declared|inferred|implicit|") = 0 OrElse _
               Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" Then Return 0
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(TypeRow, 8))
            If OwnerRow = 0 Then Return 0
            If Schema27Number(OwnerRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                Dim As LongInt OwnerType = Schema27Find("T", Schema27Value(OwnerRow, 1))
                If OwnerType = 0 Then Return 0
            End If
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
                .SourceId = SourceId: .LocationRow = LocationRow
                ' Schema27Number(0, ...) returns the invalid-number sentinel,
                ' not a neutral macro ID. Ordinary spellings must remain zero.
                If OriginRow > 0 Then .MacroId = Schema27Number(OriginRow, 3)
                .WrittenName = WrittenName
            End With
            NextInputs(InputCount) = FirstInputs(SymbolRow): FirstInputs(SymbolRow) = CLng(InputCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(VARIABLE_NAME_COUNT_PREFIX)) = VARIABLE_NAME_COUNT_PREFIX Then
            Dim As LongInt ModuleOrdinal, CountValue
            If EnumInputInteger(Mid(KeyText, Len(VARIABLE_NAME_COUNT_PREFIX) + 1), ModuleOrdinal) = 0 OrElse _
               ModuleOrdinal > UBound(Counts) OrElse ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Number(Schema27Subject("symbol", Schema27Value(RowIndex, 2)), 3) <> 8 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), CountValue) = 0 OrElse CountValue <> Counts(ModuleOrdinal) OrElse _
               Receipts(ModuleOrdinal) <> 0 OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) <> "available" Then Return 0
            Receipts(ModuleOrdinal) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To UBound(Counts)
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) = "available" AndAlso _
           Receipts(ModuleOrdinal) <> 1 Then Return 0
    Next ModuleOrdinal
    ' A quiet spelling is still required for every accepted source-owned global.
    ' Canonical names alone must not hide a deleted spelling occurrence.
    RowIndex = Schema27First("S")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If VariableNameGlobal(RowIndex) AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) = "available" AndAlso _
           FirstInputs(RowIndex) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Counts are necessary but cannot prove occurrence coverage on their own.
    ' Match declaration bindings as well, including repeated EXTERN/definitions.
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingOrdinal += 1
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Value(RowIndex, 2) = "declaration" AndAlso VariableNameGlobal(SymbolRow) AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) = "available" Then
            Dim As LongInt BindingLocation = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            Dim As Integer Found
            Dim As LongInt Slot = FirstInputs(SymbolRow)
            Do While Slot > 0
                NestedWorkLeft -= 1: If NestedWorkLeft < 0 Then Return 0
                If Inputs(Slot).LocationRow > 0 Then
                    Found = -1
                    For FieldIndex As Integer = 4 To 10
                        If Schema27Value(Inputs(Slot).LocationRow, FieldIndex) <> Schema27Value(BindingLocation, FieldIndex) Then Found = 0: Exit For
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
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 12) = "declaration-" AndAlso _
           VariableNameGlobal(SymbolRow) AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), VARIABLE_NAME_FEATURE), 3) = "available" Then
            Dim As Integer Found
            Dim As LongInt Slot = FirstInputs(SymbolRow)
            Do While Slot > 0
                NestedWorkLeft -= 1: If NestedWorkLeft < 0 Then Return 0
                If Inputs(Slot).MacroId = Schema27Number(RowIndex, 3) Then Found = -1: Exit Do
                Slot = NextInputs(Slot)
            Loop
            If Found = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateVariableDeclarationSpellings() As Integer
    Dim As VariableDeclarationSpelling Inputs()
    Dim As LongInt InputCount
    Return IndexVariableDeclarationSpellings(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_variable_name_inputs.bi
