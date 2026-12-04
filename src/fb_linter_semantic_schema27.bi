' Project: fb-linter
' File: fb_linter_semantic_schema27.bi
' Purpose: Validate and retain the compiler's complete schema-27 model.
' Responsibilities: Bounded record indexing, provenance, graph validation and
'                  source-scoped core replay.
' This file intentionally does NOT parse source or reconstruct compiler facts.
'
' Ownership: The per-analysis index owns its strings and arrays. A rejected
' model releases the entire index. The shared schema-20 identity rules consume
' the frozen schema-27 rows only after the new graph has passed validation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_SCHEMA27_BI
#Define FB_LINTER_SEMANTIC_SCHEMA27_BI

#Ifdef FBLINT_SCHEMA27_TRACE
#Define Schema27Trace(MessageText) TraceLog MessageText
#Else
#Define Schema27Trace(MessageText)
#Endif

' -------------------------------------------------------------------------
' Per-model record index
' -------------------------------------------------------------------------

' These are consumer budgets, not assertions about the compiler's limits.
' Refusing an oversized model is an analysis failure, never partial success.
' Keep the shared 1.75 GiB file cap below signed 32-bit line-pool offsets.
' The separate row limit bounds the combined model record inventory.
Const SCHEMA27_BYTE_LIMIT As LongInt = 1792 * 1024 * 1024
Const SCHEMA27_ROW_LIMIT As LongInt = 80 * 1024 * 1024
' Declarations permit eight pointer levels. Taking their address produces
' a valid ninth-level temporary expression before dereference or conversion.
Const SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT As Integer = 9
Const SCHEMA27_HASH_SIZE As Integer = 65536
' Large exports need more buckets to keep decoded-key comparisons bounded in
' practice. Allocate the bucket arrays to the active model size so smaller
' models do not reserve the large-model index budget.
' The 1.75 GiB model limit needs fewer than 14 million 128-byte buckets.
Const SCHEMA27_MAX_HASH_SIZE As Integer = 16777216
Const SCHEMA27_HASH_ROW_BYTES As Integer = 128
Const SCHEMA27_FNV_OFFSET As ULong = 2166136261
Const SCHEMA27_FNV_PRIME As ULong = 16777619
Const SCHEMA27_TAGS As String = "|FBCSEM|M|D|S|B|I|P|V|N|E|END|T|A|F|G|U|C|H|K|J|O|Q|Y|Z|ASM|DCL|CTX|OPT|USE|FILE|SRC|SRE|INC|MAP|ORIG|LOC|PPB|PPD|PPE|PPT|PPS|MD|MT|MI|MA|MS|MC|ME|ML|MR|ST|STE|BLK|BEND|OWN|CAP|ACC|SOP|EX|NT|PH|NP|EV|CB|CN|CE|CL|DI|COM|"

Type Schema27Record
    LineOffset As Long
    LineLength As Long
    KeyText As String
    NextTag As Long
    NextHash As Long
    AliasIndex As Long
    ModuleOrdinal As Long
    WorkCount As Long
    WorkValue As Long
    WorkOrdinal As Long
End Type

Type Schema27AliasRecord
    KeyText As String
    RowIndex As Long
    NextHash As Long
End Type

' This state belongs to one root analysis. No other thread may read it while
' a model is being built or reset, matching the existing semantic indexes.
Dim Shared Schema27Rows() As Schema27Record
Dim Shared Schema27Aliases() As Schema27AliasRecord
Dim Shared As Long Schema27RowCount, Schema27Capacity
Dim Shared As Long Schema27AliasCount, Schema27AliasCapacity
Dim Shared As Long Schema27LinePoolUsed
Dim Shared As String Schema27LinePool
Dim Shared As Long Schema27TagHeads(0 To 68), Schema27TagTails(0 To 68)
Dim Shared As Long Schema27TagCounts(0 To 68)
Dim Shared As Long Schema27HashHeads()
Dim Shared As Long Schema27AliasHeads()
Dim Shared As Integer Schema27HashSize = SCHEMA27_HASH_SIZE
Dim Shared As Integer Schema27HashArraysAllocated
Dim Shared As Integer Schema27FactsComplete
Dim Shared As ULongInt Schema27Epoch
Dim Shared As Integer Schema27EpochExhausted
Dim Shared As Integer Schema27IndexLoaded
Dim Shared As String Schema27Failure
Dim Shared As FbcSemReader Ptr Schema27Binary
Dim Shared As String Schema27LoadedModelPath

' A nonce belongs to the indexed rows, including while a replay suspends them.
' Restoring those exact rows restores their nonce; a fresh load gets a new one.
' At exhaustion, zero disables dependent caches instead of reusing an identity.
Const SCHEMA27_INDEX_NONCE_MAX As LongInt = &h7FFFFFFFFFFFFFFF
Dim Shared As LongInt Schema27IndexNonce, Schema27IndexSequence

' A validated compilation model is immutable, but a project lint analyzes many
' physical files from it. Retain one compact source owner for each core row so
' later files can replay the shared binding/procedure facts plus only their own
' AST and expression rows. No semantic record text is duplicated.
Const SCHEMA27_CORE_SOURCE_LIMIT As Integer = 65534
Const SCHEMA27_CORE_SOURCE_TEXT_LIMIT As LongInt = 16 * 1024 * 1024
Dim Shared As LongInt Schema27CoreReplayOwner
Dim Shared As Long Schema27CoreReplayCount
Dim Shared Schema27CoreReplayTags() As UByte
Dim Shared Schema27CoreReplaySources() As UShort
Dim Shared Schema27CoreReplaySourcePaths() As String
Dim Shared As Integer Schema27CoreReplaySourceCount
Dim Shared As LongInt Schema27CoreReplaySourceTextBytes
Dim Shared As String Schema27CoreReplayLastPath
Dim Shared As Integer Schema27CoreReplayLastSlot
Dim Shared As String Schema27CoreReplayLastEncodedPath
Dim Shared As Integer Schema27CoreReplayLastEncodedSlot
Dim Shared As Integer Schema27CoreReplayProcedureSourceSlot
Dim Shared As Integer Schema27CoreReplayBuilding
Dim Shared As Integer Schema27CoreReplayComplete
Dim Shared As Integer Schema27CoreReplayDisabled
Dim Shared As LongInt Schema27ProjectedCoreBuildCount
Dim Shared As LongInt Schema27ProjectedCoreHitCount
Dim Shared As LongInt Schema27ProjectedCoreUsed

