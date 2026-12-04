' Project: fb-linter selected runtime policies
' File: fb_linter_runtime_platform_rules.bi
' Purpose: Review actual runtime dependencies against the selected target policy.
' Responsibilities: Runtime identities, selected calls and verified source sites.
' This file intentionally does NOT infer dependencies from identifier spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RUNTIME_PLATFORM_RULES_BI
#Define FB_LINTER_RUNTIME_PLATFORM_RULES_BI

#Include Once "fb_linter_tcp_options.bi"
#Include Once "fb_linter_runtime_library_rules.bi"
#Include Once "fb_linter_framebuffer_policy_rules.bi"
#Include Once "fb_linter_error_policy_rules.bi"

' -------------------------------------------------------------------------
' Selected runtime identities
' -------------------------------------------------------------------------

Private Function RuntimePlatformMouseWarp(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Ordinal As Integer = 0 To 1
        Dim As LongInt ValueId = MemorySemanticUnwrap(MemorySizeArgument(CallId, Ordinal, WorkLeft), WorkLeft)
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(ValueId, Magnitude, NegativeValue) = 0 Then Return -1
        ' rtl-gfx.bas uses signed LONG minimum for an omitted coordinate.
        ' Visibility and clipping changes alone do not request cursor warping.
        If NegativeValue = 0 OrElse Magnitude <> 2147483648ULL Then Return -1
    Next Ordinal
    Return 0
End Function

Private Sub RuntimePlatformStage(ByVal CallId As LongInt, ByVal ScreenObserved As Integer, _
    ByRef RuntimeText As String, ByRef Site As FormalSpanFinding, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt)
    If RuntimeText = "fb_Shell" Then
        If RuleIsEnabled("FBL102", "security") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL102", "Selected Shell execution should be isolated and checked.", WorkLeft
        If TargetLacksProcessSupport() AndAlso RuleIsEnabled("FBL700", "platform") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL700", "Selected target may not support the compiler-selected shell runtime.", WorkLeft
    End If
    Select Case RuntimeText
    Case "fb_FileOpenTcp", "fb_FileOpenTcpServer"
        If TargetLacksTcpSupport() AndAlso RuleIsEnabled("FBL701", "platform") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL701", "Selected target may not support the compiler-selected TCP OPEN runtime.", WorkLeft
        If RuleIsEnabled("FBL702", "networking") OrElse RuleIsEnabled("FBL703", "networking") Then _
            TcpOptionsStage CallId, RuntimeText, Site, Pending(), PendingCount, WorkLeft
    Case "fb_ThreadCreate", "fb_MutexCreate", "fb_MutexDestroy", "fb_MutexLock", "fb_MutexUnlock"
        If TargetLacksThreadSupport() AndAlso RuleIsEnabled("FBL710", "platform") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL710", "Selected target may not support the compiler-selected thread or mutex runtime.", WorkLeft
    Case "fb_FileOpen", "fb_FileOpenEncod", "fb_FileOpenShort", "fb_FileOpenQB"
        If TargetHasLimitedFilesystem() AndAlso RuleIsEnabled("FBL720", "platform") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL720", "Selected target may not support the compiler-selected filesystem OPEN runtime.", WorkLeft
    Case "fb_GfxScreen", "fb_GfxScreenQB", "fb_GfxScreenRes", "fb_GfxPageSet"
        If TargetIsNotDesktopGraphics() AndAlso RuleIsEnabled("FBL730", "platform") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL730", "Selected target may not support the compiler-selected desktop graphics mode runtime.", WorkLeft
    Case "fb_GetMouse", "fb_GetMouse64", "fb_SetMouse", "fb_Multikey", "fb_Inkey", "fb_InkeyQB"
        If TargetIsNotDesktopGraphics() AndAlso RuleIsEnabled("FBL731", "platform") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL731", "Selected target may not support the compiler-selected desktop keyboard or mouse runtime.", WorkLeft
    Case "fb_GfxBload", "fb_GfxBloadQB", "fb_Beep", "fb_sfxSound", "fb_sfxSoundLegacy2", "fb_sfxSoundChannel"
        If EmbeddedRulesEnabled() AndAlso RuleIsEnabled("FBL740", "platform") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL740", "Selected sound or asset runtime should provide target and test fallbacks.", WorkLeft
    Case "fb_GetEnviron", "fb_SetEnviron"
        If PortableRulesEnabled() AndAlso RuleIsEnabled("FBL750", "platform") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL750", "Environment variables may not exist on the selected target.", WorkLeft
    Case "fb_DylibLoad"
        If RuntimePlatformLibraryTarget() AndAlso RuleIsEnabled("FBL754", "portability") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL754", "Selected dynamic library load requires availability on the selected target.", WorkLeft
    Case "fb_End"
        If TargetInList("android,js") AndAlso RuleIsEnabled("FBL780", "mobile-js") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL780", "Selected program termination should map to the app or browser lifecycle.", WorkLeft
    Case "fb_ConsoleInput", "fb_LineInput", "fb_LineInputWstr"
        If TargetInList("android,js") AndAlso RuleIsEnabled("FBL781", "mobile-js") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL781", "Selected blocking console input should map to the app or browser input model.", WorkLeft
    Case "fb_Command"
        If TargetInList("dos,wii,xbox") AndAlso RuleIsEnabled("FBL790", "retro-target") Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL790", "Selected command-line query requires argument support on this target.", WorkLeft
    Case "fb_ErrorResumeNext"
        If RuleIsEnabled("FBL-ERR-007", "err") Then PrivateUseAppend Pending(), PendingCount, Site, "FBL-ERR-007", _
            "Selected RESUME NEXT continues after the failed operation; review whether the handler restored the required state.", WorkLeft
    Case "fb_ErrorSetNum"
        If RuleIsEnabled("FBL-ERR-008", "err") AndAlso RuntimeErrorManualAssignment(CallId, WorkLeft) Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL-ERR-008", "Compiler-selected manual ERR assignment should follow a documented error range policy.", WorkLeft
    End Select
    If RuntimeText = "fb_GfxScreen" OrElse RuntimeText = "fb_GfxScreenQB" Then
        Dim As ULongInt ModeValue
        If RuleIsEnabled("FBL734", "graphics") AndAlso FileCallInteger(CallId, 0, ModeValue, WorkLeft) AndAlso ModeValue = 13 Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL734", "Compiler-selected legacy graphics mode 13 should have target fallbacks.", WorkLeft
    End If
    If RuntimeText = "fb_GfxScreenRes" AndAlso RuleIsEnabled("FBL733", "graphics") AndAlso ScreenObserved = 0 Then
        If FileStatusDiscarded(CallId, WorkLeft) Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL733", "Selected ScreenRes result is discarded without a compiler-selected screen state observation in this routine.", WorkLeft
    End If
    If RuntimeText = "fb_SetMouse" AndAlso TargetIsNotDesktopGraphics() AndAlso RuleIsEnabled("FBL737", "graphics") Then
        If RuntimePlatformMouseWarp(CallId, WorkLeft) Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL737", "Selected target may not support the compiler-selected cursor position request.", WorkLeft
    End If
    If RuntimeText = "fb_GfxScreenRes" AndAlso TargetInList("embedded,nuttx") AndAlso RuleIsEnabled("FBL771", "embedded") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL771", "Selected ScreenRes framebuffer should be reviewed against embedded memory limits.", WorkLeft
End Sub

Private Function RuntimePlatformRelevant(ByRef RuntimeText As String) As Integer
    Select Case RuntimeText
    Case "fb_Shell"
        Return RuleIsEnabled("FBL102", "security") OrElse (TargetLacksProcessSupport() AndAlso RuleIsEnabled("FBL700", "platform"))
    Case "fb_FileOpenTcp", "fb_FileOpenTcpServer"
        Return RuleIsEnabled("FBL702", "networking") OrElse RuleIsEnabled("FBL703", "networking") OrElse _
            (TargetLacksTcpSupport() AndAlso RuleIsEnabled("FBL701", "platform"))
    Case "fb_ThreadCreate", "fb_MutexCreate", "fb_MutexDestroy", "fb_MutexLock", "fb_MutexUnlock"
        Return TargetLacksThreadSupport() AndAlso RuleIsEnabled("FBL710", "platform")
    Case "fb_FileOpen", "fb_FileOpenEncod", "fb_FileOpenShort", "fb_FileOpenQB"
        Return TargetHasLimitedFilesystem() AndAlso RuleIsEnabled("FBL720", "platform")
    Case "fb_GfxScreen", "fb_GfxScreenQB"
        Return RuleIsEnabled("FBL734", "graphics") OrElse (TargetIsNotDesktopGraphics() AndAlso RuleIsEnabled("FBL730", "platform"))
    Case "fb_GfxScreenRes"
        Return RuleIsEnabled("FBL733", "graphics") OrElse (TargetIsNotDesktopGraphics() AndAlso RuleIsEnabled("FBL730", "platform")) OrElse _
            (TargetInList("embedded,nuttx") AndAlso RuleIsEnabled("FBL771", "embedded"))
    Case "fb_GfxPageSet"
        Return TargetIsNotDesktopGraphics() AndAlso RuleIsEnabled("FBL730", "platform")
    Case "fb_SetMouse"
        Return TargetIsNotDesktopGraphics() AndAlso (RuleIsEnabled("FBL731", "platform") OrElse RuleIsEnabled("FBL737", "graphics"))
    Case "fb_GetMouse", "fb_GetMouse64", "fb_Multikey", "fb_Inkey", "fb_InkeyQB"
        Return TargetIsNotDesktopGraphics() AndAlso RuleIsEnabled("FBL731", "platform")
    Case "fb_GfxBload", "fb_GfxBloadQB", "fb_Beep", "fb_sfxSound", "fb_sfxSoundLegacy2", "fb_sfxSoundChannel"
        Return EmbeddedRulesEnabled() AndAlso RuleIsEnabled("FBL740", "platform")
    Case "fb_GetEnviron", "fb_SetEnviron"
        Return PortableRulesEnabled() AndAlso RuleIsEnabled("FBL750", "platform")
    Case "fb_DylibLoad"
        Return RuntimePlatformLibraryTarget() AndAlso RuleIsEnabled("FBL754", "portability")
    Case "fb_End"
        Return TargetInList("android,js") AndAlso RuleIsEnabled("FBL780", "mobile-js")
    Case "fb_ConsoleInput", "fb_LineInput", "fb_LineInputWstr"
        Return TargetInList("android,js") AndAlso RuleIsEnabled("FBL781", "mobile-js")
    Case "fb_Command"
        Return TargetInList("dos,wii,xbox") AndAlso RuleIsEnabled("FBL790", "retro-target")
    Case "fb_ErrorResumeNext": Return RuleIsEnabled("FBL-ERR-007", "err")
    Case "fb_ErrorSetNum": Return RuleIsEnabled("FBL-ERR-008", "err")
    End Select
    Return 0
End Function

' -------------------------------------------------------------------------
' Bounded traversal and atomic publication
' -------------------------------------------------------------------------

Private Function RuntimePlatformLocation(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef LocationRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer Generated
    If Snapshot.Nodes(Slot).ExpressionId > 0 Then _
        Return NativeSecurityCallLocation(Snapshot, Slot, LocationRow, Generated, WorkLeft, FailureText)
    ' Builtin result adaptation can put a runtime CALL under descriptor or
    ' conversion nodes without a separate parsed CALL observation. Its OWN
    ' receipt still identifies the accepted statement. Dependency policy
    ' concerns that actual runtime, so the statement is a sufficient site.
    Dim As String NodeText = Schema27Value(Snapshot.Nodes(Slot).RowIndex, 1)
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "node", NodeText), 3)
    If Schema27Find("ST", StatementText) = 0 Then FailureText = "runtime dependency has no compiler statement owner": Return 0
    LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
    If LocationRow > 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" Then Return -1
    Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementText, "start")
    Dim As String MacroText
    Return DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1)
