' Project: fb-linter source policies
' File: fb_linter_semantic_source_policy.bi
' Purpose: Identify SDK sources used by the selected compiler invocation.
' Responsibilities: Compiler-adjacent headers and the configured SDK prefix.
' This file intentionally does NOT classify application include directories as SDKs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_SOURCE_POLICY_BI
#Define FB_LINTER_SEMANTIC_SOURCE_POLICY_BI

Private Function CompilerPolicySdkSource(ByRef SourcePath As String) As Integer
    If ProjectIndexPathIsSystemInclude(SourcePath) Then Return -1
    Dim As String SourceKey = ComparablePath(SourcePath)
    Dim As String IncludePaths(0 To 1)
    IncludePaths(0) = FblintFindCompilerIncludePath(FblintSemanticCachedCompiler)
    If Len(Options.CompilerPrefix) Then IncludePaths(1) = JoinPath(Options.CompilerPrefix, "inc")
    For Slot As Integer = 0 To 1
        If Len(IncludePaths(Slot)) = 0 Then Continue For
        ' The final separator prevents an adjacent directory such as inc-old
        ' from being classified as the compiler's include directory.
        Dim As String IncludeKey = ComparablePath(JoinPath(IncludePaths(Slot), "_"))
        IncludeKey = Left(IncludeKey, Len(IncludeKey) - 1)
        If StartsWithText(SourceKey, IncludeKey) Then Return -1
    Next Slot
    Return 0
End Function

#EndIf
' end of fb_linter_semantic_source_policy.bi
