' Project: fb-linter compiler-owned design policies
' File: fb_linter_public_method_budget.bi
' Purpose: Measure the direct public callable API of each source-defined type.
' Responsibilities: Canonical ownership, visibility, budgets and honest locations.
' This file intentionally does NOT infer ownership from names or count inheritance.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_PUBLIC_METHOD_BUDGET_BI
#Define FB_LINTER_PUBLIC_METHOD_BUDGET_BI

' -------------------------------------------------------------------------
' Direct callable API budget
' -------------------------------------------------------------------------

Sub RunPublicMethodBudgetChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-DESIGN-010", "design") = 0 OrElse _
       Options.MaxPublicMethods = 0 Then Exit Sub
    If Options.SemanticAnalysis = 0 Then Exit Sub

    ' Older exports can leave a real method's parent at zero. That is not
    ' proof that the type has no methods. Fail the requested analysis instead
    ' of inventing ownership from a qualified source or mangled linker name.
    If FblintSemanticAuthoritative = 0 OrElse FblintSemanticAnalyzedFile <> RootPath OrElse _
       FblintSemanticSchemaVersion <> "27" OrElse ContractFactsComplete = 0 Then
        ' Optional style lint still works on fragments and without a compiler.
        ' An explicitly selected budget must not pretend missing facts are zero.
        If SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: public-method budgets require validated schema 27 ownership for " + RootPath
        Exit Sub
    End If

    Dim As LongInt SymbolId
    Dim As LongInt OwnerId
    Dim As LongInt DeclarationIndex
    Dim As String MessageText
    ReDim As LongInt Counts(0 To UBound(ContractSymbols))

    ' CaptureSemanticContracts retains only the final canonical T snapshot
    ' for each ID. Prototype/body observations therefore count once, while
    ' overloads and getter/setter procedures retain their distinct IDs.
    For SymbolId = 1 To UBound(ContractSymbols)
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               .OriginText <> "source" OrElse .VisibilityText <> "public" Then Continue For
            Select Case .ProcedureKind
            Case "sub", "function", "property-get", "property-set"
            Case Else
                Continue For
            End Select
            OwnerId = .OwnerId
            ' G identifies an actual receiver without interpreting raw compiler
            ' attribute bits. Structural metadata does not depend on AST codes.
            If .ReceiverParameterId > 0 AndAlso _
               (OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols)) Then
                RecordAnalysisFailure "fb-linter: method ownership unavailable for public-method budget in " + RootPath
                Exit Sub
            End If
        End With
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Continue For
        With ContractSymbols(OwnerId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               .OriginText <> "source" Then Continue For
        End With
        Counts(OwnerId) += 1
    Next SymbolId

    For OwnerId = 1 To UBound(ContractSymbols)
        If Counts(OwnerId) <= Options.MaxPublicMethods Then Continue For
        MessageText = "type " + ContractSymbols(OwnerId).NameText + " has " + _
            LTrim(Str(Counts(OwnerId))) + " direct public methods, exceeding the configured limit of " + _
            LTrim(Str(Options.MaxPublicMethods)) + "; consider a smaller public API."
        DeclarationIndex = ContractSymbols(OwnerId).FirstDeclaration - 1
        If DeclarationIndex >= 0 AndAlso DeclarationIndex < ContractDeclarationCount Then
            ' B declaration spans were validated by the compiler reader. Do
            ' not reparse a physical name: expansions and encoded prefixes can
            ' differ from the final symbol spelling without changing identity.
            ContractReport RootPath, DeclarationIndex, "FBL-DESIGN-010", "design", MessageText
        Else
            MessageText += " No physical type-declaration site was exported."
            ContractReportAt RootPath, RootPath, 0, -1, "FBL-DESIGN-010", "design", MessageText
        End If
    Next OwnerId
End Sub

#EndIf
' end of fb_linter_public_method_budget.bi
