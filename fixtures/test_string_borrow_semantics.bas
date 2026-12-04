' Project: fb-linter semantic fixtures
' File: test_string_borrow_semantics.bas
' Purpose: Exercise local character-buffer borrows and descriptor mutations.
' Responsibilities: Branch joins, reacquisition, scope life and unknown calls.
' This file intentionally does NOT execute its invalid pointer operations.

#define BorrowText(owner) StrPtr(owner)
#define ReplaceText(owner) owner &= " expanded"
#define ReadBorrow(pointer) Print *pointer

Declare Sub UnknownWriter(ByRef textValue As String)
Declare Sub UnknownPointerWriter(ByRef value As ZString Ptr)
Declare Sub ReadOnlyText(ByRef textValue As Const String)
Dim Shared escapedText As ZString Ptr

Sub DirectBorrow()
    Dim owner As String = "first"
    Dim p As ZString Ptr = BorrowText(owner)
    ReplaceText(owner)
    ReadBorrow(p) ' EXPECT: FBL-PTR-017
End Sub

' -------------------------------------------------------------------------
' Scalar alias propagation
' -------------------------------------------------------------------------

Sub AliasBorrow()
    Dim owner As String = "first"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    owner &= " expanded"
    Print *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub AliasChain()
    Dim owner As String = "first"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    Dim thirdPointer As ZString Ptr = secondPointer
    owner = owner & " expanded"
    Print thirdPointer[0] ' EXPECT: FBL-PTR-017
End Sub

Sub AliasOverwrite()
    Dim owner As String = "first"
    Dim stableOwner As String * 32 = "stable"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    secondPointer = StrPtr(stableOwner)
    owner &= " expanded"
    Print *secondPointer
End Sub