End Function

Sub RunSemanticRuntimePlatformChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticRuntimePlatformRulesEnabled() = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    If ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: runtime platform rules require complete selected calls for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "statement-opening-tokens") = 0 Then
            RecordAnalysisFailure "fb-linter: runtime platform call origins are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    If RuntimePlatformStageLibraries(SourceBytes(), VerifiedFiles(), FileCount, Pending(), PendingCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If RuntimePlatformStageFramebuffers(SourceBytes(), VerifiedFiles(), FileCount, Pending(), PendingCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If RuntimeErrorStageHandlers(SourceBytes(), VerifiedFiles(), FileCount, Pending(), PendingCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte ScreenObserved()
    ReDim ScreenObserved(0 To UBound(ContractSymbols))
    If RuleIsEnabled("FBL733", "graphics") Then
        For Slot As LongInt = 1 To Snapshot.NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt NodeId = Schema27Number(Snapshot.Nodes(Slot).RowIndex, 1)
            If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
            Dim As String RuntimeText = FileCallRuntime(NodeId)
            Select Case RuntimeText
            Case "fb_GfxScreenPtr", "fb_GfxScreenInfo32", "fb_GfxScreenInfo64"
                Dim As LongInt OwnerId = ContractNodes(NodeId).OwnerId
                If OwnerId > 0 AndAlso OwnerId <= UBound(ScreenObserved) Then ScreenObserved(OwnerId) = 1
            End Select
        Next Slot
    End If
    For Slot As LongInt = 1 To Snapshot.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt NodeId = Schema27Number(Snapshot.Nodes(Slot).RowIndex, 1)
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId)
        If RuntimePlatformRelevant(RuntimeText) = 0 Then Continue For
        If RuntimeText = "fb_End" AndAlso ContractNodes(NodeId).BodyScaffold Then Continue For
        If Snapshot.Nodes(Slot).SourceAmbiguous Then FailureText = "runtime platform call has ambiguous source observations": Exit For
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Snapshot, Slot, LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As LongInt OwnerId = ContractNodes(NodeId).OwnerId
        Dim As Integer HasScreenObservation
        If OwnerId > 0 AndAlso OwnerId <= UBound(ScreenObserved) Then HasScreenObservation = ScreenObserved(OwnerId)
        RuntimePlatformStage NodeId, HasScreenObservation, RuntimeText, Site, Pending(), PendingCount, WorkLeft
    Next Slot
    If WorkLeft < 0 Then FailureText = "runtime platform traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To PendingCount - 1
        With Pending(Index)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Index
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: runtime platform publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Index As LongInt = 0 To PendingCount - 1
        With Pending(Index)
            Dim As String CategoryText = "platform"
            Select Case .RuleId
            Case "FBL102": CategoryText = "security"
            Case "FBL702", "FBL703": CategoryText = "networking"
            Case "FBL754": CategoryText = "portability"
            Case "FBL930": CategoryText = "bindings"
            Case "FBL780", "FBL781": CategoryText = "mobile-js"
            Case "FBL790": CategoryText = "retro-target"
            Case "FBL771": CategoryText = "embedded"
            Case "FBL-ERR-004", "FBL-ERR-005", "FBL-ERR-007", "FBL-ERR-008": CategoryText = "err"
            Case "FBL733", "FBL734", "FBL737": CategoryText = "graphics"
            End Select
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Index
End Sub

#EndIf
' end of fb_linter_runtime_platform_rules.bi
