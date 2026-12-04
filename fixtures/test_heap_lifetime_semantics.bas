' Project: fb-linter regression fixtures
' File: test_heap_lifetime_semantics.bas
' Purpose: Exercise path-sensitive local heap ownership and release families.
' Responsibilities: Leaks, overwrites, stale values, repeated release and controls.
' This file intentionally does NOT execute its deliberately unsafe procedures.
#Lang "fb"

Declare Sub BorrowPointer(ByVal value As Any Ptr)
Declare Sub RewritePointer(ByRef value As Integer Ptr)

Enum HeapReleaseSelector
    HEAP_RELEASE_RAW = 0
    HEAP_RELEASE_NEW
End Enum

Type EffectfulHeapSelector
    Value As Integer
End Type

Dim Shared As Integer EffectfulComparisonCount
Dim Shared As Integer SharedFamilySelectorValue

' This operator deliberately changes the result between calls. Treating its
' repeated spelling as an immutable predicate would hide real mismatches.
Operator = (ByRef LeftValue As EffectfulHeapSelector, _
    ByVal RightValue As Integer) As Integer
    EffectfulComparisonCount += 1
    Return ((EffectfulComparisonCount + LeftValue.Value) And 1) = RightValue
End Operator

' -------------------------------------------------------------------------
' Conditional leaks and releases
' -------------------------------------------------------------------------

Sub RawConditionalLeak(ByVal releaseIt As Integer)
    Dim value As Integer Ptr = Allocate(SizeOf(Integer)) ' EXPECT: FBL805
    If releaseIt Then Deallocate(value)
End Sub

Sub NewConditionalLeak(ByVal releaseIt As Integer)
    Dim value As Integer Ptr = New Integer ' EXPECT: FBL-PTR-034
    If releaseIt Then Delete value
End Sub

Sub RawEarlyReturnLeak(ByVal leaveEarly As Integer)
    Dim value As Integer Ptr = Allocate(SizeOf(Integer)) ' EXPECT: FBL805
    If leaveEarly Then Return
    Deallocate(value)
End Sub

Sub NewEarlyReturnLeak(ByVal leaveEarly As Integer)
    Dim value As Integer Ptr = New Integer ' EXPECT: FBL-PTR-034
    If leaveEarly Then Return
    Delete value
End Sub

Sub RawConditionalDoubleRelease(ByVal releaseIt As Integer)
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    If releaseIt Then Deallocate(value)
    Deallocate(value) ' EXPECT: FBL806 FBL-PTR-009
End Sub

Sub NewConditionalDoubleRelease(ByVal releaseIt As Integer)
    Dim value As Integer Ptr = New Integer
    If releaseIt Then Delete value
    Delete value ' EXPECT: FBL806 FBL-PTR-009
End Sub

Sub RawConditionalUseAfterRelease(ByVal releaseIt As Integer)
    Dim value As Integer Ptr = Allocate(SizeOf(Integer)) ' EXPECT: FBL805
    If releaseIt Then Deallocate(value)
    Print *value ' EXPECT: FBL806 FBL-PTR-009
End Sub

Sub NewConditionalUseAfterRelease(ByVal releaseIt As Integer)
    Dim value As Integer Ptr = New Integer ' EXPECT: FBL-PTR-034
    If releaseIt Then Delete value
    Print *value ' EXPECT: FBL806 FBL-PTR-009
End Sub

Sub NewValueUseAfterRelease()
    Dim value As Integer Ptr = New Integer
    Delete value
    BorrowPointer(value) ' EXPECT: FBL-PTR-009
End Sub

' -------------------------------------------------------------------------
' Overwrites and release-family mismatches
' -------------------------------------------------------------------------

Sub RawOverwrite()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer)) ' EXPECT: FBL805
    value = Allocate(SizeOf(Integer)) ' EXPECT: FBL805
End Sub

Sub NewOverwrite()
    Dim value As Integer Ptr = New Integer ' EXPECT: FBL-PTR-034
    value = New Integer ' EXPECT: FBL-PTR-034
End Sub

Sub RawPassedToDelete()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    Delete value ' EXPECT: FBL-PTR-022
End Sub

Sub NewPassedToRawRelease()
    Dim value As Integer Ptr = New Integer
    Deallocate(value) ' EXPECT: FBL-PTR-022
End Sub

Sub PrimitiveVectorPassedToScalarDelete()
    Dim value As Integer Ptr = New Integer[4]
    Delete value ' EXPECT: FBL-PTR-032
End Sub

Sub JoinedAllocationShapes(ByVal scalarValue As Integer)
    Dim value As Integer Ptr
    If scalarValue Then
        value = New Integer
    Else
        value = New Integer[4]
    End If
    Delete value ' EXPECT: FBL-PTR-032
End Sub

' -------------------------------------------------------------------------
' Conservative controls
' -------------------------------------------------------------------------

Sub CheckedRawAllocation()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    If value = 0 Then Return
    Deallocate(value)
End Sub

Sub ReleasedOnBothBranches(ByVal chooseFirst As Integer)
    Dim value As Integer Ptr = New Integer
    If chooseFirst Then
        Delete value
    Else
        Delete value
    End If
End Sub

Sub EscapedRawAllocation()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    BorrowPointer(value)
End Sub

Sub CopiedNewAllocation()
    Dim value As Integer Ptr = New Integer
    Dim aliasValue As Integer Ptr = value
End Sub

