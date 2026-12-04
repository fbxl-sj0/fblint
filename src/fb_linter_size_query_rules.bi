' Project: fb-linter
' File: fb_linter_size_query_rules.bi
' Purpose: Review the actual operand selected by compiler size queries.
' Responsibilities: Pointer value identities, query input kinds and source sites.
' This file intentionally does NOT scan source lines for LEN or SIZEOF calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SIZE_QUERY_RULES_BI
#Define FB_LINTER_SIZE_QUERY_RULES_BI

Declare Sub RunSizeofExpressionPolicy(ByRef RootPath As String)

Sub RunSizeQueryChecks(ByRef RootPath As String)
    If RuleIsEnabled("FBL428", "type-safety") = 0 Then Exit Sub
    RunSizeofExpressionPolicy RootPath
End Sub

#EndIf
' end of fb_linter_size_query_rules.bi
