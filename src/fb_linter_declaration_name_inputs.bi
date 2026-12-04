' Project: fb-linter original declaration names
' File: fb_linter_declaration_name_inputs.bi
' Purpose: Retain type, procedure and formal spelling without signature flattening.
' Responsibilities: Complete native occurrences, ownership and honest source origins.
' This file intentionally does NOT parse declarations or choose a naming style.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DECLARATION_NAME_INPUTS_BI
#Define FB_LINTER_DECLARATION_NAME_INPUTS_BI

Const DECLARATION_NAME_PREFIX As String = "procedure-declaration-spelling:"
Const DECLARATION_NAME_FEATURE As String = "procedure-declaration-spellings"
Const DECLARATION_NAME_WORK_LIMIT As LongInt = 8000000

Type DeclarationNameInput
    Spelling As VariableDeclarationSpelling
    SymbolId As LongInt
    PolicyNumber As Integer
End Type

Private Function DeclarationNameAppend(ByRef Spelling As VariableDeclarationSpelling, _
    ByVal SymbolId As LongInt, ByVal PolicyNumber As Integer, Inputs() As DeclarationNameInput, _
    ByRef InputCount As LongInt, ByRef FailureText As String) As Integer
    If InputCount >= SCHEMA27_ROW_LIMIT OrElse SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "declaration naming input bound exceeded": Return 0
    End If
    InputCount += 1
    If InputCount > UBound(Inputs) Then ReDim Preserve Inputs(0 To (UBound(Inputs) + 1) * 2)
    Inputs(InputCount).Spelling = Spelling
    Inputs(InputCount).SymbolId = SymbolId: Inputs(InputCount).PolicyNumber = PolicyNumber
    Return -1
End Function

Private Function DeclarationNameProcedures(Inputs() As DeclarationNameInput, ByRef InputCount As LongInt, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), DECLARATION_NAME_FEATURE), 3) <> "available" Then
            FailureText = "original procedure declaration spellings are unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As ProcedureAbiInput Headers()
    Dim As CallbackConventionInput Callbacks()
    Dim As LongInt HeaderCount, CallbackCount, SpellingCount, RowIndex = Schema27First("K")
    If IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount) = 0 Then
        FailureText = "original procedure header coverage is incomplete": Return 0
    End If
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Left(Schema27Value(RowIndex, 3), Len(DECLARATION_NAME_PREFIX)) = DECLARATION_NAME_PREFIX Then
            SpellingCount += 1
            If Schema27Value(RowIndex, 1) <> "symbol" Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If SpellingCount <> HeaderCount Then
        FailureText = "original procedure spelling coverage is incomplete": Return 0
    End If
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Headers(Slot)
            Dim As String RawId = Schema27Value(.PropertyRow, 2)
            Dim As String AbiKey = Schema27Value(.PropertyRow, 3)
            Dim As String NameKey = DECLARATION_NAME_PREFIX + Mid(AbiKey, Len("procedure-abi-input:") + 1)
            Dim As LongInt NameRow = Schema27Find("K", "symbol", RawId, NameKey)
            Dim As LongInt SymbolId = NamedFormalCanonicalId(ValLng(RawId), Aliases(), WorkLeft)
            If NameRow = 0 OrElse Schema27Rows(NameRow).ModuleOrdinal <> Schema27Rows(.PropertyRow).ModuleOrdinal OrElse _
               SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
                FailureText = "procedure spelling has no unique native occurrence": Return 0
            End If
            Dim As String KindText = ContractSymbols(SymbolId).ProcedureKind
            Dim As String WrittenName = Schema27Value(NameRow, 4)
            Dim As Integer IsNamed = (KindText = "sub" OrElse KindText = "function" OrElse Left(KindText, 9) = "property-")
            If IsNamed = 0 Then
                If Len(WrittenName) Then FailureText = "special procedure has a fabricated name": Return 0
                Continue For
            End If
            If Len(WrittenName) < 1 OrElse Len(WrittenName) > 128 OrElse PolicyNormalizeName(WrittenName, -1) = 0 OrElse _
               UCase(WrittenName) <> UCase(ContractSymbols(SymbolId).NameText) Then
                FailureText = "procedure spelling disagrees with native identity": Return 0
            End If
            Dim As VariableDeclarationSpelling Spelling
            Spelling.PropertyRow = NameRow: Spelling.SymbolRow = .SymbolRow
            Spelling.StatementRow = .StatementRow: Spelling.SourceId = .SourceId: Spelling.WrittenName = WrittenName
            Spelling.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(.SourceId)), AbiKey)
            Dim As LongInt OriginRow = Schema27Find("MR", "symbol", RawId, AbiKey)
            If OriginRow > 0 Then Spelling.MacroId = Schema27Number(OriginRow, 3)
            If Spelling.LocationRow = 0 AndAlso Spelling.MacroId < 1 Then
                FailureText = "procedure spelling has no source or expansion": Return 0
            End If
            If DeclarationNameAppend(Spelling, SymbolId, 15, Inputs(), InputCount, FailureText) = 0 Then Return 0
        End With
    Next Slot
    Return -1
