' Project: fb-linter regression tests
' File: test_empty_bodies.bas
' Purpose: Exercise empty compiler-owned control bodies and deliberate controls.
' Responsibilities: Structured and inline arms, declarations and nested bodies.
' This file intentionally does NOT execute empty infinite loops.
#Lang "fb"

#Include Once "test_empty_bodies.bi"

Sub EmptyBodies(ByVal FlagValue As Integer)
    If FlagValue Then ' EXPECT-EMPTY: FBL-CF-008
    ElseIf FlagValue = 2 Then ' EXPECT-EMPTY: FBL-CF-008
        ' A comment is not a body statement.
    Else ' EXPECT-EMPTY: FBL-CF-009
    End If

    If FlagValue Then Else Print FlagValue ' EXPECT-EMPTY: FBL-CF-008
    If FlagValue Then Print FlagValue Else : ' EXPECT-EMPTY: FBL-CF-009
    If FlagValue Then Else : ' EXPECT-EMPTY: FBL-CF-008 FBL-CF-009
    If FlagValue Then Const ThenOnly = 1 Else Print FlagValue ' EXPECT-EMPTY: FBL-CF-008
    If FlagValue Then Print FlagValue Else Const ElseOnly = 2 ' EXPECT-EMPTY: FBL-CF-009
    If FlagValue Then Dim ThenStorage As Integer Else Print FlagValue
    If FlagValue Then Print FlagValue Else Dim ElseStorage As Integer
    If FlagValue Then Print FlagValue : Print FlagValue Else Print FlagValue
    If FlagValue Then If FlagValue + 1 Then Else Print FlagValue Else Print FlagValue ' EXPECT-EMPTY: FBL-CF-008 EXPECT-EMPTY-COLUMN: 23
    If FlagValue Then Asm nop
    If FlagValue Then Print FlagValue Else Asm nop
    If FlagValue Then Dim UninitializedValue As Integer = Any Else Print FlagValue
    If FlagValue Then Print FlagValue Else Dim UninitializedElse As Integer = Any
    Dim FlagPointer As Integer Ptr = @FlagValue
    If FlagValue Then *FlagPointer = FlagValue Else Print FlagValue
    If FlagValue Then Print FlagValue Else *FlagPointer = FlagValue

    If FlagValue _
        Then ' EXPECT-EMPTY-HEADER: FBL-CF-008
    End If
    If FlagValue Then
        Print FlagValue
    ElseIf FlagValue = _
        2 Then ' EXPECT-EMPTY-HEADER: FBL-CF-008
    Else
        Print FlagValue
    End If

    Select Case FlagValue
    Case 1 ' EXPECT-EMPTY: FBL-CASE-010
    Case 2 To 4, 7 ' EXPECT-EMPTY: FBL-CASE-010
        ' Multiple alternatives still have one body.
    Case Else ' EXPECT-EMPTY: FBL-CASE-010
    End Select
    Select Case As Const FlagValue
    Case 1 ' EXPECT-EMPTY: FBL-CASE-010
    Case 2
        Print FlagValue
    Case Else ' EXPECT-EMPTY: FBL-CASE-010
    End Select

    Do ' EXPECT-EMPTY: FBL-LOOP-012
    Loop Until FlagValue
    Do ' EXPECT-EMPTY: FBL-LOOP-012
    Loop
    Do While FlagValue ' EXPECT-EMPTY: FBL-LOOP-012
    Loop
    While FlagValue ' EXPECT-EMPTY: FBL-LOOP-012
    Wend
    While FlagValue ' EXPECT-EMPTY: FBL-LOOP-012
    End While
    For IndexValue As Integer = 1 To 2 ' EXPECT-EMPTY: FBL-LOOP-013
    Next
    For OuterValue As Integer = 1 To 2
        For InnerValue As Integer = 1 To 2 ' EXPECT-EMPTY: FBL-LOOP-013
        Next InnerValue, OuterValue
    For ContinuedValue As Integer = _
        1 To 2 ' EXPECT-EMPTY-HEADER: FBL-LOOP-013
    Next

    If FlagValue Then
        Dim BodyStorage As Integer
    Else
        Dim TextStorage As String
    End If
    If FlagValue Then ' EXPECT-EMPTY: FBL-CF-008
        Const BodyConstant = 1
    End If
    If FlagValue Then ' EXPECT-EMPTY: FBL-CF-008
        Type LocalAlias As Integer
    End If
    If FlagValue Then ' EXPECT-EMPTY: FBL-CF-008
LabelOnly:
    End If
    If FlagValue Then
        If FlagValue = 2 Then ' EXPECT-EMPTY: FBL-CF-008
        End If
    End If
    Do
        Exit Do
    Loop
    While FlagValue
        Continue While
    Wend
    For ActiveValue As Integer = 1 To 2
        Print ActiveValue
    Next
    Select Case FlagValue
    Case 1
        Exit Select
    Case Else
        Dim CaseStorage As Integer
    End Select
End Sub

#Macro MakeEmptyBodies()
    If 0 Then
    End If
    Do
    Loop While 0
    For MacroIndex As Integer = 1 To 2
    Next
#EndMacro
MakeEmptyBodies() ' EXPECT-EMPTY: FBL-CF-008 FBL-LOOP-012 FBL-LOOP-013

#If Defined(__FB_WIN32__)
    If 0 Then ' EXPECT-WINDOWS-EMPTY: FBL-CF-008
    End If
#Else
    While 0 ' EXPECT-LINUX-EMPTY: FBL-LOOP-012
    Wend
#EndIf
#If 0
    If 0 Then
    End If
#EndIf

Print "empty body fixture ran"
' end of test_empty_bodies.bas
