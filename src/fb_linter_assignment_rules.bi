' Project: fb-linter assignment checks
' File: fb_linter_assignment_rules.bi
' Purpose: Dispatch compiler-owned assignment rule consumers.
' Responsibilities: Reciprocal copies, numeric hints and self-assignment checks.
' This file intentionally does NOT scan assignment spelling or resolve names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ASSIGNMENT_RULES_BI
#Define FB_LINTER_ASSIGNMENT_RULES_BI
Declare Sub RunSemanticSelfAssignmentChecks(ByRef RootPath As String)
Declare Sub RunSemanticNumericAssignmentChecks(ByRef RootPath As String)
Declare Sub RunSemanticAssignmentSequenceChecks(ByRef RootPath As String)
Declare Sub RunSemanticManualSwapChecks(ByRef RootPath As String)

Sub RunAssignmentRuleChecks(ByRef FilePath As String)
    RunSemanticSelfAssignmentChecks FilePath
    RunSemanticNumericAssignmentChecks FilePath
    RunSemanticAssignmentSequenceChecks FilePath
    RunSemanticManualSwapChecks FilePath
End Sub

#EndIf
' end of fb_linter_assignment_rules.bi
