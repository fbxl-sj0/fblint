' Project: fb-linter declaration policy
' File: fb_linter_binding_scope_rules.bi
' Purpose: Review accepted type/value collisions and local/global shadowing.
' Responsibilities: Canonical lexical owners, original formal names and declaration order.
' This file intentionally does NOT reconstruct scopes from text or procedure line ranges.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BINDING_SCOPE_RULES_BI
#Define FB_LINTER_BINDING_SCOPE_RULES_BI

Type BindingScopeInput
    SymbolId As LongInt
    OwnerId As LongInt
    NameText As String
    ClassId As Integer
    StatementId As LongInt
    BindingOrdinal As LongInt
    PropertyRow As LongInt
    SourceId As LongInt
    StatementRow As LongInt
    InitializerKind As Integer
    NextHash As Long
    TypeCollision As Integer
    NestedShadow As Integer
    GlobalShadow As Integer
    ShadowedSymbolId As LongInt
    ShadowCategory As Integer
End Type

#Include Once "fb_linter_shadow_values.bi"

' -------------------------------------------------------------------------
' Compiler identities and bounded name indexes
' -------------------------------------------------------------------------

Private Function BindingScopeCanonical(ByVal SymbolId As LongInt) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return ContractSymbols(SymbolId).CanonicalId
End Function

Private Function BindingScopeKey(ByVal OwnerId As LongInt, ByRef NameText As String) As String
    Return Schema27Key("binding-scope", LTrim(Str(OwnerId)), NameText)
End Function

Private Function BindingScopeType(ByVal ClassId As Integer) As Integer
    Return ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
        ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS OrElse _
        ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM OrElse ClassId = CONTRACT_SYMBOL_TYPEDEF
End Function

Private Function BindingScopeModuleProcedure(ByVal OwnerId As LongInt) As Integer
    ' FBC symb.bi: MAINPROC and MODLEVELPROC own executable module storage.
    ' Their source declarations share the enclosing namespace with types.
    Const MODULE_PROCEDURE_STATUS As LongInt = &H00003000
    Return ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
        (ContractSymbols(OwnerId).StatusFlags And MODULE_PROCEDURE_STATUS) <> 0
End Function

Private Function BindingScopeNamesCompatible(ByVal FirstId As LongInt, ByVal SecondId As LongInt) As Integer
    ' Legacy typed names occupy distinct native bindings. A suffix lookup
    ' also requires the matching dtype when its peer has an AS declaration.
    Const SUFFIXED_ATTRIBUTE As LongInt = &H00100000
    If ((ContractSymbols(FirstId).Attributes Or ContractSymbols(SecondId).Attributes) And SUFFIXED_ATTRIBUTE) <> 0 Then
        Return ContractSymbols(FirstId).DataTypeId = ContractSymbols(SecondId).DataTypeId
    End If
    Return -1
End Function

