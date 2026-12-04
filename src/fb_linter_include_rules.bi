' Project: fb-linter
' File: fb_linter_include_rules.bi
' Purpose: Route include review to the compiler-owned invocation stream.
' Responsibilities: Explicit repeatable-header globs and native dispatch.
' This file intentionally does NOT scan source or infer active include paths.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INCLUDE_RULES_BI
#Define FB_LINTER_INCLUDE_RULES_BI

Function IncludeIsRepeatable(ByRef IncludeText As String) As Integer
    For PatternIndex As Integer = 0 To RepeatableIncludePatternCount - 1
        If PathMatchesExclude(IncludeText, RepeatableIncludePatterns(PatternIndex)) Then Return -1
    Next PatternIndex
    Return 0
End Function

Declare Sub RunNativeIncludeRuleChecks(ByRef RootPath As String)

Sub RunIncludeRuleChecks(ByRef FilePath As String)
    RunNativeIncludeRuleChecks FilePath
End Sub

#EndIf
' end of fb_linter_include_rules.bi
