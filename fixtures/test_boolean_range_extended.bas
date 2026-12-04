' Project: fb-linter regression fixtures
' File: test_boolean_range_extended.bas
' Purpose: Exercise stable original subjects in typed bound comparisons.
' Responsibilities: IEEE order, exact integer limits, strings and quiet controls.
' This file intentionally does NOT execute invalid arithmetic or mutate aliases.
#Lang "fb"
#Define ConflictingBounds(value) ((value < 4) AndAlso (value > 8))
Const As Double lowerBound = 2.5
Const As Double upperBound = 3.5
Type RangeRecord
    integerValue As Long
    floatingValue As Double
End Type
Declare Function NextRangeValue() As Double
Sub ReviewRangeValues(ByVal signedValue As LongInt, ByVal unsignedValue As ULongInt, _
    ByVal floatingValue As Double, ByVal narrowValue As Single, ByVal item As RangeRecord, _
    ByVal textValue As String, ByRef aliasValue As Long)
    Dim As Integer resultValue
    Dim numbers(0 To 2) As Long
    Dim fractions(0 To 2) As Double
    Dim dynamicNumbers() As Long
    ReDim dynamicNumbers(0 To 2)
    resultValue = (signedValue < -4) AndAlso (signedValue > 8) ' EXPECT: FBL-BOOL-018
    resultValue = (unsignedValue > &HFFFFFFFFFFFFFFFEull) AndAlso (unsignedValue < &HFFFFFFFFFFFFFFFFull) ' EXPECT: FBL-BOOL-018
    resultValue = (signedValue < 4) AndAlso (signedValue < 8) ' EXPECT: FBL-BOOL-019
    resultValue = (signedValue > 4) OrElse (signedValue > 8) ' EXPECT: FBL-BOOL-019
    resultValue = (item.integerValue <= 400) AndAlso (item.integerValue > 500) ' EXPECT: FBL-BOOL-018
    resultValue = (numbers(1) < 4) AndAlso (numbers(1) > 8) ' EXPECT: FBL-BOOL-018
    resultValue = (dynamicNumbers(1) < 4) AndAlso (dynamicNumbers(1) > 8) ' EXPECT: FBL-BOOL-018
    resultValue = (CLng(signedValue) < 4) AndAlso (CLng(signedValue) > 8) ' EXPECT: FBL-BOOL-018
    resultValue = (signedValue + 1 < 4) AndAlso (signedValue + 1 > 8) ' EXPECT: FBL-BOOL-018
    resultValue = (floatingValue < lowerBound) AndAlso (floatingValue > upperBound) ' EXPECT: FBL-BOOL-018
    resultValue = (floatingValue >= lowerBound) AndAlso (floatingValue > lowerBound) ' EXPECT: FBL-BOOL-019
    resultValue = (floatingValue < lowerBound) OrElse (floatingValue < upperBound) ' EXPECT: FBL-BOOL-019
    resultValue = (floatingValue = lowerBound) AndAlso (floatingValue <> lowerBound) ' EXPECT: FBL-BOOL-018
    resultValue = (floatingValue <> lowerBound) AndAlso (floatingValue > lowerBound) ' EXPECT: FBL-BOOL-019
    resultValue = (narrowValue > 1.0!) AndAlso (narrowValue < 1.00000011920928955078125!) ' EXPECT: FBL-BOOL-018
    resultValue = (floatingValue > 1.0) AndAlso (floatingValue < 1.0000000000000002220446049250313) ' EXPECT: FBL-BOOL-018
    resultValue = (floatingValue > -0.0) AndAlso (floatingValue < 0.0) ' EXPECT: FBL-BOOL-018
    resultValue = (floatingValue >= -0.0) AndAlso (floatingValue >= 0.0) ' EXPECT: FBL-BOOL-019
    resultValue = (item.floatingValue < lowerBound) AndAlso (item.floatingValue > upperBound) ' EXPECT: FBL-BOOL-018
    resultValue = (fractions(1) < lowerBound) AndAlso (fractions(1) > upperBound) ' EXPECT: FBL-BOOL-018
    resultValue = (textValue < "Jennifer") AndAlso (textValue > "Shannon") ' EXPECT: FBL-BOOL-018
    resultValue = (textValue < "Jennifer") AndAlso (textValue <= "Shannon") ' EXPECT: FBL-BOOL-019
    resultValue = (textValue = "Jennifer") AndAlso (textValue <> "Jennifer") ' EXPECT: FBL-BOOL-018
    resultValue = (textValue < !"a\000z") AndAlso (textValue > "b") ' EXPECT: FBL-BOOL-018
    resultValue = (textValue < !"a\000z") AndAlso (textValue < "b") ' EXPECT: FBL-BOOL-019
    resultValue = (textValue = !"a\000z") AndAlso (textValue <> !"a\000y") ' EXPECT: FBL-BOOL-018
    resultValue = (textValue > !"a\000z") AndAlso (textValue < "b")
    resultValue = ConflictingBounds(signedValue) ' EXPECT: FBL-BOOL-018
    resultValue = _
        (floatingValue < lowerBound) AndAlso (floatingValue > upperBound) ' EXPECT: FBL-BOOL-018
    resultValue = (floatingValue >= lowerBound) AndAlso (floatingValue <= lowerBound) ' EXPECT: FBL-BOOL-016
    resultValue = (floatingValue > lowerBound) AndAlso (floatingValue < upperBound)
    resultValue = (floatingValue <> lowerBound) OrElse (floatingValue < lowerBound) ' EXPECT: FBL-BOOL-019
    resultValue = (floatingValue >= lowerBound) OrElse (floatingValue <= lowerBound)
    resultValue = (floatingValue < lowerBound) OrElse (floatingValue > upperBound)
    resultValue = (numbers(0) < 4) AndAlso (numbers(1) > 8)
    resultValue = (NextRangeValue() < lowerBound) AndAlso (NextRangeValue() > upperBound)
    resultValue = (aliasValue < 4) AndAlso (aliasValue > 8)
    resultValue = (CLng(signedValue) < 4) AndAlso (signedValue > 8)
    resultValue = (floatingValue < lowerBound) AndAlso (CSng(floatingValue) > upperBound)
    resultValue = SizeOf((floatingValue < lowerBound) AndAlso (floatingValue > upperBound))
    #If 0
        resultValue = (signedValue < 4) AndAlso (signedValue > 8)
    #EndIf
End Sub
' end of test_boolean_range_extended.bas
