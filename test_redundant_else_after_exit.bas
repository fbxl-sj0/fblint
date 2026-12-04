' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redundant_else_after_exit.bas
'
' Purpose:
'
'     Cover standalone ELSE branches immediately following an unconditional
'     routine or loop exit, along with conditional and inner-loop near misses.
'
' Responsibilities:
'
'     - mark compiler-backed findings on exact ELSE source lines
'     - keep ordinary and conditional cases quiet
'
' This file intentionally does NOT contain:
'
'     - automatic-fix expectations
'     - source-only control-flow assumptions

#lang "fb"

Sub BareReturnCase(ByVal Condition As Integer)
    If Condition Then
        Return
    Else ' EXPECT: FBL-CF-010
        Print "fallback"
    End If
End Sub

Function ValueReturnCase(ByVal Condition As Integer) As Integer
    If Condition Then
        Return 1
    Else ' EXPECT: FBL-CF-010
        Return 2
    End If
End Function

Function InlineConditionalReturnCase(ByVal Condition As Integer, _
    ByVal Value As Integer) As Integer
    If Condition Then
        If Value > 0 Then Return 1
    Else
        Return 2
    End If

    Return 3
End Function

Sub ExitSubCase(ByVal Condition As Integer)
    If Condition Then
        Exit Sub
    Else ' EXPECT: FBL-CF-010
        Print "fallback"
    End If
End Sub

Function ExitFunctionCase(ByVal Condition As Integer) As Integer
    If Condition Then
        Exit Function
    Else ' EXPECT: FBL-CF-010
        Return 1
    End If
End Function

Sub LoopExitCases()
    Dim As Integer Index
    Dim As Integer Total

    For Index = 1 To 3
        If Index = 2 Then
            Exit For
        Else ' EXPECT: FBL-CF-010
            Total += Index
        End If
    Next

    Do
        If Total > 3 Then
            Exit Do
        Else ' EXPECT: FBL-CF-010
            Total += 1
        End If
    Loop

    For Index = 1 To 3
        If Index = 2 Then
            Continue For
        Else ' EXPECT: FBL-CF-010
            Total += Index
        End If
    Next

    Do
        If Total < 0 Then
            Continue Do
        Else ' EXPECT: FBL-CF-010
            Exit Do
        End If
    Loop
End Sub

Sub WhileLoopCases()
    Dim As Integer Total

    While Total < 3
        If Total = 2 Then
            Exit While
        Else ' EXPECT: FBL-CF-010
            Total += 1
        End If
    Wend

    While Total >= 0
        If Total = 2 Then
            Continue While
        Else ' EXPECT: FBL-CF-010
            Exit While
        End If
    Wend
End Sub

Sub UnsupportedCases(ByVal Condition As Integer)
    Dim As Integer Value

    If Condition Then
        Value += 1
    Else
        Value += 2
    End If

    If Condition Then
        If Value > 0 Then
            Exit Sub
        End If
    Else
        Value += 1
    End If

    If Condition Then
        Return

    Else ' EXPECT: FBL-CF-010
        Value += 1
    End If

    If Condition Then Return Else Value += 1 ' EXPECT: FBL-CF-010

    If Condition Then
        Value += 1
    ElseIf Value > 0 Then
        Value += 2
    End If
End Sub

End

' end of test_redundant_else_after_exit.bas