Private Function BindingScopeGlobalShadow(ByRef InputValue As BindingScopeInput, _
    Inputs() As BindingScopeInput, Heads() As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt OwnerId = InputValue.OwnerId
    Do While OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols) AndAlso _
             ContractSymbols(OwnerId).ClassId = SYMBOL_POLICY_SCOPE_CLASS
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       BindingScopeModuleProcedure(OwnerId) Then Return 0
    OwnerId = ContractSymbols(OwnerId).OwnerId
    ' An enclosing namespace can expose its own globals and those of its
    ' parents. Sibling namespaces do not enter this lexical lookup chain.
    Do While OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If ContractSymbols(OwnerId).ClassId = 8 Then
            Dim As String KeyText = BindingScopeKey(OwnerId, InputValue.NameText)
            WorkLeft -= Len(KeyText): If WorkLeft < 0 Then Return 0
            Dim As Long Peer = Heads(Schema27Bucket(KeyText))
            Do While Peer > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                With Inputs(Peer)
                    If .OwnerId = OwnerId AndAlso .NameText = InputValue.NameText AndAlso _
                       .StatementId > 0 AndAlso .StatementId < InputValue.StatementId AndAlso _
                       (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST OrElse _
                        (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
                         (ContractSymbols(.SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED) <> 0)) AndAlso _
                       BindingScopeNamesCompatible(.SymbolId, InputValue.SymbolId) Then Return -1
                    Peer = .NextHash
                End With
            Loop
        End If
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    Return 0
End Function

Private Function IndexBindingScopes(Inputs() As BindingScopeInput, ByRef InputCount As LongInt) As Integer
    Dim As Long SymbolSlots()
    ReDim SymbolSlots(0 To UBound(ContractSymbols))
    ReDim Inputs(0 To UBound(ContractSymbols))
    Dim As LongInt WorkLeft = SYMBOL_POLICY_MAX_WORK
    InputCount = 0
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With ContractSymbols(SymbolId)
            If .CanonicalId <> SymbolId OrElse .OriginText <> "source" Then Continue For
            If BindingScopeType(.ClassId) = 0 AndAlso .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST AndAlso _
               .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso PolicyOrdinaryVariable(SymbolId) = 0 Then Continue For
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso .ParameterDefinitionRowId = 0 Then Continue For
            If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
            InputCount += 1: SymbolSlots(SymbolId) = CLng(InputCount)
            Inputs(InputCount).SymbolId = SymbolId
            Inputs(InputCount).OwnerId = .OwnerId
            Inputs(InputCount).NameText = .NameText
            Inputs(InputCount).ClassId = .ClassId
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
                Dim As LongInt DefinitionRow = Schema27Find("DCL", LTrim(Str(.ParameterDefinitionRowId)))
                If DefinitionRow = 0 OrElse Schema27Value(DefinitionRow, 3) <> "parameter-definition" Then Return 0
                Inputs(InputCount).NameText = UCase(Schema27Value(DefinitionRow, 4))
                If Len(Inputs(InputCount).NameText) > 0 AndAlso _
                   PolicyNormalizeName(Inputs(InputCount).NameText) = 0 Then Return 0
            End If
        End With
    Next SymbolId

    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Declarations()
    Dim As LongInt GroupCount, DeclarationCount
    If IndexDeclarationTypes(Groups(), GroupCount, Declarations(), DeclarationCount) = 0 Then Return 0
    For Ordinal As LongInt = 1 To DeclarationCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Declarations(Ordinal)
            Dim As LongInt SymbolId = BindingScopeCanonical(Schema27Number(.SymbolRow, 1))
            If SymbolId = 0 Then Return 0
            Dim As LongInt Slot = SymbolSlots(SymbolId)
            If Slot = 0 Then Continue For
            Dim As LongInt StatementRow = Groups(.GroupSlot).StatementRow
            Dim As LongInt StatementId = Schema27Number(StatementRow, 1)
            If StatementId < 1 Then Return 0
            If Inputs(Slot).StatementId > 0 AndAlso Inputs(Slot).StatementId <= StatementId Then Continue For
            Inputs(Slot).StatementId = StatementId
            Inputs(Slot).StatementRow = StatementRow
            Inputs(Slot).PropertyRow = .PropertyRow
            Inputs(Slot).SourceId = .SourceId
            Inputs(Slot).InitializerKind = .InitializerKind
        End With
    Next Ordinal

    ' Formal names belong to the original definition, even when FBC merges
    ' their parameter symbols with an earlier prototype using other names.
    If RuleIsEnabled("FBL313", "symbols") Then
        Dim As LongInt ProcedureStatements()
        ReDim ProcedureStatements(0 To UBound(ContractSymbols))
        Dim As LongInt RowIndex = Schema27First("K")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Left(Schema27Value(RowIndex, 3), Len(PROCEDURE_TYPING_PREFIX)) = PROCEDURE_TYPING_PREFIX Then
                Dim As SemanticProcedureTyping Header
                If SemanticProcedureTypingDecode(RowIndex, Header) = 0 Then Return 0
                If Header.RoleText = "definition" Then
                    Dim As LongInt ProcedureId = BindingScopeCanonical(Schema27Number(Header.SymbolRow, 1))
                    If ProcedureId < 1 Then Return 0
                    ProcedureStatements(ProcedureId) = Header.StatementRow
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        For Slot As LongInt = 1 To InputCount
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Inputs(Slot).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
                Dim As LongInt StatementRow = ProcedureStatements(Inputs(Slot).OwnerId)
                If StatementRow > 0 Then
                    Inputs(Slot).StatementRow = StatementRow
                    Inputs(Slot).StatementId = Schema27Number(StatementRow, 1)
                End If
            End If
        Next Slot
    End If
    ' Binding receipts also cover declarations inside FOR headers. Physical
    ' position is retained for reporting, never for scope or execution order.
    For Ordinal As LongInt = 0 To ContractDeclarationCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With ContractDeclarations(Ordinal)
            Dim As LongInt Slot = SymbolSlots(.SymbolId)
            If Slot = 0 OrElse Inputs(Slot).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
               BindingScopeType(Inputs(Slot).ClassId) Then Continue For
            If .StatementId < 1 Then Return 0
            If Inputs(Slot).StatementId > 0 AndAlso Inputs(Slot).StatementId <= .StatementId Then Continue For
            Inputs(Slot).StatementId = .StatementId
            Inputs(Slot).StatementRow = Schema27Find("ST", LTrim(Str(.StatementId)))
            Inputs(Slot).BindingOrdinal = .BindingOrdinal
            Inputs(Slot).PropertyRow = 0
        End With
    Next Ordinal

    Dim As Long Heads(0 To SCHEMA27_HASH_SIZE - 1)
    Dim As Integer CheckNestedShadows = RuleIsEnabled("FBL-DECL-022", "decl") OrElse SemanticShadowValueRulesEnabled()
    For Slot As LongInt = 1 To InputCount
        With Inputs(Slot)
            If Len(.NameText) = 0 Then Continue For
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM AndAlso BindingScopeType(.ClassId) = 0 AndAlso _
               .StatementId = 0 Then Continue For
            Dim As String KeyText = BindingScopeKey(.OwnerId, .NameText)
            WorkLeft -= Len(KeyText): If WorkLeft < 0 Then Return 0
            Dim As Long Bucket = Schema27Bucket(KeyText)
            .NextHash = Heads(Bucket): Heads(Bucket) = CLng(Slot)
        End With
    Next Slot

    For Slot As LongInt = 1 To InputCount
        With Inputs(Slot)
            If .StatementId = 0 Then Continue For
            If RuleIsEnabled("FBL313", "symbols") AndAlso _
               (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST OrElse _
                .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM) Then _
                .GlobalShadow = BindingScopeGlobalShadow(Inputs(Slot), Inputs(), Heads(), WorkLeft)
            If WorkLeft < 0 Then Return 0
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
               .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST Then Continue For
            Dim As LongInt TypeOwnerId = .OwnerId
            If BindingScopeModuleProcedure(TypeOwnerId) Then
                TypeOwnerId = ContractSymbols(TypeOwnerId).OwnerId
                If TypeOwnerId < 1 OrElse TypeOwnerId > UBound(ContractSymbols) Then Return 0
            End If
            Dim As String KeyText = BindingScopeKey(TypeOwnerId, .NameText)
            Dim As Long Peer = Heads(Schema27Bucket(KeyText))
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso RuleIsEnabled("FBL-DECL-005", "decl") Then
                Do While Peer > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                    If Inputs(Peer).OwnerId = TypeOwnerId AndAlso Inputs(Peer).NameText = .NameText AndAlso _
                       BindingScopeType(Inputs(Peer).ClassId) Then .TypeCollision = -1: Exit Do
                    Peer = Inputs(Peer).NextHash
                Loop
            End If
            If CheckNestedShadows = 0 OrElse _
               ContractSymbols(.OwnerId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Continue For
            ' Follow compiler ownership, not source line ranges, so sibling scopes
            ' cannot enter lookup. Parameters without statement rows belong to
            ' procedure entry and are earlier than every body declaration.
            Dim As LongInt EnclosingId = ContractSymbols(.OwnerId).OwnerId
            Do While EnclosingId > 0 AndAlso EnclosingId <= UBound(ContractSymbols)
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If ContractSymbols(EnclosingId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                    If BindingScopeModuleProcedure(EnclosingId) Then Exit Do
                ElseIf ContractSymbols(EnclosingId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then
                    Exit Do
                End If
                KeyText = BindingScopeKey(EnclosingId, .NameText)
                WorkLeft -= Len(KeyText): If WorkLeft < 0 Then Return 0
                Peer = Heads(Schema27Bucket(KeyText))
                Dim As LongInt NearestStatement = 0, NearestSymbol = 0
                Do While Peer > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                    With Inputs(Peer)
                        Dim As Integer EarlierBinding = (.StatementId > 0 AndAlso .StatementId < Inputs(Slot).StatementId) OrElse _
                            (.StatementId = 0 AndAlso .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM)
                        If .OwnerId = EnclosingId AndAlso .NameText = Inputs(Slot).NameText AndAlso _
                           (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
                            .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST) AndAlso _
                           EarlierBinding AndAlso (.StatementId > NearestStatement OrElse NearestSymbol = 0) AndAlso _
                           BindingScopeNamesCompatible(.SymbolId, Inputs(Slot).SymbolId) Then
                            NearestStatement = .StatementId
                            NearestSymbol = .SymbolId
                        End If
                        Peer = .NextHash
                    End With
                Loop
                If NearestSymbol > 0 Then
                    Inputs(Slot).NestedShadow = -1
                    Inputs(Slot).ShadowedSymbolId = NearestSymbol
                    Exit Do
                End If
                If ContractSymbols(EnclosingId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Exit Do
                EnclosingId = ContractSymbols(EnclosingId).OwnerId
            Loop
        End With
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic publication at original declarations or observed macro invocations
' -------------------------------------------------------------------------

Private Sub BindingScopeSite(ByRef InputValue As BindingScopeInput, ByRef RootPath As String, _
    ByRef SitePath As String, ByRef SiteLine As Integer, ByRef SiteColumn As Integer)
    With InputValue
        SitePath = RootPath: SiteLine = 0: SiteColumn = 1
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", _
                LTrim(Str(ContractSymbols(.SymbolId).ParameterDefinitionRowId)), "range")
            If LocationRow > 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" Then
                Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
                Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
                SitePath = Schema27Value(FileRow, 2)
                DeclarationTypeCoordinates LocationRow, 5, 6, SiteLine, SiteColumn
            End If
        ElseIf .PropertyRow > 0 Then
            DeclarationTypeSite .PropertyRow, .SourceId, .StatementRow, RootPath, SitePath, SiteLine, SiteColumn
        ElseIf .BindingOrdinal > 0 Then
            Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(.BindingOrdinal)))
            If Schema27Number(BindingRow, 3) = 1 Then
                SitePath = Schema27Value(BindingRow, 4)
                DeclarationTypeCoordinates BindingRow, 5, 6, SiteLine, SiteColumn
            End If
        End If
    End With
End Sub

Sub RunBindingScopeChecks(ByRef RootPath As String)
    Dim As Integer CheckShadowValues = SemanticShadowValueRulesEnabled()
    If Options.SemanticAnalysis = 0 OrElse (SemanticBindingScopeRulesEnabled() = 0 AndAlso CheckShadowValues = 0) OrElse _
       CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: binding scope declarations are unavailable for " + RootPath: Exit Sub
        End If
        If RuleIsEnabled("FBL313", "symbols") AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: global-shadow definition headers are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As BindingScopeInput Inputs()
    Dim As LongInt InputCount, PendingCount
    If IndexBindingScopes(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: binding scope declarations are incomplete or exceed the work budget for " + RootPath: Exit Sub
    End If
    If CheckShadowValues Then
        Dim As String FailureText
        If ShadowClassify(Inputs(), InputCount, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).TypeCollision Then PendingCount += 1
        If Inputs(Slot).NestedShadow Then PendingCount += 1
        If Inputs(Slot).ShadowCategory > 0 Then PendingCount += 1
        If Inputs(Slot).GlobalShadow Then PendingCount += 1
    Next Slot
    If PendingCount > 0 AndAlso PendingCount > SYMBOL_POLICY_MAX_WORK \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: binding scope publication budget exceeded for " + RootPath: Exit Sub
    End If
    ' A cached model must still describe the bytes used for declaration sites.
    ' Validate all files before the first warning so a stale include cannot
    ' leave partially published scope diagnostics.
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE")
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As Integer FileCount
    Dim As String FailureText
    Do While FileRow > 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    For Slot As LongInt = 1 To InputCount
        With Inputs(Slot)
            If .TypeCollision = 0 AndAlso .NestedShadow = 0 AndAlso .GlobalShadow = 0 Then Continue For
            Dim As String SitePath
            Dim As Integer SiteLine, SiteColumn
            BindingScopeSite Inputs(Slot), RootPath, SitePath, SiteLine, SiteColumn
            If SiteLine < 1 Then Continue For
            If .TypeCollision Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-DECL-005", _
                "type name and variable '" + .NameText + "' share the same compiler-owned declaration scope.", "decl"
            If .NestedShadow AndAlso RuleIsEnabled("FBL-DECL-022", "decl") Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-DECL-022", _
                "local '" + .NameText + "' hides an earlier binding in an enclosing scope of the same procedure.", "decl"
            If .ShadowCategory > 0 Then
                Dim As String RuleId
                Select Case .ShadowCategory
                Case 1: RuleId = "FBL-DECL-036"
                Case 2: RuleId = "FBL-DECL-037"
                Case 3: RuleId = "FBL-DECL-038"
                End Select
                If RuleIsEnabled(RuleId, "decl") Then ConstantReportAt SitePath, SiteLine, SiteColumn, RuleId, _
                    ShadowMessage(.ShadowCategory, .NameText), "decl"
            End If
            If .GlobalShadow Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL313", _
                "local '" + .NameText + "' hides a visible shared global or constant in an enclosing compiler namespace.", "symbols"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_binding_scope_rules.bi
