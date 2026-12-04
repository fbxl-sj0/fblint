' Project: fb-linter compiler integration
' File: fb_linter_semantic_select_inputs.bi
' Purpose: Validate complete SELECT CASE grammar observations.
' Responsibilities: Invoke the shared bounded index before consumer acceptance.
' This file intentionally does NOT infer comparison coverage or report lint findings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_SELECT_INPUTS_BI
#Define FB_LINTER_SEMANTIC_SELECT_INPUTS_BI
#Include Once "fb_linter_select_inputs.bi"

Function Schema27ValidateSelectInputs() As Integer
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    Dim As LongInt GroupCount, ClauseCount, AlternativeCount, WorkLeft = SELECT_INPUT_WORK_LIMIT
    Return IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft)
End Function

#EndIf
' end of fb_linter_semantic_select_inputs.bi
