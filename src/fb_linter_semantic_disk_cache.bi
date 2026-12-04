' Project: fb-linter compiler artifact cache
' File: fb_linter_semantic_disk_cache.bi
' Purpose: Reuse complete compiler observations for unchanged compilation units.
' Responsibilities: Hash requests and dependencies, verify include resolution,
'                   publish artifacts under a lock, and bound retained storage.
' This file intentionally does NOT authorize semantic facts or cache lint rules.
'
' Includes are part of their translation unit. A header's bytes alone cannot
' identify its semantics: earlier declarations, defines and target options all
' affect the compiler's result. Each entry therefore owns the entire context.
' The normal model and source validators still run after every cache hit.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_DISK_CACHE_BI
#Define FB_LINTER_SEMANTIC_DISK_CACHE_BI

Const SEMANTIC_DISK_CACHE_ENTRIES As Integer = 4096
Const SEMANTIC_DISK_CACHE_BYTES As LongInt = 512 * 1024 * 1024
Const SEMANTIC_DISK_CACHE_ENTRY_BYTES As LongInt = 256 * 1024 * 1024
Const SEMANTIC_DISK_CACHE_MANIFEST_BYTES As Integer = 4 * 1024 * 1024
#Ifdef __FB_DOS__
' Short names work without a DOS long-filename driver. The full SHA-256 key
' remains in each manifest; a filename-prefix collision can only cause a miss.
Const CACHE_KEY_FILENAME_CHARS As Integer = 8
Const CACHE_DIRECTORY_NAME As String = "semcache"
Const CACHE_NAMESPACE As String = "fblint2"
Const CACHE_OWNER_FILENAME As String = "owner.id"
Const CACHE_MANIFEST_EXT As String = ".mft"
Const CACHE_MODEL_EXT As String = ".sem"
Const CACHE_DIAGNOSTICS_EXT As String = ".dia"
Const CACHE_BACKEND_EXT As String = ".bkd"
Const CACHE_STDOUT_EXT As String = ".log"
Const CACHE_SCAN_PREFIX As String = ""
Const CACHE_FINDINGS_EXT As String = ".fnd"
Const CACHE_SOURCES_EXT As String = ".src"
#Else
Const CACHE_KEY_FILENAME_CHARS As Integer = 64
Const CACHE_DIRECTORY_NAME As String = ".semantic-cache"
Const CACHE_NAMESPACE As String = "fblint-v2"
Const CACHE_OWNER_FILENAME As String = ".owner"
Const CACHE_MANIFEST_EXT As String = ".manifest"
Const CACHE_MODEL_EXT As String = ".model"
Const CACHE_DIAGNOSTICS_EXT As String = ".diagnostics"
Const CACHE_BACKEND_EXT As String = ".backend"
Const CACHE_STDOUT_EXT As String = ".stdout"
Const CACHE_SCAN_PREFIX As String = "scan-"
Const CACHE_FINDINGS_EXT As String = ".findings"
Const CACHE_SOURCES_EXT As String = ".sources"
#EndIf

Dim Shared As Long SemanticDiskCacheHits, SemanticDiskCacheMisses
Dim Shared As Long SemanticDiskCacheStores, SemanticCompilerRuns
Dim Shared As Long ScanCacheHits, ScanCacheStores
Dim Shared As Long SemanticCacheSourceHashes

' -------------------------------------------------------------------------
' Request identity and include resolution
' -------------------------------------------------------------------------

Function FblintCacheTextDigest(ByRef TextIn As String) As String
    Return SourceRevisionDigest(TextIn)
End Function

Function FblintCacheEscape(ByRef TextIn As String) As String
    Dim As String ResultText
    For Index As Integer = 0 To Len(TextIn) - 1
        Dim As Integer ByteValue = TextIn[Index]
        If ByteValue < 32 OrElse ByteValue >= 127 OrElse ByteValue = 37 Then
            ResultText += "%" + Hex(ByteValue, 2)
        Else
            ResultText += Chr(ByteValue)
        End If
    Next Index
    Return ResultText
End Function

