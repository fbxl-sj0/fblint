' Project: fb-linter incremental analysis
' File: fb_linter_semantic_result_cache.bi
' Purpose: Avoid repeating accepted analysis of unchanged independent sources.
' Responsibilities: Key findings by tool/configuration/project context, verify
'                   compiler dependencies, and replay complete per-file results.
' This file intentionally does NOT cache failed, partial or shared-root analysis.
'
' The main thread owns this cache. Results contain final, suppressed findings
' for one compilation root and its observed files. The project index includes every
' field exposed to cross-file rules. Compiler FILE hashes and INC resolution
' receipts cover the root's actual compilation context. A final audit checks
' reused inputs again before a successful result can be reported.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_RESULT_CACHE_BI
#Define FB_LINTER_SEMANTIC_RESULT_CACHE_BI

#Include Once "fb_linter_semantic_producer.bi"

Const SCAN_CACHE_BYTE_LIMIT As LongInt = 64 * 1024 * 1024
Const SCAN_CACHE_ENTRY_LIMIT As Integer = 4 * 1024 * 1024
Const SCAN_CACHE_FINDING_LIMIT As Integer = 65536
Const SCAN_CACHE_AUDIT_LIMIT As Integer = 32 * 1024 * 1024
Const SCAN_CACHE_AUDIT_ENTRIES As Integer = 65536
Const SCAN_CACHE_AUDIT_BUCKETS As Integer = 65536

Type FblintScanSourceRevision
    KeyText As String
    Path As String
    Digest As String
    NextHash As Long
End Type

Type FblintScanIncludeProbe
    KeyText As String
    ParentPath As String
    RequestedPath As String
    ResolvedPath As String
    ContextSlot As Integer
    NextHash As Long
End Type
Dim Shared As String ScanCacheBaseKey
Dim Shared As String ScanCachePrefixDigest, ScanCacheCurrentKey, ScanCacheCurrentCompiler
Dim Shared As Integer ScanCachePrefixCount
Dim Shared ScanCacheSources() As FblintScanSourceRevision
Dim Shared ScanCacheProbes() As FblintScanIncludeProbe
Dim Shared ScanCacheIncludeContexts() As String
Dim Shared As Long ScanCacheSourceHeads(0 To SCAN_CACHE_AUDIT_BUCKETS - 1)
Dim Shared As Long ScanCacheProbeHeads(0 To SCAN_CACHE_AUDIT_BUCKETS - 1)
Dim Shared As Integer ScanCacheSourceCount, ScanCacheSourceCapacity
Dim Shared As Integer ScanCacheProbeCount, ScanCacheProbeCapacity, ScanCacheContextCount
Dim Shared As Integer ScanCacheAuditBytes, ScanCacheAuditFailed

' -------------------------------------------------------------------------
' Cache ownership and request identity
' -------------------------------------------------------------------------

Function FblintScanCacheEligible() As Integer
    Return (Options.CheckProfile = 0 AndAlso Options.SemanticDiskCache <> 0 AndAlso Options.SemanticResultCache <> 0 AndAlso Options.SemanticAnalysis <> 0 AndAlso _
        Options.FixSources = 0 AndAlso Options.FixDryRun = 0 AndAlso Options.StdinMode = 0 AndAlso _
        Options.CompilerLink = 0 AndAlso Len(Options.SemanticRoot) = 0 AndAlso Len(Options.SemanticBundle) = 0)
End Function

Sub FblintScanCacheInitialize()
    If FblintScanCacheEligible() = 0 OrElse ProjectIndexReady = 0 Then Exit Sub
#Ifdef __FB_WIN32__
    Dim As ZString * 32768 ExecutablePath
    Dim As DWORD PathBytes = GetModuleFileNameA(Null, @ExecutablePath, SizeOf(ExecutablePath))
    If PathBytes = 0 OrElse PathBytes >= SizeOf(ExecutablePath) Then Exit Sub