Sub ResetSchema27Facts()
    ' Receipt views must not survive model replacement or core-cache restore.
    ' Exhaustion refuses new views instead of reusing an ancient generation.
    If Schema27Epoch = &hffffffffffffffffull Then Schema27EpochExhausted = -1
    If Schema27EpochExhausted Then
        Schema27Epoch = 0
    Else
        Schema27Epoch += 1
    End If
    Schema27IndexNonce = 0
    If Schema27IndexSequence < SCHEMA27_INDEX_NONCE_MAX Then
        Schema27IndexSequence += 1
        Schema27IndexNonce = Schema27IndexSequence
    End If
    Erase Schema27Rows
    Erase Schema27Aliases
    Erase Schema27TagHeads
    Erase Schema27TagTails
    Erase Schema27TagCounts
    Erase Schema27HashHeads
    Erase Schema27AliasHeads
    Schema27HashArraysAllocated = 0
    Schema27HashSize = SCHEMA27_HASH_SIZE
    Schema27RowCount = 0
    Schema27Capacity = 0
    Schema27AliasCount = 0
    Schema27AliasCapacity = 0
    Schema27LinePoolUsed = 0
    Schema27LinePool = ""
    If Schema27Binary <> 0 Then Delete Schema27Binary
    Schema27Binary = 0
    Schema27LoadedModelPath = ""
    Schema27FactsComplete = 0
    Schema27IndexLoaded = 0
    Schema27Failure = ""
End Sub

Function Schema27Tag(ByRef TagText As String) As Integer
    ' The tag vocabulary never changes. Cache its byte-position ordinals once
    ' instead of allocating a one-character Mid string for every preceding
    ' byte on every record, lookup and count query.
    Static As Integer Ordinals(0 To Len(SCHEMA27_TAGS))
    Static As Integer Initialized
    If Initialized = 0 Then
        Dim As Integer TagIndex
        For I As Integer = 1 To Len(SCHEMA27_TAGS)
            Ordinals(I) = TagIndex
            If Asc(SCHEMA27_TAGS, I) = Asc("|") Then TagIndex += 1
        Next I
        Initialized = -1
    End If
    Dim As Integer Position = InStr(SCHEMA27_TAGS, "|" + TagText + "|")
    If Position = 0 Then Return -1
    Return Ordinals(Position)
End Function

#Include Once "fb_linter_semantic_key.bi"

Function Schema27Hash(ByRef KeyText As Const String) As ULong
    ' FNV-1a mixes each decoded byte into a fixed-width unsigned accumulator;
    ' its 32-bit wrap is intentional on both 32-bit and 64-bit hosts.
    ' Full key equality, not the hash, still decides record identity.
    Dim As ULong HashValue = SCHEMA27_FNV_OFFSET
    If Len(KeyText) = 0 Then Return HashValue
    Dim As Const UByte Ptr KeyBytes = StrPtr(KeyText)
    For I As Integer = 0 To Len(KeyText) - 1
        HashValue = (HashValue Xor CULng(KeyBytes[I])) * SCHEMA27_FNV_PRIME
    Next I
    Return HashValue
End Function

Function Schema27Bucket(ByRef KeyText As String) As Integer
    ' Rule-owned indexes retain their original fixed-width bucket contract.
    Return Schema27Hash(KeyText) And (SCHEMA27_HASH_SIZE - 1)
End Function

Function Schema27IndexBucket(ByRef KeyText As Const String) As Integer
    ' Only the model-owned tables use the larger active bucket width.
    Return Schema27Hash(KeyText) And (Schema27HashSize - 1)
End Function

Function Schema27FindKey(ByRef KeyText As Const String, ByVal Bucket As Integer) As Long
    If Schema27HashArraysAllocated = 0 OrElse _
       Bucket < 0 OrElse Bucket >= Schema27HashSize Then Return 0
    Dim As Long RowIndex = Schema27HashHeads(Bucket)
    Do While RowIndex > 0
        If Schema27Rows(RowIndex).KeyText = KeyText Then Return RowIndex
        RowIndex = Schema27Rows(RowIndex).NextHash
    Loop
    Return 0
End Function

Function Schema27Find(ByRef TagText As Const String, ByRef First As Const String = "", _
    ByRef Second As Const String = "", ByRef Third As Const String = "") As Long
    Dim As String KeyText = Schema27Key(TagText, First, Second, Third)
    Return Schema27FindKey(KeyText, Schema27IndexBucket(KeyText))
End Function

Function Schema27LineText(ByVal RowIndex As Long) As String
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then Return ""
    If Schema27Binary <> 0 Then Return FbcSemLine(*Schema27Binary, _
        Schema27Rows(RowIndex).LineOffset, Schema27Rows(RowIndex).LineLength)
    If Schema27Rows(RowIndex).LineLength = 0 Then Return ""
    Return Mid$(Schema27LinePool, Schema27Rows(RowIndex).LineOffset + 1, _
        Schema27Rows(RowIndex).LineLength)
End Function

Declare Function Schema27TokenFieldCount(ByVal RowIndex As Long) As Integer
Declare Function Schema27TokenField(ByVal RowIndex As Long, _
    ByVal FieldIndex As Integer, ByRef ResultText As String) As Integer

Function FblintCursorOpen(ByRef Cursor As FblintModelCursor, ByRef ModelPath As String) As Integer
    ' Reopening transfers ownership rather than abandoning an earlier reader.
    If Cursor.Reader <> 0 Then Delete Cursor.Reader
    Cursor.Reader = 0
    Cursor.RowIndex = 1
    Cursor.Failed = 0
    Cursor.UseIndex = (Schema27FactsComplete <> 0 AndAlso Schema27LoadedModelPath = ModelPath)
    If Cursor.UseIndex Then Return -1
    Cursor.Reader = New FbcSemReader
    If Cursor.Reader = 0 Then Return 0
    If FbcSemLoad(*Cursor.Reader, ModelPath) = 0 Then
        Delete Cursor.Reader
        Cursor.Reader = 0
        Return 0
    End If
    Return -1
End Function

Function FblintCursorNext(ByRef Cursor As FblintModelCursor, ByRef LineText As String) As Integer
    If Cursor.UseIndex Then
        If Cursor.RowIndex > Schema27RowCount Then Return 0
        LineText = Schema27LineText(Cursor.RowIndex)
        Cursor.RowIndex += 1
        Return -1
    End If
    If Cursor.Reader = 0 Then Return 0
    Dim As Integer Result = FbcSemNext(*Cursor.Reader, LineText)
    If Len(Cursor.Reader->Failure) Then Cursor.Failed = -1
    Return Result
End Function

Sub FblintCursorClose(ByRef Cursor As FblintModelCursor)
    If Cursor.Reader <> 0 Then Delete Cursor.Reader
    Cursor.Reader = 0
    Cursor.UseIndex = 0
    Cursor.RowIndex = 0
End Sub

Function Schema27Fields(ByVal RowIndex As Long, Fields() As String) As Integer
    Dim As Integer FieldCount = Schema27TokenFieldCount(RowIndex)
    If FieldCount < 1 OrElse FieldCount > UBound(Fields) + 1 Then Return 0

    For FieldIndex As Integer = 0 To FieldCount - 1
        If Schema27TokenField(RowIndex, FieldIndex, Fields(FieldIndex)) = 0 Then _
            Return 0
    Next FieldIndex
    Return FieldCount
End Function