Function ReturnedNewAllocation() As Integer Ptr
    Dim value As Integer Ptr = New Integer
    Return value
End Function

Sub ClearedAfterRelease()
    Dim value As Integer Ptr = New Integer
    Delete value
    value = 0
End Sub

Sub ReleasedEachIteration()
    Dim value As Integer Ptr
    For index As Integer = 0 To 2
        value = Allocate(SizeOf(Integer))
        If value <> 0 Then Deallocate(value)
    Next index
End Sub

' The same immutable selector constrains both decisions. A state join must not
' pair an allocation from one arm with the release from the other arm.
Sub CorrelatedRawAndNewFamilies(ByVal useRaw As Integer)
    Dim value As Integer Ptr
    If useRaw Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    If useRaw Then
        Deallocate(value)
    Else
        Delete value
    End If
End Sub

Sub CorrelatedNewShapes(ByVal vectorValue As Integer)
    Dim value As Integer Ptr
    If vectorValue Then
        value = New Integer[4]
    Else
        value = New Integer
    End If
    If vectorValue Then
        Delete[] value
    Else
        Delete value
    End If
End Sub

' Declaration initialization establishes the selector's value. It is not a
' later write and must not prevent correlation of the two decisions.
Sub CorrelatedInitializedInteger(ByVal initialValue As Integer)
    Dim useRaw As Integer = initialValue
    Dim value As Integer Ptr
    If useRaw Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    If useRaw Then
        Deallocate(value)
    Else
        Delete value
    End If
End Sub

' Compiler conversion nodes around a built-in scalar preserve the same stable
' source value and therefore the same branch relationship.
Sub CorrelatedInitializedSingle(ByVal initialValue As Single)
    Dim useRaw As Single = initialValue
    Dim value As Integer Ptr
    If CInt(useRaw) <> 0 Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    If CInt(useRaw) <> 0 Then
        Deallocate(value)
    Else
        Delete value
    End If
End Sub

Sub CorrelatedEnumSelector(ByVal initialValue As HeapReleaseSelector)
    Dim useRaw As HeapReleaseSelector = initialValue
    Dim value As Integer Ptr
    If useRaw = HEAP_RELEASE_RAW Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    If useRaw = HEAP_RELEASE_RAW Then
        Deallocate(value)
    Else
        Delete value
    End If
End Sub

Sub CorrelatedPointerSelector(ByVal useRaw As Any Ptr)
    Dim value As Integer Ptr
    If useRaw <> 0 Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    If useRaw <> 0 Then
        Deallocate(value)
    Else
        Delete value
    End If
End Sub

' Shared and ByRef selectors may change between the allocation and release.
' Both release-family mismatches are therefore reachable and must be retained.
Sub SharedFamilySelector()
    Dim value As Integer Ptr
    If SharedFamilySelectorValue Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    If SharedFamilySelectorValue Then
        Deallocate(value) ' EXPECT: FBL-PTR-022
    Else
        Delete value ' EXPECT: FBL-PTR-022
    End If
End Sub

Sub ByRefFamilySelector(ByRef useRaw As Integer)
    Dim value As Integer Ptr
    If useRaw Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    If useRaw Then
        Deallocate(value) ' EXPECT: FBL-PTR-022
    Else
        Delete value ' EXPECT: FBL-PTR-022
    End If
End Sub

Sub EffectfulOperatorFamilySelector(ByVal useRaw As EffectfulHeapSelector)
    Dim value As Integer Ptr
    If useRaw = 0 Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    If useRaw = 0 Then
        Deallocate(value) ' EXPECT: FBL-PTR-022
    Else
        Delete value ' EXPECT: FBL-PTR-022
    End If
End Sub

' Reassigning the selector invalidates correlation. Both remaining paths use
' the wrong release family and must stay visible.
Sub ReassignedFamilySelector(ByVal useRaw As Integer)
    Dim value As Integer Ptr
    If useRaw Then
        value = Allocate(SizeOf(Integer))
    Else
        value = New Integer
    End If
    useRaw = Not useRaw
    If useRaw Then
        Deallocate(value) ' EXPECT: FBL-PTR-022
    Else
        Delete value ' EXPECT: FBL-PTR-022
    End If
End Sub

Sub LeakedEachIteration()
    Dim value As Integer Ptr
    For index As Integer = 0 To 2
        value = New Integer ' EXPECT: FBL-PTR-034
    Next index
End Sub

Sub OpaqueRawOwner()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    Asm
        nop
    End Asm
End Sub

Sub RewrittenByReference()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    RewritePointer(value)
End Sub

Sub ReallocationBarrier()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    value = ReAllocate(value, SizeOf(Integer) * 2)
    Deallocate(value)
End Sub

Sub PlacementConstruction()
    Dim storage As Integer
    Dim value As Integer Ptr = New(@storage) Integer
End Sub

Sub TerminateProcess()
    End
End Sub

Sub OwnerBeforeProvenTermination()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    TerminateProcess()
End Sub

' Unsupported release expressions are ownership barriers. They must not turn
' one incomplete alias proof into either a leak or a clean whole-file result.
Sub CastDeleteBarrier()
    Dim value As Integer Ptr = New Integer
    Delete CPtr(Integer Ptr, value)
End Sub

Sub ConditionalRawReleaseBarrier()
    Dim value As Integer Ptr = Allocate(SizeOf(Integer))
    Deallocate(IIf(-1, value, value))
End Sub

' end of test_heap_lifetime_semantics.bas