Sub AliasCreatedAfterInvalidation()
    Dim owner As String = "first"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    owner &= " expanded"
    Dim secondPointer As ZString Ptr = firstPointer
    Print *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub SourceOverwriteRetainsAlias()
    Dim owner As String = "first"
    Dim stableOwner As String * 32 = "stable"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    firstPointer = StrPtr(stableOwner)
    owner &= " expanded"
    Print *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub BranchAlias(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim stableOwner As String * 32 = "stable"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = StrPtr(stableOwner)
    If choose Then secondPointer = firstPointer
    owner &= " expanded"
    Print *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub AllPathsOverwriteAlias(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim firstStable As String * 32 = "first stable"
    Dim secondStable As String * 32 = "second stable"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    If choose Then
        secondPointer = StrPtr(firstStable)
    Else
        secondPointer = StrPtr(secondStable)
    End If
    owner &= " expanded"
    Print *secondPointer
End Sub

Sub LoopCarriedAlias(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim stableOwner As String * 32 = "stable"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = StrPtr(stableOwner)
    While choose
        secondPointer = firstPointer
        choose = 0
    Wend
    owner &= " expanded"
    Print *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub ConditionalAlias(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim stableOwner As String * 32 = "stable"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = IIf(choose, firstPointer, StrPtr(stableOwner))
    owner &= " expanded"
    Print *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub ConstantFalseAlias()
    Dim owner As String = "first"
    Dim stableOwner As String * 32 = "stable"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = IIf(0, firstPointer, StrPtr(stableOwner))
    owner &= " expanded"
    Print *secondPointer
End Sub

Sub AliasReacquire()
    Dim owner As String = "first"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    owner &= " expanded"
    firstPointer = StrPtr(owner)
    secondPointer = firstPointer
    Print *secondPointer
End Sub

Sub EscapedSourceRetainsAlias()
    Dim owner As String = "first"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    UnknownPointerWriter(firstPointer)
    owner &= " expanded"
    Print *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub MultipleAliasReads()
    Dim owner As String = "first"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    owner &= " expanded"
    Print *firstPointer ' EXPECT: FBL-PTR-017
    Print *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub OffsetAlias()
    Dim owner As String = "first"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer + 1
    owner &= " expanded"
    Print secondPointer[0] ' EXPECT: FBL-PTR-017
End Sub

Sub OtherOwnerAlias()
    Dim owner As String = "first", otherOwner As String = "other"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = firstPointer
    secondPointer = StrPtr(otherOwner)
    owner &= " expanded"
    Print *secondPointer
End Sub

' -------------------------------------------------------------------------
' Direct borrows and owner effects
' -------------------------------------------------------------------------

Sub BranchJoin(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    If choose Then owner &= " expanded"
    Print *p ' EXPECT: FBL-PTR-017
End Sub

Sub AllPathsReacquire(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    If choose Then
        owner &= " left"
        p = StrPtr(owner)
    Else
        owner = "right"
        p = StrPtr(owner)
    End If
    Print *p
End Sub

Sub EndingPath(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    If choose Then
        owner &= " expanded"
        Exit Sub
    End If
    Print *p
End Sub

Sub IndexedBorrow()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner) + 1
    owner = owner & " expanded"
    Print p[0] ' EXPECT: FBL-PTR-017
End Sub

Sub SwapDescriptors()
    Dim firstOwner As String = "first", otherOwner As String = "other"
    Dim p As ZString Ptr = StrPtr(otherOwner)
    Swap firstOwner, otherOwner
    Print *p ' EXPECT: FBL-PTR-017
End Sub

Sub LoopMutation(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    While choose
        owner &= " expanded"
        Print *p ' EXPECT: FBL-PTR-017
        choose = 0
    Wend
End Sub

Sub ReacquiredBorrow()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    owner &= " expanded"
    p = StrPtr(owner)
    Print *p
End Sub

Sub DifferentOwner()
    Dim owner As String = "first", otherOwner As String = "other"
    Dim p As ZString Ptr = StrPtr(owner)
    otherOwner &= " expanded"
    Print *p
End Sub

Sub FixedStorage()
    Dim owner As String * 32 = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    LSet owner = "replacement"
    Print *p
End Sub

Sub InPlaceStorage()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    Mid(owner, 1, 1) = "x"
    Print *p
End Sub

Sub UnknownOwnerEffect()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    UnknownWriter(owner)
    owner &= " expanded"
    Print *p
End Sub

Sub UnknownPointerEffect()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    UnknownPointerWriter(p)
    owner &= " expanded"
    Print *p
End Sub

Sub ConstOwnerCall()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    ReadOnlyText(owner)
    owner &= " expanded"
    Print *p ' EXPECT: FBL-PTR-017
End Sub

Sub ResetPointer()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    owner &= " expanded"
    p = 0
    Print *p
End Sub

Sub UnevaluatedRead()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    owner &= " expanded"
    Print SizeOf(*p)
End Sub

Function ExpiringReturn() As ZString Ptr
    Dim owner As String = "first"
    Return StrPtr(owner) + 1 ' EXPECT: FBL-PTR-012
End Function

Sub ExpiringAssignment()
    Dim owner As String = "first"
    escapedText = StrPtr(owner) ' EXPECT: FBL-PTR-011
End Sub

Function StableReturn() As ZString Ptr
    Static owner As String
    Return StrPtr(owner)
End Function

#if 0
Sub InactiveBorrow()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    owner &= " expanded"
    Print *p
End Sub
#endif

Sub ConditionalRead(ByVal choose As Integer)
    Dim owner As String = "first"
    Dim p As UByte Ptr = StrPtr(owner)
    owner &= " expanded"
    Print IIf(choose, p[0], 0) ' EXPECT: FBL-PTR-017
End Sub

Sub ConvertedIndex()
    Dim owner As String = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    owner &= " expanded"
    Print p[1.5] ' EXPECT: FBL-PTR-017
End Sub

Sub ArrayOwnerIsUnknown()
    Dim owners(0 To 1) As String
    Dim p As ZString Ptr = StrPtr(owners(0))
    owners(0) &= " expanded"
    Print *p
End Sub

Sub MultipleBorrows()
    Dim owner As String = "first"
    Dim firstPointer As ZString Ptr = StrPtr(owner)
    Dim secondPointer As ZString Ptr = StrPtr(owner)
    owner &= " expanded"
    Print *firstPointer, *secondPointer ' EXPECT: FBL-PTR-017
End Sub

Sub UnicodeBorrow()
    Dim owner As UString = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    owner &= " expanded"
    Print *p ' EXPECT: FBL-PTR-017
End Sub

Sub UnicodeMidBorrow()
    Dim owner As UString = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    Mid(owner, 1, 1) = "x"
    Print *p ' EXPECT: FBL-PTR-017
End Sub

Sub UnicodeIndexedBorrow()
    Dim owner As UString = "first"
    Dim p As ZString Ptr = StrPtr(owner)
    owner[0] = 65
    Print *p ' EXPECT: FBL-PTR-017
End Sub

' end of test_string_borrow_semantics.bas
