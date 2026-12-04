' Project: fb-linter regression tests
' File: test_comparison_pair_semantics.bas
' Purpose: Verify exact relation combinations over selected integer operands.
' Responsibilities: Six relation forms, reversed bindings and stability exclusions.
' This file intentionally does NOT execute its review procedures.
#lang "fb"
#Define AtMost(LeftArg, RightArg) (LeftArg = RightArg) Or (LeftArg < RightArg)
Function ChangingValue() As Long
    Return 1
End Function
Sub ReviewRelations(ByVal firstValue As Long, ByVal secondValue As Long, ByVal thirdValue As Long)
    If (firstValue = secondValue) OrElse (firstValue < secondValue) Then Print "less or equal" ' EXPECT: FBL-BOOL-016
    If firstValue > secondValue Or secondValue = firstValue Then Print "greater or equal" ' EXPECT: FBL-BOOL-016
    If firstValue < secondValue OrElse secondValue < firstValue Then Print "not equal" ' EXPECT: FBL-BOOL-016
    If firstValue <= secondValue AndAlso firstValue >= secondValue Then Print "equal" ' EXPECT: FBL-BOOL-016
    If firstValue <> secondValue And firstValue >= secondValue Then Print "greater" ' EXPECT: FBL-BOOL-016
    If firstValue <> secondValue AndAlso firstValue <= secondValue Then Print "less" ' EXPECT: FBL-BOOL-016
    If AtMost(firstValue, secondValue) Then Print "macro relation" ' EXPECT: FBL-BOOL-016
    If firstValue = secondValue OrElse firstValue < thirdValue Then Print "different pair"
    If firstValue = secondValue OrElse firstValue + 1 < secondValue Then Print "compound"
    If ChangingValue() = secondValue OrElse firstValue < secondValue Then Print "call"
    If firstValue < secondValue OrElse secondValue > firstValue Then Print "same relation"
    If firstValue = firstValue OrElse firstValue < firstValue Then Print "same binding"
    Dim elements(0 To 2) As Long
    If elements(0) = elements(1) OrElse elements(0) < elements(1) Then Print "indexed observations" ' EXPECT: FBL-BOOL-016
End Sub
Sub UnsignedRelations(ByVal firstValue As ULongInt, ByVal secondValue As ULongInt)
    If firstValue = secondValue OrElse firstValue < secondValue Then Print "unsigned relation" ' EXPECT: FBL-BOOL-016
End Sub
Sub ExcludedDomains(ByVal firstFloat As Double, ByVal secondFloat As Double, _
    ByVal firstFlag As Boolean, ByVal secondFlag As Boolean, ByRef firstAlias As Long, ByRef secondAlias As Long)
    If firstFloat = secondFloat OrElse firstFloat < secondFloat Then Print "floating" ' EXPECT: FBL-BOOL-016
    If firstFlag = secondFlag OrElse firstFlag <> secondFlag Then Print "Boolean"
    If firstAlias = secondAlias OrElse firstAlias < secondAlias Then Print "aliased"
End Sub
Dim Shared sharedFirst As Long, sharedSecond As Long
Sub ExcludedStorage()
    Static staticFirst As Long, staticSecond As Long
    If sharedFirst = sharedSecond OrElse sharedFirst < sharedSecond Then Print "shared"
    If staticFirst = staticSecond OrElse staticFirst < staticSecond Then Print "static"
End Sub
Type ComparedValue
    payload As Long
End Type
Operator = (ByRef leftValue As ComparedValue, ByRef rightValue As ComparedValue) As Boolean
    Return leftValue.payload = rightValue.payload
End Operator
Operator < (ByRef leftValue As ComparedValue, ByRef rightValue As ComparedValue) As Boolean
    Return leftValue.payload < rightValue.payload
End Operator
Sub OverloadedRelations(ByRef leftValue As ComparedValue, ByRef rightValue As ComparedValue)
    If leftValue = rightValue OrElse leftValue < rightValue Then Print "overloaded"
End Sub
#If 0
    If undefinedFirst = undefinedSecond Or undefinedFirst < undefinedSecond Then Print "inactive"
#EndIf
' end of test_comparison_pair_semantics.bas
