' Project: fb-linter data-flow checks
' File: fb_linter_unused_local_rules.bi
' Purpose: Find local intrinsic storage with no compiler-resolved value use.
' Responsibilities: Declaration identities, access roles and exact source sites.
' This file intentionally does NOT infer references from identifier spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNUSED_LOCAL_RULES_BI
#Define FB_LINTER_UNUSED_LOCAL_RULES_BI

Private Function UnusedLocalCandidate(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .OriginText <> "source" OrElse _
           (.ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST) Then Return 0
        Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And RejectedAttributes) <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        Dim As LongInt OwnerId = .OwnerId
        Do While OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols) AndAlso _
                 ContractSymbols(OwnerId).ClassId = 15
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            OwnerId = ContractSymbols(OwnerId).OwnerId
        Loop
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        ' MAINPROC and MODLEVELPROC own module execution, rather than a local
        ' procedure scope (FBC symb.bi status bits 0x1000 and 0x2000).
        Const MODULE_PROCEDURE_STATUS As LongInt = &H3000
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           (ContractSymbols(OwnerId).StatusFlags And MODULE_PROCEDURE_STATUS) <> 0 Then Return 0

        ' Aggregate construction and destruction can be the reason for a local
        ' declaration. Intrinsic values and their arrays have no user hooks.
        If (.DataTypeId And &H1E0) <> 0 OrElse (.DataTypeId And 31) = 24 Then Return -1
        Select Case CInt(.DataTypeId And 31)
        Case 1 To 3, 4 To 6, 7 To 18
            Return -1
        End Select
    End With
    Return 0
End Function

Sub RunSemanticUnusedLocalChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL311", "data-flow") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        Dim As String AccessText = Schema27Value(Schema27Find("CAP", ModuleText, "source-access-roles"), 3)
        If Schema27Value(Schema27Find("CAP", ModuleText, "declaration-typing-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "for-counter-writes"), 3) <> "available" OrElse _
           Schema20Choice(AccessText, "|partial|available|") = 0 Then
            FailureText = "unused-local declaration and access observations are unavailable": Exit For
        End If
    Next ModuleOrdinal
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), BindingCount = Schema27Count("B")
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then Exit Sub
    Dim As LongInt BindingRows(), UsedSymbols()
    Dim As UByte Roles()
    ReDim BindingRows(0 To BindingCount), Roles(0 To BindingCount)
    ReDim UsedSymbols(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("B"), BindingId
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        BindingId += 1
        If BindingId > BindingCount Then FailureText = "unused-local binding count is inconsistent": Exit Do
        BindingRows(BindingId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then FailureText = "unused-local access binding is missing": Exit Do
        Dim As UByte RoleCode = DefiniteInitializationAccessCode(Schema27Value(RowIndex, 2))
        If Roles(BindingId) = 0 Then
            Roles(BindingId) = RoleCode
        ElseIf Roles(BindingId) <> RoleCode Then
            Roles(BindingId) = DEFINITE_INIT_ACCESS_INVALID
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To BindingCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        RowIndex = BindingRows(Slot)
        If Schema27Value(RowIndex, 2) <> "reference" Then Continue For
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "unused-local reference identity is missing": Exit For
        SymbolId = ContractSymbols(SymbolId).CanonicalId
        If SymbolId < 1 OrElse SymbolId > UBound(UsedSymbols) Then FailureText = "unused-local canonical identity is missing": Exit For
        ' A missing or disputed role cannot prove a write-only reference.
        ' Addresses and ByRef arguments are uses because the alias may read.
        If Roles(Slot) <> DEFINITE_INIT_ACCESS_WRITE Then UsedSymbols(SymbolId) = 1
    Next Slot
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId < 1 OrElse SymbolId > UBound(UsedSymbols) Then FailureText = "unused-local loop counter identity is missing": Exit Do
            ' FBC itself reads this binding when it advances and tests the loop.
            UsedSymbols(ContractSymbols(SymbolId).CanonicalId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId < 1 OrElse SymbolId > UBound(UsedSymbols) Then FailureText = "unused-local macro identity is missing": Exit Do
            UsedSymbols(ContractSymbols(SymbolId).CanonicalId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    If Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
        If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then _
            FailureText = "unused-local declaration coverage is incomplete"
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt SymbolId = Schema27Number(Inputs(Slot).SymbolRow, 1)
        If UnusedLocalCandidate(SymbolId, WorkLeft) = 0 Then Continue For
        SymbolId = ContractSymbols(SymbolId).CanonicalId
        If UsedSymbols(SymbolId) OrElse (ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST AndAlso _
            ContractSymbols(SymbolId).HasBindingReference) Then Continue For
        Dim As AssignmentStorage Origin
        Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Inputs(Slot).SourceId)), Schema27Value(Inputs(Slot).PropertyRow, 3))
        Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(Inputs(Slot).PropertyRow, 2), Schema27Value(Inputs(Slot).PropertyRow, 3))
        Dim As FormalSpanFinding Site
        If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String RuleId = "FBL311"
        Dim As String MessageText = "Local symbol '" + ContractSymbols(SymbolId).NameText + _
            "' has no compiler-resolved value read or address use in this translation unit."
        PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
        UsedSymbols(SymbolId) = 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "unused-local traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: unused-local publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "data-flow"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_unused_local_rules.bi
