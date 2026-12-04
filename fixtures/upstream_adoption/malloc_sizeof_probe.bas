' Project: fb-linter malloc-sizeof qualification
' File: malloc_sizeof_probe.bas
' Purpose: Exercise allocation result and SizeOf operand type compatibility.
' Responsibilities: Positive findings, compatible controls and expression edges.
' This file intentionally does NOT execute allocation code.

#Lang "fb"

Type AlphaRecord
    Value As Long
End Type

Type BetaRecord
    Value As Long
End Type

Type PairRecord
    First As Long
    Second As Long
End Type

Type WrappedLong
    Value As Long
End Type

Type LongAlias As Long
Type AlphaAlias As AlphaRecord

Sub CompatibleAllocations(ByVal CountValue As UInteger)
    Dim As Long Ptr ScalarValue = Allocate(SizeOf(Long))
    Dim As Long Ptr ScalarArray = Allocate(CountValue * SizeOf(Long))
    Dim As AlphaRecord Ptr RecordValue = Callocate(CountValue, SizeOf(AlphaRecord))
    RecordValue = ReAllocate(RecordValue, CountValue * SizeOf(AlphaRecord))
    Dim As Long Ptr Ptr PointerArray = Allocate(CountValue * SizeOf(Long Ptr))
    Dim As Any Ptr Ptr GenericPointerArray = Allocate(SizeOf(Long Ptr))
    Dim As Long Ptr Ptr VoidPointerArray = Allocate(SizeOf(Any Ptr))
    Dim As Any Ptr UntypedStorage = Allocate(SizeOf(PairRecord))
    Dim As UByte Ptr ByteStorage = Allocate(SizeOf(PairRecord))
    Dim ArrayValues(0 To 3) As Long
    Dim As Long Ptr ArrayCopy = Allocate(SizeOf(ArrayValues))
    Dim As WrappedLong Ptr WrapperStorage = Allocate(SizeOf(Long))
    Dim As LongAlias Ptr AliasStorage = Allocate(SizeOf(LongAlias))
    Dim As AlphaAlias Ptr RecordAliasStorage = Allocate(SizeOf(AlphaAlias))
    Dim As Const Long Ptr ConstStorage = Allocate(SizeOf(Long))

    Deallocate ScalarValue
    Deallocate ScalarArray
    Deallocate RecordValue
    Deallocate PointerArray
    Deallocate GenericPointerArray
    Deallocate VoidPointerArray
    Deallocate UntypedStorage
    Deallocate ByteStorage
    Deallocate ArrayCopy
    Deallocate WrapperStorage
    Deallocate AliasStorage
    Deallocate RecordAliasStorage
    Deallocate ConstStorage
End Sub

Sub IncompatibleAllocations(ByVal CountValue As UInteger)
    Dim As Long Ptr WrongScalar = Allocate(SizeOf(Double))
    Dim As Long Ptr WrongSameWidth = Allocate(SizeOf(Single))
    Dim As AlphaRecord Ptr WrongRecord = Callocate(CountValue, SizeOf(BetaRecord))
    WrongRecord = ReAllocate(WrongRecord, CountValue * SizeOf(PairRecord))
    Dim As Long Ptr WrongPointer = Allocate(SizeOf(WrongPointer))
    Dim As Long Ptr Ptr WrongDepth = Allocate(SizeOf(Long))
    Dim As Long Ptr NestedMultiply = Allocate(CountValue * (2 * SizeOf(Double)))

    Deallocate WrongScalar
    Deallocate WrongSameWidth
    Deallocate WrongRecord
    Deallocate WrongPointer
    Deallocate WrongDepth
    Deallocate NestedMultiply
End Sub

Sub ExplicitCastAllocations()
    Dim As Any Ptr WrongInnerCast = CPtr(Long Ptr, Allocate(SizeOf(Double)))
    Dim As Any Ptr CorrectInnerCast = CPtr(Long Ptr, Allocate(SizeOf(Long)))
    Dim As Any Ptr QuietOuterVoid = CPtr(Any Ptr, _
        CPtr(Long Ptr, Allocate(SizeOf(Double))))

    Deallocate WrongInnerCast
    Deallocate CorrectInnerCast
    Deallocate QuietOuterVoid
End Sub

Sub UpstreamTraversalBoundaries(ByVal CountValue As UInteger)
    Dim As Long Ptr MultipleQueries = Allocate(SizeOf(Long) * SizeOf(Double))
    Dim As Long Ptr AdditionBoundary = Allocate(CountValue + SizeOf(Double))
    Dim As Long Ptr CorrectSecondArgument = Callocate(SizeOf(Double), SizeOf(Long))
    Dim As Long Ptr TwoWrongArguments = Callocate(SizeOf(Double), SizeOf(Single))

    Deallocate MultipleQueries
    Deallocate AdditionBoundary
    Deallocate CorrectSecondArgument
    Deallocate TwoWrongArguments
End Sub

' end of malloc_sizeof_probe.bas
