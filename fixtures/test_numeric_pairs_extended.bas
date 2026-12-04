' Project: fb-linter regression tests
' File: test_numeric_pairs_extended.bas
' Purpose: Exercise original unsigned ABS and repeated comparison inputs.
' Responsibilities: Typed storage, promotions, pure values and quiet boundaries.
' This file intentionally does NOT execute unknown values or unsafe arithmetic.
#Lang "fb"
#Define UnsignedMagnitude(item) CULngInt((Abs(item)))
#Define AtMostPair(a,b) ((a = b) OrElse (a < b))
Type PairRecord
    value As Integer
End Type
Enum PairChoice
    choiceZero = 0
End Enum
Declare Function UnknownPairValue() As Integer
Sub OriginalValues(ByVal a As Integer, ByVal b As Integer, ByVal indexA As Long, ByVal indexB As Long)
    Dim As ULongInt unsignedResult
    Dim As Byte narrowValue
    Dim As PairChoice choiceValue
    Dim As PairRecord firstRecord, secondRecord
    Dim fixedValues(0 To 9) As Integer
    ReDim dynamicValues(0 To 9) As Integer
    Dim As Double x, y
    Dim As String firstText, secondText
    Dim As Integer Ptr firstPointer, secondPointer
    unsignedResult = CULngInt(Abs(a)) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt((Abs(a + b))) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(UnknownPairValue())) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(firstRecord.value)) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(fixedValues(indexA))) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(dynamicValues(indexA))) ' EXPECT: FBL-NUM-025
    unsignedResult = UnsignedMagnitude(a) ' EXPECT: FBL-NUM-025
    unsignedResult = Abs(a) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(CDbl(Abs(a))) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(narrowValue))
    unsignedResult = CULngInt(Abs(CInt(narrowValue)))
    unsignedResult = CULngInt(Abs(CLngInt(CULng(1))))
    unsignedResult = CULngInt(Abs(1))
    unsignedResult = CULngInt(Abs(-1))
    unsignedResult = CULngInt(Abs(x))
    unsignedResult = CULngInt(Abs(unsignedResult))
    a = Abs(a)
    unsignedResult = CULngInt(Abs(a) + 1)
    If firstRecord.value = secondRecord.value OrElse firstRecord.value < secondRecord.value Then Print 1 ' EXPECT: FBL-BOOL-016
    If fixedValues(indexA) = fixedValues(indexB) OrElse fixedValues(indexA) < fixedValues(indexB) Then Print 2 ' EXPECT: FBL-BOOL-016
    If dynamicValues(indexA) = dynamicValues(indexB) OrElse dynamicValues(indexA) < dynamicValues(indexB) Then Print 3 ' EXPECT: FBL-BOOL-016
    If (a + b) = 3 OrElse (a + b) < 3 Then Print 4 ' EXPECT: FBL-BOOL-016
    If CInt(a) = CInt(b) OrElse CInt(a) < CInt(b) Then Print 5 ' EXPECT: FBL-BOOL-016
    If x = y OrElse x < y Then Print 6 ' EXPECT: FBL-BOOL-016
    If x = y Or x > y Then Print 7 ' EXPECT: FBL-BOOL-016
    If x <= y AndAlso x >= y Then Print 8 ' EXPECT: FBL-BOOL-016
    If x <> y And x >= y Then Print 9 ' EXPECT: FBL-BOOL-016
    If x <> y AndAlso x <= y Then Print 10 ' EXPECT: FBL-BOOL-016
    If firstText = secondText OrElse firstText < secondText Then Print 11 ' EXPECT: FBL-BOOL-016
    If firstText = "hello" OrElse firstText < "hello" Then Print 15 ' EXPECT: FBL-BOOL-016
    If "hello" = firstText OrElse firstText > "hello" Then Print 16 ' EXPECT: FBL-BOOL-016
    If firstText + secondText = "hello" OrElse firstText + secondText < "hello" Then Print 17 ' EXPECT: FBL-BOOL-016
    If firstText = !"h\t" OrElse firstText < !"h\t" Then Print 18 ' EXPECT: FBL-BOOL-016
    Dim wideFirst As WString * 16, wideSecond As WString * 16
    Dim fixedFirst As String * 16, fixedSecond As String * 16
    Dim zeroFirst As ZString * 16, zeroSecond As ZString * 16
    If wideFirst = wideSecond OrElse wideFirst < wideSecond Then Print 19 ' EXPECT: FBL-BOOL-016
    If wideFirst = WStr("hello") OrElse wideFirst < WStr("hello") Then Print 20 ' EXPECT: FBL-BOOL-016
    If fixedFirst = fixedSecond OrElse fixedFirst < fixedSecond Then Print 21 ' EXPECT: FBL-BOOL-016
    If zeroFirst = zeroSecond OrElse zeroFirst < zeroSecond Then Print 22 ' EXPECT: FBL-BOOL-016
    If firstText = wideFirst OrElse firstText < wideFirst Then Print 23 ' EXPECT: FBL-BOOL-016
    If choiceValue = choiceZero OrElse choiceValue < choiceZero Then Print 24 ' EXPECT: FBL-BOOL-016
    Dim As Boolean firstFlag, secondFlag
    If CInt(firstFlag) = CInt(secondFlag) OrElse CInt(firstFlag) < CInt(secondFlag) Then Print 25 ' EXPECT: FBL-BOOL-016
    If firstPointer = secondPointer OrElse firstPointer < secondPointer Then Print 12 ' EXPECT: FBL-BOOL-016
    If firstRecord.value = secondRecord.value Or firstRecord.value < secondRecord.value Then Print 13 ' EXPECT: FBL-BOOL-016
    If AtMostPair(a,b) Then Print 14 ' EXPECT: FBL-BOOL-016
    If x < y OrElse x > y Then Print "unordered differs from not equal"
    If firstRecord.value = secondRecord.value OrElse firstRecord.value < firstRecord.value Then Print "different receiver"
    If fixedValues(indexA) = fixedValues(indexB) OrElse fixedValues(indexA + 1) < fixedValues(indexB) Then Print "different index"
    If a = b OrElse a + 1 < b Then Print "different expression"
    If UnknownPairValue() = b OrElse UnknownPairValue() < b Then Print "effectful input"
    If *firstPointer = *secondPointer OrElse *firstPointer < *secondPointer Then Print "external storage"
    Dim As Integer unevaluatedValue = SizeOf(CULngInt(Abs(a)))
    unevaluatedValue = SizeOf(a = b OrElse a < b)
