' Project: fb-linter native identifier inputs
' File: fb_linter_identifier_hint_inputs.bi
' Purpose: Validate the complete original identifier and binding observation domain.
' Responsibilities: Module closure, token identity, source owners and macro origins.
' This file intentionally does NOT select a naming or documentation policy.
#Ifndef FB_LINTER_IDENTIFIER_HINT_INPUTS_BI
#Define FB_LINTER_IDENTIFIER_HINT_INPUTS_BI

Type IdentifierHintInput
    PropertyRow As LongInt
    SymbolId As LongInt
    SourceId As LongInt
    StatementRow As LongInt
    LocationRow As LongInt
    MacroId As LongInt
    TokenId As LongInt
    SuffixCode As LongInt
    Spelling As String
    RoleText As String
End Type

Private Function IndexIdentifierHints(Inputs() As IdentifierHintInput, ByRef InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    InputCount = 0
    If Schema27RowCount > WorkLeft Then FailureText = "identifier hint index budget exceeded": Return 0
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "identifier-type-hints"), 3) <> "available" Then
            FailureText = "original identifier hints are unavailable": Return 0
        End If
    Next ModuleOrdinal
    ' Selected bindings encode their one-based ordinal as a negative Seen value.
    ' This preserves closure and statement ownership without another row-sized map.
    ReDim Inputs(0 To 127)
    Dim As Long Slots(), Seen(), TokenSeen(), ModuleCounts(), DeclaredCounts(), ModuleClosures()
    Dim As UByte MacroDeclarationsSeen()
    ReDim Slots(0 To Schema27RowCount): ReDim Seen(0 To Schema27RowCount)
    ReDim TokenSeen(0 To Schema27RowCount)
    ReDim MacroDeclarationsSeen(0 To Schema27RowCount)
    ReDim ModuleCounts(0 To Schema27Count("M"))
    ReDim DeclaredCounts(0 To Schema27Count("M")): ReDim ModuleClosures(0 To Schema27Count("M"))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint index budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("identifier-type-hint:")) = "identifier-type-hint:" Then
            Dim As LongInt Identity
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               TypeHintNumber(Mid(KeyText, Len("identifier-type-hint:") + 1), Identity) = 0 Then
                FailureText = "type-hint input identity is invalid": Exit Do
            End If
            If Slots(Identity) <> 0 Then FailureText = "type-hint input identity is repeated": Exit Do
            Slots(Identity) = CLng(RowIndex)
            ModuleCounts(Schema27Rows(RowIndex).ModuleOrdinal) += 1
            ' The generic MR is independent closure for a wholly expanded
            ' declaration. Index it once; rescanning K for each MR makes a
            ' small macro-heavy source consume a quadratic work budget.
            If FblintTsvField(Schema27Value(RowIndex, 4), 0) = "declaration" Then
                Dim As String SymbolText = Schema27Value(RowIndex, 2)
                Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "symbol", SymbolText, KeyText), 3)
                If MacroId > 0 Then
                    Dim As LongInt GenericRow = Schema27Find("MR", "symbol", SymbolText, "declaration-" + LTrim(Str(MacroId)))
                    If GenericRow > 0 Then MacroDeclarationsSeen(GenericRow) = 1
                End If
            End If
        ElseIf Left(KeyText, Len("identifier-hint-count:")) = "identifier-hint-count:" Then
            Dim As LongInt ModuleId, CountValue
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               TypeHintNumber(Mid(KeyText, Len("identifier-hint-count:") + 1), ModuleId) = 0 OrElse _
               ModuleId > UBound(ModuleCounts) OrElse ModuleId <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               TypeHintNumber(Schema27Value(RowIndex, 4), CountValue, 0) = 0 OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Len(Schema27Value(OwnerRow, 2)) Then
                FailureText = "type-hint module closure is invalid": Exit Do
            End If
            ModuleClosures(ModuleId) += 1: DeclaredCounts(ModuleId) = CLng(CountValue)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ModuleClosures(ModuleOrdinal) <> 1 OrElse DeclaredCounts(ModuleOrdinal) <> ModuleCounts(ModuleOrdinal) Then
            FailureText = "type-hint module closure is incomplete": Exit For
        End If
    Next ModuleOrdinal
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        BindingOrdinal += 1: WorkLeft -= 1
        Dim As String SymbolText = Schema27Value(RowIndex, 1)
        Dim As LongInt LinkRow = Schema27Find("K", "symbol", SymbolText, "identifier-hint-binding:" + LTrim(Str(BindingOrdinal)))
        Dim As LongInt Identity
        If WorkLeft < 0 OrElse LinkRow = 0 OrElse TypeHintNumber(Schema27Value(LinkRow, 4), Identity) = 0 Then
            FailureText = "type-hint binding closure is incomplete": Exit Do
        End If
        Dim As LongInt InputRow = Slots(Identity)
        If InputRow = 0 OrElse Schema27Value(InputRow, 2) <> SymbolText OrElse Seen(Identity) <> 0 OrElse _
           Schema27Rows(InputRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
           FblintTsvField(Schema27Value(InputRow, 4), 0) <> Schema27Value(RowIndex, 2) OrElse _
           FblintTsvField(Schema27Value(InputRow, 4), 3) <> _
               Schema27Value(Schema27Find("ORIG", "binding", LTrim(Str(BindingOrdinal))), 3) Then
            FailureText = "type-hint binding ownership is inconsistent": Exit Do
        End If
        Seen(Identity) = -BindingOrdinal - 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint result closure budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("identifier-hint-result:")) = "identifier-hint-result:" Then
            Dim As LongInt Identity, StatementId
            If TypeHintNumber(Mid(KeyText, Len("identifier-hint-result:") + 1), Identity) = 0 OrElse _
               TypeHintNumber(Schema27Value(RowIndex, 4), StatementId) = 0 Then
                FailureText = "type-hint result identity is invalid": Exit Do
            End If
            Dim As LongInt InputRow = Slots(Identity), StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As String SymbolText = Schema27Value(RowIndex, 2)
            If InputRow = 0 OrElse Seen(Identity) <> 0 OrElse StatementRow = 0 OrElse _
               Schema27Value(InputRow, 2) <> SymbolText OrElse Schema27Value(StatementRow, 4) <> SymbolText OrElse _
               Schema27Number(Schema27Find("S", SymbolText), 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               FblintTsvField(Schema27Value(InputRow, 4), 0) <> "reference" OrElse _
               FblintTsvField(Schema27Value(InputRow, 4), 3) <> Schema27Value(StatementRow, 5) OrElse _
               Schema27Rows(InputRow).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then
                FailureText = "type-hint result ownership is inconsistent": Exit Do
            End If
            Seen(Identity) = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint macro closure budget exceeded": Exit Do
        Dim As String RoleText = Schema27Value(RowIndex, 4)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(RoleText, 10) = "reference-" Then
            Dim As LongInt LinkRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), _
                "identifier-hint-reference:" + Mid(RoleText, 11))
            Dim As LongInt Identity
            If LinkRow = 0 OrElse TypeHintNumber(Schema27Value(LinkRow, 4), Identity) = 0 Then
                FailureText = "type-hint macro reference closure is incomplete": Exit Do
            End If
            Dim As LongInt InputRow = Slots(Identity)
            If InputRow = 0 OrElse Seen(Identity) <> 0 OrElse Schema27Value(InputRow, 2) <> Schema27Value(RowIndex, 2) OrElse _
               Schema27Value(Schema27Find("MR", "symbol", Schema27Value(InputRow, 2), Schema27Value(InputRow, 3)), 3) <> _
                   Schema27Value(RowIndex, 3) OrElse FblintTsvField(Schema27Value(InputRow, 4), 0) <> "reference" Then
                FailureText = "type-hint macro reference ownership is inconsistent": Exit Do
            End If
            Seen(Identity) = -1
        ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso RoleText = "declaration-" + Schema27Value(RowIndex, 3) Then
            If MacroDeclarationsSeen(RowIndex) = 0 Then FailureText = "type-hint macro declaration closure is incomplete": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint input budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("identifier-type-hint:")) = "identifier-type-hint:" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As String Parts(0 To 5)
            If FblintTsvFieldCount(Payload) <> 6 Then FailureText = "type-hint payload is incomplete": Exit Do
            For Part As Integer = 0 To 5
                Parts(Part) = FblintTsvField(Payload, Part)
            Next Part
            If Len(FailureText) Then Exit Do
            Dim As LongInt SourceId, ModuleId, SuffixCode, SymbolId, Identity, TokenId
            If TypeHintNumber(Parts(3), SourceId) = 0 OrElse _
               TypeHintNumber(Parts(4), ModuleId) = 0 OrElse TypeHintNumber(Schema27Value(RowIndex, 2), SymbolId) = 0 OrElse _
               TypeHintNumber(Mid(KeyText, Len("identifier-type-hint:") + 1), Identity) = 0 OrElse _
               TypeHintNumber(Parts(5), TokenId) = 0 OrElse TokenId > Identity OrElse _
               FblintParseSemanticSignedInteger(Parts(1), SuffixCode) = 0 OrElse Parts(1) <> LTrim(Str(SuffixCode)) OrElse _
               Schema20Choice(Parts(0), "|declaration|reference|") = 0 Then
                FailureText = "type-hint payload is invalid": Exit Do
            End If
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            If SourceRow = 0 OrElse ModuleId <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleId OrElse Schema27Find("S", LTrim(Str(SymbolId))) = 0 Then
                FailureText = "type-hint source ownership is inconsistent": Exit Do
            End If
            If SuffixCode <> -1 AndAlso SuffixCode <> 0 AndAlso SuffixCode <> 33 AndAlso SuffixCode <> 35 AndAlso _
               SuffixCode <> 36 AndAlso SuffixCode <> 37 AndAlso SuffixCode <> 38 Then
                FailureText = "type-hint suffix is outside the native domain": Exit Do
            End If
            Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "symbol", LTrim(Str(SymbolId)), KeyText), 3)
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(SourceId)), KeyText)
            If LocationRow = 0 AndAlso MacroId = 0 Then FailureText = "type-hint location receipt is missing": Exit Do
            Dim As LongInt TokenRow = Slots(TokenId)
            If TokenRow = 0 OrElse Schema27Rows(TokenRow).ModuleOrdinal <> ModuleId OrElse _
               Schema27Value(TokenRow, 2) <> LTrim(Str(SymbolId)) Then
                FailureText = "type-hint token ownership is inconsistent": Exit Do
            End If
            Dim As String TokenPayload = Schema27Value(TokenRow, 4)
            If FblintTsvFieldCount(TokenPayload) <> 6 OrElse FblintTsvField(TokenPayload, 1) <> Parts(1) OrElse _
               FblintTsvField(TokenPayload, 2) <> Parts(2) OrElse FblintTsvField(TokenPayload, 3) <> Parts(3) OrElse _
               FblintTsvField(TokenPayload, 5) <> Parts(5) Then
                FailureText = "type-hint token receipts disagree": Exit Do
            End If
            If Seen(Identity) = 0 Then
                If Parts(0) <> "declaration" OrElse MacroId = 0 OrElse _
                   Schema27Find("MR", "symbol", LTrim(Str(SymbolId)), "declaration-" + LTrim(Str(MacroId))) = 0 Then
                    FailureText = "type-hint input has no selected binding": Exit Do
                End If
            End If
            If TypeHintEligible(SymbolId) Then
                ' A merged prototype parameter may have an empty S name and a
                ' definition's T name. Its original declaration receipt wins.
                Dim As LongInt NameRow = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "declaration-name")
                Dim As String CanonicalName = Schema27Value(NameRow, 4)
                If NameRow = 0 Then CanonicalName = Schema27Value(Schema27Find("S", LTrim(Str(SymbolId))), 2)
                CanonicalName = UCase(CanonicalName)
                If SuffixCode < 0 OrElse UCase(Parts(2)) <> CanonicalName Then
                    FailureText = "type-hint original spelling is unavailable or inconsistent": Exit Do
                End If
            End If
            If TokenSeen(TokenId) = 0 Then
                InputCount += 1
                If InputCount > UBound(Inputs) Then ReDim Preserve Inputs(0 To (UBound(Inputs) + 1) * 2)
                With Inputs(InputCount)
                    .PropertyRow = RowIndex: .SymbolId = SymbolId: .SourceId = SourceId
                    If Seen(Identity) < -1 Then
                        Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(-Seen(Identity) - 1)))
                        .StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
                    End If
                    .LocationRow = LocationRow: .MacroId = MacroId
                    .TokenId = TokenId: .SuffixCode = SuffixCode
                    .Spelling = Parts(2): .RoleText = Parts(0)
                End With
                TokenSeen(TokenId) = -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return WorkLeft >= 0 AndAlso Len(FailureText) = 0
End Function

#EndIf
' end of fb_linter_identifier_hint_inputs.bi
