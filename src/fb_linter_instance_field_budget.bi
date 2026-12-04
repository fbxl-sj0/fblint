' Project: fb-linter compiler-owned design policies
' File: fb_linter_instance_field_budget.bi
' Purpose: Measure each source-defined aggregate's direct declared field API.
' Responsibilities: Canonical field ownership, configured budgets and locations.
' This file intentionally does NOT estimate layout from source or byte offsets.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_INSTANCE_FIELD_BUDGET_BI
#Define FB_LINTER_INSTANCE_FIELD_BUDGET_BI

Sub RunCanonicalInstanceFieldBudgetChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-DESIGN-004", "design") = 0 OrElse _
       Options.MaxInstanceFields = 0 Then Exit Sub
    If FblintSemanticAuthoritative = 0 OrElse FblintSemanticAnalyzedFile <> RootPath OrElse _
       FblintSemanticSchemaVersion <> "27" OrElse ContractFactsComplete = 0 Then Exit Sub

    Dim As LongInt SymbolId
    Dim As LongInt OwnerId
    Dim As LongInt DeclarationIndex
    Dim As String MessageText
    ReDim As LongInt Counts(0 To UBound(ContractSymbols))

    ' A FIELD is an instance member, unlike a static VAR or nested type symbol.
    ' Final canonical snapshots collapse repeated bindings. Arrays and bitfields
    ' each contribute one declaration; inherited compiler storage contributes
    ' none. Union alternatives count as declared members, not allocated bytes.
    For SymbolId = 1 To UBound(ContractSymbols)
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
               .OriginText <> "source" Then Continue For
            OwnerId = .OwnerId
        End With
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then
            RecordAnalysisFailure "fb-linter: field ownership unavailable for instance-field budget in " + RootPath
            Exit Sub
        End If
        With ContractSymbols(OwnerId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               .OriginText <> "source" Then Continue For
        End With
        Counts(OwnerId) += 1
    Next SymbolId

    For OwnerId = 1 To UBound(ContractSymbols)
        If Counts(OwnerId) <= Options.MaxInstanceFields Then Continue For
        MessageText = "type has " + LTrim(Str(Counts(OwnerId))) + _
            " direct instance fields, exceeding the configured limit of " + _
            LTrim(Str(Options.MaxInstanceFields)) + "."
        DeclarationIndex = ContractSymbols(OwnerId).FirstDeclaration - 1
        If DeclarationIndex >= 0 AndAlso DeclarationIndex < ContractDeclarationCount Then
            ContractReport RootPath, DeclarationIndex, "FBL-DESIGN-004", "design", MessageText
        Else
            MessageText += " No physical type-declaration site was exported."
            ContractReportAt RootPath, RootPath, 0, -1, "FBL-DESIGN-004", "design", MessageText
        End If
    Next OwnerId
End Sub

#EndIf
' end of fb_linter_instance_field_budget.bi
