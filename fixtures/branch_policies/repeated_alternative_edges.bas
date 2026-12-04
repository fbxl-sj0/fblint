' Project: fb-linter repeated comparison alternatives
' File: repeated_alternative_edges.bas
' Purpose: Verify typed storage, control boundaries and observable exclusions.
' Responsibilities: Fields, strings, casts, eager work and SELECT exit targets.
' This file intentionally does NOT execute its subject branches.
#lang "fb"

Type RecordValue
    FirstValue As Long
    SecondValue As Long
End Type

Type PropertyValue
    StoredValue As Long
    Declare Property Value() As Long
End Type

Property PropertyValue.Value() As Long
    Return StoredValue
End Property

Sub FieldAlternatives(ByRef Subject As RecordValue, ByRef OtherRecord As RecordValue)
    If Subject.FirstValue = 1 OrElse Subject.FirstValue = 2 Then Print Subject.FirstValue ' ALT: If
    If Subject.FirstValue <> 1 AndAlso Subject.FirstValue <> 2 Then Print Subject.FirstValue ' ALT: If
    If Subject.FirstValue = 1 OrElse Subject.SecondValue = 2 Then Print Subject.FirstValue
    If Subject.FirstValue = 1 OrElse OtherRecord.FirstValue = 2 Then Print Subject.FirstValue
End Sub

Sub ReferenceAlternatives(ByRef Subject As Long)
    If Subject = 1 OrElse Subject = 2 Then Print Subject ' ALT: If
    If Subject = 1 Or Subject = 2 Then Print Subject
End Sub

Sub TextAlternatives()
    Dim As String * 32 FixedSubject = "first"
    Dim As WString * 32 WideSubject = "first"
    If FixedSubject = "first" OrElse FixedSubject = "second" Then Print FixedSubject ' ALT: If
    If WideSubject = "first" OrElse WideSubject = "second" Then Print WideSubject ' ALT: If
End Sub

Sub ReferenceText(ByRef Subject As String)
    If Subject = "first" OrElse Subject = "second" Then Print Subject
End Sub

Sub CastAlternatives(ByVal Subject As Long)
    If CLng(Subject) = 1 OrElse CLng(Subject) = 2 Then Print Subject ' ALT: If
    If CByte(Subject) = 1 OrElse CByte(Subject) = 2 Then Print Subject
End Sub

Sub ArithmeticAlternatives(ByVal Subject As Long, ByVal DivisorValue As Long)
    If Subject = (10 \ DivisorValue) OrElse Subject = (20 \ DivisorValue) Then Print Subject ' ALT: If
    If Subject = (10 \ DivisorValue) Or Subject = (20 \ DivisorValue) Then Print Subject
    If Subject <> (10 \ DivisorValue) AndAlso Subject <> (20 \ DivisorValue) Then Print Subject ' ALT: If
End Sub

Sub ArrayAlternatives(ByVal Subject As Long)
    Dim As Long Values(0 To 1)
    If Subject = Values(0) OrElse Subject = Values(1) Then Print Subject ' ALT: If
    If Values(0) = 1 OrElse Values(0) = 2 Then Print Subject
End Sub

Sub GetterAlternatives(ByRef Subject As PropertyValue)
    If Subject.Value = 1 OrElse Subject.Value = 2 Then Print Subject.Value
End Sub

Private Function SideEffect(ByRef Subject As Long) As Long
    Subject += 1
    Return Subject
End Function

Sub EffectfulAlternatives(ByRef Subject As Long)
    If Subject = (SideEffect(Subject) + 1) OrElse Subject = 2 Then Print Subject
    If Subject = IIf(SideEffect(Subject), 1, 1) OrElse Subject = 2 Then Print Subject
End Sub

Sub CrossingSelectExit(ByVal Subject As Long)
    Select Case Subject
    Case 0
        If Subject = 1 OrElse Subject = 2 Then
            Exit Select
        End If
    End Select
End Sub

Sub LocalSelectExit(ByVal Subject As Long)
    If Subject = 1 OrElse Subject = 2 Then ' ALT: If
        Select Case Subject
        Case 1
            Exit Select
        End Select
    End If
End Sub

Sub QualifiedSelectExit(ByVal Subject As Long)
    Select Case Subject
    Case 1
        If Subject = 1 OrElse Subject = 2 Then
            Select Case Subject
            Case 1
                Exit Select, Select
            End Select
        End If
    End Select
End Sub

Sub EarlierExitArm(ByVal Subject As Long)
    Select Case Subject
    Case 1
        If Subject = 0 Then
            Exit Select
        ElseIf Subject = 1 OrElse Subject = 2 Then ' ALT: ElseIf
            Print Subject
        End If
    End Select
End Sub

Sub LaterExitArm(ByVal Subject As Long)
    Select Case Subject
    Case 1
        If Subject = 1 OrElse Subject = 2 Then
            Print Subject
        Else
            Exit Select
        End If
    End Select
End Sub

#Macro TestChoices(Value)
    If (Value) = 1 OrElse (Value) = 2 Then
        Print Value
    End If
#EndMacro

Sub GeneratedIf(ByVal Subject As Long)
    TestChoices(Subject) ' ALT: TestChoices(
End Sub

Sub MixedConnectives(ByVal Subject As Long)
    If Subject = 1 OrElse Subject = 2 Or Subject = 3 Then Print Subject ' ALT: If
    If Subject <> 1 AndAlso Subject <> 2 And Subject <> 3 Then Print Subject ' ALT: If
End Sub

Sub PowerAlternatives(ByVal Subject As Double, ByVal ExponentValue As Double)
    If Subject = (2 ^ ExponentValue) OrElse Subject = (3 ^ ExponentValue) Then Print Subject ' ALT: If
    If Subject = (2 ^ ExponentValue) Or Subject = (3 ^ ExponentValue) Then Print Subject
End Sub

' end of repeated_alternative_edges.bas
