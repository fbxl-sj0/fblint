' Project: fb-linter regression fixtures
' File: test_boolean_comparison_cycles.bas
' Purpose: Exercise strict and weak cycles over actual selected comparison values.
' Responsibilities: Longer cycles, constant edges, stable storage and quiet controls.
' This file intentionally does NOT execute side-effecting or impossible conditions.
#Lang "fb"
#Define RangeCycle(a, b, c) ((a > b) AndAlso (b > c) AndAlso (c >= a))
Type CycleRecord
    memberValue As Long
End Type
Declare Function NextCycleValue() As Long
Sub ReviewComparisonCycles(ByVal firstValue As Long, ByVal secondValue As Long, _
    ByVal thirdValue As Long, ByVal fourthValue As Long, ByVal wideValue As LongInt, _
    ByVal firstFloat As Double, ByVal secondFloat As Double, ByVal thirdFloat As Double, _
    ByVal firstText As String, ByVal secondText As String, ByVal thirdText As String, _
    ByVal item As CycleRecord, ByRef aliasValue As Long)
    Dim As Integer resultValue
    Dim values(0 To 2) As Long
    resultValue = (firstValue > secondValue) AndAlso (secondValue > thirdValue) AndAlso (thirdValue >= firstValue) ' EXPECT: FBL-BOOL-018
    resultValue = (firstValue <= secondValue) AndAlso (secondValue <= thirdValue) AndAlso (thirdValue < firstValue) ' EXPECT: FBL-BOOL-018
    resultValue = ((firstValue >= secondValue) AndAlso (secondValue >= thirdValue)) AndAlso (thirdValue > firstValue) ' EXPECT: FBL-BOOL-018
    resultValue = (firstValue > secondValue) And (secondValue > thirdValue) And (thirdValue > firstValue) ' EXPECT: FBL-BOOL-018
    resultValue = (firstValue > secondValue) AndAlso (secondValue > firstValue) ' EXPECT: FBL-BOOL-018
    resultValue = (firstValue = secondValue) AndAlso (secondValue = thirdValue) AndAlso (firstValue <> thirdValue) ' EXPECT: FBL-BOOL-018
    resultValue = (firstValue < secondValue) AndAlso (secondValue = thirdValue) AndAlso (thirdValue <= firstValue) ' EXPECT: FBL-BOOL-018
    resultValue = (firstValue > 4) AndAlso (firstValue <= secondValue) AndAlso (secondValue <= 3) ' EXPECT: FBL-BOOL-018
    resultValue = (4 < firstValue) AndAlso (firstValue <= secondValue) AndAlso (secondValue < 4) ' EXPECT: FBL-BOOL-018
    resultValue = (firstFloat > secondFloat) AndAlso (secondFloat > thirdFloat) AndAlso (thirdFloat >= firstFloat) ' EXPECT: FBL-BOOL-018
    resultValue = (firstText < secondText) AndAlso (secondText < thirdText) AndAlso (thirdText <= firstText) ' EXPECT: FBL-BOOL-018
    resultValue = (item.memberValue < secondValue) AndAlso (secondValue < thirdValue) AndAlso (thirdValue <= item.memberValue) ' EXPECT: FBL-BOOL-018
    resultValue = (values(0) < values(1)) AndAlso (values(1) < values(2)) AndAlso (values(2) <= values(0)) ' EXPECT: FBL-BOOL-018
    resultValue = (CLng(wideValue) < secondValue) AndAlso (secondValue < thirdValue) AndAlso (thirdValue <= CLng(wideValue)) ' EXPECT: FBL-BOOL-018
    resultValue = RangeCycle(firstValue, secondValue, thirdValue) ' EXPECT: FBL-BOOL-018
    resultValue = ((firstValue > secondValue) AndAlso (secondValue > thirdValue) AndAlso (thirdValue >= firstValue)) AndAlso (fourthValue >= firstValue) ' EXPECT: FBL-BOOL-018
    resultValue = (firstValue >= secondValue) AndAlso (secondValue >= thirdValue) AndAlso (thirdValue >= firstValue) ' EXPECT: FBL-BOOL-016
    resultValue = (firstValue <= secondValue) AndAlso (secondValue <= thirdValue) AndAlso (thirdValue <= firstValue) ' EXPECT: FBL-BOOL-016
    resultValue = (firstFloat >= secondFloat) AndAlso (secondFloat >= thirdFloat) AndAlso (thirdFloat >= firstFloat) ' EXPECT: FBL-BOOL-016
    resultValue = (firstText <= secondText) AndAlso (secondText <= thirdText) AndAlso (thirdText <= firstText) ' EXPECT: FBL-BOOL-016
    resultValue = (firstText <= secondText) AndAlso (secondText <= firstText) ' EXPECT: FBL-BOOL-016
    resultValue = (values(0) >= values(1)) AndAlso (values(1) >= values(2)) AndAlso (values(2) >= values(0)) ' EXPECT: FBL-BOOL-016
    resultValue = (firstValue >= secondValue) AndAlso (secondValue >= 4) AndAlso (4 >= firstValue) ' EXPECT: FBL-BOOL-016
    resultValue = (firstValue >= secondValue) AndAlso (secondValue >= thirdValue) AndAlso (thirdValue >= fourthValue) AndAlso (fourthValue >= firstValue) ' EXPECT: FBL-BOOL-016
    resultValue = (firstValue >= secondValue) AndAlso (secondValue >= firstValue) ' EXPECT: FBL-BOOL-016
    resultValue = (firstValue > secondValue) AndAlso (secondValue > thirdValue) AndAlso (firstValue > thirdValue)
    resultValue = (firstValue >= secondValue) AndAlso (secondValue >= thirdValue)
    resultValue = (firstValue = secondValue) AndAlso (secondValue = thirdValue)
    resultValue = (firstValue < firstFloat) AndAlso (firstFloat < secondValue) AndAlso (secondValue < firstValue)
    resultValue = (firstValue > secondValue) AndAlso (NextCycleValue() > thirdValue) AndAlso (secondValue > thirdValue) AndAlso (thirdValue > firstValue)
    resultValue = (aliasValue > secondValue) AndAlso (secondValue > thirdValue) AndAlso (thirdValue > aliasValue)
    resultValue = ((firstValue > secondValue) OrElse (secondValue > thirdValue)) AndAlso (thirdValue > firstValue)
    resultValue = SizeOf((firstValue > secondValue) AndAlso (secondValue > thirdValue) AndAlso (thirdValue >= firstValue))
    #If 0
        resultValue = (firstValue > secondValue) AndAlso (secondValue > thirdValue) AndAlso (thirdValue >= firstValue)
    #EndIf
End Sub
Enum ComparisonEnum
    FirstCase = -4
    MiddleCase = 0
    LastCase = 4
End Enum
Sub ReviewEnumCycles(ByVal a As ComparisonEnum, ByVal b As ComparisonEnum, ByVal c As ComparisonEnum)
    Dim As Integer resultValue
    resultValue = (a > b) AndAlso (b > c) AndAlso (c >= a) ' EXPECT: FBL-BOOL-018
    resultValue = (a >= b) AndAlso (b >= c) AndAlso (c >= a) ' EXPECT: FBL-BOOL-016
    resultValue = (a < MiddleCase) AndAlso (a > LastCase) ' EXPECT: FBL-BOOL-018
End Sub
Sub ReviewBooleanCycles(ByVal a As Boolean, ByVal b As Boolean, ByVal c As Boolean)
    Dim As Integer resultValue
    resultValue = (a = b) AndAlso (b = c) AndAlso (a <> c) ' EXPECT: FBL-BOOL-018
    resultValue = (a = b) AndAlso (b = c)
End Sub
' end of test_boolean_comparison_cycles.bas