Function Schema27UncachedValue(ByVal RowIndex As Long, ByVal FieldIndex As Integer) As String
    Dim As String Result, LineText
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then Return ""
    LineText = Schema27LineText(RowIndex)
    If FblintSemanticDecodeField(FblintTsvField(LineText, FieldIndex), Result) = 0 Then Return ""
    Return Result
End Function

' One derived cache belongs to the exact immutable row index. A replacement
' index, restored snapshot or changed budget causes a fresh set of boundaries.
' Raw offsets and pooled bytes are immutable for that index; row work fields
' remain independent. The loading thread creates every affordable boundary,
' then freezes the cache before any validation worker may read it. The cap
' covers retained arrays, and a low budget leaves uncached reads available.
Const SCHEMA27_FIELD_CACHE_BYTES As LongInt = 128 * 1024 * 1024
Dim Shared As LongInt Schema27FieldCacheBudget = SCHEMA27_FIELD_CACHE_BYTES
Dim Shared As LongInt Schema27FieldCacheOwner, Schema27FieldCacheOwnerBudget
Dim Shared As Long Schema27FieldCacheRows, Schema27FieldCacheUsed = 1, Schema27FieldCacheCapacity
Dim Shared Schema27FieldCacheMap() As Long
Dim Shared Schema27FieldCacheStarts() As ULong
Dim Shared As Integer Schema27FieldCacheDisabled
Dim Shared As Integer Schema27FieldCacheFrozen
Dim Shared As LongInt Schema27FieldCacheFrozenOwner
Dim Shared As LongInt Schema27TokenizedRowTotal
Dim Shared As LongInt Schema27TokenFallbackRowTotal
Dim Shared As LongInt Schema27TokenPeakBytes
Dim Shared As LongInt Schema27TokenizedModelTotal
Dim Shared As LongInt Schema27FrozenRowTotal

Function Schema27EnsureTokenRow(ByVal RowIndex As Long) As Long
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then Return 0
    If Schema27IndexNonce <= 0 Then Return 0
    If Schema27FieldCacheOwner <> Schema27IndexNonce OrElse Schema27FieldCacheRows <> Schema27RowCount OrElse Schema27FieldCacheOwnerBudget <> Schema27FieldCacheBudget Then
        Erase Schema27FieldCacheMap
        Erase Schema27FieldCacheStarts
        Schema27FieldCacheUsed = 1
        Schema27FieldCacheCapacity = 0
        Schema27FieldCacheDisabled = 0
        Schema27FieldCacheFrozen = 0
        Schema27FieldCacheFrozenOwner = 0
        Schema27FieldCacheOwner = Schema27IndexNonce
        Schema27FieldCacheRows = Schema27RowCount
        Schema27FieldCacheOwnerBudget = Schema27FieldCacheBudget
        If Schema27FieldCacheBudget <= 0 OrElse Schema27FieldCacheBudget > SCHEMA27_FIELD_CACHE_BYTES OrElse _
           (CLngInt(Schema27FieldCacheRows) + 1) * Sizeof(Long) >= Schema27FieldCacheBudget Then
            Schema27FieldCacheDisabled = -1
        Else
            ReDim Schema27FieldCacheMap(0 To Schema27FieldCacheRows)
        End If
    End If
    If Schema27FieldCacheDisabled Then Return 0
    Dim As Long Slot = Schema27FieldCacheMap(RowIndex)
    If Slot = 0 Then
        ' A zero slot after publication is a cache miss, not permission for a
        ' worker to resize shared arrays. Fall back to the immutable line pool.
        If Schema27FieldCacheFrozen <> 0 AndAlso _
           Schema27FieldCacheFrozenOwner = Schema27IndexNonce Then Return 0
        Dim As String LineText
        Dim As Long FieldCount
        If Schema27Binary <> 0 AndAlso Schema27Rows(RowIndex).LineLength > 0 Then
            FieldCount = Schema27Binary->Bytes_Text[Schema27Rows(RowIndex).LineOffset + 1] + 1
        Else
            LineText = Schema27LineText(RowIndex)
            FieldCount = FblintTsvFieldCount(LineText)
        End If
        Dim As LongInt Needed = CLngInt(Schema27FieldCacheUsed) + FieldCount + 2
        Dim As LongInt Available = (Schema27FieldCacheBudget - (CLngInt(Schema27FieldCacheRows) + 1) * Sizeof(Long)) \ Sizeof(ULong)
        If Needed > Available Then
            Schema27FieldCacheMap(RowIndex) = -1
            Schema27TokenFallbackRowTotal += 1
            Return 0
        End If
        If Needed > Schema27FieldCacheCapacity Then
            Dim As LongInt NewCapacity = IIf(Schema27FieldCacheCapacity = 0, 1024, Schema27FieldCacheCapacity)
            Do While NewCapacity < Needed
                NewCapacity *= 2
            Loop
            If NewCapacity > Available Then NewCapacity = Available
            If Schema27FieldCacheCapacity = 0 Then
                ReDim Schema27FieldCacheStarts(0 To NewCapacity - 1)
            Else
                ReDim Preserve Schema27FieldCacheStarts(0 To NewCapacity - 1)
            End If
            Schema27FieldCacheCapacity = NewCapacity
        End If
        Dim As LongInt CacheBytes = _
            (CLngInt(Schema27FieldCacheRows) + 1) * Sizeof(Long) + _
            CLngInt(Schema27FieldCacheCapacity) * Sizeof(ULong)
        If CacheBytes > Schema27TokenPeakBytes Then _
            Schema27TokenPeakBytes = CacheBytes
        Slot = Schema27FieldCacheUsed
        Schema27FieldCacheStarts(Slot) = FieldCount
        If Schema27Binary <> 0 AndAlso Schema27Rows(RowIndex).LineLength > 0 Then
            Dim As Long RowStart = Schema27Rows(RowIndex).LineOffset
            Dim As Long Position = RowStart + 2
            Dim As Long Ending = RowStart + Schema27Rows(RowIndex).LineLength
            Schema27FieldCacheStarts(Slot + 1) = 0
            For Index As Long = 1 To FieldCount - 1
                Schema27FieldCacheStarts(Slot + 1 + Index) = Position - RowStart
                If FbcSemSkipValue(*Schema27Binary, Position, Ending) = 0 Then Return 0
            Next Index
            Schema27FieldCacheStarts(Slot + FieldCount + 1) = Ending - RowStart
        Else
            Dim As Long StartPosition = 0
            For Index As Long = 0 To FieldCount - 1
                Schema27FieldCacheStarts(Slot + 1 + Index) = StartPosition
                If Index < FieldCount - 1 Then StartPosition = InStr(StartPosition + 1, LineText, Chr(9))
            Next Index
            Schema27FieldCacheStarts(Slot + FieldCount + 1) = Len(LineText) + 1
        End If
        Schema27FieldCacheUsed = Needed
        ' Publish only the complete boundaries for this row.
        Schema27FieldCacheMap(RowIndex) = Slot
        Schema27TokenizedRowTotal += 1
    End If
    If Slot < 0 Then Return 0
    Return Slot
End Function

