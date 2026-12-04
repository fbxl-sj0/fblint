' Project: fb-linter
' -----------------
'
' File: fb_linter_context_rule_cache.bi
' Targets: Default FreeBASIC dialect on every host supported by fb-linter.
'
' Purpose:
'
'     Reuse immutable whole-context rule findings across source inputs.
'
' Responsibilities:
'
'     - bounded finding capture and exact deduplication
'     - per-file suppression replay
'     - context-cache timing and fallback accounting
'
' Module API:
'
'     ScanSourceFile begins and finishes each file through this module. AddFinding
'     offers enabled findings to its capture hook while a context rule is active.
'
' Assumptions:
'
'     The main thread owns this cache and the validated schema-27 model. The
'     bounded compiler worker never reads either one. A cache is eligible only
'     while one validated schema-27 model remains immutable. Dialect: default
'     FreeBASIC. Target: the host running fb-linter.
'
' This file intentionally does NOT contain:
'
'     - per-file parser or semantic-contract caches
'     - compiler process control
'     - diagnostic output formatting
'
' A --semantic-root invocation owns one validated schema-27 model. Rules in the
' context cache consume only that immutable model, so running them again for
' every included file repeats the same work. Findings are captured before line
' suppressions, then replayed while each physical file owns its suppression
' state. This preserves both narrow suppressions and unused-suppression reports.
'
#Ifndef FB_LINTER_CONTEXT_RULE_CACHE_BI
#Define FB_LINTER_CONTEXT_RULE_CACHE_BI

' -------------------------------------------------------------------------
' Bounded process-owned cache state
' -------------------------------------------------------------------------

Const CONTEXT_RULE_CACHE_FINDING_LIMIT As LongInt = 65536
Const CONTEXT_RULE_CACHE_TEXT_LIMIT As LongInt = 32 * 1024 * 1024
Const CONTEXT_RULE_CACHE_HASH_SIZE As Integer = 65536
Const CONTEXT_RULE_CACHE_FNV_OFFSET As ULong = 2166136261
Const CONTEXT_RULE_CACHE_FNV_PRIME As ULong = 16777619

' Shared state boundary
'
' One command's main thread owns this bounded cache from the semantic-root
' input through final replay. No worker thread or second linter instance
' shares it.
'
Dim Shared ContextRuleCacheFindings() As LintFinding
Dim Shared ContextRuleCachePathKeys() As String
Dim Shared ContextRuleCacheNext() As Long
Dim Shared ContextRuleCacheReplayed() As UByte
Dim Shared ContextRuleCacheHashHeads() As Long
Dim Shared As Long ContextRuleCacheFindingCount
Dim Shared As Long ContextRuleCacheCapacity
Dim Shared As LongInt ContextRuleCacheTextBytes
Dim Shared As String ContextRuleCacheDigest
Dim Shared As LongInt ContextRuleCacheIndexNonce
Dim Shared As Integer ContextRuleCacheBuilding
Dim Shared As Integer ContextRuleCacheReady
Dim Shared As Integer ContextRuleCacheCaptureActive
Dim Shared As Integer ContextRuleCacheDisabled
Dim Shared As Integer ContextRuleCacheOverflowed
Dim Shared As Integer ContextRuleCacheFileEligible
Dim Shared As String ContextRuleCacheCurrentPathKey
Dim Shared As String ContextRuleCacheActiveRule
Dim Shared As Integer ContextRuleCacheSavedHonorSuppressions
Dim Shared As Double ContextRuleCacheRuleStartedAt

Dim Shared As Double TimingContextRuleSeconds
Dim Shared As Double TimingContextReplaySeconds
Dim Shared As LongInt ContextRuleCacheBuildCount
Dim Shared As LongInt ContextRuleCacheHitCount
Dim Shared As LongInt ContextRuleCacheStoredFindingTotal
Dim Shared As LongInt ContextRuleCacheOverflowCount

' -------------------------------------------------------------------------
' Cache identity and storage ownership
' -------------------------------------------------------------------------

Sub FblintClearContextRuleCacheStorage()
    Erase ContextRuleCacheFindings
    Erase ContextRuleCachePathKeys
    Erase ContextRuleCacheNext
    Erase ContextRuleCacheReplayed
    Erase ContextRuleCacheHashHeads
    ContextRuleCacheFindingCount = 0
    ContextRuleCacheCapacity = 0
    ContextRuleCacheTextBytes = 0
