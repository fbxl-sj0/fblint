' Project: fb-linter conditional policy tests
' File: test_branch_inversion.bas
' Purpose: Exercise typed negation and actual If/Else arm ownership.
' Responsibilities: Positive sites, bitwise/overload/zero/macro counterexamples.
' This file intentionally does NOT claim that integer Not is Boolean inversion.
#Lang "fb"
#Include Once "branch_inversion.bi"

Type InversionOverload
    Value As Integer
    Declare Operator Cast() As Integer
End Type
Operator InversionOverload.Cast() As Integer
    Return This.Value
End Operator
Operator Not(ByRef Item As InversionOverload) As Integer
    Return Item.Value
End Operator
Operator <>(ByRef LeftItem As InversionOverload, ByRef RightItem As InversionOverload) As Integer
    Return LeftItem.Value + RightItem.Value
End Operator
Operator =(ByRef LeftItem As InversionOverload, ByRef RightItem As InversionOverload) As Integer
    Return LeftItem.Value - RightItem.Value
End Operator

#Macro ExpandedInversion(flag)
    If Not flag Then
        Print "generated first"
    Else
        Print "generated second"
    End If
#EndMacro
#Define ExpandedCondition Not FlagValue
#Define ExpandedIf If
#Define BodyText "expanded body"

Sub InversionCases(ByVal FlagValue As Boolean, ByVal NumberValue As Integer, _
    ByVal OtherValue As Integer, ByRef TextValue As String, ByVal PointerValue As Any Ptr)
    If Not FlagValue Then ' EXPECT-INVERT
        Print "false"
    Else
        Print "true"
    End If
    If (((Not (NumberValue = OtherValue)))) Then ' EXPECT-INVERT
        Print "different"
    Else
        Print "equal"
    End If
    If NumberValue <> OtherValue Then ' EXPECT-INVERT
        Print "different"
    Else
        Print "equal"
    End If
    If TextValue <> "expected" Then ' EXPECT-INVERT
        Print "different text"
    Else
        Print "same text"
    End If
    If PointerValue <> CPtr(Any Ptr, 1) Then ' EXPECT-INVERT
        Print "different pointer"
    Else
        Print "same pointer"
    End If
    If 0 <> NumberValue Then ' EXPECT-INVERT
        Print "zero is left, not the excluded right operand"
    Else
        Print "other"
    End If
    If Not FlagValue Then Print "inline false" Else Print "inline true" ' EXPECT-INVERT
    Dim EmojiText As String = "🚀": If Not FlagValue Then Print "emoji false" Else Print "emoji true" ' EXPECT-INVERT
    If Not FlagValue Then ' EXPECT-INVERT
        Print BodyText
    Else
        Print "body macro does not generate the condition"
    End If
    If Not FlagValue Then ' EXPECT-INVERT
        Print "empty alternative"
    Else
    End If
    #Line 900 "mapped-inversion.bas"
    If Not FlagValue Then ' EXPECT-INVERT
        Print "physical mapping"
    Else
        Print "other"
    End If

    If Not NumberValue Then
        Print "bitwise integer Not"
    Else
        Print "not a Boolean complement"
    End If
    If NumberValue <> 0 Then
        Print "conventional nonzero test"
    Else
        Print "zero"
    End If
    If NumberValue <> (1 - 1) Then
        Print "folded integer-zero control"
    Else
        Print "zero"
    End If
    Const ZeroValue As Integer = 0
    If NumberValue <> ZeroValue Then
        Print "named integer-zero control"
    Else
        Print "zero"
    End If
    If FlagValue Then
        Print "positive first"
    ElseIf Not FlagValue Then
        Print "ElseIf is not an independent two-arm If"
    Else
        Print "third arm"
    End If
    If Not FlagValue Then
        Print "no alternative"
    End If
    If NumberValue = OtherValue Then
        Print "no negation"
    Else
        Print "other"
    End If
    Dim CustomValue As InversionOverload
    If Not CustomValue Then
        Print "selected user Not"
    Else
        Print "other"
    End If
    If CustomValue <> CustomValue Then
        Print "user comparison"
    Else
        Print "other"
    End If
    If CustomValue <> NumberValue Then
        Print "UDT cast must not become a primitive-source proof"
    Else
        Print "other"
    End If
    ExpandedInversion(FlagValue)
    If ExpandedCondition Then
        Print "generated test"
    Else
        Print "other"
    End If
    ExpandedIf Not FlagValue Then
        Print "generated header"
    Else
        Print "other"
    End If
    #If 0
        If Not FlagValue Then
            Print "inactive"
        Else
            Print "other"
        End If
    #EndIf
End Sub

Sub AdditionalInversionTypes(ByVal NumberValue As Integer, ByVal OtherValue As Integer)
    Dim As Single FloatValue = 1.5
    Dim As Double DoubleValue = 2.5
    Dim As WString * 20 WideText = WStr("actual")
    Dim As String * 20 FixedText = "actual"
    If FloatValue <> 1.25 Then ' EXPECT-INVERT
        Print "different float"
    Else
        Print "same float"
    End If
    If DoubleValue <> 0.0 Then ' EXPECT-INVERT
        Print "floating zero is not the integer-zero convention"
    Else
        Print "zero"
    End If
    If Not (DoubleValue < 3.0) Then ' EXPECT-INVERT
        Print "unordered or greater, not an ordered-comparison inverse"
    Else
        Print "less"
    End If
    If WideText <> WStr("expected") Then ' EXPECT-INVERT
        Print "different wide text"
    Else
        Print "same wide text"
    End If
    If FixedText <> "expected" Then ' EXPECT-INVERT
        Print "different fixed text"
    Else
        Print "same fixed text"
    End If
    If Not (NumberValue AndAlso OtherValue) Then ' EXPECT-INVERT
        Print "short-circuit values have canonical truth"
    Else
        Print "both"
    End If
    If Not (NumberValue And 2) Then
        Print "bitwise mask remains a counterexample"
    Else
        Print "other"
    End If
End Sub
' end of test_branch_inversion.bas
