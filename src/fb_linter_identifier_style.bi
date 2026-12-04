' Project: fb-linter configurable identifier naming
' File: fb_linter_identifier_style.bi
' Purpose: Apply project regex conventions to compiler-owned declarations.
' Responsibilities: Per-kind precedence, original case, exemptions and atomic advice.
' This file intentionally does NOT impose a default convention or rename symbols.
#Ifndef FB_LINTER_IDENTIFIER_STYLE_BI
#Define FB_LINTER_IDENTIFIER_STYLE_BI

Const IDENTIFIER_STYLE_POLICY_LIMIT As Integer = 32
Const IDENTIFIER_STYLE_INPUT_LIMIT As LongInt = 100000
Const IDENTIFIER_STYLE_WORK_LIMIT As LongInt = 64000000

Type IdentifierStylePolicy
    KindText As String
    PatternText As String
    Compiled As regex_t
    IsCompiled As Integer
End Type

Type IdentifierStyleInput
    Spelling As VariableDeclarationSpelling
    SymbolId As LongInt
    KindText As String
    FamilyText As String
    FromBinding As Integer
End Type

Type IdentifierStyleFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Explicit POSIX ERE configuration
' -------------------------------------------------------------------------

Private Sub IdentifierStyleFree(Entries() As IdentifierStylePolicy, ByVal EntryCount As Integer)
    For Slot As Integer = 0 To EntryCount - 1
        If Entries(Slot).IsCompiled Then tre_regfree @Entries(Slot).Compiled
        Entries(Slot).IsCompiled = 0
    Next Slot
End Sub

Private Function IdentifierStyleParse(ByRef ValueText As String, Entries() As IdentifierStylePolicy, _
    ByRef EntryCount As Integer, ByRef FailureText As String) As Integer
    ReDim Entries(0 To IDENTIFIER_STYLE_POLICY_LIMIT - 1): EntryCount = 0
    If Len(ValueText) > 32768 Then FailureText = "identifier policy exceeds its input limit": Return 0
    Dim As Integer First = 1
    Do While First <= Len(ValueText)
        Dim As Integer Last = InStr(First, ValueText, ";")
        If Last = 0 Then Last = Len(ValueText) + 1
        Dim As String Piece = Trim(Mid(ValueText, First, Last - First))
        First = Last + 1
        If Len(Piece) = 0 Then Continue Do
        Dim As Integer Separator = InStr(Piece, "=")
        If Separator < 2 OrElse Separator = Len(Piece) Then FailureText = "expected kind=POSIX-ERE": Exit Do
        Dim As String KindText = LCase(Trim(Left(Piece, Separator - 1))), PatternText = Trim(Mid(Piece, Separator + 1))
        If Schema20Choice(KindText, "|all|variable|global|local|static|constant|enum-member|field|enum|type|type-alias|namespace|macro|procedure|function|sub|method|property|parameter|") = 0 Then
            FailureText = "unknown identifier naming kind '" + KindText + "'": Exit Do
        End If
        If EntryCount >= IDENTIFIER_STYLE_POLICY_LIMIT OrElse Len(PatternText) > 1024 OrElse InStr(PatternText, Chr(0)) Then
            FailureText = "identifier pattern count or length exceeds its limit": Exit Do
        End If
        For Previous As Integer = 0 To EntryCount - 1
            If Entries(Previous).KindText = KindText Then FailureText = "duplicate identifier naming kind '" + KindText + "'": Exit For
        Next Previous
        If Len(FailureText) Then Exit Do
        ' POSIX ERE has no backreference operator. Reject TRE's extension so
        ' matching remains regular and bounded by the configured name length.
        Dim As Integer Escaped
        For Position As Integer = 1 To Len(PatternText)
            Dim As Integer Code = Asc(PatternText, Position)
            If Escaped Then
                If Code >= Asc("1") AndAlso Code <= Asc("9") Then FailureText = "identifier patterns do not allow backreferences": Exit For
                Escaped = 0
            ElseIf Code = 92 Then
                Escaped = -1
            End If
        Next Position
        If Len(FailureText) Then Exit Do
        With Entries(EntryCount)
            .KindText = KindText: .PatternText = PatternText
            ' The policy matches a whole identifier. Anchoring the native
            ' expression also avoids allocating capture output per declaration.
            Dim As String FullPattern = "^(" + PatternText + ")$"
            If tre_regncomp(@.Compiled, StrPtr(FullPattern), Len(FullPattern), REG_EXTENDED Or REG_NOSUB) <> REG_OK Then
                FailureText = "invalid POSIX ERE for identifier kind '" + KindText + "'": Exit Do
            End If
            .IsCompiled = -1
        End With
        EntryCount += 1
    Loop
    If Len(FailureText) Then IdentifierStyleFree Entries(), EntryCount: Return 0
    Return -1
