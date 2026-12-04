' Project: fb-linter semantic infrastructure tests
' File: test_semantic_call_cache.bas
' Purpose: Verify projection-cache ownership, invalidation and work limits.
' Responsibilities: Exercise the production cache with a controlled model identity.
' This file intentionally does NOT reconstruct calls or replace native-model tests.
#Lang "fb"

Type CacheTestOptions
    SemanticCallCache As Integer
End Type
Dim Shared Options As CacheTestOptions
Dim Shared As ULongInt Schema27Epoch = 1
Dim Shared As LongInt Schema27IndexNonce = 1
Dim Shared As LongInt Schema27RowCount = 3
Dim Shared As Integer Schema27FactsComplete = -1
Dim Shared As LongInt CacheTestNodes = 2

Function Schema27Count(ByRef TagText As String) As LongInt
    If TagText = "N" Then Return CacheTestNodes
    Return 0
End Function

#Include Once "src/fb_linter_semantic_call_cache.bi"

Sub RequireCache(ByVal Condition As Integer, ByRef Description As String)
    If Condition Then Exit Sub
    Print "FAIL: "; Description
    End 1
End Sub

Dim As SemanticCallIndex Original, FirstCopy, SecondCopy
Original.Epoch = 1: Original.ModelRows = 3: Original.NodeCount = 2
ReDim Original.RowToNode(0 To 3): ReDim Original.Nodes(0 To 2)
Original.RowToNode(1) = 1: Original.RowToNode(3) = 2
Original.Nodes(1).RowIndex = 1: Original.Nodes(1).RightSlot = 2
Original.Nodes(2).RowIndex = 3: Original.Nodes(2).ExpressionId = 99
Options.SemanticCallCache = -1
SemanticCallCacheStore Original, 4
Dim As LongInt WorkLeft = 10
RequireCache SemanticCallCacheRestore(FirstCopy, WorkLeft), "initial restore"
RequireCache WorkLeft = 6, "preserve original work charge"
RequireCache SemanticCallCacheBuilds = 1 AndAlso SemanticCallCacheHits = 1, "cache counters"

' Consumers own writable copies. Neither their arrays nor the original builder
' snapshot may alias the retained projection.
FirstCopy.RowToNode(1) = 99: FirstCopy.Nodes(2).ExpressionId = 123
Original.Nodes(1).RightSlot = 0
WorkLeft = 10
RequireCache SemanticCallCacheRestore(SecondCopy, WorkLeft), "repeat restore"
RequireCache SecondCopy.RowToNode(1) = 1 AndAlso SecondCopy.Nodes(2).ExpressionId = 99 AndAlso _
    SecondCopy.Nodes(1).RightSlot = 2, "independent consumer arrays"
WorkLeft = 3
RequireCache SemanticCallCacheRestore(FirstCopy, WorkLeft) = 0 AndAlso WorkLeft = 3, "insufficient budget"

Schema27IndexNonce += 1
WorkLeft = 10
RequireCache SemanticCallCacheRestore(FirstCopy, WorkLeft) = 0, "different model with equal row counts"
RequireCache SemanticCallCacheBytes = 0, "release invalidated projection"
SemanticCallCacheStore Original, 4
Schema27Epoch += 1
RequireCache SemanticCallCacheRestore(FirstCopy, WorkLeft) = 0, "model suspension epoch"
Original.Epoch = Schema27Epoch
SemanticCallCacheStore Original, 4
Schema27FactsComplete = 0
RequireCache SemanticCallCacheRestore(FirstCopy, WorkLeft) = 0, "rejected model"
Schema27FactsComplete = -1
SemanticCallCacheStore Original, 4
Options.SemanticCallCache = 0
RequireCache SemanticCallCacheRestore(FirstCopy, WorkLeft) = 0, "disabled cache"
RequireCache SemanticCallCacheBytes = 0, "disabled cache releases storage"

Options.SemanticCallCache = -1
Original.NodeCount = 3
SemanticCallCacheStore Original, 4
RequireCache SemanticCallCacheBytes = 0, "inconsistent snapshot is not retained"
Original.NodeCount = 2

' The row map alone would exceed the cap. Storage is refused before inspecting
' or copying its arrays, which intentionally remain tiny in this test.
Schema27RowCount = SEMANTIC_CALL_CACHE_BYTE_LIMIT \ SizeOf(LongInt) + 1
Original.ModelRows = Schema27RowCount
SemanticCallCacheStore Original, 4
RequireCache SemanticCallCacheBytes = 0, "cache storage bound"
Print "SEMANTIC_CALL_CACHE_PASS: ownership, budget, nonce, epoch, rejection, disable, storage bound"
End 0
' end of test_semantic_call_cache.bas
