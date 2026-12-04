' Project: fb-linter single SELECT qualification
' File: single_select.bas
' Purpose: Exercise one-comparison SELECT constructs and their control boundaries.
' Responsibilities: Independent simple, ELSE, scope and conversion cases.
' This file intentionally does NOT execute its subject procedures.
#lang "fb"

Sub SimpleCases(ByVal Value As Long)
    Select Case Value ' SINGLE: Select
    Case 1
        Print Value
    End Select
    Select Case Value ' SINGLE: Select
    Case Is > 1
        Print Value
    End Select
    Select Case Value ' SINGLE: Select
    Case 1
        Print Value
    Case Else
        Print "other"
        Print Value
    End Select
    Select Case Value
    Case 1
        Print Value
    Case Else
        Print "other"
    End Select
    Select Case Value
    Case 1, 2
        Print Value
    End Select
    Select Case Value
    Case 1 To 2
        Print Value
    End Select
    Select Case Value
    Case 1
        Exit Select
    End Select
    Select Case Value
    Case Else
        Print Value
    End Select
    Select Case Value
    Case 1
        Print Value
    Case 2
        Print Value + 1
    End Select
End Sub

Sub TypedCases(ByVal TextValue As String, ByVal FloatingValue As Double)
    Select Case TextValue ' SINGLE: Select
    Case "hello"
        Print TextValue
    End Select
    Select Case FloatingValue ' SINGLE: Select
    Case 1
        Print FloatingValue
    End Select
    Select Case As Const CInt(FloatingValue)
    Case 1
        Print FloatingValue
    End Select
End Sub

' end of single_select.bas
