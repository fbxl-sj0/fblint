' Project: fb-linter unhandled-code-path qualification
' File: unhandled_code_paths_probe.bas
' Purpose: Measure complete IF and SELECT structure in schema 27.
' Responsibilities: Cover missing and explicit final alternatives.
' This file intentionally does NOT contain production linter logic.

#Lang "fb"

Enum ProbeOperatingSystem
    ProbeMac
    ProbeWindows
    ProbeLinux
End Enum

Type ProbeBox
    Value As Integer
End Type

Private Function ReadValue() As Integer
    Return 1
End Function

Private Sub MissingIntegerFallback(ByVal Value As Integer)
    Select Case Value ' EXPECT-CASE
    Case 0
    Case 1
    End Select
End Sub

Private Sub ExplicitIntegerFallback(ByVal Value As Integer)
    Select Case Value
    Case 0
    Case 1
    Case Else
    End Select
End Sub

Private Sub SingleIntegerAlternative(ByVal Value As Integer)
    Select Case Value
    Case 0
    End Select
End Sub

Private Sub ExhaustiveBoolean(ByVal Value As Boolean)
    Select Case Value
    Case False
    Case True
    End Select
End Sub

Private Sub PartialBoolean(ByVal Value As Boolean)
    Select Case Value ' EXPECT-CASE
    Case False, 0
    End Select
End Sub

Private Sub EnumSelection(ByVal Value As ProbeOperatingSystem)
    Select Case Value
    Case ProbeMac
    Case ProbeLinux
    End Select
End Sub

Private Sub StringSelection(ByRef Value As Const String)
    Select Case Value
    Case "first"
    Case "second"
    End Select
End Sub

Private Sub CallSelection()
    Select Case ReadValue()
    Case 0
    Case 1
    End Select
End Sub

Private Sub MemberSelection(ByRef Box As ProbeBox)
    Select Case Box.Value
    Case 0
    Case 1
    End Select
End Sub

Private Sub ExhaustiveUnsignedByte(ByVal Value As UByte)
    Select Case Value
    Case 0 To 127
    Case 128 To 255
    End Select
End Sub

Private Sub PartialUnsignedByte(ByVal Value As UByte)
    Select Case Value ' EXPECT-CASE
    Case 0 To 126
    Case 128 To 255
    End Select
End Sub

Private Sub ExhaustiveSignedInteger(ByVal Value As Integer)
    Select Case Value
    Case Is < 0
    Case Is >= 0
    End Select
End Sub

#Macro GeneratedSelection(Value)
    Select Case Value
    Case 0
    Case 1
    End Select
#EndMacro

Private Sub MacroGeneratedSelect(ByVal Value As Integer)
    GeneratedSelection(Value)
End Sub

Private Sub MissingFinalElse(ByVal Value As Integer)
    If Value > 0 Then
    ElseIf Value < 0 Then ' EXPECT-IF
    End If
End Sub

Private Sub ExplicitFinalElse(ByVal Value As Integer)
    If Value > 0 Then
    ElseIf Value < 0 Then
    Else
    End If
End Sub

Private Sub SimpleIf(ByVal Value As Integer)
    If Value > 0 Then
    End If
End Sub

Private Sub NestedMissingFinalElse(ByVal Value As Integer)
    If Value > 0 Then
        If Value > 1 Then
        ElseIf Value > 2 Then ' EXPECT-IF
        End If
    ElseIf Value < 0 Then
    Else
    End If
End Sub

Private Sub InlineIf(ByVal Value As Integer)
    If Value > 0 Then Print Value Else Print -Value
End Sub

#Macro GeneratedIf(Value)
    If Value > 0 Then
    ElseIf Value < 0 Then
    End If
#EndMacro

Private Sub MacroGeneratedIf(ByVal Value As Integer)
    GeneratedIf(Value)
End Sub

Print 23

' end of unhandled_code_paths_probe.bas
