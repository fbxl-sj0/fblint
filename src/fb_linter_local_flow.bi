' Project: fb-linter local control-flow compatibility
' File: fb_linter_local_flow.bi
' Purpose: Route the former local-flow entry point to compiler reachability.
' Responsibilities: Preserve the entry point without source termination guesses.
' This file intentionally does NOT parse statements or implement a second CFG.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LOCAL_FLOW_BI
#Define FB_LINTER_LOCAL_FLOW_BI

Declare Sub RunCompilerReachabilityChecks(ByRef RootPath As String)

Sub RunLocalFlowRuleChecks(ByRef FilePath As String)
    RunCompilerReachabilityChecks FilePath
End Sub

#EndIf
' end of fb_linter_local_flow.bi