End Sub

Function FblintContextRuleCacheEligible() As Integer
    If Options.SemanticAnalysis <> 0 AndAlso SelectedRuleCount > 0 AndAlso _
       Options.DuplicateCodeMinStatements > 0 AndAlso RuleIsEnabled("FBL-DESIGN-022", "design") Then Return 0
    If Options.ContextRuleCache = 0 OrElse SourcePathCount < 2 Then Return 0
    If Len(Options.SemanticRoot) = 0 OrElse Len(ContextModelDigest) <> 64 Then Return 0
    If FblintSemanticAuthoritative = 0 OrElse Schema27FactsComplete = 0 Then Return 0
    If FblintSemanticSchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V27 Then Return 0
    If Schema27IndexNonce <= 0 Then Return 0
    Return -1
End Function

Function FblintContextRuleCacheWillRun() As Integer
    ' Call this after FblintContextRuleCacheBeginFile. A ready cache replays
    ' findings without invoking any graph-wide rule, so no background query
    ' should be started for that file.
    If ContextRuleCacheFileEligible <> 0 AndAlso _
       ContextRuleCacheReady <> 0 AndAlso _
       ContextRuleCacheDisabled = 0 Then Return 0
    Return -1
End Function

Sub FblintContextRuleCacheBeginFile(ByRef FilePath As String)
    ContextRuleCacheCaptureActive = 0
    ContextRuleCacheFileEligible = 0
    ContextRuleCacheCurrentPathKey = ComparablePath(FilePath)

    If ContextRuleCacheDisabled <> 0 OrElse _
       FblintContextRuleCacheEligible() = 0 Then Exit Sub

    If ContextRuleCacheReady <> 0 Then
        If ContextRuleCacheDigest = ContextModelDigest AndAlso _
           ContextRuleCacheIndexNonce = Schema27IndexNonce Then
            ContextRuleCacheFileEligible = -1
            ContextRuleCacheHitCount += 1
            Exit Sub
        End If

        FblintClearContextRuleCacheStorage
        ContextRuleCacheReady = 0
    End If

    If ContextRuleCacheBuilding = 0 Then
        ' Several graph-wide passes use the compilation root for diagnostics,
        ' capability checks and physical fallback sites. Inputs may be listed
        ' in any order, so an include seen before the root runs normally and
        ' cannot publish an incomplete cache for the later root scan.
        Dim As String SemanticRootPath = SourceReadPath(Options.SemanticRoot)
        If ContextRuleCacheCurrentPathKey <> ComparablePath(SemanticRootPath) Then _
            Exit Sub

        FblintClearContextRuleCacheStorage
        ReDim ContextRuleCacheHashHeads(0 To CONTEXT_RULE_CACHE_HASH_SIZE - 1)
        ContextRuleCacheDigest = ContextModelDigest
        ContextRuleCacheIndexNonce = Schema27IndexNonce
        ContextRuleCacheBuilding = -1
        ContextRuleCacheBuildCount += 1
    End If

    ContextRuleCacheFileEligible = -1
End Sub

' -------------------------------------------------------------------------
' Exact finding capture
' -------------------------------------------------------------------------

Sub FblintContextRuleCacheHashText(ByRef TextValue As String, _
    ByRef HashValue As ULong)

    For ByteIndex As Integer = 1 To Len(TextValue)
        HashValue = (HashValue Xor CULng(Asc(TextValue, ByteIndex))) * _
            CONTEXT_RULE_CACHE_FNV_PRIME
    Next ByteIndex
    HashValue = (HashValue Xor 255UL) * CONTEXT_RULE_CACHE_FNV_PRIME
End Sub