Function Schema27FreezeTokenCache() As Integer
    If Schema27IndexNonce <= 0 OrElse Schema27RowCount < 1 OrElse _
       Schema27IndexLoaded = 0 Then Return 0

    ' Schema27EnsureTokenRow owns all allocation. Visiting the complete model
    ' here guarantees that later workers only read the map and boundary pool.
    For RowIndex As Long = 1 To Schema27RowCount
        Schema27EnsureTokenRow RowIndex
    Next RowIndex

    If Schema27FieldCacheOwner <> Schema27IndexNonce OrElse _
       Schema27FieldCacheRows <> Schema27RowCount OrElse _
       Schema27FieldCacheOwnerBudget <> Schema27FieldCacheBudget Then Return 0

    Schema27FieldCacheFrozenOwner = Schema27IndexNonce
    Schema27FieldCacheFrozen = -1
    Schema27TokenizedModelTotal += 1
    Schema27FrozenRowTotal += Schema27RowCount
    Return -1
End Function

Function Schema27TokenFieldCount(ByVal RowIndex As Long) As Integer
    If Schema27Binary <> 0 Then
        If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then Return 0
        If Schema27Rows(RowIndex).LineLength = 0 Then Return 3
        Return Schema27Binary->Bytes_Text[Schema27Rows(RowIndex).LineOffset + 1] + 1
    End If
    Dim As Long Slot = Schema27EnsureTokenRow(RowIndex)
    If Slot > 0 Then Return CInt(Schema27FieldCacheStarts(Slot))
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then Return 0
    Dim As String LineText = Schema27LineText(RowIndex)
    Return FblintTsvFieldCount(LineText)
End Function

Function Schema27TokenField(ByVal RowIndex As Long, _
    ByVal FieldIndex As Integer, ByRef ResultText As String) As Integer

    ResultText = ""
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse _
       FieldIndex < 0 Then Return 0
    If Schema27Binary <> 0 Then
        Dim As String FieldText
        If Schema27Rows(RowIndex).LineLength = 0 Then
            FieldText = FblintTsvField(Schema27Binary->Header, FieldIndex)
            If FieldIndex > 2 Then Return 0
        Else
            Dim As Long Slot = Schema27EnsureTokenRow(RowIndex)
            If Slot > 0 AndAlso FieldIndex > 0 Then
                If FieldIndex >= Schema27FieldCacheStarts(Slot) Then Return 0
                Dim As Long Position = Schema27Rows(RowIndex).LineOffset + _
                    Schema27FieldCacheStarts(Slot + 1 + FieldIndex)
                If FbcSemReadValue(*Schema27Binary, Position, _
                    Schema27Rows(RowIndex).LineOffset + Schema27Rows(RowIndex).LineLength, FieldText, 0) = 0 Then Return 0
            ElseIf FbcSemField(*Schema27Binary, Schema27Rows(RowIndex).LineOffset, _
                Schema27Rows(RowIndex).LineLength, FieldIndex, FieldText) = 0 Then
                Return 0
            End If
        End If
        Return FblintSemanticDecodeField(FieldText, ResultText)
    End If
    Dim As Long Slot = Schema27EnsureTokenRow(RowIndex)
    If Slot = 0 Then
        Dim As String LineText = Schema27LineText(RowIndex)
        Dim As Integer FieldCount = FblintTsvFieldCount(LineText)
        If FieldIndex >= FieldCount Then Return 0
        Dim As String FieldText = FblintTsvField(LineText, FieldIndex)
        Return FblintSemanticDecodeField(FieldText, ResultText)
    End If
    If FieldIndex >= Schema27FieldCacheStarts(Slot) Then Return 0
    Dim As LongInt FieldStart = Schema27FieldCacheStarts(Slot + 1 + FieldIndex)
    Dim As LongInt FieldLength = Schema27FieldCacheStarts(Slot + 2 + FieldIndex) - FieldStart - 1
    Dim As String FieldText = Mid(Schema27LinePool, _
        Schema27Rows(RowIndex).LineOffset + 1 + FieldStart, FieldLength)
    ' MID owns this field copy. Move its descriptor to the caller when there
    ' are no escapes; neither buffer borrows bytes from the immutable pool.
    If InStr(FieldText, "%") = 0 Then
        Swap FieldText, ResultText
        Return -1
    End If
    Return FblintSemanticDecodeField(FieldText, ResultText)
End Function

Function Schema27Value(ByVal RowIndex As Long, ByVal FieldIndex As Integer) As String
    Dim As String ResultText
    If Schema27IndexNonce <= 0 OrElse Schema27IndexLoaded = 0 Then _
        Return Schema27UncachedValue(RowIndex, FieldIndex)
    If Schema27TokenField(RowIndex, FieldIndex, ResultText) = 0 Then Return ""
    Return ResultText
End Function

Function Schema27PrimitiveName(ByVal Dtype As LongInt, ByVal ModuleOrdinal As LongInt) As String
    If Dtype < 0 OrElse ModuleOrdinal < 1 Then Return ""
    Dim As LongInt PrimitiveRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    If PrimitiveRow = 0 OrElse Schema27Rows(PrimitiveRow).ModuleOrdinal <> ModuleOrdinal Then Return ""
    Return Schema27Value(PrimitiveRow, 2)
End Function

Function Schema27Alias(ByRef KeyText As String) As Long
    If Schema27HashArraysAllocated = 0 Then Return 0
    Dim As Long AliasIndex = Schema27AliasHeads(Schema27IndexBucket(KeyText))
    Do While AliasIndex > 0
        If Schema27Aliases(AliasIndex).KeyText = KeyText Then Return Schema27Aliases(AliasIndex).RowIndex
        AliasIndex = Schema27Aliases(AliasIndex).NextHash
    Loop
    Return 0
End Function

Function Schema27AddAlias(ByVal RowIndex As Long, ByRef KeyText As String, _
    ByVal Refresh As Integer = 0) As Integer
    If Schema27HashArraysAllocated = 0 Then Return 0
    Dim As Integer Bucket = Schema27IndexBucket(KeyText)
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse Schema27Rows(RowIndex).AliasIndex > 0 Then Return 0
    If Refresh = 0 AndAlso Schema27Alias(KeyText) > 0 Then Return 0
    If Schema27AliasCount + 1 >= Schema27AliasCapacity Then
        Dim As Long NewCapacity = Schema27AliasCapacity * 2
        If NewCapacity = 0 Then NewCapacity = 16
        ReDim Preserve Schema27Aliases(0 To NewCapacity - 1) As Schema27AliasRecord
        Schema27AliasCapacity = NewCapacity
    End If
    Schema27AliasCount += 1
    With Schema27Aliases(Schema27AliasCount)
        .KeyText = KeyText
        .RowIndex = RowIndex
        .NextHash = Schema27AliasHeads(Bucket)
    End With
    Schema27Rows(RowIndex).AliasIndex = Schema27AliasCount
    Schema27AliasHeads(Bucket) = Schema27AliasCount
    Return -1
End Function

