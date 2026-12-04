' Project: fb-linter regression tests
' File: test_self_comparison_controls.bas
' Purpose: Separate stable comparisons from overloads, references and effects.
' Responsibilities: Compiler-selected quiet controls and explicit pure conversions.
' This file intentionally does NOT assume source names establish purity.
#Lang "fb"
Dim Shared As Long sharedSelfValue
Type SelfEffect
    value As Long
    Declare Property numberValue() As Long
End Type
Property SelfEffect.numberValue() As Long
    sharedSelfValue += 1
    Return value + sharedSelfValue
End Property
Operator = (ByRef a As SelfEffect, ByRef b As SelfEffect) As Integer
    sharedSelfValue += 1
    Return a.value = b.value
End Operator
Declare Function ForeignSelfLength CDecl Alias "fb_StrLen" (ByVal value As ZString Ptr, ByVal size As Integer) As Integer
Sub SelfControls(ByVal numberValue As Long, ByVal floatingValue As Double, ByVal textValue As String, _
    ByVal characterPointer As ZString Ptr, ByRef referenceText As String)
    Dim As Long resultValue
    Dim As SelfEffect a, b
    Dim As Long numbers(0 To 1)
    Static As Long staticValue
    resultValue = sharedSelfValue = sharedSelfValue
    resultValue = staticValue = staticValue
    resultValue = a = a
    resultValue = a.numberValue = a.numberValue
    resultValue = a.value = b.value
    resultValue = numbers(a.numberValue) = numbers(a.numberValue)
    resultValue = referenceText = referenceText
    resultValue = Len(referenceText) = Len(referenceText)
    resultValue = Len(*characterPointer) = Len(*characterPointer)
    resultValue = ForeignSelfLength(characterPointer, 0) = ForeignSelfLength(characterPointer, 0)
    resultValue = CDbl(numberValue) = CDbl(CSng(numberValue))
    resultValue = Str(CDbl(numberValue)) = Str(CDbl(CSng(numberValue)))
    resultValue = CBool(numberValue) = CBool(numberValue) ' EXPECT: FBL-NUM-021
    resultValue = CSng(floatingValue) = CSng(floatingValue) ' EXPECT: FBL-NUM-021
    resultValue = Str(floatingValue) = Str(floatingValue) ' EXPECT: FBL-NUM-021
    resultValue = Len(textValue) = Len(textValue) ' EXPECT: FBL-NUM-021
    resultValue = Str(numberValue) = Str(numberValue) ' EXPECT: FBL-NUM-021
End Sub
' end of test_self_comparison_controls.bas
