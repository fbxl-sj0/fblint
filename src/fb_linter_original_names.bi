' Project: fb-linter declaration naming policies
' File: fb_linter_original_names.bi
' Purpose: Review original names without substituting merged signature names.
' Responsibilities: Native signature grouping, verified sites and atomic findings.
' This file intentionally does NOT parse declarations, infer APIs or rename symbols.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ORIGINAL_NAMES_BI
#Define FB_LINTER_ORIGINAL_NAMES_BI

Const ORIGINAL_NAME_WORK_LIMIT As LongInt = 8000000

Type OriginalNameFact
    SymbolId As LongInt
    OwnerId As LongInt
    NextFormal As LongInt
    RoleSlot As Integer
    NameText As String
    LocationRow As LongInt
    MacroId As LongInt
    UnlocatedRoot As String
End Type

Type OriginalNameFinding
    Site As FormalSpanFinding
    RuleId As String
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Original formals and canonical eligibility are different identities
' -------------------------------------------------------------------------

Function OriginalNameFormal(ByVal RoleRow As LongInt, Aliases() As LongInt, _
    ByRef Fact As OriginalNameFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String RawId = Schema27Value(RoleRow, 2)
    Dim As LongInt SymbolRow = Schema27Find("S", RawId)
    Dim As LongInt RawOwner = Schema27Number(SymbolRow, 11)
    Dim As LongInt OwnerRow = Schema27Find("S", LTrim(Str(RawOwner)))
    If RawOwner < 1 OrElse RawOwner > UBound(Aliases) OrElse _
       Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
       Schema27Number(OwnerRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
        FailureText = "original formal ownership is unavailable": Return 0
    End If
    Fact.SymbolId = NamedFormalCanonicalId(Schema27Number(SymbolRow, 1), Aliases(), WorkLeft)
    If Fact.SymbolId < 1 OrElse Fact.SymbolId > UBound(ContractSymbols) Then
        FailureText = "original formal canonical identity is unavailable": Return 0
    End If
    Fact.OwnerId = RawOwner
    Dim As String RoleText = Schema27Value(RoleRow, 4)
    Dim As LongInt AcceptedRow = Schema27Find("K", "symbol", RawId, "formal-accepted-mode")
    Dim As LongInt WrittenRow = Schema27Find("K", "symbol", RawId, "formal-written-mode")
    Dim As LongInt AcceptedMode = Schema27Number(AcceptedRow, 4), WrittenMode = Schema27Number(WrittenRow, 4)
    If Schema20Choice(RoleText, "|prototype|definition|") = 0 OrElse AcceptedRow = 0 OrElse WrittenRow = 0 OrElse _
       AcceptedMode < 1 OrElse AcceptedMode > 4 OrElse WrittenMode < 0 OrElse WrittenMode > 2 OrElse _
       (WrittenMode > 0 AndAlso WrittenMode <> AcceptedMode) Then
        FailureText = "original formal role or passing mode is inconsistent": Return 0
    End If
    Fact.RoleSlot = IIf(RoleText = "definition", 1, 0)
    Dim As LongInt NameRow = Schema27Find("K", "symbol", RawId, "declaration-name")
    ' The variadic marker has a formal slot but no identifier. Its explicit
    ' compiler mode and written type prove that; a missing name alone does not.
    If AcceptedMode = 4 Then
        If WrittenMode <> 0 OrElse Len(Schema27Value(SymbolRow, 2)) > 0 OrElse _
           Len(Schema27Value(NameRow, 4)) > 0 OrElse _
           Schema27Value(Schema27Find("K", "symbol", RawId, "formal-written-type"), 4) <> "vararg" Then
            FailureText = "variadic formal name receipts are inconsistent": Return 0
        End If
        Fact.NameText = "": Return -1
    End If
    If NameRow = 0 Then
        FailureText = "original formal name receipt is unavailable": Return 0
    End If
    Fact.NameText = UCase(Schema27Value(NameRow, 4))
    Dim As String RawName = UCase(Schema27Value(SymbolRow, 2))
    If Len(RawName) > 0 Then
        If PolicyNormalizeName(RawName, -1) = 0 OrElse RawName <> Fact.NameText Then
            FailureText = "original symbol name disagrees with its formal receipt": Return 0
        End If
    End If
    If Len(Fact.NameText) = 0 Then Return -1
    If PolicyNormalizeName(Fact.NameText, -1) = 0 Then
        FailureText = "original formal spelling is unsupported": Return 0
    End If
    Dim As LongInt DeclarationReceipt = Schema27Find("K", "symbol", RawId, "formal-declaration")
    If DeclarationReceipt = 0 Then
        FailureText = "original formal declaration receipt is missing": Return 0
    End If
    Dim As LongInt DeclarationId = Schema27Number(DeclarationReceipt, 4)
    If DeclarationId > 0 Then
        Dim As LongInt DeclarationRow = Schema27Find("DCL", LTrim(Str(DeclarationId)))
        If Schema27Value(DeclarationRow, 2) <> RawId OrElse _
           Schema27Value(DeclarationRow, 3) <> "parameter-" + Schema27Value(RoleRow, 4) OrElse _
           UCase(Schema27Value(DeclarationRow, 4)) <> Fact.NameText Then
            FailureText = "original formal declaration disagrees with its name": Return 0
        End If
        Fact.LocationRow = Schema27Find("LOC", "declaration", LTrim(Str(DeclarationId)), "range")
        Fact.MacroId = Schema27Number(Schema27Find("MR", "declaration", LTrim(Str(DeclarationId)), "name"), 3)
    Else
        If Schema27Value(Schema27Find("K", "symbol", RawId, "formal-span-kind"), 4) <> "generated" Then
            FailureText = "named formal has no original declaration or expansion": Return 0
        End If
        Fact.MacroId = Schema27Number(Schema27Find("MR", "symbol", RawId, "formal-name"), 3)
        If Fact.MacroId = 0 Then
            FailureText = "generated formal name has no expansion identity": Return 0
        End If
    End If
    Return -1
End Function

Function OriginalNameAmbiguousRule(ByVal SymbolId As LongInt) As String
    Select Case ContractSymbols(SymbolId).ClassId
    Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR, FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM
        Return "FBL-NAME-001"
    Case FBLINT_SEMANTIC_SYMBOL_CLASS_CONST
        Dim As LongInt SubTypeId = ContractSymbols(SymbolId).SubTypeId
        If SubTypeId > 0 AndAlso ContractSymbols(SubTypeId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM Then Return ""
        Return "FBL-NAME-001"
    Case FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS
        Return "FBL-NAME-002"
    Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
        If ContractSymbols(SymbolId).ProcedureKind = "sub" OrElse _
           ContractSymbols(SymbolId).ProcedureKind = "function" Then Return "FBL-NAME-003"
    End Select
    Return ""
End Function

Function OriginalNameQueue(ByRef Fact As OriginalNameFact, ByRef RuleId As String, _
    ByRef MessageText As String, Pending() As OriginalNameFinding, ByRef PendingCount As Integer, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If PendingCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
        FailureText = "original name finding count exceeded": Return 0
    End If
    Dim As FormalSpanFinding Site(0 To 0)
    Dim As LongInt LocationRow = Fact.LocationRow
    Site(0).NameText = Fact.NameText
    If Fact.MacroId > 0 Then
        If DeniedApiMacroSite(Fact.MacroId, LocationRow, Site(0).NameText, WorkLeft, FailureText) = 0 Then Return 0
    End If
    If LocationRow = 0 AndAlso Len(Fact.UnlocatedRoot) > 0 Then
        Site(0).Path = Fact.UnlocatedRoot: Site(0).LineNumber = 0: Site(0).ColumnNumber = 1
    ElseIf LocationRow = 0 OrElse DeniedNameAtLocation(LocationRow, 0, Site(), SourceBytes(), _
       VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
        Return 0
    End If
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
    With Pending(PendingCount)
        .Site = Site(0): .RuleId = RuleId: .MessageText = MessageText
        If Fact.MacroId > 0 Then .MessageText += " Anchored to the introducing macro invocation."
        If Len(Fact.UnlocatedRoot) > 0 AndAlso LocationRow = 0 Then _
            .MessageText += " The compiler supplied no physical declaration or use range."
    End With
    PendingCount += 1
    Return -1
End Function

Sub OriginalNameCheck(ByRef Fact As OriginalNameFact, Pending() As OriginalNameFinding, _
    ByRef PendingCount As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String)
    Dim As String RuleId, MessageText
    If Fact.NameText = "I" OrElse Fact.NameText = "L" OrElse Fact.NameText = "O" Then
        RuleId = OriginalNameAmbiguousRule(Fact.SymbolId)
        If Len(RuleId) AndAlso RuleIsEnabled(RuleId, "naming") Then
            MessageText = "Identifier '" + Fact.NameText + "' is visually ambiguous with a digit; prefer a descriptive name."
            If OriginalNameQueue(Fact, RuleId, MessageText, Pending(), PendingCount, SourceBytes(), _
               VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Sub
        End If
    End If
    If SelectedRuleCount = 0 OrElse Options.MinIdentChars = 0 OrElse _
       RuleIsEnabled("FBL-NAME-006", "naming") = 0 Then Exit Sub
    If Len(Fact.NameText) > Options.MinIdentChars OrElse Left(Fact.NameText, 1) = "_" OrElse _
       PolicyAllowedName(Fact.NameText, WorkLeft) OrElse _
       PolicyInheritedShortName(Fact.SymbolId, Fact.NameText, WorkLeft) Then Exit Sub
    RuleId = "FBL-NAME-006"
    MessageText = "identifier '" + Fact.NameText + "' has " + LTrim(Str(Len(Fact.NameText))) + _
        " characters; configured policy requires more than " + LTrim(Str(Options.MinIdentChars)) + "."
    OriginalNameQueue Fact, RuleId, MessageText, Pending(), PendingCount, SourceBytes(), _
        VerifiedFiles(), FileCount, WorkLeft, FailureText
End Sub

' -------------------------------------------------------------------------
' One bounded, source-verified batch owns all findings for an accepted root
' -------------------------------------------------------------------------

Sub RunOriginalNameChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If RuleIsEnabled("FBL-NAME-001", "naming") = 0 AndAlso RuleIsEnabled("FBL-NAME-002", "naming") = 0 AndAlso _
       RuleIsEnabled("FBL-NAME-003", "naming") = 0 AndAlso RuleIsEnabled("FBL-NAME-005", "naming") = 0 AndAlso _
       (SelectedRuleCount = 0 OrElse Options.MinIdentChars = 0 OrElse RuleIsEnabled("FBL-NAME-006", "naming") = 0) Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: original naming policies require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = ORIGINAL_NAME_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount, FormalCount
    Dim As Integer UsesFormals = (RuleIsEnabled("FBL-NAME-001", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-005", "naming") OrElse (SelectedRuleCount > 0 AndAlso _
        Options.MinIdentChars > 0 AndAlso RuleIsEnabled("FBL-NAME-006", "naming")))
    If UsesFormals Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-parameter-spans"), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: original formal name inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next ModuleOrdinal
    End If
    Dim As OriginalNameFinding Pending(Any)
    Dim As OriginalNameFact Formals(Any)
    ReDim Pending(0 To 31): ReDim Formals(0 To 31)
    Dim As LongInt Aliases(Any), GroupHeads(Any, Any)
    Dim As Integer SeenSymbols(Any)
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim GroupHeads(0 To UBound(ContractSymbols), 0 To 1)
    ReDim SeenSymbols(0 To UBound(ContractSymbols))
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If SelectedRuleCount > 0 AndAlso Options.MinIdentChars > 0 AndAlso RuleIsEnabled("FBL-NAME-006", "naming") Then
        If PreparePredefinedNames(RootPath, WorkLeft) = 0 Then
            RecordAnalysisFailure "fb-linter: naming predefined identities are unavailable for " + RootPath: Exit Sub
        End If
    End If
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "original naming alias budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "original formal work budget exceeded": Exit Do
        If UsesFormals AndAlso Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Value(RowIndex, 3) = "formal-span-kind" AndAlso _
           Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "formal-role") = 0 Then
            FailureText = "original formal role receipt is missing": Exit Do
        End If
        If UsesFormals AndAlso Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "formal-role" Then
            Dim As OriginalNameFact Fact
            If OriginalNameFormal(RowIndex, Aliases(), Fact, WorkLeft, FailureText) = 0 Then Exit Do
            Dim As LongInt OwnerId = ContractSymbols(Fact.SymbolId).OwnerId
            If Len(Fact.NameText) > 0 AndAlso PolicyNamedSymbol(Fact.SymbolId) AndAlso _
               DeniedNameForeignOwner(Fact.SymbolId, WorkLeft) = 0 AndAlso _
               ContractSymbols(OwnerId).ProcedureKind <> "procedure-pointer" Then
                If FormalCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
                    FailureText = "original formal count exceeded": Exit Do
                End If
                If FormalCount > UBound(Formals) Then ReDim Preserve Formals(0 To (UBound(Formals) + 1) * 2)
                Fact.NextFormal = GroupHeads(Fact.OwnerId, Fact.RoleSlot)
                Formals(FormalCount) = Fact
                GroupHeads(Fact.OwnerId, Fact.RoleSlot) = FormalCount + 1
                FormalCount += 1
                OriginalNameCheck Fact, Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RuleIsEnabled("FBL-NAME-005", "naming") Then
        For Candidate As Integer = 0 To FormalCount - 1
            If Len(FailureText) Then Exit For
            With Formals(Candidate)
                If Len(.NameText) < 2 OrElse Left(.NameText, 1) <> "_" OrElse Mid(.NameText, 2, 1) = "_" Then Continue For
                Dim As String PeerName = Mid(.NameText, 2)
                Dim As LongInt Peer = GroupHeads(.OwnerId, .RoleSlot)
                Do While Peer > 0
                    WorkLeft -= 1
                    If WorkLeft < 0 Then FailureText = "original underscore pair budget exceeded": Exit Do
                    If Peer - 1 <> Candidate AndAlso Formals(Peer - 1).NameText = PeerName Then
                        Dim As String RuleId = "FBL-NAME-005"
                        Dim As String MessageText = "Parameter '" + .NameText + _
                            "' differs from another parameter only by a leading underscore in the same original signature."
                        OriginalNameQueue Formals(Candidate), RuleId, MessageText, Pending(), PendingCount, _
                            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
                        Exit Do
                    End If
                    Peer = Formals(Peer - 1).NextFormal
                Loop
            End With
        Next Candidate
    End If
    ' B supplies physical declaration occurrences for non-formals. Original
    ' formals above remain independent even when H merges them into one G slot.
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "original declaration budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As OriginalNameFact Fact
            Fact.SymbolId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
            If Fact.SymbolId > 0 AndAlso PolicyNamedSymbol(Fact.SymbolId) AndAlso _
               ContractSymbols(Fact.SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso _
               DeniedNameForeignOwner(Fact.SymbolId, WorkLeft) = 0 Then
                Fact.NameText = ContractSymbols(Fact.SymbolId).NameText
                If PolicyNormalizeName(Fact.NameText, -1) Then
                    SeenSymbols(Fact.SymbolId) = -1
                    Fact.LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    Fact.MacroId = Schema27Number(Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name"), 3)
                    OriginalNameCheck Fact, Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Generated non-formals have no physical B declaration. Their own native
    ' symbol MR identifies the introducing expansion, never a guessed line.
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "generated name budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 12) = "declaration-" Then
            Dim As OriginalNameFact Fact
            Fact.SymbolId = NamedFormalCanonicalId(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
            If Fact.SymbolId > 0 AndAlso SeenSymbols(Fact.SymbolId) = 0 AndAlso PolicyNamedSymbol(Fact.SymbolId) AndAlso _
               ContractSymbols(Fact.SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso _
               DeniedNameForeignOwner(Fact.SymbolId, WorkLeft) = 0 Then
                If PolicyCanonicalName(Fact.SymbolId, Fact.NameText) Then
                    SeenSymbols(Fact.SymbolId) = -1
                    Fact.MacroId = Schema27Number(RowIndex, 3)
                    OriginalNameCheck Fact, Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Implicit legacy variables can have real first-use bindings but no
    ' written declaration. Do not call that use a declaration or invent one.
    BindingOrdinal = 0: RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "implicit name reference budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "reference" AndAlso Schema27Value(RowIndex, 3) = "1" Then
            Dim As OriginalNameFact Fact
            Fact.SymbolId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
            If Fact.SymbolId > 0 AndAlso SeenSymbols(Fact.SymbolId) = 0 AndAlso PolicyOrdinaryVariable(Fact.SymbolId) AndAlso _
               PolicyNamedSymbol(Fact.SymbolId) AndAlso DeniedNameForeignOwner(Fact.SymbolId, WorkLeft) = 0 Then
                If PolicyCanonicalName(Fact.SymbolId, Fact.NameText) Then
                    SeenSymbols(Fact.SymbolId) = -1
                    Fact.LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    Fact.MacroId = Schema27Number(Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name"), 3)
                    OriginalNameCheck Fact, Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Some native named declarations have neither a B range nor an MR, for
    ' example generated namespace containers. Keep an honest unlocated claim
    ' instead of dropping a proven name or assigning it a made-up position.
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unlocated name budget exceeded": Exit For
        If SeenSymbols(SymbolId) OrElse PolicyNamedSymbol(SymbolId) = 0 OrElse _
           ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
           DeniedNameForeignOwner(SymbolId, WorkLeft) Then Continue For
        If IsPredefinedName(SymbolId, WorkLeft) Then Continue For
        Dim As OriginalNameFact Fact
        Fact.SymbolId = SymbolId: Fact.UnlocatedRoot = RootPath
        If PolicyCanonicalName(SymbolId, Fact.NameText) Then _
            OriginalNameCheck Fact, Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
    Next SymbolId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "original name ownership budget exceeded"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then FailureText = "original name publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "naming"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_original_names.bi