Private Function Schema27ParseIntegerSpan(ByRef PoolText As String, _
    ByVal FieldStart As LongInt, ByVal FieldLength As LongInt, _
    ByRef Result As LongInt) As Integer

    ' Cached boundaries delimit the original wire bytes. Plain decimal fields
    ' need no temporary String or decoding allocation. Escaped fields retain
    ' the decoded parser; both paths use its existing integer magnitude limit.
    If FieldStart < 0 OrElse FieldStart > Len(PoolText) OrElse _
       FieldLength < 1 OrElse FieldLength > Len(PoolText) - FieldStart Then Return 0
    Dim As UByte Ptr PoolBytes = Cast(UByte Ptr, StrPtr(PoolText))
    Dim As LongInt Position = FieldStart, EndPosition = FieldStart + FieldLength
    Dim As Integer NegativeValue
    If PoolBytes[Position] = Asc("-") OrElse PoolBytes[Position] = Asc("+") Then
        NegativeValue = (PoolBytes[Position] = Asc("-"))
        Position += 1
        If Position = EndPosition Then Return 0
    End If
    Dim As LongInt Magnitude
    Do While Position < EndPosition
        Dim As Integer CharacterCode = PoolBytes[Position]
        If CharacterCode < Asc("0") OrElse CharacterCode > Asc("9") Then Return 0
        Dim As Integer Digit = CharacterCode - Asc("0")
        If Magnitude > (FBLINT_SEMANTIC_MAX_INTEGER - Digit) \ DECIMAL_RADIX Then Return 0
        Magnitude = Magnitude * DECIMAL_RADIX + Digit
        Position += 1
    Loop
    Result = Magnitude
    If NegativeValue Then Result = -Magnitude
    Return -1
End Function

Function Schema27Number(ByVal RowIndex As Long, ByVal FieldIndex As Integer) As LongInt
    Dim As LongInt Result
    If Schema27Binary <> 0 AndAlso Schema27IndexLoaded <> 0 AndAlso _
       RowIndex >= 1 AndAlso RowIndex <= Schema27RowCount AndAlso FieldIndex > 0 AndAlso _
       Schema27Rows(RowIndex).LineLength > 0 Then
        Dim As Long Slot = Schema27EnsureTokenRow(RowIndex)
        If Slot > 0 AndAlso FieldIndex < Schema27FieldCacheStarts(Slot) Then
            Dim As Long Position = Schema27Rows(RowIndex).LineOffset + Schema27FieldCacheStarts(Slot + 1 + FieldIndex)
            Dim As ULongInt Token
            If FbcSemGetVarint(Schema27Binary->Bytes_Text, Position, _
                Schema27Rows(RowIndex).LineOffset + Schema27Rows(RowIndex).LineLength, Token) Then
                Select Case Token And 7
                Case 1: Return CLngInt(Token Shr 3)
                Case 2: Return -CLngInt(Token Shr 3)
                End Select
            End If
        End If
    End If
    If Schema27IndexNonce > 0 AndAlso Schema27IndexLoaded <> 0 AndAlso _
       RowIndex >= 1 AndAlso RowIndex <= Schema27RowCount AndAlso FieldIndex >= 0 Then
        Dim As Long Slot = Schema27EnsureTokenRow(RowIndex)
        If Slot > 0 AndAlso FieldIndex < Schema27FieldCacheStarts(Slot) Then
            Dim As LongInt FieldStart = Schema27FieldCacheStarts(Slot + 1 + FieldIndex)
            Dim As LongInt FieldLength = Schema27FieldCacheStarts(Slot + 2 + FieldIndex) - FieldStart - 1
            If Schema27ParseIntegerSpan(Schema27LinePool, _
                CLngInt(Schema27Rows(RowIndex).LineOffset) + FieldStart, FieldLength, Result) Then Return Result
        End If
    End If
    Dim As String TextValue = Schema27Value(RowIndex, FieldIndex)
    If FblintParseSemanticSignedInteger(TextValue, Result) = 0 Then Return -1
    Return Result
End Function

Function Schema27First(ByVal TagText As String) As Long
    Dim As Integer TagIndex = Schema27Tag(TagText)
    If TagIndex < 0 Then Return 0
    Return Schema27TagHeads(TagIndex)
End Function

Function Schema27Count(ByVal TagText As String) As Long
    Dim As Integer TagIndex = Schema27Tag(TagText)
    If TagIndex < 0 Then Return 0
    Return Schema27TagCounts(TagIndex)
End Function

' -------------------------------------------------------------------------
' Source-scoped core replay index
' -------------------------------------------------------------------------

Const SCHEMA27_CORE_TAG_MODULE As UByte = 1
Const SCHEMA27_CORE_TAG_DEPENDENCY As UByte = 2
Const SCHEMA27_CORE_TAG_SYMBOL As UByte = 3
Const SCHEMA27_CORE_TAG_BINDING As UByte = 4
Const SCHEMA27_CORE_TAG_IMPLICIT As UByte = 5
Const SCHEMA27_CORE_TAG_PROCEDURE As UByte = 6
Const SCHEMA27_CORE_TAG_VARIABLE As UByte = 7
Const SCHEMA27_CORE_TAG_NODE As UByte = 8
Const SCHEMA27_CORE_TAG_EXPRESSION As UByte = 9
Const SCHEMA27_CORE_TAG_END As UByte = 10

Function Schema27BuildCoreRows(CoreRows() As Long, ByRef DetailRows As LongInt) As Long
    ' All detail records remain in the validated index for rule consumers.
    ' Merge tag chains by their original row positions: procedure and node
    ' context depends on export order, so concatenating tag lists is unsafe.
    If Schema27FactsComplete = 0 Then Return 0
    Dim As String Tags(0 To 9) = {"M", "D", "S", "B", "I", "P", "V", "N", "E", "END"}
    Dim As Long Positions(0 To 9)
    Dim As Long CoreCount
    For TagIndex As Integer = 0 To 9
        Dim As Integer Ordinal = Schema27Tag(Tags(TagIndex))
        If Ordinal < 0 OrElse Ordinal > UBound(Schema27TagHeads) Then Return 0
        Positions(TagIndex) = Schema27TagHeads(Ordinal)
        If Schema27TagCounts(Ordinal) > Schema27RowCount - CoreCount Then Return 0
        CoreCount += Schema27TagCounts(Ordinal)
    Next TagIndex
    DetailRows = Schema27RowCount - CoreCount - Schema27Count("FBCSEM")
    If CoreCount < 1 OrElse DetailRows < 0 Then Return 0
    ReDim CoreRows(0 To CoreCount - 1)
    For CoreIndex As Long = 0 To CoreCount - 1
        Dim As Integer Selected = -1
        For TagIndex As Integer = 0 To 9
            If Positions(TagIndex) = 0 Then Continue For
            If Selected < 0 Then
                Selected = TagIndex
            ElseIf Positions(TagIndex) < Positions(Selected) Then
                Selected = TagIndex
            End If
        Next TagIndex
        If Selected < 0 Then Erase CoreRows: Return 0
        Dim As Long RowIndex = Positions(Selected)
        If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then Erase CoreRows: Return 0
        CoreRows(CoreIndex) = RowIndex
        Positions(Selected) = Schema27Rows(RowIndex).NextTag
    Next CoreIndex
    Return CoreCount
