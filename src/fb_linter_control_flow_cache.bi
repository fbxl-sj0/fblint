' Project: fb-linter compiler integration
' File: fb_linter_control_flow_cache.bi
' Purpose: Reuse a completed control-flow index for the same immutable model.
' Responsibilities: Bounded block ownership and exact scratch-field replay.
' This file intentionally does NOT validate graph receipts or cache findings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONTROL_FLOW_CACHE_BI
#Define FB_LINTER_CONTROL_FLOW_CACHE_BI

' IndexCompilerControlFlow and its consumers run serially on the loading
' thread. They share row scratch, so a hit must restore the fields owned by
' that pass before returning the blocks. Other scratch fields stay untouched.
' A fresh load gets a different index nonce. A suspended model can regain its
' nonce only when those exact rows are restored by Schema27ResumeIndex.
Const CONTROL_FLOW_CACHE_BYTES As LongInt = 16 * 1024 * 1024

Type ControlFlowCachedRow
    RowIndex As Long
    WorkCount As Long
    WorkValue As Long
    WorkOrdinal As Long
    FieldMask As UByte
End Type

Dim Shared ControlFlowCachedBlocks() As CompilerControlBlock
Dim Shared ControlFlowCachedRows() As ControlFlowCachedRow
Dim Shared As LongInt ControlFlowCacheOwner, ControlFlowCacheModelRows
Dim Shared As LongInt ControlFlowCacheBlockCount, ControlFlowCacheRowCount
Dim Shared As LongInt ControlFlowCacheWorkLeft, ControlFlowCacheOwnerBudget
' Tests can reduce this budget to exercise the original uncached pass.
Dim Shared As LongInt ControlFlowCacheBudget = CONTROL_FLOW_CACHE_BYTES
Dim Shared As LongInt ControlFlowCacheBuilds, ControlFlowCacheHits

Sub ResetControlFlowCache()
    ControlFlowCacheOwner = 0
    ControlFlowCacheModelRows = 0
    ControlFlowCacheBlockCount = 0
    ControlFlowCacheRowCount = 0
    Erase ControlFlowCachedBlocks
    Erase ControlFlowCachedRows
End Sub

Function ReplayControlFlowCache(Blocks() As CompilerControlBlock, _
    ByRef BlockCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    If ControlFlowCacheBudget <= 0 OrElse Schema27IndexNonce <= 0 Then
        ResetControlFlowCache
        Return 0
    End If
    If ControlFlowCacheOwner <> Schema27IndexNonce OrElse _
       ControlFlowCacheModelRows <> Schema27RowCount OrElse _
       ControlFlowCacheBlockCount <> Schema27Count("CB") OrElse _
       ControlFlowCacheOwnerBudget <> ControlFlowCacheBudget Then Return 0
    ReDim Blocks(0 To ControlFlowCacheBlockCount)
    For Slot As LongInt = 1 To ControlFlowCacheBlockCount
        Blocks(Slot) = ControlFlowCachedBlocks(Slot)
    Next Slot
    For Slot As LongInt = 1 To ControlFlowCacheRowCount
        With ControlFlowCachedRows(Slot)
            If (.FieldMask And 1) Then Schema27Rows(.RowIndex).WorkCount = .WorkCount
            If (.FieldMask And 2) Then Schema27Rows(.RowIndex).WorkValue = .WorkValue
            If (.FieldMask And 4) Then Schema27Rows(.RowIndex).WorkOrdinal = .WorkOrdinal
        End With
    Next Slot
    BlockCount = ControlFlowCacheBlockCount
    ' A hit does not grant a larger downstream traversal budget than a build.
    WorkLeft = ControlFlowCacheWorkLeft
    ControlFlowCacheHits += 1
    Return -1
End Function

Sub CaptureControlFlowCache(Blocks() As CompilerControlBlock, _
    ByVal BlockCount As LongInt, ByVal WorkLeft As LongInt)
    ResetControlFlowCache
    If Schema27FactsComplete = 0 OrElse Schema27IndexNonce <= 0 OrElse _
       ControlFlowCacheBudget <= 0 OrElse ControlFlowCacheBudget > CONTROL_FLOW_CACHE_BYTES Then Exit Sub
    Dim As String Tags(0 To 5) = {"N", "CB", "CE", "J", "T", "BLK"}
    ' Bits 1/2/4 name the three owned scratch fields, not native AST flags.
    Dim As UByte Masks(0 To 5) = {7, 4, 3, 6, 1, 4}
    Dim As LongInt RowCapacity, ByteCount = (BlockCount + 1) * Sizeof(CompilerControlBlock)
    For TagSlot As Integer = 0 To 5
        RowCapacity += Schema27Count(Tags(TagSlot))
    Next TagSlot
    ByteCount += (RowCapacity + 1) * Sizeof(ControlFlowCachedRow)
    For Slot As LongInt = 1 To BlockCount
        ByteCount += Len(Blocks(Slot).KindText) + Len(Blocks(Slot).BranchText)
    Next Slot
    If ByteCount > ControlFlowCacheBudget Then Exit Sub
    ReDim ControlFlowCachedBlocks(0 To BlockCount)
    ReDim ControlFlowCachedRows(0 To RowCapacity)
    For Slot As LongInt = 1 To BlockCount
        ControlFlowCachedBlocks(Slot) = Blocks(Slot)
    Next Slot
    For TagSlot As Integer = 0 To 5
        Dim As LongInt RowIndex = Schema27First(Tags(TagSlot))
        Do While RowIndex > 0
            ' The table closure resets only SELECT scopes and label symbols.
            ' Capturing other T/BLK fields would overwrite another rule's work.
            Dim As Integer Owned = -1
            If TagSlot = 4 Then Owned = (Schema27Value(RowIndex, 3) = "label")
            If TagSlot = 5 Then Owned = (Schema27Value(RowIndex, 5) = "select")
            If Owned Then
                ControlFlowCacheRowCount += 1
                With ControlFlowCachedRows(ControlFlowCacheRowCount)
                    .RowIndex = RowIndex
                    .FieldMask = Masks(TagSlot)
                    .WorkCount = Schema27Rows(RowIndex).WorkCount
                    .WorkValue = Schema27Rows(RowIndex).WorkValue
                    .WorkOrdinal = Schema27Rows(RowIndex).WorkOrdinal
                End With
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next TagSlot
    ControlFlowCacheModelRows = Schema27RowCount
    ControlFlowCacheBlockCount = BlockCount
    ControlFlowCacheWorkLeft = WorkLeft
    ControlFlowCacheOwnerBudget = ControlFlowCacheBudget
    ' Publish after all managed strings and scratch rows have been copied.
    ControlFlowCacheOwner = Schema27IndexNonce
    ControlFlowCacheBuilds += 1
End Sub

#EndIf
' end of fb_linter_control_flow_cache.bi