#Else
    Dim As String ExecutablePath = Command(0)
    If PathExists(ExecutablePath) = 0 OrElse PathIsDirectory(ExecutablePath) Then
        Dim As Integer Separator = InStrRev(ExecutablePath, "/")
        If InStrRev(ExecutablePath, "\") > Separator Then Separator = InStrRev(ExecutablePath, "\")
        ExecutablePath = JoinPath(ExePath, Mid(ExecutablePath, Separator + 1))
    End If
#Endif
    Dim As String LinterDigest = FblintContextDigest(ExecutablePath)
    If Len(LinterDigest) <> 64 Then Exit Sub
    ' Product entry points share executable bytes. Their effective engines
    ' must still have distinct finding keys; compiler artifacts remain shared.
    Dim As String KeyText = "FBLINT-SCAN-2" + Chr(10) + LinterDigest + _
        Chr(10) + "engine=" + Options.Engine
    For Index As Integer = 1 To 4096
        Dim As String ArgumentText = Command(Index)
        If Len(ArgumentText) = 0 Then Exit For
        KeyText += Chr(10) + LTrim(Str(Len(ArgumentText))) + ":" + ArgumentText
        If Len(KeyText) > SCAN_CACHE_AUDIT_LIMIT Then Exit Sub
    Next Index
    If Len(Options.ConfigPath) Then
        Dim As String ConfigDigest = FblintContextDigest(Options.ConfigPath)
        If Len(ConfigDigest) <> 64 Then Exit Sub
        KeyText += Chr(10) + ConfigDigest
    End If
    For Index As Integer = 0 To ProjectIndexEntryCount - 1
        With ProjectIndexEntries(Index)
            KeyText += Chr(10) + FblintCacheEscape(.Name) + Chr(9) + FblintCacheEscape(.Kind) + _
                Chr(9) + FblintCacheEscape(.SourcePath) + Chr(9) + LTrim(Str(.LineNumber)) + _
                Chr(9) + FblintCacheEscape(.ParamModes) + Chr(9) + FblintCacheEscape(.SideEffectWrites) + _
                Chr(9) + LTrim(Str(.RoutineHeaderCount)) + Chr(9) + LTrim(Str(.RoutineDefinitionCount)) + _
                Chr(9) + LTrim(Str(.RoutineHasPersistentWrite))
        End With
        If Len(KeyText) > SCAN_CACHE_AUDIT_LIMIT Then Exit Sub
    Next Index
    ScanCacheBaseKey = FblintCacheTextDigest(KeyText)
    ScanCachePrefixDigest = FblintCacheTextDigest("FBLINT-PUBLICATION-1")
End Sub

Function FblintScanCacheKey(ByRef FilePath As String, ByRef CompilerPath As String) As String
    If Len(ScanCacheBaseKey) <> 64 OrElse FileExtensionLower(FilePath) <> ".bas" Then Return ""
    CompilerPath = FblintFindSemanticCompiler(FilePath)
    If Len(CompilerPath) = 0 Then Return ""
    ' Some whole-context rules withhold findings already published by an
    ' earlier root. Hash that exact prefix once per input, preserving ordered
    ' replay without making an unchanged body depend on every project byte.
    If FindingCount > ScanCachePrefixCount Then
        Dim As String PrefixText = ScanCachePrefixDigest
        For Index As Integer = ScanCachePrefixCount To FindingCount - 1
            With Findings(Index)
                PrefixText += Chr(10) + FblintCacheEscape(.Path) + Chr(9) + LTrim(Str(.Line)) + _
                    Chr(9) + LTrim(Str(.Column)) + Chr(9) + FblintCacheEscape(.RuleId) + _
                    Chr(9) + LTrim(Str(.Severity)) + Chr(9) + FblintCacheEscape(.Category) + _
                    Chr(9) + FblintCacheEscape(.Message)
            End With
            If Len(PrefixText) > SCAN_CACHE_AUDIT_LIMIT Then Return ""
        Next Index
        ScanCachePrefixDigest = FblintCacheTextDigest(PrefixText)
        ScanCachePrefixCount = FindingCount
    End If
    Dim As String KeyText = ScanCacheBaseKey + Chr(10) + FblintCacheFullPath(FilePath) + Chr(10) + _
        CompilerPath + Chr(10) + ScanCachePrefixDigest + Chr(10) + LTrim(Str(OperationalErrorCount))
    Dim As String UnusedPath
    Return FblintCacheRequestKey(CompilerPath, KeyText, UnusedPath, UnusedPath, UnusedPath, 0)
End Function

Function FblintScanCacheHasSource(ByRef Manifest As String, ByRef FilePath As String) As Integer
    Dim As String ExpectedPath = FblintCacheFullPath(FilePath)
    Dim As Integer Cursor = 1
    Do While Cursor <= Len(Manifest)
        Dim As Integer Ending = InStr(Cursor, Manifest, Chr(10))
        If Ending = 0 Then Return 0
        Dim As String LineText = Mid(Manifest, Cursor, Ending - Cursor)
        Cursor = Ending + 1
        If FblintTsvField(LineText, 0) <> "F" Then Continue Do
        Dim As String SourcePath
        If FblintSemanticDecodeField(FblintTsvField(LineText, 1), SourcePath) = 0 Then Return 0
        If FblintCacheFullPath(SourcePath) = ExpectedPath Then Return -1
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Bounded cache records
' -------------------------------------------------------------------------

Function FblintScanCacheReadFile(ByRef FilePath As String, ByRef BytesText As String) As Integer
    Dim As Integer FileNumber = FreeFile
    If Open(FilePath For Binary Access Read As #FileNumber) <> 0 Then Return 0
    Dim As LongInt Bytes = Lof(FileNumber)
    If Bytes < 1 OrElse Bytes > SCAN_CACHE_ENTRY_LIMIT Then Close #FileNumber: Return 0
    BytesText = Space(Bytes)
    Dim As Integer Valid = (Get(#FileNumber, , BytesText) = 0 AndAlso Lof(FileNumber) = Bytes)
    Close #FileNumber
    Return Valid
End Function

' A shared include is hashed once on first reuse and once at run completion.
' Each distinct include-search probe follows the same rule. A source changing
' between accepted contexts is an operational failure, not a successful mix
' of facts from different revisions. This avoids an N-by-N SDK audit storm.
Function FblintScanCacheCheckSource(ByRef FilePath As String, ByRef ExpectedDigest As String, _
    ByVal CurrentValidated As Integer) As Integer
    Dim As String PathKey = FblintCacheFullPath(FilePath)
    Dim As Integer Bucket = Schema27Hash(PathKey) And (SCAN_CACHE_AUDIT_BUCKETS - 1)
    Dim As Long Slot = ScanCacheSourceHeads(Bucket)
    Do While Slot > 0
        If ScanCacheSources(Slot).KeyText = PathKey Then
            If ScanCacheSources(Slot).Digest = ExpectedDigest Then Return -1
            If CurrentValidated Then ScanCacheAuditFailed = -1
            Return 0
        End If
        Slot = ScanCacheSources(Slot).NextHash
    Loop
    If Len(PathKey) = 0 OrElse Len(ExpectedDigest) <> 64 OrElse _
       ScanCacheSourceCount >= SCAN_CACHE_AUDIT_ENTRIES Then Return 0
    Dim As Integer TextBytes = Len(PathKey) + Len(FilePath) + Len(ExpectedDigest)
    If TextBytes > SCAN_CACHE_AUDIT_LIMIT - ScanCacheAuditBytes Then Return 0
    If CurrentValidated = 0 Then
        SemanticCacheSourceHashes += 1
        If FblintContextDigest(FilePath) <> ExpectedDigest Then Return 0
    End If
    If ScanCacheSourceCount + 1 >= ScanCacheSourceCapacity Then
        Dim As Integer Capacity = IIf(ScanCacheSourceCapacity = 0, 256, ScanCacheSourceCapacity * 2)
        If Capacity > SCAN_CACHE_AUDIT_ENTRIES + 1 Then Capacity = SCAN_CACHE_AUDIT_ENTRIES + 1
        ReDim Preserve ScanCacheSources(0 To Capacity - 1)
        ScanCacheSourceCapacity = Capacity
    End If
    ScanCacheSourceCount += 1
    Slot = ScanCacheSourceCount
    With ScanCacheSources(Slot)
        .KeyText = PathKey
        .Path = FilePath
        .Digest = ExpectedDigest
        .NextHash = ScanCacheSourceHeads(Bucket)
    End With
    ScanCacheSourceHeads(Bucket) = Slot
    ScanCacheAuditBytes += TextBytes
    Return -1
End Function

Function FblintScanCacheCheckInclude(ByRef ParentPath As String, ByRef RequestedPath As String, _
    ByRef ResolvedPath As String, ByRef IncludePaths As String, ByVal CurrentValidated As Integer) As Integer
    Dim As Integer ContextSlot
    For Index As Integer = 1 To ScanCacheContextCount
        If ScanCacheIncludeContexts(Index) = IncludePaths Then ContextSlot = Index: Exit For
    Next Index
    If ContextSlot = 0 Then
        If ScanCacheContextCount >= SEMANTIC_DISK_CACHE_ENTRIES OrElse _
           Len(IncludePaths) > SCAN_CACHE_AUDIT_LIMIT - ScanCacheAuditBytes Then Return 0
        ScanCacheContextCount += 1
        ReDim Preserve ScanCacheIncludeContexts(0 To ScanCacheContextCount)
        ContextSlot = ScanCacheContextCount
        ScanCacheIncludeContexts(ContextSlot) = IncludePaths
        ScanCacheAuditBytes += Len(IncludePaths)
    End If
    Dim As String ResolvedKey = FblintCacheFullPath(ResolvedPath)
    Dim As String KeyText = ParentDirectory(FblintCacheFullPath(ParentPath)) + Chr(9) + _
        RequestedPath + Chr(9) + LTrim(Str(ContextSlot))
    Dim As Integer Bucket = Schema27Hash(KeyText) And (SCAN_CACHE_AUDIT_BUCKETS - 1)
    Dim As Long Slot = ScanCacheProbeHeads(Bucket)
    Do While Slot > 0
        If ScanCacheProbes(Slot).KeyText = KeyText Then
            If ScanCacheProbes(Slot).ResolvedPath = ResolvedKey Then Return -1
            If CurrentValidated Then ScanCacheAuditFailed = -1
            Return 0
        End If
        Slot = ScanCacheProbes(Slot).NextHash
    Loop
    Dim As Integer TextBytes = Len(KeyText) + Len(ParentPath) + Len(RequestedPath) + Len(ResolvedKey)
    If TextBytes > SCAN_CACHE_AUDIT_LIMIT - ScanCacheAuditBytes OrElse _
       ScanCacheProbeCount >= SCAN_CACHE_AUDIT_ENTRIES Then Return 0
    If CurrentValidated = 0 Then
        If FblintCacheResolveInclude(ParentPath, RequestedPath, IncludePaths) <> ResolvedKey Then Return 0
    End If
    If ScanCacheProbeCount + 1 >= ScanCacheProbeCapacity Then
        Dim As Integer Capacity = IIf(ScanCacheProbeCapacity = 0, 256, ScanCacheProbeCapacity * 2)
        If Capacity > SCAN_CACHE_AUDIT_ENTRIES + 1 Then Capacity = SCAN_CACHE_AUDIT_ENTRIES + 1
        ReDim Preserve ScanCacheProbes(0 To Capacity - 1)
        ScanCacheProbeCapacity = Capacity
    End If
    ScanCacheProbeCount += 1
    Slot = ScanCacheProbeCount
    With ScanCacheProbes(Slot)
        .KeyText = KeyText
        .ParentPath = ParentPath
        .RequestedPath = RequestedPath
        .ResolvedPath = ResolvedKey
        .ContextSlot = ContextSlot
        .NextHash = ScanCacheProbeHeads(Bucket)
    End With
    ScanCacheProbeHeads(Bucket) = Slot
    ScanCacheAuditBytes += TextBytes
    Return -1
End Function

Function FblintScanCacheVerifySources(ByRef Manifest As String, ByRef RequestKey As String, _
    ByRef IncludePaths As String, ByRef FindingsDigest As String, _
    ByVal CurrentValidated As Integer = 0) As Integer
    Dim As Integer Cursor = 1, FirstLine = -1, SourceCount, IncludeCount, FooterSeen
    FindingsDigest = ""
    Do While Cursor <= Len(Manifest)
        Dim As Integer Ending = InStr(Cursor, Manifest, Chr(10))
        If Ending = 0 Then Return 0
        Dim As String LineText = Mid(Manifest, Cursor, Ending - Cursor)
        Cursor = Ending + 1
        If FooterSeen Then Return 0
        If FirstLine Then
            FirstLine = 0
            If LineText <> "FBLSEM-CACHE" + Chr(9) + "1" + Chr(9) + RequestKey Then Return 0
            Continue Do
        End If
        Select Case FblintTsvField(LineText, 0)
        Case "A"
            If Len(FindingsDigest) Then Return 0
            FindingsDigest = FblintTsvField(LineText, 1)
            If Len(FindingsDigest) <> 64 Then Return 0
        Case "F"
            Dim As String SourcePath, Digest = FblintTsvField(LineText, 2)
            If Len(Digest) <> 64 OrElse FblintSemanticDecodeField(FblintTsvField(LineText, 1), SourcePath) = 0 Then Return 0
            If FblintScanCacheCheckSource(SourcePath, Digest, CurrentValidated) = 0 Then Return 0
            SourceCount += 1
        Case "I"
            Dim As String ParentPath, RequestedPath, ResolvedPath
            If FblintSemanticDecodeField(FblintTsvField(LineText, 1), ParentPath) = 0 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 2), RequestedPath) = 0 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 3), ResolvedPath) = 0 Then Return 0
            If Len(ParentPath) = 0 OrElse Len(RequestedPath) = 0 OrElse Len(ResolvedPath) = 0 Then Return 0
            If FblintScanCacheCheckInclude(ParentPath, RequestedPath, ResolvedPath, IncludePaths, CurrentValidated) = 0 Then Return 0
            IncludeCount += 1
        Case "END"
            If FblintTsvField(LineText, 1) <> LTrim(Str(SourceCount)) OrElse _
               FblintTsvField(LineText, 2) <> LTrim(Str(IncludeCount)) Then Return 0
            FooterSeen = -1
        Case Else: Return 0
        End Select
    Loop
    Return (FooterSeen <> 0 AndAlso SourceCount > 0 AndAlso Len(FindingsDigest) = 64)
