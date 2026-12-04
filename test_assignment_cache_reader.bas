' Project: fb-linter regression tests
' File: test_assignment_cache_reader.bas
' Purpose: Compare cached assignment forests with the original reader pass.
' Responsibilities: Complete field parity, caller ownership and bounded fallback.
' This file intentionally does NOT infer assignments or test unrelated rules.

Sub AssignmentCacheRequire(ByVal Condition As Integer, ByRef MessageText As String)
    If Condition = 0 Then Print "Assignment cache: "; MessageText: End 1
End Sub

Function AssignmentCacheStoresMatch(ByRef LeftStore As AssignmentStorage, _
    ByRef RightStore As AssignmentStorage) As Integer
    With LeftStore
        Return (.Input.PropertyRow = RightStore.Input.PropertyRow AndAlso _
            .Input.StatementRow = RightStore.Input.StatementRow AndAlso _
            .Input.CountRow = RightStore.Input.CountRow AndAlso _
            .Input.LeftRow = RightStore.Input.LeftRow AndAlso .Input.RightRow = RightStore.Input.RightRow AndAlso _
            .Input.TargetRow = RightStore.Input.TargetRow AndAlso _
            .Input.LocationRow = RightStore.Input.LocationRow AndAlso _
            .Input.MacroOriginRow = RightStore.Input.MacroOriginRow AndAlso _
            .Input.Ordinal = RightStore.Input.Ordinal AndAlso _
            .Input.LetSlotRow = RightStore.Input.LetSlotRow AndAlso _
            .Input.LetFieldSlot = RightStore.Input.LetFieldSlot AndAlso _
            .PropertyRow = RightStore.PropertyRow AndAlso .NodeBase = RightStore.NodeBase AndAlso _
            .NodeCount = RightStore.NodeCount AndAlso .LeftRoot = RightStore.LeftRoot AndAlso _
            .RightRoot = RightStore.RightRoot AndAlso .LocationRow = RightStore.LocationRow AndAlso _
            .MacroOriginRow = RightStore.MacroOriginRow)
    End With
End Function

Sub AssignmentCacheCompare(ReferenceStores() As AssignmentStorage, ByVal ReferenceCount As LongInt, _
    ReferenceNodes() As Long, ByVal ReferenceNodeCount As LongInt, _
    Stores() As AssignmentStorage, ByVal StoreCount As LongInt, Nodes() As Long, ByVal NodeCount As LongInt)
    AssignmentCacheRequire StoreCount = ReferenceCount AndAlso NodeCount = ReferenceNodeCount, "counts differ"
    For Slot As LongInt = 0 To StoreCount
        AssignmentCacheRequire AssignmentCacheStoresMatch(ReferenceStores(Slot), Stores(Slot)), "storage field differs"
    Next Slot
    For Slot As LongInt = 0 To NodeCount
        AssignmentCacheRequire ReferenceNodes(Slot) = Nodes(Slot), "node reference differs"
    Next Slot
End Sub

