' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_call_cache.bi
' Purpose: Reuse a proved native-call projection within one immutable model.
' Responsibilities: Bounded storage, model identity and independent caller copies.
' This file intentionally does NOT infer calls, weaken provenance checks or
' share writable rule state between consumers.
'
' SemanticCallIndexBuild is used by many independent checks. Building its AST
' links and original-call observations repeatedly adds whole-model scans. A
' successful projection can be reused while its model nonce and epoch match.
' Each consumer still owns its arrays. Model suspension, replacement and
' rejection prevent reuse, including when a replacement has the same row count.
#Ifndef FB_LINTER_SEMANTIC_CALL_CACHE_BI
#Define FB_LINTER_SEMANTIC_CALL_CACHE_BI

Type SemanticCallNode
    RowIndex As LongInt
    LeftSlot As LongInt
    RightSlot As LongInt
    ExpressionId As LongInt
    SourceAmbiguous As Integer
    TargetLocationRow As LongInt
End Type

Type SemanticCallIndex
    Epoch As ULongInt
    ModelRows As LongInt
    NodeCount As LongInt
    RowToNode(Any) As LongInt
    Nodes(Any) As SemanticCallNode
End Type

' Retain at most one 32 MiB projection. Larger projections remain usable through
' the original builder; they do not increase this cache's memory allowance.
Const SEMANTIC_CALL_CACHE_BYTE_LIMIT As LongInt = 32 * 1024 * 1024
Dim Shared CachedSemanticCalls As SemanticCallIndex
Dim Shared As LongInt SemanticCallCacheNonce, SemanticCallCacheWork
Dim Shared As LongInt SemanticCallCacheBytes, SemanticCallCacheHits
Dim Shared As LongInt SemanticCallCacheBuilds

' The scanning thread alone owns the accepted model and this derived cache.
' No compiler worker reads it. A consumer's snapshot may be changed or erased
' without affecting subsequent consumers.
Sub SemanticCallCacheClear()
    CachedSemanticCalls.Epoch = 0
    CachedSemanticCalls.ModelRows = 0: CachedSemanticCalls.NodeCount = 0
    Erase CachedSemanticCalls.RowToNode: Erase CachedSemanticCalls.Nodes
    SemanticCallCacheNonce = 0: SemanticCallCacheWork = 0
    SemanticCallCacheBytes = 0
End Sub

Private Sub SemanticCallIndexCopy(ByRef Destination As SemanticCallIndex, _
    ByRef Original As SemanticCallIndex)
    Destination.Epoch = 0
    Destination.ModelRows = Original.ModelRows
    Destination.NodeCount = Original.NodeCount
    ReDim Destination.RowToNode(0 To Original.ModelRows)
    ReDim Destination.Nodes(0 To Original.NodeCount)
    For RowIndex As LongInt = 0 To Original.ModelRows
        Destination.RowToNode(RowIndex) = Original.RowToNode(RowIndex)
    Next RowIndex
    For Slot As LongInt = 0 To Original.NodeCount
        Destination.Nodes(Slot) = Original.Nodes(Slot)
    Next Slot
    Destination.Epoch = Original.Epoch
End Sub

Function SemanticCallCacheRestore(ByRef Snapshot As SemanticCallIndex, _
    ByRef WorkLeft As LongInt) As Integer
    If Options.SemanticCallCache = 0 OrElse Schema27FactsComplete = 0 OrElse _
       Schema27Epoch = 0 OrElse Schema27IndexNonce <= 0 OrElse _
       SemanticCallCacheNonce <> Schema27IndexNonce OrElse _
       CachedSemanticCalls.Epoch <> Schema27Epoch OrElse _
       CachedSemanticCalls.ModelRows <> Schema27RowCount OrElse _
       CachedSemanticCalls.NodeCount <> Schema27Count("N") Then
        SemanticCallCacheClear
        Return 0
    End If
    ' Keep the original builder's work accounting. A warm cache must not turn
    ' an insufficient analysis budget into a successful proof. Fall back to
    ' the builder so it retains its normal failure and partial-snapshot rules.
    If WorkLeft < SemanticCallCacheWork Then Return 0
    SemanticCallIndexCopy Snapshot, CachedSemanticCalls
    WorkLeft -= SemanticCallCacheWork
    SemanticCallCacheHits += 1
    Return -1
End Function

Sub SemanticCallCacheStore(ByRef Snapshot As SemanticCallIndex, _
    ByVal WorkUsed As LongInt)
    If Options.SemanticCallCache = 0 OrElse Schema27FactsComplete = 0 OrElse _
       Schema27IndexNonce <= 0 OrElse Snapshot.Epoch = 0 OrElse _
       Snapshot.Epoch <> Schema27Epoch OrElse Snapshot.ModelRows < 0 OrElse _
       Snapshot.NodeCount < 0 OrElse Snapshot.ModelRows <> Schema27RowCount OrElse _
       Snapshot.NodeCount <> Schema27Count("N") OrElse WorkUsed < 0 Then Exit Sub
    If Snapshot.ModelRows >= SEMANTIC_CALL_CACHE_BYTE_LIMIT \ SizeOf(LongInt) OrElse _
       Snapshot.NodeCount >= SEMANTIC_CALL_CACHE_BYTE_LIMIT \ SizeOf(SemanticCallNode) Then
        SemanticCallCacheClear
        Exit Sub
    End If
    Dim As LongInt StorageBytes = _
        SizeOf(SemanticCallIndex) + _
        (Snapshot.ModelRows + 1) * SizeOf(LongInt) + _
        (Snapshot.NodeCount + 1) * SizeOf(SemanticCallNode)
    If StorageBytes < 0 OrElse StorageBytes > SEMANTIC_CALL_CACHE_BYTE_LIMIT Then
        SemanticCallCacheClear
        Exit Sub
    End If
    If LBound(Snapshot.RowToNode) <> 0 OrElse LBound(Snapshot.Nodes) <> 0 OrElse _
       UBound(Snapshot.RowToNode) <> Snapshot.ModelRows OrElse _
       UBound(Snapshot.Nodes) <> Snapshot.NodeCount Then Exit Sub
    SemanticCallIndexCopy CachedSemanticCalls, Snapshot
    SemanticCallCacheNonce = Schema27IndexNonce
    SemanticCallCacheWork = WorkUsed
    SemanticCallCacheBytes = StorageBytes
    SemanticCallCacheBuilds += 1
End Sub

#Endif
' end of fb_linter_semantic_call_cache.bi