End Function

Function FblintScanCacheDecode(ByRef TextIn As String, ByRef FilePath As String, _
    CachedFindings() As LintFinding, ByRef Count As Integer, ByRef SchemaText As String, _
    ByRef ProducerText As String) As Integer
    Dim As Integer Cursor = 1, HeaderSeen, FooterSeen
    Dim As LongInt ExpectedCount
    Count = 0
    Do While Cursor <= Len(TextIn)
        Dim As Integer Ending = InStr(Cursor, TextIn, Chr(10))
        If Ending = 0 Then Return 0
        Dim As String LineText = Mid(TextIn, Cursor, Ending - Cursor)
        Cursor = Ending + 1
        If FooterSeen Then Return 0
        If HeaderSeen = 0 Then
            If FblintTsvFieldCount(LineText) <> 5 OrElse FblintTsvField(LineText, 0) <> "FBLINT-SCAN" OrElse _
               FblintTsvField(LineText, 1) <> "1" Then Return 0
            SchemaText = FblintTsvField(LineText, 2)
            ProducerText = FblintTsvField(LineText, 3)
            If SchemaText <> "27" OrElse FblintSemanticProducerSupported(ProducerText) = 0 OrElse _
               FblintParseSemanticInteger(FblintTsvField(LineText, 4), ExpectedCount) = 0 OrElse _
               ExpectedCount > SCAN_CACHE_FINDING_LIMIT Then Return 0
            ReDim CachedFindings(0 To ExpectedCount)
            HeaderSeen = -1
            Continue Do
        End If
        If FblintTsvField(LineText, 0) = "END" Then
            If FblintTsvFieldCount(LineText) <> 2 OrElse FblintTsvField(LineText, 1) <> LTrim(Str(Count)) OrElse Count <> ExpectedCount Then Return 0
            FooterSeen = -1
            Continue Do
        End If
        If Count >= ExpectedCount OrElse FblintTsvFieldCount(LineText) <> 8 OrElse FblintTsvField(LineText, 0) <> "F" Then Return 0
        With CachedFindings(Count)
            Dim As LongInt LineNumber, ColumnNumber, SeverityValue
            If FblintSemanticDecodeField(FblintTsvField(LineText, 1), .Path) = 0 OrElse _
               FblintParseSemanticInteger(FblintTsvField(LineText, 2), LineNumber) = 0 OrElse _
               FblintParseSemanticInteger(FblintTsvField(LineText, 3), ColumnNumber) = 0 OrElse _
               FblintParseSemanticInteger(FblintTsvField(LineText, 5), SeverityValue) = 0 Then Return 0
            If LineNumber > &h7FFFFFFF OrElse ColumnNumber > &h7FFFFFFF OrElse SeverityValue > 16 Then Return 0
            .Line = LineNumber
            .Column = ColumnNumber
            .Severity = SeverityValue
            If FblintSemanticDecodeField(FblintTsvField(LineText, 4), .RuleId) = 0 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 6), .Category) = 0 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 7), .Message) = 0 Then Return 0
        End With
        Count += 1
    Loop
    Return FooterSeen