Sub RunAssignmentCacheReader(ByRef ModelPath As String, ByRef ModeText As String)
    Dim As AssignmentStorage ReferenceStores(), Stores()
    Dim As Long ReferenceNodes(), Nodes()
    Dim As LongInt ReferenceCount, ReferenceNodeCount, StoreCount, NodeCount
    Dim As LongInt SavedFieldBudget = Schema27FieldCacheBudget, SavedNonce = Schema27IndexNonce
    Dim As LongInt InitialBuilds = AssignmentStorageCacheBuilds, InitialHits = AssignmentStorageCacheHits
    ' Metadata validation prepares an index, but only full acceptance enables
    ' replay. The reference below invokes the old builder with caching disabled.
    AssignmentCacheRequire AssignmentStorageCache.Owner = SavedNonce, "metadata did not prepare the index"
    AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount), "metadata replay failed"
    AssignmentCacheRequire AssignmentStorageCacheHits = InitialHits + 1, "metadata result was rebuilt"
    AssignmentStorageCacheBudget = 0
    AssignmentCacheRequire IndexAssignmentStorage(ReferenceStores(), ReferenceCount, _
        ReferenceNodes(), ReferenceNodeCount), "uncached reference failed"
    AssignmentCacheCompare ReferenceStores(), ReferenceCount, ReferenceNodes(), ReferenceNodeCount, _
        Stores(), StoreCount, Nodes(), NodeCount
    AssignmentCacheRequire ReferenceCount > 0 AndAlso ReferenceNodeCount > 0, "fixture lacks assignment forests"
    AssignmentCacheRequire AssignmentStorageCache.Owner = 0, "disabled cache retained an owner"
    AssignmentStorageCacheBudget = ASSIGNMENT_STORAGE_CACHE_BYTES
    AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount), "capture failed"
    AssignmentCacheRequire AssignmentStorageCacheBuilds = InitialBuilds + 1, "capture count differs"
    AssignmentCacheRequire AssignmentStorageCache.Bytes <= ASSIGNMENT_STORAGE_CACHE_BYTES, "cache exceeds its bound"
    AssignmentCacheCompare ReferenceStores(), ReferenceCount, ReferenceNodes(), ReferenceNodeCount, _
        Stores(), StoreCount, Nodes(), NodeCount

    If ModeText = "assignment-cache-replace" Then
        Dim As Schema27IndexSnapshot Saved
        Dim As String Types()
        Dim As LongInt Ids()
        AssignmentCacheRequire Schema27SuspendIndex(Saved), "suspend failed"
        AssignmentCacheRequire Schema27FactsComplete = 0 AndAlso Schema27IndexNonce <> SavedNonce, "suspended model remains accepted"
        Schema27ResumeIndex Saved
        AssignmentCacheRequire Schema27IndexNonce = SavedNonce, "resume changed the restored identity"
        InitialHits = AssignmentStorageCacheHits
        AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount), "resumed replay failed"
        AssignmentCacheRequire AssignmentStorageCacheHits = InitialHits + 1, "unchanged resume missed its cache"
        AssignmentCacheRequire Schema27SuspendIndex(Saved), "secondary suspend failed"
        AssignmentCacheRequire FblintValidateSchema27Metadata(ModelPath, Types(), Ids()), "secondary model rejected"
        AssignmentCacheRequire AssignmentStorageCache.Owner = Schema27IndexNonce AndAlso _
            Schema27IndexNonce <> SavedNonce, "secondary model reused the original owner"
        Schema27ResumeIndex Saved
        InitialBuilds = AssignmentStorageCacheBuilds: InitialHits = AssignmentStorageCacheHits
        AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount), "restored original rebuild failed"
        AssignmentCacheRequire AssignmentStorageCacheBuilds = InitialBuilds + 1 AndAlso _
            AssignmentStorageCacheHits = InitialHits, "secondary index replayed into the original model"
        AssignmentCacheCompare ReferenceStores(), ReferenceCount, ReferenceNodes(), ReferenceNodeCount, _
            Stores(), StoreCount, Nodes(), NodeCount
        AssignmentCacheRequire FblintValidateSchema27Metadata(ModelPath, Types(), Ids()), "replacement model rejected"
        AssignmentCacheRequire Schema27IndexNonce <> SavedNonce AndAlso _
            AssignmentStorageCache.Owner = Schema27IndexNonce, "replacement retained an old owner"
        AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount), "replacement replay failed"
        AssignmentCacheCompare ReferenceStores(), ReferenceCount, ReferenceNodes(), ReferenceNodeCount, _
            Stores(), StoreCount, Nodes(), NodeCount
        Print "Assignment cache replacement and suspend/resume passed: stores="; StoreCount; " nodes="; NodeCount
        End 0
    End If

    Dim As Schema27Record SavedRows()
    Dim As Schema27AliasRecord SavedAliases()
    ReDim SavedRows(0 To Schema27RowCount), SavedAliases(0 To Schema27AliasCount)
    For RowIndex As LongInt = 1 To Schema27RowCount
        Schema27Rows(RowIndex).WorkCount = RowIndex Mod 17
        Schema27Rows(RowIndex).WorkValue = RowIndex Mod 19
        Schema27Rows(RowIndex).WorkOrdinal = RowIndex Mod 23
        SavedRows(RowIndex) = Schema27Rows(RowIndex)
    Next RowIndex
    For RowIndex As LongInt = 1 To Schema27AliasCount
        SavedAliases(RowIndex) = Schema27Aliases(RowIndex)
    Next RowIndex
    Dim As String SavedPool = Schema27LinePool
    ' Poison caller-owned output and request another exact-sized copy.
    Stores(1).Input.StatementRow = -1: Stores(1).LeftRoot = -1: Nodes(1) = -1
    InitialHits = AssignmentStorageCacheHits
    AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount), "warm replay failed"
    AssignmentCacheRequire AssignmentStorageCacheHits = InitialHits + 1, "warm index was rebuilt"
    AssignmentCacheRequire LBound(Stores) = 0 AndAlso UBound(Stores) = StoreCount AndAlso _
        LBound(Nodes) = 0 AndAlso UBound(Nodes) = NodeCount, "replay returned spare capacity"
    AssignmentCacheCompare ReferenceStores(), ReferenceCount, ReferenceNodes(), ReferenceNodeCount, _
        Stores(), StoreCount, Nodes(), NodeCount
    For Probe As Integer = 0 To 6
        Select Case Probe
        Case 0: AssignmentStorageCacheBudget = 1
        Case 1: AssignmentStorageCacheBudget = ASSIGNMENT_STORAGE_CACHE_BYTES + 1
        Case 2: Schema27FieldCacheBudget = 0
        Case 3: Schema27IndexNonce = 0
        Case 4: Schema27FactsComplete = 0
        Case 5: Schema27IndexLoaded = 0
        Case 6: AssignmentStorageCacheBudget = 0
        End Select
        InitialHits = AssignmentStorageCacheHits
        AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount), "fallback rejected valid storage"
        AssignmentCacheRequire AssignmentStorageCache.Owner = 0 AndAlso _
            AssignmentStorageCacheHits = InitialHits, "fallback replayed a cache"
        AssignmentCacheCompare ReferenceStores(), ReferenceCount, ReferenceNodes(), ReferenceNodeCount, _
            Stores(), StoreCount, Nodes(), NodeCount
        AssignmentStorageCacheBudget = ASSIGNMENT_STORAGE_CACHE_BYTES
        Schema27FieldCacheBudget = SavedFieldBudget: Schema27IndexNonce = SavedNonce
        Schema27FactsComplete = -1: Schema27IndexLoaded = -1
        AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount), "fallback recovery failed"
    Next Probe
    ' Work-budget callers retain the original pass, including partial failure
    ' counts and capacity. A warm default cache must not bypass a zero budget.
    InitialHits = AssignmentStorageCacheHits
    AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount, 0) = 0, "zero work budget succeeded"
    AssignmentCacheRequire StoreCount = 0 AndAlso NodeCount = 0 AndAlso UBound(Stores) = 31 AndAlso _
        UBound(Nodes) = 31 AndAlso AssignmentStorageCacheHits = InitialHits, "zero-budget failure output changed"
    AssignmentCacheRequire IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount, _
        ASSIGNMENT_STORAGE_WORK_BUDGET + 1), "custom work budget failed"
    AssignmentCacheRequire AssignmentStorageCache.Owner = 0, "custom work budget populated a cache"
    AssignmentCacheCompare ReferenceStores(), ReferenceCount, ReferenceNodes(), ReferenceNodeCount, _
        Stores(), StoreCount, Nodes(), NodeCount
    AssignmentCacheRequire SavedPool = Schema27LinePool, "wire pool changed"
    For RowIndex As LongInt = 1 To Schema27RowCount
        With Schema27Rows(RowIndex)
            AssignmentCacheRequire .LineOffset = SavedRows(RowIndex).LineOffset AndAlso _
                .LineLength = SavedRows(RowIndex).LineLength AndAlso .KeyText = SavedRows(RowIndex).KeyText AndAlso _
                .NextTag = SavedRows(RowIndex).NextTag AndAlso .NextHash = SavedRows(RowIndex).NextHash AndAlso _
                .AliasIndex = SavedRows(RowIndex).AliasIndex AndAlso .ModuleOrdinal = SavedRows(RowIndex).ModuleOrdinal AndAlso _
                .WorkCount = SavedRows(RowIndex).WorkCount AndAlso .WorkValue = SavedRows(RowIndex).WorkValue AndAlso _
                .WorkOrdinal = SavedRows(RowIndex).WorkOrdinal, "shared row changed"
        End With
    Next RowIndex
    For RowIndex As LongInt = 1 To Schema27AliasCount
        With Schema27Aliases(RowIndex)
            AssignmentCacheRequire .KeyText = SavedAliases(RowIndex).KeyText AndAlso _
                .RowIndex = SavedAliases(RowIndex).RowIndex AndAlso .NextHash = SavedAliases(RowIndex).NextHash, "alias changed"
        End With
    Next RowIndex
    Print "Assignment cache parity, ownership and bounded fallbacks passed: stores="; ReferenceCount; _
        " nodes="; ReferenceNodeCount; " bytes="; Sizeof(AssignmentStorage)
    End 0
End Sub
' end of test_assignment_cache_reader.bas
