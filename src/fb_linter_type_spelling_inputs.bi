' Project: fb-linter compiler declaration contracts
' File: fb_linter_type_spelling_inputs.bi
' Purpose: Retain the parser's original type and enum declaration spelling.
' Responsibilities: Native classes, statement/source ownership and complete coverage.
' This file intentionally does NOT parse declarations or expand macro text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TYPE_SPELLING_INPUTS_BI
#Define FB_LINTER_TYPE_SPELLING_INPUTS_BI

Const TYPE_SPELLING_PREFIX As String = "type-declaration-spelling:"
Const TYPE_SPELLING_FEATURE As String = "type-declaration-spellings"
Const TYPE_SPELLING_EXPANSION_WORK_LIMIT As LongInt = 8000000

Type TypeDeclarationSpelling
    PropertyRow As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
    SourceId As LongInt
    LocationRow As LongInt
    MacroId As LongInt
    KindText As String
    WrittenName As String
End Type

Function TypeSpellingClass(ByVal SymbolRow As LongInt) As Integer
    Select Case Schema27Number(SymbolRow, 3)
    Case 9, 10, 13: Return -1 ' FBC enum, UDT and typedef classes.
    Case 2
        Return (Schema27Number(SymbolRow, 4) = 10 AndAlso _
            Schema27Number(Schema27Find("S", Schema27Value(SymbolRow, 5)), 3) = 9 AndAlso _
            Schema27Find("K", "symbol", Schema27Value(SymbolRow, 1), "enum-element-input") > 0)
    End Select
    Return 0
End Function

Private Function TypeSpellingIdentifier(ByRef Text As String) As Integer
    If Len(Text) < 1 OrElse Len(Text) > 128 Then Return 0 ' FBC FB_MAXNAMELEN.
    For Position As Integer = 1 To Len(Text)
        Dim As Integer Code = Asc(Text, Position)
        If (Code >= Asc("A") AndAlso Code <= Asc("Z")) OrElse _
           (Code >= Asc("a") AndAlso Code <= Asc("z")) OrElse Code = Asc("_") Then Continue For
        ' Compatibility dialects can retain periods within an identifier.
        If Position > 1 AndAlso (Code = Asc(".") OrElse (Code >= Asc("0") AndAlso Code <= Asc("9"))) Then Continue For
        Return 0
    Next Position
    Return -1
End Function