Function FblintCacheFullPath(ByRef PathText As String) As String
#Ifdef __FB_WIN32__
    Dim As ZString * 32768 Buffer
    Dim As DWORD BytesWritten = GetFullPathNameA(StrPtr(PathText), SizeOf(Buffer), @Buffer, Null)
    If BytesWritten = 0 OrElse BytesWritten >= SizeOf(Buffer) Then Return ""
    Return ComparablePath(Buffer)
#Else
    Return ComparablePath(PathText)
#Endif
End Function

Function FblintCacheResolveInclude(ByRef ParentPath As String, _
    ByRef RequestedPath As String, ByRef IncludePaths As String) As String
    Dim As String Candidate = JoinPath(ParentDirectory(ParentPath), RequestedPath)
    If PathExists(Candidate) Then Return FblintCacheFullPath(Candidate)
    If PathExists(RequestedPath) Then Return FblintCacheFullPath(RequestedPath)
    Dim As Integer Cursor = 1
    Do While Cursor <= Len(IncludePaths)
        Dim As Integer Ending = InStr(Cursor, IncludePaths, Chr(10))
        If Ending = 0 Then Exit Do
        Candidate = JoinPath(Mid(IncludePaths, Cursor, Ending - Cursor), RequestedPath)
        If PathExists(Candidate) Then Return FblintCacheFullPath(Candidate)
        Cursor = Ending + 1
    Loop
    Return ""
End Function

Function FblintCacheRequestKey(ByRef CompilerPath As String, ByRef CommandText As String, _
    ByRef ModelPath As String, ByRef OutputPath As String, ByRef DiagnosticPath As String, _
    ByVal NormalizeOutputs As Integer = -1) As String
    Dim As String CompilerDigest = FblintContextDigest(CompilerPath)
    If Len(CompilerDigest) <> 64 Then Return ""
    Dim As String KeyText = CommandText
    ' Temporary destinations carry no source meaning. Everything else, including
    ' the source name, target, backend, warnings and debug capture, stays keyed.
    If NormalizeOutputs Then
        If Len(DiagnosticPath) Then KeyText = ReplaceAll(KeyText, FblintQuoteCompilerArgument(DiagnosticPath), "@diagnostics")
        KeyText = ReplaceAll(KeyText, FblintQuoteCompilerArgument(ModelPath), "@model")
        KeyText = ReplaceAll(KeyText, FblintQuoteCompilerArgument(OutputPath), "@backend")
    End If
    KeyText = "FBLSEM-CACHE-1" + Chr(10) + CompilerDigest + Chr(10) + CurDir + Chr(10) + KeyText
    Dim As String EnvironmentText = FblintCacheEnvironment()
    If Len(EnvironmentText) = 0 Then Return ""
    KeyText += Chr(10) + EnvironmentText
    If Len(KeyText) > SEMANTIC_DISK_CACHE_MANIFEST_BYTES Then Return ""
    Return FblintCacheTextDigest(KeyText)
End Function

' -------------------------------------------------------------------------
' Owned storage and publication
' -------------------------------------------------------------------------

' Cache I/O can run on the compiler worker while the main thread has ordinary
' FreeBASIC files open. Own C streams for the whole operation; FreeFile does
' not reserve its returned process-wide file slot until a later OPEN.


' Version two separates byte-range leases from older Windows mutex users.
' Different lock protocols must never publish or evict in the same directory.
Function FblintCacheDirectory(ByRef CompilerPath As String) As String
    If Options.SemanticDiskCache = 0 Then Return ""
    Dim As String DirectoryPath = Options.SemanticCachePath
    If Len(DirectoryPath) = 0 Then DirectoryPath = JoinPath(ParentDirectory(CompilerPath), CACHE_DIRECTORY_NAME)
    If PathIsDirectory(DirectoryPath) = 0 Then
        If MkDir(DirectoryPath) <> 0 AndAlso PathIsDirectory(DirectoryPath) = 0 Then Return ""
    End If
    DirectoryPath = JoinPath(DirectoryPath, CACHE_NAMESPACE)
    Dim As String OwnerPath = JoinPath(DirectoryPath, CACHE_OWNER_FILENAME)
    If MkDir(DirectoryPath) = 0 Then
        Dim As String OwnerText = "FBLINT-COMPILER-CACHE-2" + Chr(10)
        If FblintCacheWriteBytes(OwnerPath, OwnerText, -1) = 0 Then Return ""
    End If
    Dim As String OwnerText
    If FblintCacheReadBytes(OwnerPath, OwnerText, 128) = 0 Then Return ""
    If OwnerText <> "FBLINT-COMPILER-CACHE-2" + Chr(10) AndAlso _
       OwnerText <> "FBLINT-COMPILER-CACHE-2" + Chr(13, 10) Then Return ""
    Return DirectoryPath
