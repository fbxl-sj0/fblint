' Project: fb-linter upstream rule qualification
' File: suspicious_memcmp_probe.bas
' Purpose: Exercise object-representation comparisons through the C memcmp API.
' Responsibilities: Separate padding, floating, packed and partial comparisons.
' This file intentionally does NOT execute comparisons for program decisions.

#Include Once "crt/string.bi"

Type PaddedRecord
    SmallValue As UByte
    WideValue As LongInt
End Type

Type PackedRecord Field = 1
    SmallValue As UByte
    WideValue As LongInt
End Type

Type NestedPaddedRecord
    Value As PaddedRecord
End Type

Union UniqueUnion
    SignedValue As LongInt
    UnsignedValue As ULongInt
End Union

Union NonUniqueUnion
    SmallValue As UByte
    WideValue As LongInt
End Union

Type BaseRecord
    Value As LongInt
End Type

Type DerivedRecord Extends BaseRecord
    OtherValue As LongInt
End Type

Dim Shared As PaddedRecord PaddedLeft, PaddedRight
Dim Shared As PackedRecord PackedLeft, PackedRight
Dim Shared As NestedPaddedRecord NestedLeft, NestedRight
Dim Shared As UniqueUnion UniqueLeft, UniqueRight
Dim Shared As NonUniqueUnion NonUniqueLeft, NonUniqueRight
Dim Shared As Single SingleLeft, SingleRight
Dim Shared As LongInt IntegerLeft, IntegerRight
Dim Shared As LongInt Ptr PointerLeft, PointerRight
Dim Shared As DerivedRecord DerivedLeft, DerivedRight
Dim Shared As UInteger RuntimeByteCount = 1

Dim As LongInt PaddingResult = memcmp(@PaddedLeft, @PaddedRight, SizeOf(PaddedRecord))
Dim As LongInt PartialResult = memcmp(@PaddedLeft, @PaddedRight, 1)
Dim As LongInt PackedResult = memcmp(@PackedLeft, @PackedRight, SizeOf(PackedRecord))
Dim As LongInt NestedResult = memcmp(@NestedLeft, @NestedRight, SizeOf(NestedPaddedRecord))
Dim As LongInt UniqueUnionResult = memcmp(@UniqueLeft, @UniqueRight, SizeOf(UniqueUnion))
Dim As LongInt NonUniqueUnionResult = memcmp(@NonUniqueLeft, @NonUniqueRight, SizeOf(NonUniqueUnion))
Dim As LongInt FloatingResult = memcmp(@SingleLeft, @SingleRight, SizeOf(Single))
Dim As LongInt IntegerResult = memcmp(@IntegerLeft, @IntegerRight, SizeOf(LongInt))
Dim As LongInt PointerResult = memcmp(@PointerLeft, @PointerRight, SizeOf(LongInt Ptr))
Dim As LongInt UnknownSizeResult = memcmp(@PaddedLeft, @PaddedRight, RuntimeByteCount)
Dim As LongInt DerivedResult = memcmp(@DerivedLeft, @DerivedRight, RuntimeByteCount)

Print PaddingResult + PartialResult + PackedResult + UniqueUnionResult + _
    NestedResult + NonUniqueUnionResult + FloatingResult + IntegerResult + PointerResult + _
    UnknownSizeResult + DerivedResult

' end of suspicious_memcmp_probe.bas