End Function

Function ParseIdentifierNamePatterns(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As IdentifierStylePolicy Entries()
    Dim As Integer EntryCount
    Dim As String FailureText
    If IdentifierStyleParse(ValueText, Entries(), EntryCount, FailureText) = 0 Then
        Print "fb-linter: "; OptionName; ": "; FailureText: End 2
    End If
    IdentifierStyleFree Entries(), EntryCount
    Return ValueText
End Function

Private Function IdentifierStyleSlot(ByRef KindText As String, ByRef FamilyText As String, _
    Entries() As IdentifierStylePolicy, ByVal EntryCount As Integer) As Integer
    Dim As Integer FamilySlot = -1, AnySlot = -1
    For Slot As Integer = 0 To EntryCount - 1
        If Entries(Slot).KindText = KindText Then Return Slot
        If Len(FamilyText) AndAlso Entries(Slot).KindText = FamilyText Then FamilySlot = Slot
        If Entries(Slot).KindText = "all" Then AnySlot = Slot
    Next Slot
    If FamilySlot >= 0 Then Return FamilySlot
    Return AnySlot
End Function

' -------------------------------------------------------------------------
' Native declaration families and original names
' -------------------------------------------------------------------------

Private Function IdentifierStyleAppend(ByRef Spelling As VariableDeclarationSpelling, ByVal SymbolId As LongInt, _
    ByRef KindText As String, ByRef FamilyText As String, ByVal FromBinding As Integer, _
    Inputs() As IdentifierStyleInput, ByRef InputCount As LongInt, ByRef FailureText As String) As Integer
    If InputCount >= IDENTIFIER_STYLE_INPUT_LIMIT OrElse SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "identifier naming input limit or ownership is invalid": Return 0
    End If
    If InputCount > UBound(Inputs) Then
        Dim As LongInt Capacity = (UBound(Inputs) + 1) * 2
        If Capacity > IDENTIFIER_STYLE_INPUT_LIMIT Then Capacity = IDENTIFIER_STYLE_INPUT_LIMIT
        ReDim Preserve Inputs(0 To Capacity - 1)
    End If
    With Inputs(InputCount)
        .Spelling = Spelling: .SymbolId = SymbolId: .KindText = KindText
        ' Schema27Number returns -1 for an absent origin. The common site
        ' reader uses zero for an ordinary, physically named declaration.
        If .Spelling.MacroId < 0 Then .Spelling.MacroId = 0
        .FamilyText = FamilyText: .FromBinding = FromBinding
    End With
    InputCount += 1
    Return -1
End Function

Private Function IdentifierStyleInputs(Inputs() As IdentifierStyleInput, ByRef InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Inputs(0 To 31): InputCount = 0
    Dim As LongInt Aliases()
    Dim As UByte Handled(), BodyParameters(), GenericSeen()
    ReDim Aliases(0 To UBound(ContractSymbols)), Handled(0 To UBound(ContractSymbols))
    ReDim BodyParameters(0 To UBound(ContractSymbols)), GenericSeen(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 0 To ContractParameterCount - 1
        If ContractParameters(Slot).VariableId > 0 Then BodyParameters(ContractParameters(Slot).VariableId) = 1
    Next Slot
    Dim As VariableDeclarationSpelling Variables()
    Dim As LongInt VariableCount
    If IndexVariableDeclarationSpellings(Variables(), VariableCount) = 0 Then FailureText = "variable spelling coverage is incomplete": Return 0
    For Slot As LongInt = 1 To VariableCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Schema27Number(Variables(Slot).SymbolRow, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(Handled) Then Return 0
        Handled(SymbolId) = 1
        If BodyParameters(SymbolId) Then Continue For
        Dim As String KindText = "local", FamilyText = "variable"
        If VariableNameGlobal(Variables(Slot).SymbolRow) Then KindText = "global"
        If KindText = "local" AndAlso (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC) <> 0 Then KindText = "static"
        If IdentifierStyleAppend(Variables(Slot), SymbolId, KindText, FamilyText, 0, Inputs(), InputCount, FailureText) = 0 Then Return 0
    Next Slot
    Erase Variables
    Dim As TypeDeclarationSpelling Types()
    Dim As LongInt TypeCount
    If IndexTypeDeclarationSpellings(Types(), TypeCount) = 0 Then FailureText = "type spelling coverage is incomplete": Return 0
    For Slot As LongInt = 1 To TypeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Schema27Number(Types(Slot).SymbolRow, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(Handled) Then Return 0
        Handled(SymbolId) = 1
        Dim As String KindText, FamilyText
        Select Case ContractSymbols(SymbolId).ClassId
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_CONST: KindText = "enum-member": FamilyText = "constant"
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM: KindText = "enum": FamilyText = "type"
        Case CONTRACT_SYMBOL_TYPEDEF: KindText = "type-alias": FamilyText = "type"
        Case Else: KindText = "type"
        End Select
        Dim As VariableDeclarationSpelling Spelling
        With Types(Slot)
            Spelling.PropertyRow = .PropertyRow: Spelling.SymbolRow = .SymbolRow: Spelling.StatementRow = .StatementRow
            Spelling.SourceId = .SourceId: Spelling.LocationRow = .LocationRow: Spelling.MacroId = .MacroId: Spelling.WrittenName = .WrittenName
        End With
        If IdentifierStyleAppend(Spelling, SymbolId, KindText, FamilyText, 0, Inputs(), InputCount, FailureText) = 0 Then Return 0
    Next Slot
    Erase Types
    Dim As VariableDeclarationSpelling Members()
    Dim As LongInt MemberCount
    If IndexNativeMemberSpellings(Members(), MemberCount, WorkLeft) = 0 Then FailureText = "member spelling coverage is incomplete": Return 0
    For Slot As LongInt = 1 To MemberCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Schema27Number(Members(Slot).SymbolRow, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(Handled) Then Return 0
        Handled(SymbolId) = 1
        Dim As String KindText = "field", FamilyText
        If IdentifierStyleAppend(Members(Slot), SymbolId, KindText, FamilyText, 0, Inputs(), InputCount, FailureText) = 0 Then Return 0
    Next Slot
    Erase Members
    Dim As DeclarationNameInput Declarations()
    Dim As LongInt DeclarationCount
    ReDim Declarations(0 To 31)
    If DeclarationNameProcedures(Declarations(), DeclarationCount, Aliases(), WorkLeft, FailureText) = 0 OrElse _
       DeclarationNameFormals(Declarations(), DeclarationCount, Aliases(), WorkLeft, FailureText) = 0 Then Return 0
    For Slot As LongInt = 1 To DeclarationCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Declarations(Slot).SymbolId
        Dim As String KindText, FamilyText
        If Declarations(Slot).PolicyNumber = 16 Then
            KindText = "parameter"
        Else
            FamilyText = "procedure"
            Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
            If Left(ContractSymbols(SymbolId).ProcedureKind, 9) = "property-" Then
                KindText = "property"
            ElseIf OwnerId > 0 AndAlso (ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS) Then
                KindText = "method"
            Else
                KindText = ContractSymbols(SymbolId).ProcedureKind
            End If
        End If
        If IdentifierStyleAppend(Declarations(Slot).Spelling, SymbolId, KindText, FamilyText, 0, Inputs(), InputCount, FailureText) = 0 Then Return 0
    Next Slot
    Erase Declarations
    ' Constants, namespace reopenings and macro definitions already have exact
    ' parser bindings. Other families above use their counted spelling receipts.
    RowIndex = Schema27First("B")
    Dim As LongInt BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1: BindingOrdinal += 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId > 0 AndAlso SymbolId <= UBound(Handled) AndAlso Handled(SymbolId) = 0 AndAlso Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As String KindText, FamilyText, NameText
            Select Case ContractSymbols(SymbolId).ClassId
            Case FBLINT_SEMANTIC_SYMBOL_CLASS_CONST: KindText = "constant"
            Case SYMBOL_POLICY_NAMESPACE_CLASS: KindText = "namespace"
            Case SYMBOL_POLICY_DEFINE_CLASS: KindText = "macro"
            End Select
            If Len(KindText) AndAlso ContractSymbols(SymbolId).OriginText = "source" Then
                GenericSeen(SymbolId) = 1
                If Schema27Number(RowIndex, 3) <> 0 AndAlso Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name") = 0 AndAlso PolicyCanonicalName(SymbolId, NameText) Then
                    Dim As VariableDeclarationSpelling Spelling
                    Spelling.SymbolRow = Schema27Find("S", LTrim(Str(SymbolId))): Spelling.WrittenName = NameText
                    Spelling.LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    If IdentifierStyleAppend(Spelling, SymbolId, KindText, FamilyText, -1, Inputs(), InputCount, FailureText) = 0 Then Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(Handled)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Handled(SymbolId) OrElse GenericSeen(SymbolId) OrElse ContractSymbols(SymbolId).OriginText <> "source" Then Continue For
        Select Case ContractSymbols(SymbolId).ClassId
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_CONST, SYMBOL_POLICY_NAMESPACE_CLASS, SYMBOL_POLICY_DEFINE_CLASS
            Dim As String NameText
            If PolicyNamedSymbol(SymbolId) AndAlso PolicyCanonicalName(SymbolId, NameText) Then FailureText = "named declaration lacks its original binding": Return 0
        End Select
    Next SymbolId
    Return -1
End Function

' -------------------------------------------------------------------------
' Fresh source validation and bounded publication
' -------------------------------------------------------------------------

Sub RunIdentifierStyleChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse Len(Options.IdentifierNamePatterns) = 0 OrElse _
       RuleIsEnabled("FBL-NAME-020", "naming") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: identifier naming requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 5) = {"variable-declaration-spellings", "type-declaration-spellings", "member-declaration-spellings", _
        "procedure-declaration-spellings", "formal-parameter-spans", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: identifier naming requires " + Features(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    If CLngInt(Schema27RowCount + 1) * 160 + CLngInt(UBound(ContractSymbols) + 1) * 32 + 96ll * 1024 * 1024 > 256ll * 1024 * 1024 Then
        RecordAnalysisFailure "fb-linter: identifier naming scratch exceeds its memory budget for " + RootPath: Exit Sub
    End If
    Dim As IdentifierStylePolicy Entries()
    Dim As OverrideIgnoredPattern Allowed()
    Dim As Integer EntryCount, AllowedCount
    Dim As String FailureText
    If IdentifierStyleParse(Options.IdentifierNamePatterns, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText: Exit Sub
    End If
    Dim As LongInt WorkLeft = IDENTIFIER_STYLE_WORK_LIMIT, InputCount, ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As KeywordContinuationCursor VerifiedCursors(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As IdentifierStyleInput Inputs()
    Dim As IdentifierStyleFinding Pending()
    Dim As LongInt PendingCount
    Do
        If OverrideCompilePatterns(Options.AllowedNamePatterns, Allowed(), AllowedCount, FailureText) = 0 Then Exit Do
        If IdentifierStyleInputs(Inputs(), InputCount, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "identifier declaration inputs are incomplete"
            Exit Do
        End If
        If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        WorkLeft += ByteCount * 8
        ReDim Pending(0 To InputCount)
        For Slot As LongInt = 0 To InputCount - 1
            WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
            Dim As FormalSpanFinding Site(0 To 0)
            Dim As String WrittenName = Inputs(Slot).Spelling.WrittenName
            If Inputs(Slot).FromBinding Then
                Site(0).NameText = WrittenName
                If DeniedNameAtLocation(Inputs(Slot).Spelling.LocationRow, 0, Site(), SourceBytes(), VerifiedFiles(), _
                    FileCount, WorkLeft, FailureText, @WrittenName, 128) = 0 Then Exit For
                If Len(WrittenName) > Len(Site(0).NameText) Then WrittenName = Left(WrittenName, Len(Site(0).NameText))
                Dim As KeywordContinuationCursor Cursor
                If KeywordContinuationLocation(Inputs(Slot).Spelling.LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
                If EmptyCommentStart(SourceBytes(Cursor.FileSlot), Cursor, VerifiedCursors(Cursor.FileSlot), WorkLeft, FailureText) = 0 Then Exit For
            Else
                If GlobalNameSite(Inputs(Slot).Spelling, Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            End If
            ' Validate quiet and exempt occurrences too. Style always uses the
            ' original accepted case, never FBC's interned uppercase variable.
            Dim As LongInt SymbolId = Inputs(Slot).SymbolId
            If DeniedNameForeignOwner(SymbolId, WorkLeft) OrElse ContractSymbols(SymbolId).OverrideId > 0 Then Continue For
            Dim As String NormalizedName = UCase(WrittenName)
            If PolicyNormalizeName(NormalizedName, -1) = 0 Then FailureText = "identifier spelling is unsupported": Exit For
            If PolicyNameInList(NormalizedName, Options.AllowedNames, WorkLeft) OrElse DeniedNamePatternMatch(NormalizedName, Allowed(), AllowedCount, WorkLeft) Then Continue For
            Dim As Integer PolicySlot = IdentifierStyleSlot(Inputs(Slot).KindText, Inputs(Slot).FamilyText, Entries(), EntryCount)
            If PolicySlot < 0 Then Continue For
            WorkLeft -= Len(WrittenName) + Len(Entries(PolicySlot).PatternText) + 1
            If WorkLeft < 0 Then Exit For
            Dim As Integer MatchResult = tre_regnexec(@Entries(PolicySlot).Compiled, StrPtr(WrittenName), Len(WrittenName), 0, 0, 0)
            If MatchResult = REG_OK Then Continue For
            If MatchResult <> REG_NOMATCH Then FailureText = "native identifier regex execution failed": Exit For
            Pending(PendingCount).Site = Site(0)
            Pending(PendingCount).MessageText = Inputs(Slot).KindText + " '" + WrittenName + "' does not match the configured " + _
                Entries(PolicySlot).KindText + " naming pattern. No automatic rename."
            PendingCount += 1
        Next Slot
        Exit Do
    Loop
    IdentifierStyleFree Entries(), EntryCount
    OverrideFreePatterns Allowed(), AllowedCount
    If WorkLeft < 0 Then FailureText = "identifier naming exceeded its work budget"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    FileCount = 0: ByteCount = 0
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-NAME-020", .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: identifier naming publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-NAME-020", .MessageText, "naming"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_identifier_style.bi
