' Project: fb-linter string literal policy selection
' File: fb_linter_string_literal_rules.bi
' Purpose: Keep original literal preferences and their precedence explicit.
' Responsibilities: Existing initializer defaults and directly selected style policies.
' This file intentionally does NOT scan quotes, evaluate directives or infer expression ranges.
#Ifndef FB_LINTER_STRING_LITERAL_RULES_BI
#Define FB_LINTER_STRING_LITERAL_RULES_BI

Function StringLiteralRuleOptions(ByRef CheckInitializer As Integer, _
    ByRef CheckSameLine As Integer, ByRef CheckContinued As Integer, _
    ByRef CheckExplicit As Integer) As Integer

    CheckInitializer = RuleIsEnabled("FBL-STR-018", "str")
    CheckSameLine = 0
    CheckContinued = 0
    CheckExplicit = 0
    If SelectedRuleCount > 0 Then
        CheckExplicit = RuleIsEnabled("FBL-STYLE-009", "style")
    End If
    If CheckExplicit = 0 AndAlso _
       (Options.Profile = "style" OrElse SelectedRuleCount > 0) Then
        CheckSameLine = RuleIsEnabled("FBL-STYLE-007", "style")
        CheckContinued = RuleIsEnabled("FBL-STYLE-008", "style")
    End If
    Return (CheckInitializer <> 0 OrElse CheckSameLine <> 0 OrElse _
        CheckContinued <> 0 OrElse CheckExplicit <> 0)
End Function

#EndIf
' end of fb_linter_string_literal_rules.bi
