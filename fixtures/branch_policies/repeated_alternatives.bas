' Project: fb-linter repeated comparison alternatives
' File: repeated_alternatives.bas
' Purpose: Exercise complete native alternative conditions and their controls.
' Responsibilities: Both polarities, operand order, types, aliases and source sites.
' This file intentionally does NOT execute its subject branches.
#lang "fb"

Enum ChoiceDomain
    FirstChoice = 1
    SecondChoice = 2
End Enum

Sub BasicAlternatives(ByVal Subject As Long)
    If Subject = 1 OrElse Subject = 2 Then Print Subject ' ALT: If
    If Subject <> 1 AndAlso Subject <> 2 Then Print Subject ' ALT: If
    If 1 = Subject OrElse Subject = 2 Then Print Subject ' ALT: If
    If Subject = 1 Or Subject = 2 Then Print Subject ' ALT: If
    If Subject <> 1 And Subject <> 2 Then Print Subject ' ALT: If
    If Subject = 1 OrElse Subject = 1 Then Print Subject ' ALT: If
End Sub

Sub DynamicAlternatives(ByVal Subject As Long, ByVal FirstValue As Long, ByVal LastValue As Long)
    If Subject = FirstValue OrElse LastValue = Subject Then Print Subject ' ALT: If
    If Subject = FirstValue Or FirstValue = Subject Then Print Subject ' ALT: If
    If Subject = FirstValue OrElse Subject = LastValue OrElse Subject = 7 Then Print Subject ' ALT: If
End Sub

Sub TypedAlternatives(ByVal SmallValue As Byte, ByVal SignedValue As Long, ByVal EnumValue As ChoiceDomain, _
    ByVal RealValue As Single, ByVal AddressValue As Any Ptr)
    If SmallValue = 1 OrElse SmallValue = 2 Then Print SmallValue ' ALT: If
    If SignedValue = 1UL OrElse SignedValue = 2UL Then Print SignedValue ' ALT: If
    If EnumValue = FirstChoice OrElse EnumValue = SecondChoice Then Print EnumValue ' ALT: If
    If RealValue = 1.1 OrElse RealValue = 2.2 Then Print RealValue ' ALT: If
    If AddressValue = 0 OrElse AddressValue = CPtr(Any Ptr, 1) Then Print AddressValue ' ALT: If
End Sub

Sub StringAlternatives()
    Dim As String Subject = "first"
    If Subject = "first" OrElse Subject = "second" Then Print Subject ' ALT: If
    If Subject <> "first" AndAlso Subject <> "second" Then Print Subject ' ALT: If
End Sub

Sub ClauseAlternatives(ByVal Subject As Long)
    If Subject = 0 Then
        Print Subject
    ElseIf Subject = 1 OrElse Subject = 2 Then ' ALT: ElseIf
        Print Subject
    Else
        Print Subject
    End If
    If (Subject = 1) OrElse ((Subject = 2) OrElse (Subject = 3)) Then ' ALT: If
        Print Subject
    End If
End Sub

#Define Choices(Value) (((Value) = 1) OrElse ((Value) = 2))
Sub MacroAlternatives(ByVal Subject As Long)
    If Choices(Subject) Then Print Subject ' ALT: If
End Sub

Private Function SelectedValue() As Long
    Return 1
End Function

Sub Counterexamples(ByVal Subject As Long, ByVal OtherValue As Long, ByVal RealValue As Double)
    If Subject = 1 Then Print Subject
    If Subject = 1 OrElse OtherValue = 2 Then Print Subject
    If Subject <> 1 OrElse Subject <> 2 Then Print Subject
    If Subject = 1 AndAlso Subject = 2 Then Print Subject
    If Subject = 1 OrElse (Subject = 2 AndAlso Subject = 3) Then Print Subject
    If Subject = SelectedValue() OrElse Subject = 2 Then Print Subject
    If SelectedValue() = 1 OrElse SelectedValue() = 2 Then Print Subject
    If RealValue = 1.0 Or RealValue = 2.0 Then Print RealValue
    If Subject = 1 Or Subject = (10 \ OtherValue) Then Print Subject
End Sub

' end of repeated_alternatives.bas