End Function

' -------------------------------------------------------------------------
' Verified finding replay
' -------------------------------------------------------------------------

Function FblintScanCacheLoad(ByRef FilePath As String) As Integer
    ScanCacheCurrentKey = ""
    ScanCacheCurrentCompiler = ""
    If FblintScanCacheEligible() = 0 Then Return 0
    Dim As String CompilerPath, RequestKey = FblintScanCacheKey(FilePath, CompilerPath)
    If Len(RequestKey) <> 64 Then Return 0
    ScanCacheCurrentKey = RequestKey
    ScanCacheCurrentCompiler = CompilerPath
    Dim As String DirectoryPath = FblintCacheDirectory(CompilerPath)
    If Len(DirectoryPath) = 0 Then Return 0
    Dim As String SlotPath = JoinPath(DirectoryPath, CACHE_SCAN_PREFIX + Left(RequestKey, CACHE_KEY_FILENAME_CHARS))
    Dim As FILE Ptr CacheLock = FblintCacheLock(DirectoryPath)
    If CacheLock = 0 Then Return 0
    Dim As String SourcesPath = SlotPath + CACHE_SOURCES_EXT, FindingsPath = SlotPath + CACHE_FINDINGS_EXT
    Dim As String Manifest, FindingsText, FindingsDigest
    Dim As Integer Valid = FblintScanCacheReadFile(SourcesPath, Manifest)
    If Valid Then Valid = FblintScanCacheReadFile(FindingsPath, FindingsText)
    FblintCacheUnlock CacheLock
    If Valid = 0 Then Return 0
    Dim As String IncludePath = FblintFindCompilerIncludePath(CompilerPath), IncludePaths
    If Len(IncludePath) Then IncludePaths = IncludePath + Chr(10)
    IncludePaths += Options.CompilerIncludes
    If FblintScanCacheVerifySources(Manifest, RequestKey, IncludePaths, FindingsDigest) = 0 Then Return 0
    If FblintScanCacheHasSource(Manifest, FilePath) = 0 Then Return 0
    If FblintCacheTextDigest(FindingsText) <> FindingsDigest Then Return 0
    Dim CachedFindings() As LintFinding
    Dim As Integer Count
    Dim As String SchemaText, ProducerText
    If FblintScanCacheDecode(FindingsText, FilePath, CachedFindings(), Count, SchemaText, ProducerText) = 0 Then Return 0
    For Index As Integer = 0 To Count - 1
        If FblintScanCacheHasSource(Manifest, CachedFindings(Index).Path) = 0 Then Return 0
    Next Index
    For Index As Integer = 0 To Count - 1
        With CachedFindings(Index)
            AppendFindingUnchecked .Path, .Line, .Column, .RuleId, .Severity, .Category, .Message
        End With
    Next Index
    If FblintSemanticStatusRequested() AndAlso SemanticStatusIndex >= 0 Then
        With SemanticStatuses(SemanticStatusIndex)
            .StateText = "accepted"
            .ReasonText = "cached-analysis"
            .SchemaText = SchemaText
            .ProducerText = ProducerText
        End With
        SemanticAcceptedCount += 1
    End If
    SemanticStatusIndex = -1
    ScanCacheHits += 1
    FblintDiscardSemanticPrefetchForPath FilePath
    Return -1