' Slots use validated row identities, never producer-sized allocation requests.
' B declarations and native generated-declaration origins close the domain. A
' missing receipt is not a quiet name, even if the spelling would pass policy.
Function IndexTypeDeclarationSpellings(Inputs() As TypeDeclarationSpelling, _
    ByRef InputCount As LongInt) As Integer
    ' K rows are scanned twice; B and MR once each. Scale those row passes
    ' with accepted counts and keep spelling joins under a separate reserve.
    Dim As LongInt WorkLeft = Schema27Count("K") * 2 + _
        Schema27Count("B") + Schema27Count("MR") + TYPE_SPELLING_EXPANSION_WORK_LIMIT, _
        ReceiptCount, CountRow = Schema27First("K")
    Do While CountRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Left(Schema27Value(CountRow, 3), Len(TYPE_SPELLING_PREFIX)) = TYPE_SPELLING_PREFIX Then ReceiptCount += 1
        CountRow = Schema27Rows(CountRow).NextTag
    Loop
    ReDim Inputs(0 To ReceiptCount)
    Dim As Long FirstInputs(), NextInputs()
    ReDim FirstInputs(0 To Schema27RowCount): ReDim NextInputs(0 To ReceiptCount)
    Dim As LongInt RowIndex = Schema27First("K")
    InputCount = 0
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(TYPE_SPELLING_PREFIX)) = TYPE_SPELLING_PREFIX Then
            Dim As LongInt Identity, StatementId, SourceId
            Dim As String Payload = Schema27Value(RowIndex, 4)
            WorkLeft -= Len(KeyText) + Len(Payload)
            If WorkLeft < 0 OrElse Len(KeyText) > 64 OrElse Len(Payload) > 256 OrElse _
               FblintTsvFieldCount(Payload) <> 4 OrElse _
               EnumInputInteger(Mid(KeyText, Len(TYPE_SPELLING_PREFIX) + 1), Identity) = 0 OrElse _
               EnumInputInteger(FblintTsvField(Payload, 0), StatementId) = 0 OrElse _
               EnumInputInteger(FblintTsvField(Payload, 1), SourceId) = 0 Then Return 0
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String KindText = FblintTsvField(Payload, 2), WrittenName = FblintTsvField(Payload, 3)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse TypeSpellingClass(SymbolRow) = 0 OrElse _
               StatementRow = 0 OrElse SourceRow = 0 OrElse TypeSpellingIdentifier(WrittenName) = 0 OrElse _
               UCase(WrittenName) <> UCase(Schema27Value(SymbolRow, 2)) OrElse _
               Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), TYPE_SPELLING_FEATURE), 3) <> "available" Then Return 0
            Select Case KindText
            Case "type", "union": If Schema27Number(SymbolRow, 3) <> 10 Then Return 0
            Case "alias": If Schema27Number(SymbolRow, 3) <> 13 Then Return 0
            Case "enum": If Schema27Number(SymbolRow, 3) <> 9 Then Return 0
            Case "enum-member": If Schema27Number(SymbolRow, 3) <> 2 Then Return 0
            Case Else: Return 0
            End Select
            Dim As LongInt EndingRow = Schema27Find("STE", LTrim(Str(StatementId)))
            If Schema27Value(EndingRow, 3) <> "parsed" Then Return 0
            If KindText = "enum-member" Then
                Dim As LongInt MemberRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "enum-element-input")
                If Schema27Value(EndingRow, 2) <> "enumerator" OrElse MemberRow = 0 OrElse _
                   FblintTsvField(Schema27Value(MemberRow, 4), 2) <> LTrim(Str(StatementId)) Then Return 0
            ElseIf Schema20Choice(Schema27Value(EndingRow, 2), "|declaration|aggregate-member|") = 0 Then
                Return 0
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
            InputCount += 1
            With Inputs(InputCount)
                .PropertyRow = RowIndex: .SymbolRow = SymbolRow: .StatementRow = StatementRow
                .SourceId = SourceId: .LocationRow = LocationRow: .MacroId = Schema27Number(OriginRow, 3)
                .KindText = KindText: .WrittenName = WrittenName
            End With
            NextInputs(InputCount) = FirstInputs(SymbolRow): FirstInputs(SymbolRow) = CLng(InputCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingOrdinal += 1
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Value(RowIndex, 2) = "declaration" AndAlso TypeSpellingClass(SymbolRow) AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), TYPE_SPELLING_FEATURE), 3) = "available" Then
            If FirstInputs(SymbolRow) = 0 Then Return 0
            ' Every physical occurrence must have its own retained name. This
            ' includes identical typedef redeclarations, not just one symbol.
            Dim As LongInt BindingLocation = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            Dim As Integer Found
            Dim As LongInt Slot = FirstInputs(SymbolRow)
            Do While Slot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                With Inputs(Slot)
                    If .LocationRow > 0 Then
                        Found = -1
                        For FieldIndex As Integer = 4 To 10
                            If Schema27Value(.LocationRow, FieldIndex) <> Schema27Value(BindingLocation, FieldIndex) Then Found = 0: Exit For
                        Next FieldIndex
                        If Found Then Exit Do
                    End If
                End With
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
           TypeSpellingClass(SymbolRow) AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), TYPE_SPELLING_FEATURE), 3) = "available" Then
            Dim As Integer Found
            Dim As LongInt Slot = FirstInputs(SymbolRow)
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

Function Schema27ValidateTypeDeclarationSpellings() As Integer
    Dim As TypeDeclarationSpelling Inputs()
    Dim As LongInt InputCount
    Return IndexTypeDeclarationSpellings(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_type_spelling_inputs.bi
