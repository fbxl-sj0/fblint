' Project: fb-linter shared check core
' File: fb_linter_engines.bi
' Purpose: Select lint, stateful analysis or their compatibility combination.
' Responsibilities: Immutable product defaults, rule ownership and dispatch gates.
' This file intentionally does NOT parse source, prove facts or publish findings.
'
' Lint still consumes compiler types, bindings and local semantic patterns.
' The analyzer owns the reviewed stateful providers. Mixed providers may run
' for either product; individual diagnostic ownership remains authoritative.
' Options are frozen before workers start, so engine selection requires no
' mutable per-check state and is safe for physical-source worker captures.
#Ifndef FB_LINTER_ENGINES_BI
#Define FB_LINTER_ENGINES_BI

Const FBLINT_ENGINE_LINT As Integer = 1
Const FBLINT_ENGINE_ANALYZE As Integer = 2
' Mixed providers accept either bit; the diagnostic registry owns each ID.
Const FBLINT_ENGINE_ALL As Integer = FBLINT_ENGINE_LINT Or FBLINT_ENGINE_ANALYZE

' Product names share one built image. Initialize these once, before parsing
' options or starting workers. The compatibility name retains combined checks.
Dim Shared ProductName As String
Dim Shared ProductDefaultEngine As String
Declare Function FileNameOnly(ByRef PathIn As String) As String

Sub FblintInitializeProduct()
    Dim As String ProgramPath = Command(0)
    Dim As String LeafName = LCase(FileNameOnly(ProgramPath))
    Select Case LeafName
    Case "fb_lint", "fb_lint.exe", "fb-lint", "fb-lint.exe"
        ProductName = "fb-lint": ProductDefaultEngine = "lint"
    Case "fb_analyzer", "fb_analyzer.exe", "fb-analyzer", "fb-analyzer.exe"
        ProductName = "fb-analyzer": ProductDefaultEngine = "analyze"
    Case Else
        ProductName = "fb-linter": ProductDefaultEngine = "all"
    End Select
End Sub

#Include Once "fb_linter_check_catalog.bi"

Function FblintRuleIsAnalyzer(ByRef RuleId As String) As Integer
    Return InStr(FBLINT_ANALYZER_RULES, "|" + UCase(RuleId) + "|") > 0
End Function

' Adopted policy checks must retain their opt-in contract even if a provider
' forgets its local early exit. This also protects cached finding publication.
' Older checks retain their existing provider-specific profile decisions.
Function FblintRuleRequiresSelection(ByRef RuleId As String) As Integer
    Return InStr(FBLINT_EXPLICIT_RULES, "|" + UCase(RuleId) + "|") > 0
End Function

Function FblintEngineAllowsRule(ByRef RuleId As String) As Integer
    If Options.Engine = "all" Then Return -1
    Select Case Options.Engine
    Case "analyze": Return FblintRuleIsAnalyzer(RuleId)
    Case "lint": Return FblintRuleIsAnalyzer(RuleId) = 0
    End Select
    Return 0
End Function

Function FblintEngineAllowsCheck(ByVal EngineMask As Integer) As Integer
    Select Case Options.Engine
    Case "all": Return -1
    Case "lint": Return (EngineMask And FBLINT_ENGINE_LINT) <> 0
    Case "analyze": Return (EngineMask And FBLINT_ENGINE_ANALYZE) <> 0
    End Select
    Return 0
End Function

Sub FblintSetEngine(ByRef EngineText As String)
    Dim As String Normalized = LCase(Trim(EngineText))
    If Normalized <> "lint" AndAlso Normalized <> "analyze" AndAlso Normalized <> "all" Then
        Print ProductName + ": --engine requires lint, analyze or all"
        End 2
    End If
    Options.Engine = Normalized
End Sub

' The existing wrapper retains context-cache ownership, suppression replay and
' profiling. Skip an entire provider before it allocates or walks a graph.
#Macro FblintRunEngineCheck(CheckProcedure, RootPath, EngineMask)
    If FblintEngineAllowsCheck(EngineMask) Then
        FblintRunContextRule(CheckProcedure, RootPath)
    End If
#EndMacro

' The provider owns diagnostic completeness, failed-lookup spelling and source
' points. Enter the same cache/profiling boundary without accepting failed AST
' facts, or weakening the model requirement for any other provider.
#Macro FblintRunDiagnosticEngineCheck(CheckProcedure, RootPath, EngineMask)
    If FblintEngineAllowsCheck(EngineMask) Then
        FblintRunContextProvider(CheckProcedure, RootPath)
    End If
#EndMacro

#Endif
' end of fb_linter_engines.bi