Function FblintContextRuleCacheHash(ByRef PathKey As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByVal Severity As Integer, _
    ByRef Category As String, ByRef Message As String) As Integer

    Dim As ULong HashValue = CONTEXT_RULE_CACHE_FNV_OFFSET
    FblintContextRuleCacheHashText PathKey, HashValue
    FblintContextRuleCacheHashText RuleId, HashValue
    FblintContextRuleCacheHashText Category, HashValue
    FblintContextRuleCacheHashText Message, HashValue
    HashValue = (HashValue Xor CULng(LineNumber)) * CONTEXT_RULE_CACHE_FNV_PRIME
    HashValue = (HashValue Xor CULng(ColumnNumber)) * CONTEXT_RULE_CACHE_FNV_PRIME
    HashValue = (HashValue Xor CULng(Severity)) * CONTEXT_RULE_CACHE_FNV_PRIME
    Return CInt(HashValue And (CONTEXT_RULE_CACHE_HASH_SIZE - 1))
End Function

Function FblintContextRuleCacheFind(ByRef PathKey As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByVal Severity As Integer, _
    ByRef Category As String, ByRef Message As String, _
    ByVal Bucket As Integer) As Long

    Dim As Long Slot = ContextRuleCacheHashHeads(Bucket) - 1
    Do While Slot >= 0
        With ContextRuleCacheFindings(Slot)
            If ContextRuleCachePathKeys(Slot) = PathKey AndAlso _
               .Line = LineNumber AndAlso .Column = ColumnNumber AndAlso _
               .RuleId = RuleId AndAlso .Severity = Severity AndAlso _
               .Category = Category AndAlso .Message = Message Then Return Slot
        End With
        Slot = ContextRuleCacheNext(Slot) - 1
    Loop
    Return -1
End Function

Sub FblintContextRuleCachePublishOverflowFinding(ByRef FilePath As String, _
    ByRef PathKey As String, ByVal LineNumber As Integer, _
    ByVal ColumnNumber As Integer, ByRef RuleId As String, _
    ByVal Severity As Integer, ByRef Category As String, _
    ByRef Message As String)

    If ContextRuleCacheSavedHonorSuppressions <> 0 Then
        If PathKey = ContextRuleCacheCurrentPathKey Then
            If FindingIsSuppressed(FilePath, LineNumber, RuleId) Then Exit Sub
        ElseIf ConstantIncludedSuppressed(FilePath, LineNumber, RuleId) Then
            Exit Sub
        End If
    End If

    AppendFindingUnchecked FilePath, LineNumber, ColumnNumber, RuleId, _
        Severity, Category, Message
End Sub

Function FblintCaptureContextFinding(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByVal Severity As Integer, _
    ByRef Category As String, ByRef Message As String) As Integer

    If ContextRuleCacheCaptureActive = 0 Then Return 0

    Dim As String PathKey = ComparablePath(FilePath)
    Dim As Integer Bucket = FblintContextRuleCacheHash(PathKey, LineNumber, _
        ColumnNumber, RuleId, Severity, Category, Message)
    If FblintContextRuleCacheFind(PathKey, LineNumber, ColumnNumber, RuleId, _
       Severity, Category, Message, Bucket) >= 0 Then Return -1

    If ContextRuleCacheOverflowed <> 0 Then
        FblintContextRuleCachePublishOverflowFinding FilePath, PathKey, _
            LineNumber, ColumnNumber, RuleId, Severity, Category, Message
        Return -1
    End If

    Dim As LongInt AddedTextBytes = Len(FilePath) + Len(PathKey) + _
        Len(RuleId) + Len(Category) + Len(Message)
    If ContextRuleCacheFindingCount >= CONTEXT_RULE_CACHE_FINDING_LIMIT OrElse _
       AddedTextBytes > CONTEXT_RULE_CACHE_TEXT_LIMIT - _
           ContextRuleCacheTextBytes Then
        ContextRuleCacheOverflowed = -1
        ContextRuleCacheDisabled = -1
        ContextRuleCacheOverflowCount += 1
        FblintContextRuleCachePublishOverflowFinding FilePath, PathKey, _
            LineNumber, ColumnNumber, RuleId, Severity, Category, Message
        Return -1
    End If

    If ContextRuleCacheFindingCount >= ContextRuleCacheCapacity Then
        Dim As Long NewCapacity = ContextRuleCacheCapacity * 2
        If NewCapacity = 0 Then NewCapacity = 64
        If NewCapacity > CONTEXT_RULE_CACHE_FINDING_LIMIT Then _
            NewCapacity = CONTEXT_RULE_CACHE_FINDING_LIMIT
        ReDim Preserve ContextRuleCacheFindings(0 To NewCapacity - 1) As LintFinding
        ReDim Preserve ContextRuleCachePathKeys(0 To NewCapacity - 1) As String
        ReDim Preserve ContextRuleCacheNext(0 To NewCapacity - 1) As Long
        ReDim Preserve ContextRuleCacheReplayed(0 To NewCapacity - 1) As UByte
        ContextRuleCacheCapacity = NewCapacity
    End If

    Dim As Long Slot = ContextRuleCacheFindingCount
    With ContextRuleCacheFindings(Slot)
        .Path = FilePath
        .Line = LineNumber
        .Column = ColumnNumber
        .RuleId = RuleId
        .Severity = Severity
        .Category = Category
        .Message = Message
    End With
    ContextRuleCachePathKeys(Slot) = PathKey
    ContextRuleCacheNext(Slot) = ContextRuleCacheHashHeads(Bucket)
    ContextRuleCacheHashHeads(Bucket) = Slot + 1
    ContextRuleCacheFindingCount += 1
    ContextRuleCacheTextBytes += AddedTextBytes
    ContextRuleCacheStoredFindingTotal += 1
    Return -1