End Function


Function FblintCacheSlot(ByRef DirectoryPath As String, ByRef RequestKey As String) As String
    Return JoinPath(DirectoryPath, Left(RequestKey, CACHE_KEY_FILENAME_CHARS))
End Function

Function FblintCacheBackendName(ByRef OutputPath As String, ByRef ExtensionText As String) As String
    If ExtensionText <> ".asm" AndAlso ExtensionText <> ".c" AndAlso ExtensionText <> ".ll" Then Return ""
    Dim As String OldExtension = FileExtensionLower(OutputPath)
    Return Left(OutputPath, Len(OutputPath) - Len(OldExtension)) + ExtensionText
End Function

Function FblintCacheRemoveSlot(ByRef SlotPath As String) As Integer
    ' Only fixed children of our dedicated cache directory are ever removed.
    ' The model is the enumeration anchor. Remove it last so interrupted
    ' eviction leaves the remaining owned artifacts discoverable next time.
    Dim As String Extensions(0 To 4) = {CACHE_MANIFEST_EXT, CACHE_DIAGNOSTICS_EXT, CACHE_BACKEND_EXT, CACHE_STDOUT_EXT, CACHE_MODEL_EXT}
    For Index As Integer = 0 To UBound(Extensions)
        Dim As String ArtifactPath = SlotPath + Extensions(Index)
        If PathExists(ArtifactPath) Then
            If Kill(ArtifactPath) <> 0 Then Return 0
        End If
    Next Index
    Return -1
End Function

Function FblintCacheMakeRoom(ByRef DirectoryPath As String, ByRef CurrentSlot As String, _
    ByVal NewBytes As LongInt) As Integer
    ' The manifest verifies the full request hash. Enumerate only
    ' owned artifact names; unrelated directory contents are never eviction candidates.
    Dim As String SlotPaths(0 To SEMANTIC_DISK_CACHE_ENTRIES - 1)
    Dim As LongInt SlotBytes(0 To SEMANTIC_DISK_CACHE_ENTRIES - 1), TotalBytes
    Dim As String Extensions(0 To 4) = {CACHE_MANIFEST_EXT, CACHE_MODEL_EXT, CACHE_DIAGNOSTICS_EXT, CACHE_BACKEND_EXT, CACHE_STDOUT_EXT}
    Dim As String Pattern = JoinPath(DirectoryPath, "*" + CACHE_MODEL_EXT)
    Dim As String EntryName = Dir(Pattern)
    Dim As Integer Count
    If Len(EntryName) Then
        Do
            Dim As String Stem = Left(EntryName, Len(EntryName) - Len(CACHE_MODEL_EXT))
            Stem = LCase(Stem)
            Dim As Integer Owned = (Len(Stem) = CACHE_KEY_FILENAME_CHARS)
            For Index As Integer = 0 To Len(Stem) - 1
                If InStr("0123456789abcdef", Chr(Stem[Index])) = 0 Then Owned = 0: Exit For
            Next Index
            If Owned Then
                Dim As String SlotPath = JoinPath(DirectoryPath, Stem)
                If SlotPath <> CurrentSlot Then
                    If Count >= SEMANTIC_DISK_CACHE_ENTRIES Then Return 0
                    SlotPaths(Count) = SlotPath
                    For Index As Integer = 0 To UBound(Extensions)
                        Dim As String ArtifactPath = SlotPath + Extensions(Index)
                        If PathExists(ArtifactPath) Then SlotBytes(Count) += FileLen(ArtifactPath)
                    Next Index
                    TotalBytes += SlotBytes(Count)
                    Count += 1
                End If
            End If
            EntryName = Dir()
        Loop While Len(EntryName)
    End If
    For Slot As Integer = 0 To Count - 1
        If TotalBytes <= SEMANTIC_DISK_CACHE_BYTES - NewBytes AndAlso Count - Slot < SEMANTIC_DISK_CACHE_ENTRIES Then Exit For
        If FblintCacheRemoveSlot(SlotPaths(Slot)) = 0 Then Return 0
        TotalBytes -= SlotBytes(Slot)
    Next Slot
    Return (TotalBytes <= SEMANTIC_DISK_CACHE_BYTES - NewBytes)