End Function

#Include Once "fb_linter_semantic_schema27_rows.bi"
' -------------------------------------------------------------------------
' Shared range, identity and context checks
' -------------------------------------------------------------------------

Function Schema27Subject(ByVal DomainText As String, ByVal IdentityText As String, _
    ByVal Nullable As Integer = 0) As LongInt
    If Schema20Decimal(IdentityText, 0) = 0 Then Return 0
    If IdentityText = "0" Then Return IIf(Nullable <> 0, -1, 0)
    Select Case DomainText
    Case "symbol": Return Schema27Find("S", IdentityText)
    Case "node": Return Schema27Find("N", IdentityText)
    Case "expression": Return Schema27Find("E", IdentityText)
    Case "binding": Return Schema27Find("B", IdentityText)
    Case "declaration": Return Schema27Find("DCL", IdentityText)
    Case "conditional": Return Schema27Find("PPB", IdentityText)
    Case "conditional-end": Return Schema27Find("PPE", IdentityText)
    Case "defined-probe": Return Schema27Find("PPT", IdentityText)
    Case "macro-attempt", "macro-argument": Return Schema27Find("MI", IdentityText)
    Case "macro-lifetime": Return Schema27Find("ML", IdentityText)
    Case "source-context": Return Schema27Find("SRC", IdentityText)
    Case "include": Return Schema27Find("INC", IdentityText)
    Case "remap": Return Schema27Find("MAP", IdentityText)
    Case "statement": Return Schema27Find("ST", IdentityText)
    Case "construct": Return Schema27Find("BLK", IdentityText)
    Case "comment": Return Schema27Find("COM", IdentityText)
    End Select
    Return 0
End Function

Function Schema27Location(Fields() As String, ByVal Offset As Integer, _
    ByVal EmptyAllowed As Integer = 0) As Integer
    Dim As LongInt StartLine, StartColumn, EndLine, EndColumn
    If Schema20Flag(Fields(Offset - 1)) = 0 Then Return 0
    If Len(Fields(Offset)) = 0 Then
        If EmptyAllowed = 0 OrElse Fields(Offset - 1) <> "0" Then Return 0
        For I As Integer = Offset + 1 To Offset + 4
            If Fields(I) <> "0" Then Return 0
        Next I
        Return -1
    End If
    For I As Integer = Offset + 1 To Offset + 4
        If Schema20Decimal(Fields(I), 0) = 0 Then Return 0
    Next I
    If FblintParseSemanticInteger(Fields(Offset + 1), StartLine) = 0 OrElse _
       FblintParseSemanticInteger(Fields(Offset + 2), StartColumn) = 0 OrElse _
       FblintParseSemanticInteger(Fields(Offset + 3), EndLine) = 0 OrElse _
       FblintParseSemanticInteger(Fields(Offset + 4), EndColumn) = 0 Then Return 0
    If StartLine < 1 OrElse EndLine < StartLine Then Return 0
    If EndLine = StartLine Then
        If EndColumn < StartColumn OrElse (Fields(Offset - 1) = "1" AndAlso EndColumn = StartColumn) Then Return 0
    End If
    Return -1
End Function