End Sub
Sub MinimumBoundaries(ByVal value As Integer, ByVal choiceValue As PairChoice)
    Dim As ULongInt unsignedResult
#Ifdef __FB_64BIT__
    Const signedMinimum As Integer = &H8000000000000000ll
#Else
    Const signedMinimum As Integer = &H80000000
#EndIf
    unsignedResult = CULngInt(Abs(signedMinimum)) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(signedMinimum * 1)) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(signedMinimum + 1))
    unsignedResult = CUByte(Abs(value)) ' EXPECT: FBL-NUM-025
    unsignedResult = CUInt(Abs(value)) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(choiceValue)) ' EXPECT: FBL-NUM-025
    unsignedResult = CULngInt(Abs(CLng(CULng(value)))) ' EXPECT-WINDOWS: FBL-NUM-025
    unsignedResult = CULngInt(Abs(CLngInt(choiceValue))) ' EXPECT-LINUX: FBL-NUM-025
    unsignedResult = CULngInt(Abs(CShort(value)))
    unsignedResult = CULngInt(Abs(CLngInt(CULng(value))))
    unsignedResult = CULngInt(Abs(CInt(CUByte(value))))
    Dim As Single floatingValue
    unsignedResult = CULngInt(Abs(floatingValue))
End Sub
Dim Shared sharedA As Integer, sharedB As Integer
Sub UnknownStorage(ByRef a As Integer, ByRef b As Integer)
    Static staticA As Integer, staticB As Integer
    If sharedA = sharedB OrElse sharedA < sharedB Then Print "shared"
    If staticA = staticB OrElse staticA < staticB Then Print "static"
    If a = b OrElse a < b Then Print "ByRef"
End Sub
' end of test_numeric_pairs_extended.bas