End Function

' -------------------------------------------------------------------------
' Compiler dependency manifests
' -------------------------------------------------------------------------

Type FblintCacheIdentityPath
    Identity As LongInt
    Path As String
End Type

Function FblintCacheFindIdentity(Paths() As FblintCacheIdentityPath, ByVal Count As Integer, _
    ByVal Identity As LongInt) As String
    For Index As Integer = 0 To Count - 1
        If Paths(Index).Identity = Identity Then Return Paths(Index).Path
    Next Index
    Return ""
End Function

Function FblintCacheManifest(ByRef ModelPath As String, ByRef SourcePath As String, _
    ByRef IncludePaths As String, ByRef RequestKey As String, ByRef BackendExtension As String, _
    ByVal Indexed As Integer = 0) As String
    Dim As FbcSemReader Reader
    If Indexed Then
        If Schema27FactsComplete = 0 OrElse Schema27LoadedModelPath <> ModelPath OrElse Schema27Binary = 0 Then Return ""
    Else
        Dim As String ModelBytes
        If FblintCacheReadBytes(ModelPath, ModelBytes, FBCSEM_BINARY_MAX_BYTES) = 0 Then Return ""
        If FbcSemStart(Reader, ModelBytes) = 0 OrElse Reader.Binary = 0 Then Return ""
    End If
    Dim As String LineText, Manifest = "FBLSEM-CACHE" + Chr(9) + "1" + Chr(9) + RequestKey + Chr(10)
    Dim RevisionPaths(0 To 4999) As FblintCacheIdentityPath
    Dim ContextPaths(0 To 4999) As FblintCacheIdentityPath
    Dim As Integer SourceCount, IncludeCount, FooterSeen, ContextCount
    Dim As Integer CacheStable, RowIndex = 1
    Do
        If Indexed Then
            If RowIndex > Schema27RowCount Then Exit Do
            LineText = Schema27LineText(RowIndex)
            RowIndex += 1
        ElseIf FbcSemNext(Reader, LineText) = 0 Then
            Exit Do
        End If
        If FooterSeen Then Return ""
        Dim As String TagText = FblintTsvField(LineText, 0)
        Select Case TagText
        Case "Q"
            ' The compiler owns backend names. Unknown future backends
            ' decline caching instead of guessing which emitted file to retain.
            Select Case FblintTsvField(LineText, 5)
            Case "gas", "gas64": BackendExtension = ".asm"
            Case "gcc", "clang": BackendExtension = ".c"
            Case "llvm": BackendExtension = ".ll"
            Case Else: Return ""
            End Select
        Case "CAP"
            If FblintTsvField(LineText, 2) = "cache-stable-inputs" Then
                If FblintTsvField(LineText, 3) <> "available" Then Return ""
                CacheStable = -1
            End If
        Case "FILE"
            Dim As LongInt Identity
            If FblintParseSemanticInteger(FblintTsvField(LineText, 1), Identity) = 0 OrElse _
               Identity < 1 OrElse SourceCount > UBound(RevisionPaths) OrElse _
               FblintTsvField(LineText, 6) <> "regular" Then Return ""
            Dim As String PhysicalPath, Digest = LCase(FblintTsvField(LineText, 4))
            If FblintSemanticDecodeField(FblintTsvField(LineText, 2), PhysicalPath) = 0 Then Return ""
            If Len(Digest) <> 64 OrElse FblintContextDigest(PhysicalPath) <> Digest Then Return ""
            RevisionPaths(SourceCount).Identity = Identity
            RevisionPaths(SourceCount).Path = PhysicalPath
            Manifest += "F" + Chr(9) + FblintCacheEscape(PhysicalPath) + Chr(9) + Digest + Chr(10)
            SourceCount += 1
        Case "SRC"
            Dim As LongInt Identity, Revision
            If FblintParseSemanticInteger(FblintTsvField(LineText, 1), Identity) = 0 OrElse _
               FblintParseSemanticInteger(FblintTsvField(LineText, 3), Revision) = 0 Then Return ""
            If Identity < 1 OrElse ContextCount > UBound(ContextPaths) OrElse Revision < 1 Then Return ""
            Dim As String PhysicalPath = FblintCacheFindIdentity(RevisionPaths(), SourceCount, Revision)
            If Len(PhysicalPath) = 0 Then Return ""
            ContextPaths(ContextCount).Identity = Identity
            ContextPaths(ContextCount).Path = PhysicalPath
            ContextCount += 1
        Case "INC"
            Dim As LongInt ParentId
            If FblintParseSemanticInteger(FblintTsvField(LineText, 2), ParentId) = 0 OrElse _
               ParentId < 0 Then Return ""
            Dim As String ParentPath = SourcePath, RequestedPath, ResolvedPath
            If ParentId > 0 Then ParentPath = FblintCacheFindIdentity(ContextPaths(), ContextCount, ParentId)
            If Len(ParentPath) = 0 Then Return ""
            If FblintSemanticDecodeField(FblintTsvField(LineText, 3), RequestedPath) = 0 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 4), ResolvedPath) = 0 Then Return ""
            If Len(ResolvedPath) Then
                If FblintCacheResolveInclude(ParentPath, RequestedPath, IncludePaths) <> FblintCacheFullPath(ResolvedPath) Then Return ""
                Manifest += "I" + Chr(9) + FblintCacheEscape(ParentPath) + Chr(9) + _
                    FblintCacheEscape(RequestedPath) + Chr(9) + FblintCacheEscape(ResolvedPath) + Chr(10)
                IncludeCount += 1
            End If
        Case "END"
            If FblintTsvField(LineText, 11) <> "1" Then Return ""
            FooterSeen = -1
        Case "R", "RECOVERY": Return ""
        End Select
        If Len(Manifest) > SEMANTIC_DISK_CACHE_MANIFEST_BYTES Then Return ""
    Loop
    If Len(Reader.Failure) OrElse FooterSeen = 0 OrElse SourceCount = 0 OrElse CacheStable = 0 Then Return ""
    Manifest += "END" + Chr(9) + LTrim(Str(SourceCount)) + Chr(9) + LTrim(Str(IncludeCount)) + Chr(10)
    Return Manifest