End Function

' -------------------------------------------------------------------------
' Rule dispatch and per-file replay
' -------------------------------------------------------------------------

Function FblintContextRuleBegin(ByRef RootPath As String, _
    ByVal RuleName As String) As Integer
    Dim As String ProgressPhase = "context-rule", ProgressStatus
    If ContextRuleCacheFileEligible = 0 OrElse _
       ContextRuleCacheDisabled <> 0 Then
        ' Single-file scans do not capture a replay cache. Keep their rule
        ' timings visible through the same centralized dispatch boundary.
        ContextRuleCacheActiveRule = RuleName
        ContextRuleCacheRuleStartedAt = Timer
        ProgressStatus = "start"
        EmitProgress ProgressPhase, ProgressStatus, 0, 0, RootPath, RuleName
        TraceLog "context rule started: " + RuleName + " for " + RootPath
        Return -1
    End If
    If ContextRuleCacheReady <> 0 Then Return 0
    If ContextRuleCacheBuilding = 0 Then Return -1

    ContextRuleCacheSavedHonorSuppressions = Options.HonorSuppressions
    Options.HonorSuppressions = 0
    ContextRuleCacheCaptureActive = -1
    ContextRuleCacheActiveRule = RuleName
    ContextRuleCacheRuleStartedAt = Timer
    EmitProgress "context-rule", "start", 0, 0, "", RuleName
    TraceLog "context rule started: " + RuleName + " for " + RootPath
    Return -1
End Function

Sub FblintContextRuleEnd()
    If Len(ContextRuleCacheActiveRule) = 0 Then Exit Sub
    Dim As String ProgressPhase = "context-rule", ProgressStatus = "complete"
    Dim As Double ElapsedSeconds = _
        ElapsedTimerSeconds(ContextRuleCacheRuleStartedAt)
    TimingContextRuleSeconds += ElapsedSeconds
    FblintRecordCheckProfile ContextRuleCacheActiveRule, ElapsedSeconds
    If ContextRuleCacheCaptureActive = 0 Then
        If Len(ContextRuleCacheActiveRule) Then
            TraceLog "context rule finished: " + ContextRuleCacheActiveRule + _
                " (milliseconds=" + LTrim(Str(CLngInt(ElapsedTimerSeconds(ContextRuleCacheRuleStartedAt) * 1000.0))) + ")"
            EmitProgress ProgressPhase, ProgressStatus, 0, 0, "", _
                ContextRuleCacheActiveRule
            ContextRuleCacheActiveRule = ""
        End If
        Exit Sub
    End If
    TraceLog "context rule finished: " + ContextRuleCacheActiveRule + _
        " (milliseconds=" + LTrim(Str(CLngInt(ElapsedSeconds * 1000.0))) + ")"
    EmitProgress "context-rule", "complete", 0, 0, "", _
        ContextRuleCacheActiveRule
    Options.HonorSuppressions = ContextRuleCacheSavedHonorSuppressions
    ContextRuleCacheCaptureActive = 0
    ContextRuleCacheActiveRule = ""