End Function

' -------------------------------------------------------------------------
' Publication and storage bounds
' -------------------------------------------------------------------------

Function FblintScanCacheMakeRoom(ByRef DirectoryPath As String, ByRef CurrentSlot As String, ByVal Bytes As LongInt) As Integer
    Dim As String Pattern = JoinPath(DirectoryPath, CACHE_SCAN_PREFIX + "*" + CACHE_FINDINGS_EXT)
    Dim As String EntryName = Dir(Pattern)
    Dim As String Slots(0 To SEMANTIC_DISK_CACHE_ENTRIES - 1)
    Dim As LongInt Sizes(0 To SEMANTIC_DISK_CACHE_ENTRIES - 1), Total
    Dim As Integer Count
    If Len(EntryName) Then
        Do
            Dim As String Stem = Left(EntryName, Len(EntryName) - Len(CACHE_FINDINGS_EXT))
            Stem = LCase(Stem)
            Dim As Integer PrefixBytes = Len(CACHE_SCAN_PREFIX)
            Dim As Integer Owned = (Len(Stem) = PrefixBytes + CACHE_KEY_FILENAME_CHARS AndAlso _
                Left(Stem, PrefixBytes) = CACHE_SCAN_PREFIX)
            For Index As Integer = PrefixBytes To Len(Stem) - 1
                If InStr("0123456789abcdef", Chr(Stem[Index])) = 0 Then Owned = 0: Exit For
            Next Index
            If Owned Then
                Dim As String SlotPath = JoinPath(DirectoryPath, Stem)
                If SlotPath <> CurrentSlot Then
                    If Count >= SEMANTIC_DISK_CACHE_ENTRIES Then Return 0
                    Slots(Count) = SlotPath
                    Sizes(Count) = FileLen(SlotPath + CACHE_FINDINGS_EXT)
                    If PathExists(SlotPath + CACHE_SOURCES_EXT) Then Sizes(Count) += FileLen(SlotPath + CACHE_SOURCES_EXT)
                    Total += Sizes(Count)
                    Count += 1
                End If
            End If
            EntryName = Dir()
        Loop While Len(EntryName)
    End If
    For Index As Integer = 0 To Count - 1
        If Total <= SCAN_CACHE_BYTE_LIMIT - Bytes AndAlso Count - Index < SEMANTIC_DISK_CACHE_ENTRIES Then Exit For
        If PathExists(Slots(Index) + CACHE_SOURCES_EXT) Then
            If Kill(Slots(Index) + CACHE_SOURCES_EXT) <> 0 Then Return 0
        End If
        ' Findings anchor enumeration, so interrupted eviction must remove
        ' them after the dependency manifest rather than orphaning it.
        If Kill(Slots(Index) + CACHE_FINDINGS_EXT) <> 0 Then Return 0
        Total -= Sizes(Index)
    Next Index
    Return (Total <= SCAN_CACHE_BYTE_LIMIT - Bytes)
