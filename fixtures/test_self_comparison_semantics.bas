' Project: fb-linter regression tests
' File: test_self_comparison_semantics.bas
' Purpose: Exercise compiler-bound self comparisons across built-in domains.
' Responsibilities: Stable storage, pure built-ins, exact constants and quiet effects.
' This file intentionally does NOT execute arbitrary comparison operands.
#Lang "fb"
Enum SelfChoice
    SelfFirst = 0
    SelfLast = 2
End Enum
Type SelfRecord
    numberValue As Long
    textValue As String
End Type
Declare Function NextSelfValue() As Long
#Define SameSelfValue(value) ((value) = (value))
Sub SelfComparisons(ByVal numberValue As Long, ByVal floatingValue As Double, _
    ByVal truthValue As Boolean, ByVal textValue As String, ByVal indexValue As Long, _
    ByRef aliasValue As Long, ByVal externalText As ZString Ptr)
    Dim As Long resultValue
    Dim As SelfChoice choiceValue = SelfFirst
    Dim As SelfRecord item
    Dim As Long values(0 To 2)
    Dim As Long Ptr pointerValue = @numberValue
    Dim As String * 8 fixedText = "alpha"
    Dim As ZString * 8 zeroText = "alpha"
    Dim As WString * 8 wideText = "alpha"
    resultValue = numberValue = numberValue ' EXPECT: FBL-NUM-021
    resultValue = numberValue <> numberValue ' EXPECT: FBL-NUM-021
    resultValue = numberValue < numberValue ' EXPECT: FBL-NUM-021
    resultValue = numberValue <= numberValue ' EXPECT: FBL-NUM-021
    resultValue = numberValue > numberValue ' EXPECT: FBL-NUM-021
    resultValue = numberValue >= numberValue ' EXPECT: FBL-NUM-021
    resultValue = truthValue = truthValue ' EXPECT: FBL-NUM-021
    resultValue = truthValue <> truthValue ' EXPECT: FBL-NUM-021
    resultValue = choiceValue = choiceValue ' EXPECT: FBL-NUM-021
    resultValue = choiceValue < choiceValue ' EXPECT: FBL-NUM-021
    resultValue = floatingValue = floatingValue ' EXPECT: FBL-NUM-021
    resultValue = floatingValue <> floatingValue ' EXPECT: FBL-NUM-021
    resultValue = floatingValue < floatingValue ' EXPECT: FBL-NUM-021
    resultValue = floatingValue <= floatingValue ' EXPECT: FBL-NUM-021
    resultValue = floatingValue > floatingValue ' EXPECT: FBL-NUM-021
    resultValue = floatingValue >= floatingValue ' EXPECT: FBL-NUM-021
    resultValue = textValue = textValue ' EXPECT: FBL-NUM-021
    resultValue = textValue <> textValue ' EXPECT: FBL-NUM-021
    resultValue = textValue < textValue ' EXPECT: FBL-NUM-021
    resultValue = textValue <= textValue ' EXPECT: FBL-NUM-021
    resultValue = textValue > textValue ' EXPECT: FBL-NUM-021
    resultValue = textValue >= textValue ' EXPECT: FBL-NUM-021
    resultValue = fixedText = fixedText ' EXPECT: FBL-NUM-021
    resultValue = zeroText = zeroText ' EXPECT: FBL-NUM-021
    resultValue = wideText = wideText ' EXPECT: FBL-NUM-021
    resultValue = pointerValue = pointerValue ' EXPECT: FBL-NUM-021
    resultValue = pointerValue <> pointerValue ' EXPECT: FBL-NUM-021
    resultValue = @numberValue = @numberValue ' EXPECT: FBL-NUM-021
    resultValue = item.numberValue = item.numberValue ' EXPECT: FBL-NUM-021
    resultValue = item.textValue = item.textValue ' EXPECT: FBL-NUM-021
    resultValue = values(1) = values(1) ' EXPECT: FBL-NUM-021
    resultValue = values(indexValue) = values(indexValue) ' EXPECT: FBL-NUM-021
    resultValue = (numberValue + 1) = (numberValue + 1) ' EXPECT: FBL-NUM-021
    resultValue = CLngInt(numberValue) = CLngInt(numberValue) ' EXPECT: FBL-NUM-021
    resultValue = CSng(floatingValue) = CSng(floatingValue) ' EXPECT: FBL-NUM-021
    resultValue = SameSelfValue(numberValue) ' EXPECT: FBL-NUM-021
    resultValue = _
        (textValue = textValue) ' EXPECT: FBL-NUM-021
    resultValue = 42 = 42 ' EXPECT: FBL-NUM-021
    resultValue = 42L = 42LL ' EXPECT: FBL-NUM-021
    resultValue = 1.5 = 1.5 ' EXPECT: FBL-NUM-021
    resultValue = "alpha" = "alpha" ' EXPECT: FBL-NUM-021
    resultValue = Len(textValue) = Len(textValue) ' EXPECT: FBL-NUM-021
    resultValue = Str(numberValue) = Str(numberValue) ' EXPECT: FBL-NUM-021
    resultValue = values(0) = values(1)
    resultValue = numberValue = indexValue
    resultValue = numberValue = CLngInt(indexValue)
    resultValue = textValue = fixedText
    resultValue = NextSelfValue() = NextSelfValue()
    resultValue = aliasValue = aliasValue
    resultValue = *pointerValue = *pointerValue
    resultValue = Len(textValue) = Len(fixedText)
    resultValue = Len(*externalText) = Len(*externalText)
    resultValue = Str(numberValue) = Str(indexValue)
    resultValue = SizeOf(numberValue = numberValue)
    #If 0
        resultValue = numberValue = numberValue
    #EndIf
End Sub
' end of test_self_comparison_semantics.bas
