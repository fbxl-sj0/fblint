' Project: fb-linter regression tests
' File: test_repeated_operations.bas
' Purpose: Exercise stable repeated values and original Clippy quiet controls.
' Responsibilities: Selected operators, canonical expressions and effect boundaries.
' This file intentionally does NOT execute division or external calls.
#Lang "fb"
Const As Long ConstantA = 10
Const As Long ConstantB = 10
Const As Long ConstantD = ConstantA \ ConstantA ' EXPECT: FBL-NUM-048
Const As Long IndexA = 0
Const As Long IndexB = 0
Dim Shared As Long sharedValue
Type OperationRecord
    numberValue As Long
End Type
Declare Function NextOperationValue() As Long
#Define RepeatedDifference(value) ((value) - (value))
Sub RepeatedOperations(ByVal a As Long, ByVal b As Long, ByVal flag As Boolean, _
    ByVal x As Double, ByVal y As Double, ByVal textA As String, ByVal textB As String, _
    ByRef aliasValue As Long, ByVal pointerValue As Long Ptr)
    Dim As Long integerResult
    Dim As Double floatingResult
    Dim As Boolean truthResult
    Dim As OperationRecord recordValue
    Dim As Long values(0 To 2)
    integerResult = a - a ' EXPECT: FBL-NUM-048
    floatingResult = a / a ' EXPECT: FBL-NUM-048
    integerResult = a \ a ' EXPECT: FBL-NUM-048
    integerResult = a And a ' EXPECT: FBL-NUM-048
    integerResult = a Or a ' EXPECT: FBL-NUM-048
    integerResult = a Xor a ' EXPECT: FBL-NUM-048
    truthResult = flag AndAlso flag ' EXPECT: FBL-NUM-048
    truthResult = flag OrElse flag ' EXPECT: FBL-NUM-048
    truthResult = (a < b) AndAlso (b > a) ' EXPECT: FBL-NUM-048
    truthResult = (a <= b) OrElse (b >= a) ' EXPECT: FBL-NUM-048
    truthResult = (a = b) AndAlso (b = a) ' EXPECT: FBL-NUM-048
    truthResult = (a <> b) OrElse (b <> a) ' EXPECT: FBL-NUM-048
    integerResult = (a + b) - (b + a) ' EXPECT: FBL-NUM-048
    integerResult = (a + 1) - (1 + a) ' EXPECT: FBL-NUM-048
    floatingResult = x - x ' EXPECT: FBL-NUM-048
    floatingResult = x / x ' EXPECT: FBL-NUM-048
    floatingResult = (x + y) - (y + x) ' EXPECT: FBL-NUM-048
    integerResult = recordValue.numberValue - recordValue.numberValue ' EXPECT: FBL-NUM-048
    integerResult = values(a) - values(a) ' EXPECT: FBL-NUM-048
    integerResult = values(a + 1) - values(1 + a) ' EXPECT: FBL-NUM-048
    integerResult = values(IndexA) - values(IndexA) ' EXPECT: FBL-NUM-048
    integerResult = 1 - 1 ' EXPECT: FBL-NUM-048
    floatingResult = 1 / 1 ' EXPECT: FBL-NUM-048
    floatingResult = ConstantA / ConstantA ' EXPECT: FBL-NUM-048
    integerResult = RepeatedDifference(a) ' EXPECT: FBL-NUM-048
    truthResult = (a + b) = (b + a) ' EXPECT: FBL-NUM-021
    truthResult = (x + y) = (y + x) ' EXPECT: FBL-NUM-021
    truthResult = (a < b) = (b > a) ' EXPECT: FBL-NUM-021
    truthResult = (1 + 1) = 2 ' EXPECT: FBL-NUM-021
    integerResult = (-a) Xor (-a) ' EXPECT: FBL-NUM-048
    integerResult = (a * b) - (b * a) ' EXPECT: FBL-NUM-048
    floatingResult = (x * y) - (y * x) ' EXPECT: FBL-NUM-048
    integerResult = Len(textA) - Len(textA) ' EXPECT: FBL-NUM-048
    integerResult = ((1 + 1) And (1 + 1)) = ((1 + 1) And (1 + 1)) ' EXPECT: FBL-NUM-021 EXPECT: FBL-NUM-048 EXPECT: FBL-NUM-048
    integerResult = a _
        - a ' EXPECT: FBL-NUM-048
    integerResult = IIf(flag, a, b) - IIf(flag, a, b) ' EXPECT: FBL-NUM-048
    truthResult = IIf(flag, a, b) = IIf(flag, a, b) ' EXPECT: FBL-NUM-021
    integerResult = IIf(flag, ConstantA, ConstantB) - IIf(flag, ConstantA, ConstantB) ' EXPECT: FBL-NUM-048
    integerResult = IIf(True, ConstantA, ConstantB) - IIf(True, ConstantA, ConstantB) ' EXPECT: FBL-NUM-048
    integerResult = IIf(flag, a, b) - IIf(flag, b, a)
    integerResult = IIf(flag, NextOperationValue(), a) - IIf(flag, NextOperationValue(), a)
    integerResult = IIf(True, ConstantA, ConstantB) - IIf(True, ConstantB, ConstantA)
    integerResult = a - b
    floatingResult = x / y
    integerResult = a + a
    integerResult = a * a
    integerResult = a Mod a
    integerResult = a Shl a
    integerResult = (a - b) - (b - a)
    integerResult = (a + ConstantA) - (a + ConstantB)
    floatingResult = ConstantA / ConstantB
    integerResult = values(IndexA) - values(IndexB)
    integerResult = values(IndexA) - values(0)
    integerResult = sharedValue - sharedValue
    integerResult = aliasValue - aliasValue
    integerResult = pointerValue[0] - pointerValue[0]
    integerResult = NextOperationValue() - NextOperationValue()
    floatingResult = CDbl(a) - CDbl(CSng(a))
    truthResult = (textA + textB) = (textB + textA)
    integerResult = SizeOf(a - a)
    #If 0
        integerResult = a - a
    #EndIf
End Sub
' end of test_repeated_operations.bas
