' Project: fb-linter embedded policies
' File: fb_linter_framebuffer_policy_rules.bi
' Purpose: Review declared framebuffer storage against embedded memory limits.
' Responsibilities: Actual variable and field bindings with compiler-owned sites.
' This file intentionally does NOT estimate pixel layouts from identifier spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FRAMEBUFFER_POLICY_RULES_BI
#Define FB_LINTER_FRAMEBUFFER_POLICY_RULES_BI

Private Function RuntimePlatformStageFramebuffers(SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If TargetInList("embedded,nuttx") = 0 OrElse RuleIsEnabled("FBL771", "embedded") = 0 Then Return -1
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        FailureText = "framebuffer declaration inputs are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Inputs(Slot)
            Dim As LongInt ClassId = Schema27Number(.SymbolRow, 3)
            If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Continue For
            If InStr(UCase(Schema27Value(.SymbolRow, 2)), "FRAMEBUFFER") = 0 Then Continue For
            ' The name selects a documented memory-review convention. The
            ' declaration and bound storage type come from the compiler;
            ' references, strings and procedure names do not select storage.
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(.SourceId)), Schema27Value(.PropertyRow, 3))
            If Schema27Value(LocationRow, 11) <> "mapped" Then
                Dim As LongInt OriginRow = Schema27Find("MR", "symbol", Schema27Value(.PropertyRow, 2), Schema27Value(.PropertyRow, 3))
                Dim As String MacroText
                If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) = 0 Then Return 0
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Return 0
            If ProjectIndexPathIsSystemInclude(Site.Path) Then Continue For
            PrivateUseAppend Pending(), PendingCount, Site, "FBL771", _
                "Compiler-declared framebuffer storage should be reviewed against embedded memory limits.", WorkLeft
        End With
    Next Slot
    Return WorkLeft >= 0
End Function

#EndIf
' end of fb_linter_framebuffer_policy_rules.bi
