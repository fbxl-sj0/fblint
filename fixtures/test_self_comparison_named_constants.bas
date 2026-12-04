' Project: fb-linter regression tests
' File: test_self_comparison_named_constants.bas
' Purpose: Keep named constant identities after compiler folding.
' Responsibilities: Direct, arithmetic, conversion, index and pure-call controls.
' This file intentionally does NOT execute or rewrite reviewed expressions.
#Lang "fb"
Const As Long ConstantA = 10
Const As Long ConstantB = 10
Const As Long IndexA = 0
Const As Long IndexB = 0
Const As Double FloatingA = 1.5
Const As Double FloatingB = 1.5
Const As String TextA = "alpha"
Const As String TextB = "alpha"
#Define ConstantSelf(value) ((value) = (value))
Sub NamedConstantComparisons(ByVal inputValue As Long)
    Dim As Long resultValue
    Dim As Long values(0 To 1)
    resultValue = ConstantA = ConstantA ' EXPECT: FBL-NUM-021
    resultValue = (ConstantA) = (ConstantA) ' EXPECT: FBL-NUM-021
    resultValue = (ConstantA + 1) = (ConstantA + 1) ' EXPECT: FBL-NUM-021
    resultValue = CLngInt(ConstantA) = CLngInt(ConstantA) ' EXPECT: FBL-NUM-021
    resultValue = FloatingA = FloatingA ' EXPECT: FBL-NUM-021
    resultValue = TextA = TextA ' EXPECT: FBL-NUM-021
    resultValue = Str(ConstantA) = Str(ConstantA) ' EXPECT: FBL-NUM-021
    resultValue = Len(TextA) = Len(TextA) ' EXPECT: FBL-NUM-021
    resultValue = values(IndexA) = values(IndexA) ' EXPECT: FBL-NUM-021
    resultValue = (inputValue + ConstantA) = (inputValue + ConstantA) ' EXPECT: FBL-NUM-021
    resultValue = ConstantSelf(ConstantA) ' EXPECT: FBL-NUM-021
    resultValue = 10 = 10 ' EXPECT: FBL-NUM-021
    resultValue = 10L = 10LL ' EXPECT: FBL-NUM-021
    resultValue = ConstantA = ConstantB
    resultValue = ConstantA = 10
    resultValue = 10 = ConstantA
    resultValue = (ConstantA + 1) = (ConstantB + 1)
    resultValue = (ConstantA + 1) = 11
    resultValue = CLngInt(ConstantA) = CLngInt(ConstantB)
    resultValue = CLngInt(ConstantA) = 10LL
    resultValue = FloatingA = FloatingB
    resultValue = FloatingA = 1.5
    resultValue = TextA = TextB
    resultValue = TextA = "alpha"
    resultValue = Str(ConstantA) = Str(ConstantB)
    resultValue = Str(ConstantA) = Str(10)
    resultValue = Len(TextA) = Len(TextB)
    resultValue = Len(TextA) = 5
    resultValue = values(IndexA) = values(IndexB)
    resultValue = values(IndexA) = values(0)
    resultValue = (inputValue + ConstantA) = (inputValue + ConstantB)
    resultValue = (inputValue + ConstantA) = (inputValue + 10)
    resultValue = SizeOf(ConstantA = ConstantA)
End Sub
' end of test_self_comparison_named_constants.bas
