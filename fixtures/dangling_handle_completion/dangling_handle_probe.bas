'' Project: fb-linter dangling-handle completion qualification
'' File: dangling_handle_probe.bas
'' Purpose: Exercise borrowed pointer fields copied through aggregate values.
'' Responsibilities: Positive escapes, overwrites and lifetime-safe controls.
'' This file intentionally does NOT define the lint implementation.

#Lang "fb"

Type BorrowedHandle
    DataPointer As Long Ptr
    ElementCount As UInteger
End Type

Type NestedHandle
    View As BorrowedHandle
    TagValue As Long
End Type

Dim Shared GlobalHandle As BorrowedHandle
Dim Shared GlobalNested As NestedHandle
Dim Shared GlobalValue As Long

Sub CopyToGlobal()
    Dim LocalValue As Long
    Dim LocalHandle As BorrowedHandle
    LocalHandle.DataPointer = @LocalValue
    LocalHandle.ElementCount = 1
    GlobalHandle = LocalHandle '' EXPECT: FBL-PTR-011
End Sub

Function ReturnCopiedHandle() As BorrowedHandle
    Dim LocalValue As Long
    Dim LocalHandle As BorrowedHandle
    LocalHandle.DataPointer = @LocalValue
    LocalHandle.ElementCount = 1
    Return LocalHandle '' EXPECT: FBL-PTR-012
End Function

Sub CopyToOuterScope()
    Dim OuterHandle As BorrowedHandle
    Scope
        Dim LocalValue As Long
        Dim LocalHandle As BorrowedHandle
        LocalHandle.DataPointer = @LocalValue
        LocalHandle.ElementCount = 1
        OuterHandle = LocalHandle '' EXPECT: FBL-PTR-011
    End Scope
    If OuterHandle.DataPointer <> 0 Then Print *OuterHandle.DataPointer
End Sub

Sub CopyNestedToGlobal()
    Dim LocalValue As Long
    Dim LocalNested As NestedHandle
    LocalNested.View.DataPointer = @LocalValue
    LocalNested.View.ElementCount = 1
    GlobalNested = LocalNested '' EXPECT: FBL-PTR-011
End Sub

Sub DirectAggregateToGlobal()
    Dim LocalValue As Long
    GlobalHandle = Type<BorrowedHandle>(@LocalValue, 1) '' EXPECT: FBL-PTR-011
End Sub

Function DirectAggregateReturn() As BorrowedHandle
    Dim LocalValue As Long
    Return Type<BorrowedHandle>(@LocalValue, 1) '' EXPECT: FBL-PTR-012
End Function

Sub BranchCopyToGlobal(ByVal ChooseLocal As Integer)
    Dim LocalValue As Long
    Dim LocalHandle As BorrowedHandle
    If ChooseLocal Then
        LocalHandle.DataPointer = @LocalValue
    Else
        LocalHandle.DataPointer = @GlobalValue
    End If
    GlobalHandle = LocalHandle '' EXPECT: FBL-PTR-011
End Sub

Sub SafeOverwriteBeforeCopy()
    Dim LocalValue As Long
    Dim LocalHandle As BorrowedHandle
    LocalHandle.DataPointer = @LocalValue
    LocalHandle.DataPointer = @GlobalValue
    GlobalHandle = LocalHandle
End Sub

Sub SafeSameScopeCopy()
    Dim LocalValue As Long
    Dim FirstHandle As BorrowedHandle
    Dim SecondHandle As BorrowedHandle
    FirstHandle.DataPointer = @LocalValue
    SecondHandle = FirstHandle
    If SecondHandle.DataPointer <> 0 Then Print *SecondHandle.DataPointer
End Sub

Sub SafeShorterScopeCopy()
    Dim LocalValue As Long
    Scope
        Dim InnerHandle As BorrowedHandle
        InnerHandle.DataPointer = @LocalValue
        If InnerHandle.DataPointer <> 0 Then Print *InnerHandle.DataPointer
    End Scope
End Sub

Sub SafeGlobalOrigin()
    Dim LocalHandle As BorrowedHandle
    LocalHandle.DataPointer = @GlobalValue
    GlobalHandle = LocalHandle
End Sub

CopyToGlobal()
Dim ReturnedHandle As BorrowedHandle = ReturnCopiedHandle()
CopyToOuterScope()
CopyNestedToGlobal()
DirectAggregateToGlobal()
ReturnedHandle = DirectAggregateReturn()
BranchCopyToGlobal(-1)
SafeOverwriteBeforeCopy()
SafeSameScopeCopy()
SafeShorterScopeCopy()
SafeGlobalOrigin()

'' end of dangling_handle_probe.bas