End Function

' -------------------------------------------------------------------------
' Verified artifact reuse
' -------------------------------------------------------------------------

Function FblintCacheRead(ByRef SlotPath As String, ByRef RequestKey As String, _
    ByRef IncludePaths As String, ByRef ModelPath As String, ByRef OutputPath As String, _
    ByRef DiagnosticPath As String, ByRef CompilerOutput As String) As Integer
    Dim As Integer Valid = -1, FirstLine = -1, FooterSeen, ArtifactSeen, Cursor = 1
    Dim As Integer SourceCount, IncludeCount
    Dim As String ManifestPath = SlotPath + CACHE_MANIFEST_EXT, LineText
    Dim As String Digests(0 To 3), Targets(0 To 3) = {ModelPath, DiagnosticPath, OutputPath, ""}
    Dim As String BackendExtension
    Dim As String Extensions(0 To 3) = {CACHE_MODEL_EXT, CACHE_DIAGNOSTICS_EXT, CACHE_BACKEND_EXT, CACHE_STDOUT_EXT}
    Dim As String Manifest
    If FblintCacheReadBytes(ManifestPath, Manifest, SEMANTIC_DISK_CACHE_MANIFEST_BYTES) = 0 Then Return 0
    Do While Cursor <= Len(Manifest)
        Dim As Integer Ending = InStr(Cursor, Manifest, Chr(10))
        If Ending = 0 Then Return 0
        LineText = Mid(Manifest, Cursor, Ending - Cursor)
        If Right(LineText, 1) = Chr(13) Then LineText = Left(LineText, Len(LineText) - 1)
        Cursor = Ending + 1
        If FooterSeen Then Valid = 0: Exit Do
        If FirstLine Then
            FirstLine = 0
            If LineText <> "FBLSEM-CACHE" + Chr(9) + "1" + Chr(9) + RequestKey Then Valid = 0: Exit Do
            Continue Do
        End If
        Select Case FblintTsvField(LineText, 0)
        Case "A"
            If ArtifactSeen OrElse FblintTsvFieldCount(LineText) <> 6 Then Return 0
            ArtifactSeen = -1
            For Index As Integer = 0 To 3
                Digests(Index) = FblintTsvField(LineText, Index + 1)
            Next Index
            BackendExtension = FblintTsvField(LineText, 5)
            Targets(2) = FblintCacheBackendName(OutputPath, BackendExtension)
        Case "F"
            Dim As String PhysicalPath
            If FblintTsvFieldCount(LineText) <> 3 OrElse Len(FblintTsvField(LineText, 2)) <> 64 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 1), PhysicalPath) = 0 OrElse _
               FblintContextDigest(PhysicalPath) <> FblintTsvField(LineText, 2) Then Valid = 0: Exit Do
            SourceCount += 1
        Case "I"
            Dim As String ParentPath, RequestedPath, ResolvedPath
            If FblintTsvFieldCount(LineText) <> 4 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 1), ParentPath) = 0 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 2), RequestedPath) = 0 OrElse _
               FblintSemanticDecodeField(FblintTsvField(LineText, 3), ResolvedPath) = 0 Then Valid = 0: Exit Do
            If FblintCacheResolveInclude(ParentPath, RequestedPath, IncludePaths) <> FblintCacheFullPath(ResolvedPath) Then Valid = 0: Exit Do
            IncludeCount += 1
        Case "END"
            If FblintTsvFieldCount(LineText) <> 3 OrElse _
               FblintTsvField(LineText, 1) <> LTrim(Str(SourceCount)) OrElse _
               FblintTsvField(LineText, 2) <> LTrim(Str(IncludeCount)) Then Valid = 0: Exit Do
            FooterSeen = -1
        Case Else: Valid = 0: Exit Do
        End Select
    Loop
    If Valid = 0 OrElse ArtifactSeen = 0 OrElse FooterSeen = 0 OrElse SourceCount = 0 OrElse Len(Targets(2)) = 0 Then Return 0
    For Index As Integer = 0 To 3
        If Index = 1 AndAlso Len(DiagnosticPath) = 0 Then Continue For
        Dim As String ArtifactPath = SlotPath + Extensions(Index)
        If Len(Digests(Index)) <> 64 OrElse FblintContextDigest(ArtifactPath) <> Digests(Index) Then Return 0
        If Index < 3 Then
            If FblintCacheCopyFile(ArtifactPath, Targets(Index)) = 0 Then Return 0
            If FblintContextDigest(Targets(Index)) <> Digests(Index) Then Return 0
        Else
            If FblintCacheReadBytes(ArtifactPath, CompilerOutput, FBLINT_MAX_COMPILER_OUTPUT) = 0 Then Return 0
        End If
    Next Index
    Return -1
