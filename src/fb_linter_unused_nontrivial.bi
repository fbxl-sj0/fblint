' Project: fb-linter configured object policy
' File: fb_linter_unused_nontrivial.bi
' Purpose: Review selected automatic nontrivial objects with no written references.
' Responsibilities: Native type/lifetime identity, configured types and fresh declaration sites.
' This file intentionally does NOT treat generated cleanup as a written use or remove objects.

#Ifndef FB_LINTER_UNUSED_NONTRIVIAL_BI
#Define FB_LINTER_UNUSED_NONTRIVIAL_BI
#Include Once "fb_linter_native_lifetime.bi"

Const UNUSED_NONTRIVIAL_RULE As String = "FBL-DATA-011"
Const UNUSED_NONTRIVIAL_PATTERN_LIMIT As Integer = 2048
Const UNUSED_NONTRIVIAL_SITE_LIMIT As LongInt = 30000
Const UNUSED_NONTRIVIAL_MODULE_STATUS As LongInt = &H00003000


Private Function UnusedNontrivialPatterns(ByRef ValueText As String, _
    ByRef PatternText As String, ByRef FailureText As String) As Integer
    PatternText = ""
    If Len(ValueText) > UNUSED_NONTRIVIAL_PATTERN_LIMIT OrElse InStr(ValueText, Chr(0)) OrElse _
       InStr(ValueText, Chr(10)) OrElse InStr(ValueText, Chr(13)) Then
        FailureText = "unused object type patterns exceed 2048 bytes or contain a line break": Return 0
    End If
    If Len(ValueText) = 0 Then Return -1
    Dim As Integer First = 1, Count = 0
    For Position As Integer = 1 To Len(ValueText) + 1
        If Position <= Len(ValueText) AndAlso Mid(ValueText, Position, 1) <> ";" Then Continue For
        Dim As String ItemText = Trim(Mid(ValueText, First, Position - First))
        First = Position + 1
        If Len(ItemText) = 0 OrElse Count >= 128 Then
            FailureText = "unused object type patterns contain an empty entry or exceed 128 entries": Return 0
        End If
        If Count Then PatternText += "|"
        PatternText += "(?:" + ItemText + ")"
        Count += 1
    Next Position
    Return -1
End Function

Function ValidateUnusedNontrivialTypes(ByRef OriginText As String, ByRef ValueText As String) As String
    Dim As String PatternText, FailureText
    UnusedNontrivialPatterns ValueText, PatternText, FailureText
    If Len(FailureText) = 0 AndAlso Len(PatternText) Then
        Dim As pcre2_code Ptr Compiled = NoteRegexCompile(PatternText, FailureText)
        If Compiled <> 0 Then pcre2_code_free Compiled
    End If
    If Len(FailureText) Then
        ' FB-LINTER: DISABLE-NEXT-LINE FBL012 REASON: command-line configuration errors must be shown before analysis starts
        Print "fb-linter: "; OriginText; ": "; FailureText: End 2
    End If
    Return ValueText
End Function

Private Function UnusedNontrivialRegex(ByRef ValueText As String, ByRef State As NoteRegexState, _
    ByRef FailureText As String) As Integer
    Dim As String PatternText
    If UnusedNontrivialPatterns(ValueText, PatternText, FailureText) = 0 Then Return 0
    If Len(PatternText) = 0 Then Return -1
    State.Compiled = NoteRegexCompile(PatternText, FailureText)
    If State.Compiled = 0 Then Return 0
    State.Matches = pcre2_match_data_create_from_pattern(State.Compiled, 0)
    State.Context = pcre2_match_context_create(0)
    If State.Matches = 0 OrElse State.Context = 0 Then
        FailureText = "unused object regex allocation failed": Return 0
    End If
    ' Match limits apply per candidate; the root also has a total work budget.
    pcre2_set_match_limit State.Context, 100000
    pcre2_set_recursion_limit State.Context, 256
    Return -1
End Function

Private Function UnusedNontrivialMatch(ByRef State As NoteRegexState, ByRef NameText As String, _
    ByVal PatternBytes As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If State.Compiled = 0 Then Return 0
    WorkLeft -= CLngInt(Len(NameText) + 1) * (PatternBytes + 1)
    If WorkLeft < 0 Then FailureText = "unused object regex budget exceeded": Return 0
    Dim As Long Matched = pcre2_match(State.Compiled, StrPtr(NameText), Len(NameText), _
        0, 0, State.Matches, State.Context)
    If Matched = PCRE2_ERROR_NOMATCH Then Return 0
    If Matched <= 0 Then FailureText = "unused object type matching failed": Return 0
    Return -1
End Function



Private Function UnusedNontrivialCandidate(ByVal SymbolId As LongInt, ByRef TypeId As LongInt, _
    States() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    TypeId = 0
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" Then Return 0
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Rejected) OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.DataTypeId And &H1FF) <> NATIVE_LIFETIME_STRUCT_TYPE OrElse .ArrayRank <> 0 Then Return 0
        Dim As LongInt OwnerId = .OwnerId
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "unused object ownership budget exceeded": Return 0
            If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
            If ContractSymbols(OwnerId).ClassId <> 15 Then Exit For
            OwnerId = ContractSymbols(OwnerId).OwnerId
        Next Depth
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           (ContractSymbols(OwnerId).StatusFlags And UNUSED_NONTRIVIAL_MODULE_STATUS) Then Return 0
        TypeId = .SubTypeId
    End With
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) OrElse _
       ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
        FailureText = "unused object has no native aggregate type": Return 0
    End If
    Return NativeLifetimeNontrivialType(TypeId, States(), WorkLeft, FailureText)