End Function

Sub FblintScanCacheStore(ByRef FilePath As String, ByVal FirstFinding As Integer, ByVal StartingErrors As Integer)
    If FblintScanCacheEligible() = 0 OrElse OperationalErrorCount <> StartingErrors OrElse _
       ScanCacheAuditFailed <> 0 OrElse _
       Schema27FactsComplete = 0 OrElse FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticRetentionFailed() OrElse FindingCount - FirstFinding > SCAN_CACHE_FINDING_LIMIT Then Exit Sub
    Dim As String CompilerPath = ScanCacheCurrentCompiler, RequestKey = ScanCacheCurrentKey
    If Len(RequestKey) <> 64 Then Exit Sub
    Dim As String DirectoryPath = FblintCacheDirectory(CompilerPath)
    If Len(DirectoryPath) = 0 Then Exit Sub
    Dim As String FindingsText = "FBLINT-SCAN" + Chr(9) + "1" + Chr(9) + FblintSemanticSchemaVersion + Chr(9) + _
        FblintSemanticCompilerVersion + Chr(9) + LTrim(Str(FindingCount - FirstFinding)) + Chr(10)
    For Index As Integer = FirstFinding To FindingCount - 1
        With Findings(Index)
            FindingsText += "F" + Chr(9) + FblintCacheEscape(.Path) + Chr(9) + LTrim(Str(.Line)) + _
                Chr(9) + LTrim(Str(.Column)) + Chr(9) + FblintCacheEscape(.RuleId) + Chr(9) + _
                LTrim(Str(.Severity)) + Chr(9) + FblintCacheEscape(.Category) + Chr(9) + FblintCacheEscape(.Message) + Chr(10)
        End With
        If Len(FindingsText) > SCAN_CACHE_ENTRY_LIMIT Then Exit Sub
    Next Index
    FindingsText += "END" + Chr(9) + LTrim(Str(FindingCount - FirstFinding)) + Chr(10)
    If Len(FindingsText) > SCAN_CACHE_ENTRY_LIMIT Then Exit Sub
    Dim As String IncludePath = FblintFindCompilerIncludePath(CompilerPath), IncludePaths
    If Len(IncludePath) Then IncludePaths = IncludePath + Chr(10)
    IncludePaths += Options.CompilerIncludes
    Dim As String SourcePath = SourceReadPath(FilePath), BackendExtension
    Dim As String Manifest = FblintCacheManifest(Schema27LoadedModelPath, SourcePath, IncludePaths, RequestKey, BackendExtension, -1)
    If Len(Manifest) = 0 Then Exit Sub
    For Index As Integer = FirstFinding To FindingCount - 1
        If FblintScanCacheHasSource(Manifest, Findings(Index).Path) = 0 Then Exit Sub
    Next Index
    Dim As Integer HeaderEnd = InStr(Manifest, Chr(10))
    Manifest = Left(Manifest, HeaderEnd) + "A" + Chr(9) + FblintCacheTextDigest(FindingsText) + Chr(10) + Mid(Manifest, HeaderEnd + 1)
    If Len(Manifest) > SCAN_CACHE_ENTRY_LIMIT Then Exit Sub
    Dim As String FindingsDigest
    If FblintScanCacheVerifySources(Manifest, RequestKey, IncludePaths, FindingsDigest, -1) = 0 Then Exit Sub
    Dim As FILE Ptr CacheLock = FblintCacheLock(DirectoryPath)
    If CacheLock = 0 Then Exit Sub
    Dim As String SlotPath = JoinPath(DirectoryPath, CACHE_SCAN_PREFIX + Left(RequestKey, CACHE_KEY_FILENAME_CHARS))
    Dim As Integer Valid = FblintScanCacheMakeRoom(DirectoryPath, SlotPath, Len(Manifest) + Len(FindingsText))
    If Valid Then
        Dim As String SourcesPath = SlotPath + CACHE_SOURCES_EXT, FindingsPath = SlotPath + CACHE_FINDINGS_EXT
        If PathExists(SourcesPath) Then Valid = (Kill(SourcesPath) = 0)
        If Valid Then
            Dim As Integer FileNumber = FreeFile
            If Open(FindingsPath For Binary Access Write As #FileNumber) = 0 Then
                Valid = (Put(#FileNumber, , FindingsText) = 0)
                If Close(FileNumber) <> 0 Then Valid = 0
            Else
                Valid = 0
            End If
        End If
        If Valid Then
            Dim As Integer FileNumber = FreeFile
            If Open(SourcesPath For Binary Access Write As #FileNumber) = 0 Then
                Valid = (Put(#FileNumber, , Manifest) = 0)
                If Close(FileNumber) <> 0 Then Valid = 0
            Else
                Valid = 0
            End If
        End If
        If Valid = 0 Then
            If PathExists(SourcesPath) Then Kill SourcesPath
            If PathExists(FindingsPath) Then Kill FindingsPath
        End If
    End If
    FblintCacheUnlock CacheLock
    If Valid Then ScanCacheStores += 1
End Sub

' -------------------------------------------------------------------------
' Final source audit
' -------------------------------------------------------------------------

Function FblintScanCacheFinalAudit() As Integer
    If ScanCacheAuditFailed Then Return 0
    For Index As Integer = 1 To ScanCacheSourceCount
        SemanticCacheSourceHashes += 1
        If FblintContextDigest(ScanCacheSources(Index).Path) <> ScanCacheSources(Index).Digest Then Return 0
    Next Index
    For Index As Integer = 1 To ScanCacheProbeCount
        With ScanCacheProbes(Index)
            If FblintCacheResolveInclude(.ParentPath, .RequestedPath, ScanCacheIncludeContexts(.ContextSlot)) <> .ResolvedPath Then Return 0
        End With
    Next Index
    Return -1
End Function

#Endif
' end of fb_linter_semantic_result_cache.bi