Function Schema27LiveSource(ByVal IdentityText As String, ByVal ModuleOrdinal As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27Find("SRC", IdentityText)
    Return (RowIndex > 0 AndAlso Schema27Number(RowIndex, 4) = ModuleOrdinal AndAlso _
        Schema27Find("SRE", IdentityText) = 0)
End Function

Function Schema27Configuration(ByVal IdentityText As String, _
    ByVal ModuleOrdinal As LongInt, ByVal Nullable As Integer = 0) As Integer
    If IdentityText = "0" Then Return Nullable
    Return (Schema20Decimal(IdentityText, 0) <> 0 AndAlso _
        Schema27Number(Schema27Find("CTX", IdentityText), 2) = ModuleOrdinal)
End Function

Function Schema27Units(ByVal KindText As String, ByRef ValueText As String) As LongInt
    If KindText = "bytes" Then Return Len(ValueText)
    If KindText = "wide-units" AndAlso Schema20Hex(ValueText, 8) <> 0 Then Return Len(ValueText) \ 8
    Return -1
End Function

' Additional validators keep source, AST and macro responsibilities separate.
#Include "fb_linter_semantic_schema27_source.bi"
#Include "fb_linter_semantic_schema27_graphs.bi"
#Include "fb_linter_semantic_identity_cache.bi"

' -------------------------------------------------------------------------
' Complete-model entry point
' -------------------------------------------------------------------------

Function FblintValidateSchema27Metadata(ByRef ModelPath As String, _
    LatestTypes() As String, CanonicalIds() As LongInt) As Integer
    Dim As Integer FileNumber = FreeFile
    Dim As Integer Valid = -1, FirstLine = -1, FooterSeen
    Dim As LongInt ModuleOrdinal, FileSize
    Dim As UByte FinalByte
    Dim As String LineText
    Dim As String Fields(0 To 18)
    Dim As Double PhaseStartedAt
    ResetSchema27Facts
    Erase LatestTypes
    Erase CanonicalIds
    If Open(ModelPath For Binary Access Read As #FileNumber) <> 0 Then Return 0
    FileSize = Lof(FileNumber)
    If FileSize > 0 Then Get #FileNumber, FileSize, FinalByte
    Close #FileNumber
    If FileSize = 0 OrElse FileSize > SCHEMA27_BYTE_LIMIT Then Return 0
    Dim As FbcSemReader Ptr BinaryReader = New FbcSemReader
    If BinaryReader = 0 Then Return 0
    If FbcSemLoad(*BinaryReader, ModelPath) = 0 Then
        Schema27Failure = BinaryReader->Failure
        Delete BinaryReader
        Return 0
    End If
    If BinaryReader->Binary Then
        Schema27Binary = BinaryReader
        If Schema27Binary->Mode <> "full" OrElse (Schema27Binary->Capabilities And 15) <> 15 Then
            Schema27Failure = "full model requires native-types and control-flow capabilities"
            Delete Schema27Binary
            Schema27Binary = 0
            Return 0
        End If
    Else
        Delete BinaryReader
        If FinalByte <> 10 Then Return 0
    End If
    While Schema27HashSize < SCHEMA27_MAX_HASH_SIZE AndAlso _
          Schema27HashSize < FileSize \ SCHEMA27_HASH_ROW_BYTES
        Schema27HashSize *= 2
    Wend
    If Schema27HashSize < SCHEMA27_HASH_SIZE OrElse _
       Schema27HashSize > SCHEMA27_MAX_HASH_SIZE Then
        Schema27Failure = "model hash index limit"
        If Schema27Binary <> 0 Then Delete Schema27Binary: Schema27Binary = 0
        Return 0
    End If
    ReDim Schema27HashHeads(0 To Schema27HashSize - 1)
    ReDim Schema27AliasHeads(0 To Schema27HashSize - 1)
    Schema27HashArraysAllocated = -1
    Schema27Trace("schema 27 index: " + ModelPath)
    If Schema27Binary = 0 Then Schema27LinePool = Space$(FileSize)
    Schema27LinePoolUsed = 0
    If Open(ModelPath For Input As #FileNumber) <> 0 Then Return 0
    PhaseStartedAt = Timer
    Do
        If Schema27Binary <> 0 Then
            Dim As Integer FieldCount = FbcSemNextFields(*Schema27Binary, Fields())
            If FieldCount = 0 Then
                If Len(Schema27Binary->Failure) Then
                    Schema27Failure = Schema27Binary->Failure
                    Valid = 0
                End If
                Exit Do
            End If
            If FooterSeen <> 0 OrElse Schema20DecodeFields(Fields(), FieldCount, "27") = 0 Then
                Valid = 0: Exit Do
            End If
        Else
            If Eof(FileNumber) Then Exit Do
            Line Input #FileNumber, LineText
            If FooterSeen <> 0 OrElse Schema20Fields(LineText, Fields(), "27") = 0 Then
                Valid = 0: Exit Do
            End If
        End If
        If FirstLine <> 0 Then
            FirstLine = 0
            If Fields(0) <> "FBCSEM" OrElse Fields(1) <> "27" OrElse Len(Fields(2)) = 0 Then Valid = 0: Exit Do
        ElseIf Fields(0) = "FBCSEM" OrElse Fields(0) = "R" Then
            Valid = 0: Exit Do
        End If
        If Fields(0) = "M" Then ModuleOrdinal += 1
        If Schema27ValidateSourceRecord(Fields(), ModuleOrdinal) = 0 Then
            If Len(Schema27Failure) = 0 Then _
                Schema27Failure = "source record " + Fields(0)
            Valid = 0: Exit Do
        End If
        If Schema27Add(Fields(), LineText, ModuleOrdinal) = 0 Then
            If Len(Schema27Failure) = 0 Then _
                Schema27Failure = "record " + Fields(0)
            Valid = 0: Exit Do
        End If
        If Fields(0) = "END" Then FooterSeen = -1
    Loop
    Valid = (Valid <> 0 AndAlso FooterSeen <> 0)
    Close #FileNumber
    TimingSemanticSchemaLoadSeconds += ElapsedTimerSeconds(PhaseStartedAt)
    Schema27Trace("schema 27 load seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Trace("schema 27 indexed rows=" + LTrim(Str(Schema27RowCount)))
    If Valid <> 0 Then Schema27IndexLoaded = -1
    If Valid <> 0 Then
        Schema27Failure = "token cache freeze"
        PhaseStartedAt = Timer
        Valid = Schema27FreezeTokenCache()
        TimingSemanticTokenizeSeconds += ElapsedTimerSeconds(PhaseStartedAt)
        Schema27Trace("schema 27 token freeze seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    End If
    If Valid <> 0 Then
        PhaseStartedAt = Timer
        Valid = Schema27ValidateGraphs()
        TimingSemanticSchemaGraphSeconds += ElapsedTimerSeconds(PhaseStartedAt)
        Schema27Trace("schema 27 graph seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    End If
    If Valid <> 0 Then
        Schema27Failure = "shared symbol metadata"
        Schema27Trace("schema 27 shared symbol metadata")
        PhaseStartedAt = Timer
        Valid = FblintValidateSchema27CachedIdentity( _
            LatestTypes(), CanonicalIds())
        TimingSemanticIdentitySeconds += ElapsedTimerSeconds(PhaseStartedAt)
        Schema27Trace("schema 27 identity seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    End If
    If Schema27EpochExhausted Then Valid = 0: Schema27Failure = "model epoch exhausted"
    If Valid = 0 Then
        Dim As String FailureText = Schema27Failure
        ResetSchema27Facts
        Schema27Failure = FailureText
        Erase LatestTypes
        Erase CanonicalIds
    Else
        Schema27Failure = ""
        Schema27FactsComplete = -1
        Schema27LoadedModelPath = ModelPath
    End If
    Schema27Trace("schema 27 metadata status=" + LTrim(Str(Valid)))
    Return Valid
End Function

' -------------------------------------------------------------------------
' Scoped secondary-model validation
' -------------------------------------------------------------------------

Type Schema27IndexSnapshot
    BinaryReader As FbcSemReader Ptr
    ModelPath As String
    Rows(Any) As Schema27Record
    Aliases(Any) As Schema27AliasRecord
    HashHeads(Any) As Long
    AliasHeads(Any) As Long
    TagHeads(0 To 68) As LongInt
    TagTails(0 To 68) As LongInt
    TagCounts(0 To 68) As LongInt
    RowCount As Long
    Capacity As Long
    AliasCount As Long
    AliasCapacity As Long
    HashSize As Integer
    LinePoolUsed As Long
    LinePool As String
    IndexNonce As LongInt
    FactsComplete As Integer
    Failure As String
    StatementTop As String
    ConstructTop As String
    ConditionalTop As String
    Active As Integer
End Type

Function Schema27SuspendIndex(ByRef Saved As Schema27IndexSnapshot) As Integer
    If Saved.Active <> 0 OrElse Schema27RowCount < 0 OrElse _
       Schema27Capacity < Schema27RowCount OrElse _
       Schema27HashArraysAllocated = 0 OrElse _
       Schema27HashSize < SCHEMA27_HASH_SIZE OrElse _
       Schema27HashSize > SCHEMA27_MAX_HASH_SIZE Then Return 0
    Saved.RowCount = Schema27RowCount
    Saved.Capacity = Schema27RowCount + 1
    Saved.AliasCount = Schema27AliasCount
    Saved.AliasCapacity = Schema27AliasCount + 1
    Saved.HashSize = Schema27HashSize
    Saved.LinePoolUsed = Schema27LinePoolUsed
    Saved.BinaryReader = Schema27Binary
    Saved.ModelPath = Schema27LoadedModelPath
    Schema27Binary = 0
    Swap Schema27LinePool, Saved.LinePool
    Saved.IndexNonce = Schema27IndexNonce
    Saved.FactsComplete = Schema27FactsComplete
    Saved.Failure = Schema27Failure
    Saved.StatementTop = Schema27StatementTop
    Saved.ConstructTop = Schema27ConstructTop
    Saved.ConditionalTop = Schema27ConditionalTop
    ReDim Saved.Rows(0 To Saved.RowCount)
    ReDim Saved.Aliases(0 To Saved.AliasCount)
    ReDim Saved.HashHeads(0 To Saved.HashSize - 1)
    ReDim Saved.AliasHeads(0 To Saved.HashSize - 1)
    ' SWAP transfers the managed strings rather than copying their storage
    ' descriptors. No caller may retain a row reference across this scope.
    For RowIndex As LongInt = 1 To Saved.RowCount
        Swap Schema27Rows(RowIndex), Saved.Rows(RowIndex)
    Next RowIndex
    For AliasIndex As Long = 1 To Saved.AliasCount
        Swap Schema27Aliases(AliasIndex), Saved.Aliases(AliasIndex)
    Next AliasIndex
    For TagIndex As Integer = 0 To UBound(Schema27TagHeads)
        Saved.TagHeads(TagIndex) = Schema27TagHeads(TagIndex)
        Saved.TagTails(TagIndex) = Schema27TagTails(TagIndex)
        Saved.TagCounts(TagIndex) = Schema27TagCounts(TagIndex)
    Next TagIndex
    For Bucket As Integer = 0 To Saved.HashSize - 1
        Saved.HashHeads(Bucket) = Schema27HashHeads(Bucket)
        Saved.AliasHeads(Bucket) = Schema27AliasHeads(Bucket)
    Next Bucket
    Saved.Active = -1
    ResetSchema27Facts
    Return -1
End Function

Sub Schema27ResumeIndex(ByRef Saved As Schema27IndexSnapshot)
    If Saved.Active = 0 Then Exit Sub
    ResetSchema27Facts
    Schema27HashSize = Saved.HashSize
    ReDim Schema27HashHeads(0 To Schema27HashSize - 1)
    ReDim Schema27AliasHeads(0 To Schema27HashSize - 1)
    Schema27HashArraysAllocated = -1
    If Saved.Capacity > 0 Then ReDim Schema27Rows(0 To Saved.Capacity - 1)
    If Saved.AliasCapacity > 0 Then ReDim Schema27Aliases(0 To Saved.AliasCapacity - 1)
    For RowIndex As LongInt = 1 To Saved.RowCount
        Swap Schema27Rows(RowIndex), Saved.Rows(RowIndex)
    Next RowIndex
    For AliasIndex As Long = 1 To Saved.AliasCount
        Swap Schema27Aliases(AliasIndex), Saved.Aliases(AliasIndex)
    Next AliasIndex
    For TagIndex As Integer = 0 To UBound(Schema27TagHeads)
        Schema27TagHeads(TagIndex) = Saved.TagHeads(TagIndex)
        Schema27TagTails(TagIndex) = Saved.TagTails(TagIndex)
        Schema27TagCounts(TagIndex) = Saved.TagCounts(TagIndex)
    Next TagIndex
    For Bucket As Integer = 0 To Saved.HashSize - 1
        Schema27HashHeads(Bucket) = Saved.HashHeads(Bucket)
        Schema27AliasHeads(Bucket) = Saved.AliasHeads(Bucket)
    Next Bucket
    Schema27RowCount = Saved.RowCount
    Schema27Capacity = Saved.Capacity
    Schema27AliasCount = Saved.AliasCount
    Schema27AliasCapacity = Saved.AliasCapacity
    Schema27LinePoolUsed = Saved.LinePoolUsed
    Schema27Binary = Saved.BinaryReader
    Schema27LoadedModelPath = Saved.ModelPath
    Saved.BinaryReader = 0
    Swap Schema27LinePool, Saved.LinePool
    Schema27IndexNonce = Saved.IndexNonce
    Schema27FactsComplete = IIf(Schema27EpochExhausted, 0, Saved.FactsComplete)
    Schema27IndexLoaded = IIf(Schema27FactsComplete <> 0, -1, 0)
    Schema27Failure = Saved.Failure
    Schema27StatementTop = Saved.StatementTop
    Schema27ConstructTop = Saved.ConstructTop
    Schema27ConditionalTop = Saved.ConditionalTop
    Saved.Active = 0
    Erase Saved.Rows
    Erase Saved.Aliases
    Erase Saved.HashHeads
    Erase Saved.AliasHeads
End Sub

Function FblintValidateSecondaryMetadata(ByRef ModelPath As String, _
    LatestTypes() As String, CanonicalIds() As LongInt, ByRef SchemaText As String, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As Integer FileNumber = FreeFile, Valid
    Dim As String HeaderText
    Erase LatestTypes
    Erase CanonicalIds
    SchemaText = ""
    If Open(ModelPath For Input As #FileNumber) <> 0 Then Return 0
    If FblintReadModelHeader(FileNumber, HeaderText) = 0 Then
        Close #FileNumber
        Return 0
    End If
    Close #FileNumber
    If FblintTsvField(HeaderText, 0) <> "FBCSEM" Then Return 0
    SchemaText = FblintTsvField(HeaderText, 1)
    Select Case SchemaText
    Case "20"
        Return FblintValidateSchema20Metadata(ModelPath, LatestTypes(), CanonicalIds())
    Case "27"
        WorkLeft -= Schema27RowCount + Schema27HashSize * 2
        If WorkLeft < 0 Then Return 0
        Dim As Schema27IndexSnapshot Saved
        If Schema27SuspendIndex(Saved) = 0 Then Return 0
        Valid = FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds())
        ' Restore even after rejection. The calling rule continues to own the
        ' original program's aliases, scratch fields and reporting provenance.
        Schema27ResumeIndex Saved
        Return Valid
    End Select
    Return 0
End Function

' Configuration is checked for every native context. The final dialect alone
' cannot prove how earlier source lines were interpreted.
Function Schema27CompilerUsesModernFb(ByRef WorkLeft As LongInt) As Integer
    If Schema27FactsComplete = 0 OrElse Schema27Count("M") <> 1 OrElse _
       Schema27Count("Q") <> 1 OrElse Schema27Value(Schema27First("Q"), 4) <> "fb" Then Return 0
    Dim As LongInt ContextRow = Schema27First("CTX")
    If ContextRow = 0 Then Return 0
    Do While ContextRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt LanguageRow = Schema27Find("OPT", Schema27Value(ContextRow, 1), "compiler", "lang")
        If LanguageRow = 0 OrElse Schema27Value(LanguageRow, 4) <> "0" Then Return 0
        ContextRow = Schema27Rows(ContextRow).NextTag
    Loop
    Return -1
End Function
Function Schema27CompilerUsesExpressionData(ByRef WorkLeft As LongInt) As Integer
    If Schema27FactsComplete = 0 OrElse Schema27Count("M") <> 1 OrElse Schema27Count("Q") <> 1 Then Return 0
    Select Case Schema27Value(Schema27First("Q"), 4)
    Case "fb", "deprecated", "fblite"
    Case Else: Return 0
    End Select
    Dim As LongInt ContextRow = Schema27First("CTX")
    If ContextRow = 0 Then Return 0
    Do While ContextRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt LanguageRow = Schema27Find("OPT", Schema27Value(ContextRow, 1), "compiler", "lang")
        If LanguageRow = 0 Then Return 0
        ' Native FB_LANG codes: modern fb, deprecated and fblite respectively.
        Select Case Schema27Value(LanguageRow, 4)
        Case "0", "1", "2"
        Case Else: Return 0
        End Select
        ContextRow = Schema27Rows(ContextRow).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_schema27.bi
