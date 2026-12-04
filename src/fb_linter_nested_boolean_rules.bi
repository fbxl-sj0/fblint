' Project: fb-linter
' File: fb_linter_nested_boolean_rules.bi
' Purpose: Dispatch compiler-proved redundant nested branch conditions.
' Responsibilities: Preserve the existing rule entry point and explicit lint gate.
' This file intentionally does NOT parse predicates or infer mutations from names.
#Ifndef FB_LINTER_NESTED_BOOLEAN_RULES_BI
#Define FB_LINTER_NESTED_BOOLEAN_RULES_BI
#Include Once "fb_linter_redundant_conditions.bi"

Sub RunNestedBooleanChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-BOOL-022", "bool") = 0 Then Exit Sub
    NestedConditionCheckRoot RootPath
End Sub
#EndIf
' end of fb_linter_nested_boolean_rules.bi
