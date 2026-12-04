' Project: fb-linter branch-clone qualification
' File: dynamic.bas
' Purpose: Exercise descriptor-owning local dynamic array declarations.
' Responsibilities: Equal resize bodies and whole-model acceptance.
' This file intentionally does NOT contain a compiler or linter implementation.
#Lang "fb"

Sub DynamicBodies(ByVal chooseArm As Integer)
    If chooseArm Then
        Dim values() As Integer
        ReDim values(0 To 1)
        values(0) = 2
        Print values(0)
    Else ' expected clone
        Dim values() As Integer
        ReDim values(0 To 1)
        values(0) = 2
        Print values(0)
    End If
End Sub

DynamicBodies 1
' end of dynamic.bas
