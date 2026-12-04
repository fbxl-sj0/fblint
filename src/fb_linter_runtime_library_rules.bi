' Project: fb-linter runtime platform policies
' File: fb_linter_runtime_library_rules.bi
' Purpose: Review accepted external library requests on constrained targets.
' Responsibilities: Compiler header receipts and actual source revision checks.
' This file intentionally does NOT scan directive spelling or resolve installed libraries.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RUNTIME_LIBRARY_RULES_BI
#Define FB_LINTER_RUNTIME_LIBRARY_RULES_BI
#Include Once "fb_linter_semantic_source_policy.bi"

Private Function RuntimePlatformLibraryTarget() As Integer
    Return TargetInList("js,android,wii,xbox,dos,nuttx,embedded")
End Function

Private Function RuntimePlatformStageLibraries(SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer CheckTarget = RuntimePlatformLibraryTarget() AndAlso RuleIsEnabled("FBL754", "portability")
    Dim As Integer CheckPortable = PortableRulesEnabled() AndAlso RuleIsEnabled("FBL930", "bindings")
    If CheckTarget = 0 AndAlso CheckPortable = 0 Then Return -1
    Dim As SourceHeaderPolicy Policies()
    If IndexSourceHeaderPolicies(Policies()) = 0 Then FailureText = "runtime library header inputs are incomplete": Return 0
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(HEADER_LIBRARY_PREFIX)) = HEADER_LIBRARY_PREFIX Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As String RequestKind = FblintTsvField(Payload, 1)
            If CheckPortable OrElse RequestKind = "inclib" Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", FblintTsvField(Payload, 0), KeyText)
                If Schema27Value(LocationRow, 11) <> "mapped" Then
                    Dim As LongInt OriginRow = Schema27Find("MR", "symbol", Schema27Value(RowIndex, 2), KeyText)
                    Dim As String MacroText
                    If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) = 0 Then Return 0
                End If
                Dim As FormalSpanFinding Site
                Dim As String AnchorText
                If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                    FileCount, WorkLeft, FailureText) = 0 Then Return 0
                ' SDK headers express the compiler's platform bindings. This
                ' policy concerns external requests in the user's source tree.
                If CompilerPolicySdkSource(Site.Path) = 0 Then
                    If CheckTarget AndAlso RequestKind = "inclib" Then _
                        PrivateUseAppend Pending(), PendingCount, Site, "FBL754", "Accepted external library request requires availability on the selected target.", WorkLeft
                    If CheckPortable Then _
                        PrivateUseAppend Pending(), PendingCount, Site, "FBL930", "Accepted external library or search-path request requires a portable target binding policy.", WorkLeft
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return WorkLeft >= 0
End Function

#EndIf
' end of fb_linter_runtime_library_rules.bi