End Sub

Sub FblintContextRuleCacheReplayFile(ByRef FilePath As String)
    Dim As String PathKey = ComparablePath(FilePath)
    For Slot As Long = 0 To ContextRuleCacheFindingCount - 1
        If ContextRuleCacheReplayed(Slot) <> 0 OrElse _
           ContextRuleCachePathKeys(Slot) <> PathKey Then Continue For
        With ContextRuleCacheFindings(Slot)
            AddFinding .Path, .Line, .Column, .RuleId, .Severity, _
                .Category, .Message
        End With
        ContextRuleCacheReplayed(Slot) = 1
    Next Slot
End Sub

Sub FblintContextRuleCacheFinishFile(ByRef FilePath As String)
    If ContextRuleCacheCaptureActive <> 0 Then FblintContextRuleEnd
    If ContextRuleCacheFileEligible = 0 AndAlso _
       ContextRuleCacheFindingCount = 0 Then Exit Sub

    Dim As Double StartedAt = Timer
    If ContextRuleCacheBuilding <> 0 Then
        ContextRuleCacheBuilding = 0
        If ContextRuleCacheOverflowed = 0 Then ContextRuleCacheReady = -1
    End If
    FblintContextRuleCacheReplayFile FilePath
    TimingContextReplaySeconds += ElapsedTimerSeconds(StartedAt)
    ContextRuleCacheFileEligible = 0
End Sub

Function FblintContextRuleFindingPublished(ByVal CacheSlot As Long) As Integer
    With ContextRuleCacheFindings(CacheSlot)
        For FindingIndex As Long = 0 To FindingCount - 1
            If Findings(FindingIndex).Line = .Line AndAlso _
               Findings(FindingIndex).Column = .Column AndAlso _
               Findings(FindingIndex).RuleId = .RuleId AndAlso _
               Findings(FindingIndex).Severity = .Severity AndAlso _
               Findings(FindingIndex).Category = .Category AndAlso _
               Findings(FindingIndex).Message = .Message AndAlso _
               ComparablePath(Findings(FindingIndex).Path) = _
                   ContextRuleCachePathKeys(CacheSlot) Then Return -1
        Next FindingIndex
    End With
    Return 0
End Function

Sub FblintContextRuleCacheFinishRun()
    If ContextRuleCacheFindingCount = 0 Then Exit Sub
    Dim As Double StartedAt = Timer

    ConstantInitializeReporting
    For Slot As Long = 0 To ContextRuleCacheFindingCount - 1
        If ContextRuleCacheReplayed(Slot) <> 0 OrElse _
           FblintContextRuleFindingPublished(Slot) <> 0 Then Continue For
        With ContextRuleCacheFindings(Slot)
            If Options.HonorSuppressions = 0 OrElse _
               ConstantIncludedSuppressed(.Path, .Line, .RuleId) = 0 Then
                AppendFindingUnchecked .Path, .Line, .Column, .RuleId, _
                    .Severity, .Category, .Message
            End If
        End With
    Next Slot
    ConstantFinishReporting

    TimingContextReplaySeconds += ElapsedTimerSeconds(StartedAt)
    FblintClearContextRuleCacheStorage
    ContextRuleCacheReady = 0
    ContextRuleCacheBuilding = 0
End Sub

' Cache/profiling ownership is independent of a provider's input contract.
' Diagnostic providers validate completed compiler diagnostics even when the
' compiler correctly refuses an AST. They must not inherit the AST gate.
#Macro FblintRunContextProvider(RuleProcedure, RootPath)
    If FblintContextRuleBegin(RootPath, __FB_QUOTE__(RuleProcedure)) <> 0 Then
        RuleProcedure RootPath
        FblintContextRuleEnd
    End If
#EndMacro

' Compiler-backed context rules need accepted compiler facts. Local parser
' approximations remain available only when the caller explicitly disables
' semantic analysis.
#Macro FblintRunContextRule(RuleProcedure, RootPath)
    If Options.SemanticAnalysis = 0 OrElse _
       FblintSemanticAuthoritative <> 0 Then
        FblintRunContextProvider(RuleProcedure, RootPath)
    End If
#EndMacro

#EndIf

' end of fb_linter_context_rule_cache.bi
