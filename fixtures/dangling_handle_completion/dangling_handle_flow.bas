'' Project: fb-linter dangling-handle completion qualification
'' File: dangling_handle_flow.bas
'' Purpose: Exercise aggregate borrowed-pointer transfer and refusal boundaries.
'' Responsibilities: Alias flow, nested offsets, string borrows and safe controls.
'' This file intentionally does NOT depend on names to identify handle semantics.

#Lang "fb"

Type BorrowedHandle
    DataPointer As Long Ptr
    ElementCount As UInteger
End Type

Type OffsetHandle
    PrefixValue As Long
    View As BorrowedHandle
End Type

Type StringHandle
    BufferPointer As ZString Ptr
    BufferLength As UInteger
End Type

Type TextHolder
    TextValue As String
    Declare Constructor(ByRef Value As Const String)
End Type

Constructor TextHolder(ByRef Value As Const String)
    TextValue = Value
End Constructor

Type ManagedHandle
    DataPointer As Long Ptr
    Declare Destructor()
End Type

Destructor ManagedHandle()
End Destructor

Union UnionHandle
    DataPointer As Long Ptr
    IntegerBits As ULongInt
End Union

Type ArrayHandle
    DataPointers(0 To 1) As Long Ptr
End Type

Dim Shared GlobalHandle As BorrowedHandle
Dim Shared GlobalOffset As OffsetHandle
Dim Shared GlobalString As StringHandle
Dim Shared GlobalManaged As ManagedHandle
Dim Shared GlobalUnion As UnionHandle
Dim Shared GlobalArray As ArrayHandle
Dim Shared GlobalValue As Long
Dim Shared GlobalText As String

Sub CopyThroughScalarAlias()
    Dim LocalValue As Long
    Dim AliasPointer As Long Ptr = @LocalValue
    Dim LocalHandle As BorrowedHandle
    LocalHandle.DataPointer = AliasPointer
    GlobalHandle = LocalHandle '' EXPECT: FBL-PTR-011
End Sub

Sub CopyThroughPointerField()
    Dim LocalValue As Long
    Dim FirstHandle As BorrowedHandle
    Dim SecondHandle As BorrowedHandle
    FirstHandle.DataPointer = @LocalValue
    SecondHandle.DataPointer = FirstHandle.DataPointer
    GlobalHandle = SecondHandle '' EXPECT: FBL-PTR-011
End Sub

Sub CopyThroughAggregateChain()
    Dim LocalValue As Long
    Dim FirstHandle As BorrowedHandle
    Dim SecondHandle As BorrowedHandle
    FirstHandle.DataPointer = @LocalValue
    SecondHandle = FirstHandle
    GlobalHandle = SecondHandle '' EXPECT: FBL-PTR-011
End Sub

Sub CopyNestedOffsetToGlobal()
    Dim LocalValue As Long
    Dim LocalOffset As OffsetHandle
    LocalOffset.View.DataPointer = @LocalValue
    GlobalOffset = LocalOffset '' EXPECT: FBL-PTR-011
End Sub

Sub CopyNestedFieldToGlobal()
    Dim LocalValue As Long
    Dim LocalOffset As OffsetHandle
    LocalOffset.View.DataPointer = @LocalValue
    GlobalHandle = LocalOffset.View '' EXPECT: FBL-PTR-011
End Sub

Sub CopyToNestedField()
    Dim LocalValue As Long
    Dim LocalHandle As BorrowedHandle
    LocalHandle.DataPointer = @LocalValue
    GlobalOffset.View = LocalHandle '' EXPECT: FBL-PTR-011
End Sub

Sub CopyAfterLoop()
    Dim LocalValue As Long
    Dim LocalHandle As BorrowedHandle
    Do
        LocalHandle.DataPointer = @LocalValue
        Exit Do
    Loop
    GlobalHandle = LocalHandle '' EXPECT: FBL-PTR-011
End Sub

Function ReturnThroughAggregateChain() As BorrowedHandle
    Dim LocalValue As Long
    Dim FirstHandle As BorrowedHandle
    Dim SecondHandle As BorrowedHandle
    FirstHandle.DataPointer = @LocalValue
    SecondHandle = FirstHandle
    Return SecondHandle '' EXPECT: FBL-PTR-012
