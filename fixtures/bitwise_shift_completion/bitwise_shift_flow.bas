' Project: fb-linter upstream qualification
' File: bitwise_shift_flow.bas
' Purpose: Exercise path-sensitive invalid shift-count proofs.
' Responsibilities: Assignments, guards, joins, loops and quiet boundaries.
' This file intentionally does NOT execute the reviewed procedures.
#lang "fb"

Sub AssignedCounts()
    Dim As ULongInt value = 1
    Dim As Integer count = -1
    Print value Shl count ' EXPECT: FBL-NUM-006
    count = 64
    Print value Shr count ' EXPECT: FBL-NUM-006
    count = 63
    Print value Shl count
End Sub

Sub GuardedCounts(ByVal count As Integer)
    Dim As ULongInt value = 1
    If count < 0 Then Print value Shl count ' EXPECT: FBL-NUM-006
    If count >= 64 Then Print value Shr count ' EXPECT: FBL-NUM-006
    If 64 <= count Then Print value Shl count ' EXPECT: FBL-NUM-006
    If count = -1 Then Print value Shr count ' EXPECT: FBL-NUM-006
    If count = 64 Then Print value Shl count ' EXPECT: FBL-NUM-006
    If count >= 0 AndAlso count < 64 Then Print value Shl count
    If count < 0 Then Exit Sub
    If count >= 64 Then Exit Sub
    Print value Shr count
End Sub

Sub JoinedCounts(ByVal chooseNegative As Integer)
    Dim As ULongInt value = 1
    Dim As Integer count
    If chooseNegative Then
        count = -1
    Else
        count = 64
    End If
    Print value Shl count ' EXPECT: FBL-NUM-006
End Sub

Sub MixedJoin(ByVal chooseInvalid As Integer)
    Dim As ULongInt value = 1
    Dim As Integer count
    If chooseInvalid Then
        count = -1
    Else
        count = 3
    End If
    Print value Shl count
End Sub

Sub LoopCounts(ByVal repeatValue As Integer)
    Dim As ULongInt value = 1
    Dim As Integer count
    Do
        count = 64
        Print value Shl count ' EXPECT: FBL-NUM-006
        count = 0
    Loop While repeatValue
End Sub

Sub UnsignedCounts(ByVal count As UInteger)
    Dim As ULongInt value = 1
    If count >= 64 Then Print value Shl count ' EXPECT: FBL-NUM-006
    If count < 64 Then Print value Shr count
End Sub

Sub MutateCount(ByRef count As Integer)
    count = 0
End Sub

Sub EscapedCount()
    Dim As ULongInt value = 1
    Dim As Integer count = -1
    MutateCount count
    Print value Shl count
End Sub

Sub ComputedCount(ByVal count As Integer)
    Dim As ULongInt value = 1
    count += 64
    Print value Shl count
    Print value Shl (count And 63)
End Sub

' end of bitwise_shift_flow.bas