End Function

Private Function DeclarationNameFormals(Inputs() As DeclarationNameInput, ByRef InputCount As LongInt, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-parameter-spans"), 3) <> "available" Then
            FailureText = "original formal declaration spellings are unavailable": Return 0
        End If
    Next ModuleOrdinal
    ' Raw S identities survive H merging. Every ordinary source signature
    ' parameter must retain its own role, even if its spelling is already quiet.
    ' INSTANCEPARAM is FBC's implicit THIS slot, not a written argument name.
    Dim As LongInt RowIndex = Schema27First("S")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Number(RowIndex, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso _
           (Schema27Number(RowIndex, 7) And FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM) = 0 Then
            Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 11), Aliases(), WorkLeft)
            If OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols) Then
                With ContractSymbols(OwnerId)
                    If .OriginText = "source" AndAlso .ProcedureKind <> "procedure-pointer" AndAlso _
                       Schema27Find("K", "symbol", Schema27Value(RowIndex, 1), "formal-role") = 0 Then
                        FailureText = "source formal has no original role receipt (symbol " + Schema27Value(RowIndex, 1) + ")": Return 0
                    End If
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Left(Schema27Value(RowIndex, 3), 10) = "parameter-" Then
            Dim As LongInt RoleRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "formal-role")
            Dim As LongInt ReceiptRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "formal-declaration")
            If RoleRow = 0 OrElse ReceiptRow = 0 OrElse Schema27Value(ReceiptRow, 4) <> Schema27Value(RowIndex, 1) OrElse _
               Schema27Value(RowIndex, 3) <> "parameter-" + Schema27Value(RoleRow, 4) OrElse _
               Schema27Value(RowIndex, 4) <> Schema27Value(Schema27Find("K", "symbol", _
                   Schema27Value(RowIndex, 2), "declaration-name"), 4) Then
                FailureText = "formal declaration coverage is incomplete": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "formal-role" Then
            Dim As OriginalNameFact Fact
            If OriginalNameFormal(RowIndex, Aliases(), Fact, WorkLeft, FailureText) = 0 Then Return 0
            Dim As String RawId = Schema27Value(RowIndex, 2)
            Dim As LongInt NameRow = Schema27Find("K", "symbol", RawId, "declaration-name")
            Dim As String WrittenName = Schema27Value(NameRow, 4)
            If Len(WrittenName) = 0 Then
                ' A missing receipt is not an unnamed prototype or ellipsis.
                If NameRow = 0 AndAlso Schema27Number(Schema27Find("K", "symbol", RawId, "formal-accepted-mode"), 4) <> 4 Then
                    FailureText = "unnamed formal has no name receipt": Return 0
                End If
                RowIndex = Schema27Rows(RowIndex).NextTag
                Continue Do
            End If
            If Len(WrittenName) > 128 OrElse PolicyNormalizeName(WrittenName, -1) = 0 Then
                FailureText = "original formal spelling is unsupported": Return 0
            End If
            Dim As LongInt ReceiptRow = Schema27Find("K", "symbol", RawId, "formal-declaration")
            Dim As LongInt DeclarationId = Schema27Number(ReceiptRow, 4), OriginRow
            Dim As VariableDeclarationSpelling Spelling
            Spelling.PropertyRow = NameRow: Spelling.WrittenName = WrittenName: Spelling.LocationRow = Fact.LocationRow
            If DeclarationId > 0 Then
                OriginRow = Schema27Find("MR", "declaration", LTrim(Str(DeclarationId)), "name")
                Dim As LongInt DeclarationRow = Schema27Find("DCL", LTrim(Str(DeclarationId)))
                If Schema27Value(DeclarationRow, 4) <> Schema27Value(NameRow, 4) Then
                    FailureText = "original formal declaration case disagrees": Return 0
                End If
            Else
                OriginRow = Schema27Find("MR", "symbol", RawId, "formal-name")
                If OriginRow = 0 Then FailureText = "generated formal has no expansion receipt": Return 0
            End If
            If OriginRow > 0 Then Spelling.MacroId = Schema27Number(OriginRow, 3)
            Dim As LongInt OwnerId = NamedFormalCanonicalId(Fact.OwnerId, Aliases(), WorkLeft)
            If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) OrElse WorkLeft < 0 Then
                FailureText = "formal procedure ownership is unavailable": Return 0
            End If
            If ContractSymbols(OwnerId).ProcedureKind <> "procedure-pointer" Then
                If DeclarationNameAppend(Spelling, OwnerId, 16, Inputs(), InputCount, FailureText) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function IndexDeclarationNamingInputs(Inputs() As DeclarationNameInput, ByRef InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Inputs(0 To 31): InputCount = 0
    Dim As LongInt Aliases()
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), CanonicalId = Schema27Number(RowIndex, 4)
            If OriginalId < 1 OrElse OriginalId > UBound(Aliases) OrElse CanonicalId < 1 OrElse CanonicalId > UBound(Aliases) Then Return 0
            Aliases(OriginalId) = CanonicalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RuleIsEnabled("FBL-NAME-014", "naming") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), TYPE_SPELLING_FEATURE), 3) <> "available" Then
                FailureText = "original type declaration spellings are unavailable": Return 0
            End If
        Next ModuleOrdinal
        Dim As TypeDeclarationSpelling Types()
        Dim As LongInt TypeCount
        If IndexTypeDeclarationSpellings(Types(), TypeCount) = 0 Then
            FailureText = "original type spelling coverage is incomplete": Return 0
        End If
        For Slot As LongInt = 1 To TypeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            With Types(Slot)
                If .KindText = "enum-member" Then Continue For
                Dim As VariableDeclarationSpelling Spelling
                Spelling.PropertyRow = .PropertyRow: Spelling.SymbolRow = .SymbolRow: Spelling.StatementRow = .StatementRow
                Spelling.SourceId = .SourceId: Spelling.LocationRow = .LocationRow: Spelling.WrittenName = .WrittenName
                If .MacroId > 0 Then Spelling.MacroId = .MacroId
                Dim As LongInt SymbolId = NamedFormalCanonicalId(Schema27Number(.SymbolRow, 1), Aliases(), WorkLeft)
                If DeclarationNameAppend(Spelling, SymbolId, 14, Inputs(), InputCount, FailureText) = 0 Then Return 0
            End With
        Next Slot
    End If
    If RuleIsEnabled("FBL-NAME-015", "naming") Then
        If DeclarationNameProcedures(Inputs(), InputCount, Aliases(), WorkLeft, FailureText) = 0 Then Return 0
    End If
    If RuleIsEnabled("FBL-NAME-016", "naming") Then
        If DeclarationNameFormals(Inputs(), InputCount, Aliases(), WorkLeft, FailureText) = 0 Then Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_declaration_name_inputs.bi