End Function

Private Function UnusedNontrivialQualifiedType(ByVal TypeId As LongInt, ByRef NameText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    NameText = ContractSymbols(TypeId).NameText
    ' The declaration is source-owned. Its selected type may be supplied by
    ' the compiler, for example OBJECT, and still has a real nominal identity.
    If Len(NameText) = 0 Then Return 0
    Dim As String OwnerText
    If ContractSymbols(TypeId).OwnerId > 0 Then
        If AncestorQualifiedName(ContractSymbols(TypeId).OwnerId, OwnerText, WorkLeft, -1) = 0 Then
            FailureText = "unused object type ownership is unavailable": Return 0
        End If
        If Len(OwnerText) Then NameText = OwnerText + "." + NameText
    End If
    Return -1
End Function

Sub RunUnusedNontrivialChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(UNUSED_NONTRIVIAL_RULE, "data-flow") = 0 OrElse Len(Options.UnusedNontrivialIncludeTypes) = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: unused object policy requires a complete compiler model for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"symbol-identities", "declaration-typing-inputs", "macro-reference-origins", "for-counter-writes"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                FailureText = "unused object source and lifetime observations are unavailable": Exit For
            End If
        Next Slot
        If Len(FailureText) Then Exit For
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), PendingCount = 0, GroupCount = 0, InputCount = 0
    Dim As UByte Used(Any), Seen(Any), TypeStates(Any)
    ReDim Used(0 To UBound(ContractSymbols)): ReDim Seen(0 To UBound(ContractSymbols))
    ReDim TypeStates(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt Identity = NativeLifetimeIdentity(Schema27Number(RowIndex, 1), FailureText)
            If Identity = 0 Then Exit Do
            Used(Identity) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt Identity = NativeLifetimeIdentity(Schema27Number(RowIndex, 2), FailureText)
            If Identity = 0 Then Exit Do
            Used(Identity) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As LongInt Identity = NativeLifetimeIdentity(Schema27Number(RowIndex, 2), FailureText)
            If Identity = 0 Then Exit Do
            Used(Identity) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As DeclarationInputGroup Groups(Any)
    Dim As DeclarationTypeInput Inputs(Any)
    If Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
        If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then FailureText = "unused object declaration coverage is incomplete"
    End If
    Dim As NoteRegexState Included, Excluded
    If Len(FailureText) = 0 Then UnusedNontrivialRegex Options.UnusedNontrivialIncludeTypes, Included, FailureText
    If Len(FailureText) = 0 Then UnusedNontrivialRegex Options.UnusedNontrivialExcludeTypes, Excluded, FailureText
    Dim As PrivateUseFinding Pending(Any)
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt SymbolId = Schema27Number(Inputs(Slot).SymbolRow, 1), TypeId = 0
        If SymbolId < 1 OrElse SymbolId > UBound(Used) Then FailureText = "unused object declaration identity is invalid": Exit For
        SymbolId = ContractSymbols(SymbolId).CanonicalId
        If SymbolId < 1 OrElse SymbolId > UBound(Used) Then FailureText = "unused object canonical identity is invalid": Exit For
        If Used(SymbolId) OrElse Seen(SymbolId) Then Continue For
        Seen(SymbolId) = 1
        If UnusedNontrivialCandidate(SymbolId, TypeId, TypeStates(), WorkLeft, FailureText) = 0 Then Continue For
        Dim As String TypeName
        If UnusedNontrivialQualifiedType(TypeId, TypeName, WorkLeft, FailureText) = 0 Then Continue For
        If UnusedNontrivialMatch(Included, TypeName, Len(Options.UnusedNontrivialIncludeTypes), WorkLeft, FailureText) = 0 Then Continue For
        If UnusedNontrivialMatch(Excluded, TypeName, Len(Options.UnusedNontrivialExcludeTypes), WorkLeft, FailureText) Then Continue For
        If PendingCount >= UNUSED_NONTRIVIAL_SITE_LIMIT Then FailureText = "unused object site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As AssignmentStorage Origin
        Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Inputs(Slot).SourceId)), Schema27Value(Inputs(Slot).PropertyRow, 3))
        Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(Inputs(Slot).PropertyRow, 2), Schema27Value(Inputs(Slot).PropertyRow, 3))
        With Pending(PendingCount)
            If SelfAssignmentSite(Origin, .Site, WorkLeft, FailureText) = 0 Then Exit For
            .RuleId = UNUSED_NONTRIVIAL_RULE
            .MessageText = "Unused local object '" + ContractSymbols(SymbolId).NameText + "' of nontrivial type '" + TypeName + _
                "'. Review its lifetime purpose before removing construction or cleanup."
        End With
        PendingCount += 1
    Next Slot
    NoteRegexClose Included: NoteRegexClose Excluded
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "unused object analysis budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: unused object publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "data-flow"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_unused_nontrivial.bi
