' Project: fb-linter branch-clone qualification
' File: probe.bas
' Purpose: Exercise equivalent nested control flow in native IF arms.
' Responsibilities: Positive body pairs and distinct condition/storage controls.
' This file intentionally does NOT contain a linter implementation.
#Lang "fb"

Sub NestedBodies(ByVal outerFlag As Integer, ByVal innerFlag As Integer)
    Dim As Integer resultValue
    If outerFlag Then
        If innerFlag Then
            resultValue = 1
        Else
            resultValue = 2
        End If
    Else
        If innerFlag Then
            resultValue = 1
        Else
            resultValue = 2
        End If
    End If
    If outerFlag Then
        While innerFlag
            resultValue += 1
            Exit While
        Wend
    Else
        While innerFlag
            resultValue += 1
            Exit While
        Wend
    End If
    If outerFlag Then
        Select Case innerFlag
        Case 1: resultValue = 4
        Case Else: resultValue = 5
        End Select
    Else
        Select Case innerFlag
        Case 1: resultValue = 4
        Case Else: resultValue = 5
        End Select
    End If
    Print resultValue
End Sub

NestedBodies 1, 1
' end of probe.bas
