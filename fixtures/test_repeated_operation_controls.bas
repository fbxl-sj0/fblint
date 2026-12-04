' Project: fb-linter regression tests
' File: test_repeated_operation_controls.bas
' Purpose: Exercise storage layouts, selected widths and opaque operations.
' Responsibilities: Owned aggregate paths, aliases and exact quiet controls.
' This file intentionally does NOT run effectful procedures or invalid divisors.
#Lang "fb"
Const As Long IndexA = 0
Const As Long IndexB = 0
Type InnerOperationRecord
    value As Long
End Type
Type OuterOperationRecord
    first As InnerOperationRecord
    second As InnerOperationRecord
    values(0 To 2) As Long
End Type
Type EffectOperationRecord
    value As Long
    Declare Property nextValue() As Long
End Type
Dim Shared As Long effectCounter
Property EffectOperationRecord.nextValue() As Long
    effectCounter += 1
    Return value + effectCounter
End Property
Operator - (ByRef leftValue As EffectOperationRecord, ByRef rightValue As EffectOperationRecord) As Long
    effectCounter += 1
    Return leftValue.value - rightValue.value
End Operator
Sub OperationControls(ByVal ownedValue As OuterOperationRecord, ByRef borrowedValue As OuterOperationRecord, _
    ByVal indexValue As Long, ByVal smallValue As Byte, ByVal unsignedValue As ULongInt)
    Dim As Long resultValue
    Dim As OuterOperationRecord localValue, otherValue
    Dim As InnerOperationRecord records(0 To 2)
    Dim As OuterOperationRecord outerRecords(0 To 2)
    Dim As Long dynamicValues()
    ReDim dynamicValues(0 To 2)
    Dim As EffectOperationRecord a, b
    resultValue = localValue.first.value - localValue.first.value ' EXPECT: FBL-NUM-048
    resultValue = localValue.values(indexValue) - localValue.values(indexValue) ' EXPECT: FBL-NUM-048
    resultValue = ownedValue.first.value - ownedValue.first.value ' EXPECT: FBL-NUM-048
    resultValue = records(indexValue).value - records(indexValue).value ' EXPECT: FBL-NUM-048
    resultValue = records(IndexA).value - records(IndexA).value ' EXPECT: FBL-NUM-048
    resultValue = dynamicValues(indexValue) - dynamicValues(indexValue) ' EXPECT: FBL-NUM-048
    resultValue = smallValue - smallValue ' EXPECT: FBL-NUM-048
    resultValue = unsignedValue Xor unsignedValue ' EXPECT: FBL-NUM-048
    resultValue = records(IndexA).value - records(IndexB).value
    resultValue = localValue.values(IndexA) - localValue.values(IndexB)
    resultValue = localValue.first.value - localValue.second.value
    resultValue = borrowedValue.first.value - borrowedValue.first.value
    resultValue = a - a
    resultValue = a.nextValue - a.nextValue
    resultValue = localValue.values(a.nextValue) - localValue.values(a.nextValue)
    resultValue = CByte(unsignedValue) - CUByte(unsignedValue)
    resultValue = (localValue.first.value + 1) - (1 + localValue.first.value) ' EXPECT: FBL-NUM-048
    resultValue = (records(IndexA).value + 1) - (1 + records(IndexA).value) ' EXPECT: FBL-NUM-048
    resultValue = localValue.first.value = localValue.first.value ' EXPECT: FBL-NUM-021
    resultValue = localValue.values(indexValue) = localValue.values(indexValue) ' EXPECT: FBL-NUM-021
    resultValue = ownedValue.first.value = ownedValue.first.value ' EXPECT: FBL-NUM-021
    resultValue = records(indexValue).value = records(indexValue).value ' EXPECT: FBL-NUM-021
    resultValue = records(IndexA).value = records(IndexA).value ' EXPECT: FBL-NUM-021
    resultValue = dynamicValues(indexValue) = dynamicValues(indexValue) ' EXPECT: FBL-NUM-021
    resultValue = records(IndexA).value = records(IndexB).value
    resultValue = localValue.values(IndexA) = localValue.values(IndexB)
    resultValue = (records(IndexA).value + 1) - (records(IndexB).value + 1)
    resultValue = localValue.first.value - otherValue.first.value
    resultValue = localValue.values(indexValue) - otherValue.values(indexValue)
    resultValue = outerRecords(indexValue).values(indexValue) - outerRecords(indexValue).values(indexValue) ' EXPECT: FBL-NUM-048
    resultValue = outerRecords(IndexA).values(1) - outerRecords(IndexA).values(1) ' EXPECT: FBL-NUM-048
    resultValue = outerRecords(IndexA).values(1) - outerRecords(IndexB).values(1)
    resultValue = IIf(indexValue, localValue.first.value, records(IndexA).value) - IIf(indexValue, localValue.first.value, records(IndexA).value) ' EXPECT: FBL-NUM-048
    resultValue = IIf(indexValue, localValue.first.value, records(IndexA).value) = IIf(indexValue, localValue.first.value, records(IndexA).value) ' EXPECT: FBL-NUM-021
    resultValue = IIf(indexValue, localValue.first.value, records(IndexA).value) - IIf(indexValue, localValue.first.value, records(IndexB).value)
End Sub
' end of test_repeated_operation_controls.bas