End Function

Function ReturnLocalStringBorrow() As StringHandle
    Dim LocalText As String = "returned"
    Dim LocalHandle As StringHandle
    LocalHandle.BufferPointer = StrPtr(LocalText)
    LocalHandle.BufferLength = Len(LocalText)
    Return LocalHandle '' EXPECT: FBL-PTR-012 EXPECT: FBL427
End Function

Sub CopyLocalStringBorrow()
    Dim LocalText As String = "borrowed"
    Dim LocalHandle As StringHandle
    LocalHandle.BufferPointer = StrPtr(LocalText)
    LocalHandle.BufferLength = Len(LocalText)
    GlobalString = LocalHandle '' EXPECT: FBL-PTR-011 EXPECT: FBL427
End Sub

Sub DirectTemporaryStringBorrow()
    Dim LocalHandle As StringHandle
    LocalHandle.BufferPointer = StrPtr(Type<TextHolder>("temporary").TextValue) '' EXPECT: FBL-PTR-018 EXPECT: FBL427
    GlobalString = LocalHandle
End Sub

Sub QuietCharacterLiteralBorrow()
    Dim LocalHandle As StringHandle
    LocalHandle.BufferPointer = StrPtr("literal")
    GlobalString = LocalHandle
End Sub

Sub DirectFieldEscape()
    Dim LocalValue As Long
    GlobalHandle.DataPointer = @LocalValue '' EXPECT: FBL-PTR-011
End Sub

Sub SafeOverwriteAfterJoin(ByVal ChooseLocal As Integer)
    Dim LocalValue As Long
    Dim LocalHandle As BorrowedHandle
    If ChooseLocal Then
        LocalHandle.DataPointer = @LocalValue
    Else
        LocalHandle.DataPointer = 0
    End If
    LocalHandle.DataPointer = @GlobalValue
    GlobalHandle = LocalHandle
End Sub

Sub ReplaceHandle(ByRef Value As BorrowedHandle)
    Value.DataPointer = @GlobalValue
End Sub

Sub QuietAfterOpaqueMutation()
    Dim LocalValue As Long
    Dim LocalHandle As BorrowedHandle
    LocalHandle.DataPointer = @LocalValue
    ReplaceHandle LocalHandle
    GlobalHandle = LocalHandle
End Sub

Sub QuietLifecycleRecord()
    Dim LocalValue As Long
    Dim LocalHandle As ManagedHandle
    LocalHandle.DataPointer = @LocalValue
    GlobalManaged = LocalHandle
End Sub

Sub QuietUnionRecord()
    Dim LocalValue As Long
    Dim LocalHandle As UnionHandle
    LocalHandle.DataPointer = @LocalValue
    GlobalUnion = LocalHandle
End Sub

Sub QuietArrayField()
    Dim LocalValue As Long
    Dim LocalHandle As ArrayHandle
    LocalHandle.DataPointers(0) = @LocalValue
    GlobalArray = LocalHandle
End Sub

Sub QuietGlobalStringBorrow()
    Dim LocalHandle As StringHandle
    LocalHandle.BufferPointer = StrPtr(GlobalText)
    GlobalString = LocalHandle
End Sub

GlobalText = "stable"
CopyThroughScalarAlias()
CopyThroughPointerField()
CopyThroughAggregateChain()
CopyNestedOffsetToGlobal()
CopyNestedFieldToGlobal()
CopyToNestedField()
CopyAfterLoop()
Dim ReturnedHandle As BorrowedHandle = ReturnThroughAggregateChain()
Dim ReturnedString As StringHandle = ReturnLocalStringBorrow()
CopyLocalStringBorrow()
DirectTemporaryStringBorrow()
QuietCharacterLiteralBorrow()
DirectFieldEscape()
SafeOverwriteAfterJoin(-1)
QuietAfterOpaqueMutation()
QuietLifecycleRecord()
QuietUnionRecord()
QuietArrayField()
QuietGlobalStringBorrow()

'' end of dangling_handle_flow.bas
