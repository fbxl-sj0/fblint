' Project: fb-linter Core Foundation number API qualification
' File: cfnumber_probe.bas
' Purpose: Exercise width mismatches in compiler-selected CFNumber calls.
' Responsibilities: Supply exact C prototypes, constants and typed storage.
' This file intentionally does NOT contain:
'   - CoreFoundation implementations, linking, or runtime behavior.
' Targets: Darwin semantic frontend qualification; no executable is linked.
' Module API: ExerciseCFNumber is a fixture-only semantic entry point.

Type CFIndex As LongInt
Type CFNumberType As CFIndex
Type CFAllocatorRef As Any Ptr
Type CFNumberRef As Any Ptr
Type CFBoolean As UByte

Const kCFNumberSInt8Type As CFNumberType = 1
Const kCFNumberSInt16Type As CFNumberType = 2
Const kCFNumberSInt32Type As CFNumberType = 3
Const kCFNumberSInt64Type As CFNumberType = 4
Const kCFNumberFloat32Type As CFNumberType = 5
Const kCFNumberFloat64Type As CFNumberType = 6
Const kCFNumberCharType As CFNumberType = 7
Const kCFNumberShortType As CFNumberType = 8
Const kCFNumberIntType As CFNumberType = 9
Const kCFNumberLongType As CFNumberType = 10
Const kCFNumberLongLongType As CFNumberType = 11
Const kCFNumberFloatType As CFNumberType = 12
Const kCFNumberDoubleType As CFNumberType = 13
Const kCFNumberCFIndexType As CFNumberType = 14
Const kCFNumberNSIntegerType As CFNumberType = 15
Const kCFNumberCGFloatType As CFNumberType = 16

Declare Function CFNumberCreate Cdecl Alias "CFNumberCreate" ( _
    ByVal Allocator As CFAllocatorRef, _
    ByVal NumberType As CFNumberType, _
    ByVal ValuePointer As Const Any Ptr) As CFNumberRef

Declare Function CFNumberGetValue Cdecl Alias "CFNumberGetValue" ( _
    ByVal Number As CFNumberRef, _
    ByVal NumberType As CFNumberType, _
    ByVal ValuePointer As Any Ptr) As CFBoolean

Sub ExerciseCFNumber(ByVal Number As CFNumberRef)
    Dim As UByte SmallValue
    Dim As UShort MediumValue
    Dim As ULong IntegerValue
    Dim As ULongInt LargeValue
    Dim As Single FloatValue
    Dim As Any Ptr UnknownStorage = @SmallValue
    Dim As CFNumberType RuntimeType = kCFNumberSInt16Type

    CFNumberCreate(0, kCFNumberSInt16Type, @SmallValue) ' EXPECT: create-narrow
    CFNumberCreate(0, kCFNumberSInt8Type, @MediumValue) ' EXPECT: create-wide
    CFNumberGetValue(Number, kCFNumberSInt16Type, @SmallValue) ' EXPECT: get-narrow
    CFNumberGetValue(Number, kCFNumberSInt8Type, @MediumValue) ' EXPECT: get-wide
    CFNumberCreate(0, kCFNumberSInt32Type, @IntegerValue)
    CFNumberGetValue(Number, kCFNumberSInt64Type, @LargeValue)
    CFNumberCreate(0, kCFNumberFloat32Type, @SmallValue) ' EXPECT: float-kind-integral-storage
    CFNumberCreate(0, kCFNumberSInt32Type, @FloatValue)
    CFNumberCreate(0, kCFNumberCFIndexType, @SmallValue)
    CFNumberCreate(0, RuntimeType, @SmallValue)
    CFNumberCreate(0, kCFNumberSInt16Type, UnknownStorage)
    CFNumberCreate(0, kCFNumberSInt16Type, Cast(Any Ptr, @SmallValue)) ' EXPECT: cast-address
End Sub

' end of cfnumber_probe.bas
