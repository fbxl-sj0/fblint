' Project: fb-linter LET checks
' File: fb_linter_let_rules.bi
' Purpose: Dispatch LET rules and retain scalar lifetime eligibility.
' Responsibilities: Compiler symbol attributes and complete AST use guards.
' This file intentionally does NOT parse LET destination spelling or slots.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LET_RULES_BI
#Define FB_LINTER_LET_RULES_BI

Declare Sub RunSemanticLetDestinationChecks(ByRef RootPath As String)
Declare Sub RunSemanticLetUnusedChecks(ByRef RootPath As String)

Function LetUnusedScalar(ByVal SymbolId As LongInt) As Integer
    Dim As LongInt ExcludedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
    If SymbolId <= 0 OrElse SymbolId > FblintSemanticSymbolTypeCapacity Then Return 0
    With FblintSemanticSymbolTypes(SymbolId - 1)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           (.SymbolAttributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.SymbolAttributes And ExcludedAttributes) <> 0 OrElse _
           .HasNonRootBindingReference <> 0 OrElse .HasRootBindingDeclaration = 0 OrElse _
           .RootBindingDeclarationAmbiguous <> 0 OrElse _
           .LetAstReferenceSeen = 0 OrElse .LetAstHasOtherUse <> 0 OrElse _
           .LetAstWriteCount = 0 OrElse FblintSemanticByRefAstFactsInvalid <> 0 Then Return 0
        If (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then Return -1
        Select Case (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK)
        Case 1, 2, 3, 5, 6, 8 To 16
            ' FBC 1.20.4 Boolean/integral/enum/floating types. Dynamic String
            ' assignment/cleanup calls do not yet provide write-only roles.
            Return -1
        End Select
    End With
    Return 0
End Function

Function SemanticLetRulesEnabled() As Integer
    If Options.Profile <> "strict" AndAlso SelectedRuleCount = 0 Then Return 0
    Return (RuleIsEnabled("FBL-ASSIGN-007", "assignment") OrElse _
        RuleIsEnabled("FBL-DATA-008", "data-flow"))
End Function

Sub RunLetRuleChecks(ByRef FilePath As String)
    RunSemanticLetDestinationChecks FilePath
    RunSemanticLetUnusedChecks FilePath
End Sub

#EndIf
' end of fb_linter_let_rules.bi