End Function

Function FblintSemanticDiskLookup(ByRef DirectoryPath As String, ByRef RequestKey As String, _
    ByRef IncludePaths As String, ByRef ModelPath As String, ByRef OutputPath As String, _
    ByRef DiagnosticPath As String, ByRef CompilerOutput As String) As Integer
    If Len(DirectoryPath) = 0 OrElse Len(RequestKey) <> 64 Then Return 0
    Dim As FILE Ptr CacheLock = FblintCacheLock(DirectoryPath)
    If CacheLock = 0 Then Return 0
    Dim As String SlotPath = FblintCacheSlot(DirectoryPath, RequestKey)
    Dim As Integer Hit = FblintCacheRead(SlotPath, RequestKey, IncludePaths, ModelPath, OutputPath, DiagnosticPath, CompilerOutput)
    FblintCacheUnlock CacheLock
    If Hit Then
        FblintIncrementCacheCounter SemanticDiskCacheHits
    Else
        FblintIncrementCacheCounter SemanticDiskCacheMisses
    End If
    Return Hit
End Function

' -------------------------------------------------------------------------
' Artifact publication
' -------------------------------------------------------------------------

Sub FblintSemanticDiskStore(ByRef DirectoryPath As String, ByRef RequestKey As String, _
    ByRef SourcePath As String, ByRef IncludePaths As String, ByRef ModelPath As String, _
    ByRef OutputPath As String, ByRef DiagnosticPath As String, ByRef CompilerOutput As String)
    If Len(DirectoryPath) = 0 OrElse Len(RequestKey) <> 64 Then Exit Sub
    Dim As String BackendExtension
    Dim As String Manifest = FblintCacheManifest(ModelPath, SourcePath, IncludePaths, RequestKey, BackendExtension)
    If Len(Manifest) = 0 Then Exit Sub
    Dim As String Paths(0 To 3) = {ModelPath, DiagnosticPath, OutputPath, ""}
    Paths(2) = FblintCacheBackendName(OutputPath, BackendExtension)
    Dim As String Extensions(0 To 3) = {CACHE_MODEL_EXT, CACHE_DIAGNOSTICS_EXT, CACHE_BACKEND_EXT, CACHE_STDOUT_EXT}
    Dim As LongInt Bytes = Len(CompilerOutput)
    Dim As String Digests(0 To 3)
    For Index As Integer = 0 To 2
        If Index = 1 AndAlso Len(DiagnosticPath) = 0 Then Continue For
        If PathExists(Paths(Index)) = 0 Then Exit Sub
        Bytes += FileLen(Paths(Index))
        If Bytes > SEMANTIC_DISK_CACHE_ENTRY_BYTES Then Exit Sub
        Digests(Index) = FblintContextDigest(Paths(Index))
        If Len(Digests(Index)) <> 64 Then Exit Sub
    Next Index
    Digests(3) = FblintCacheTextDigest(CompilerOutput)
    Dim As String ArtifactLine = "A"
    For Index As Integer = 0 To 3
        ArtifactLine += Chr(9) + Digests(Index)
    Next Index
    ArtifactLine += Chr(9) + BackendExtension
    Dim As Integer HeaderEnd = InStr(Manifest, Chr(10))
    Manifest = Left(Manifest, HeaderEnd) + ArtifactLine + Chr(10) + Mid(Manifest, HeaderEnd + 1)
    If Len(Manifest) > SEMANTIC_DISK_CACHE_MANIFEST_BYTES OrElse _
       Bytes > SEMANTIC_DISK_CACHE_ENTRY_BYTES - Len(Manifest) Then Exit Sub
    Dim As FILE Ptr CacheLock = FblintCacheLock(DirectoryPath)
    If CacheLock = 0 Then Exit Sub
    Dim As String SlotPath = FblintCacheSlot(DirectoryPath, RequestKey)
    Dim As Integer Valid = FblintCacheMakeRoom(DirectoryPath, SlotPath, Bytes + Len(Manifest))
    If Valid Then
        Valid = FblintCacheRemoveSlot(SlotPath)
    End If
    If Valid Then
        For Index As Integer = 0 To 2
            If Index = 1 AndAlso Len(DiagnosticPath) = 0 Then Continue For
            Dim As String ArtifactPath = SlotPath + Extensions(Index)
            If FblintCacheCopyFile(Paths(Index), ArtifactPath, -1) = 0 Then Valid = 0: Exit For
            If FblintContextDigest(ArtifactPath) <> Digests(Index) Then Valid = 0: Exit For
        Next Index
    End If
    If Valid Then
        Dim As String ArtifactPath = SlotPath + CACHE_STDOUT_EXT
        Valid = FblintCacheWriteBytes(ArtifactPath, CompilerOutput)
    End If
    If Valid Then
        ' Publishing the manifest last is the commit. A crash before this point
        ' leaves no reusable entry; readers never trust a partial artifact set.
        Dim As String ManifestPath = SlotPath + CACHE_MANIFEST_EXT
        Valid = FblintCacheWriteBytes(ManifestPath, Manifest)
    End If
    If Valid Then
        FblintIncrementCacheCounter SemanticDiskCacheStores
    Else
        FblintCacheRemoveSlot SlotPath
    End If
    FblintCacheUnlock CacheLock
End Sub

#Endif
' end of fb_linter_semantic_disk_cache.bi
