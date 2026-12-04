' Project: fb-linter repeated SELECT body fixtures
' File: same_case_arms.bas
' Purpose: Independently identify equivalent arm bodies and distinct controls.
' Responsibilities: Multiple statements, selected operations and branch scopes.
' This file intentionally does NOT execute subject procedures.
#lang "fb"

Sub RecordValue(ByVal Value As Long)
End Sub

Sub AdjacentArms(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        ResultValue = 7
        RecordValue(ResultValue)
    Case 2 ' SAME: Case
        ResultValue = 7
        RecordValue(ResultValue)
    Case Else
        ResultValue = 9
    End Select
End Sub

Sub SeparatedArms(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        ResultValue = 7
    Case 2
        ResultValue = 9
    Case 3 ' SAME: Case
        ResultValue = 7
    End Select
End Sub

Sub NestedArms(ByVal Selector As Long, ByVal Condition As Boolean, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        If Condition Then
            ResultValue = 7
        Else
            ResultValue = 9
        End If
    Case 2 ' SAME: Case
        If Condition Then
            ResultValue = 7
        Else
            ResultValue = 9
        End If
    End Select
End Sub

Sub LocalArms(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        Dim As Long LocalValue = 7
        ResultValue = LocalValue
    Case 2 ' SAME: Case
        Dim As Long LocalValue = 7
        ResultValue = LocalValue
    End Select
End Sub

Sub LoopArms(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        For Counter As Long = 1 To 3
            ResultValue += Counter
        Next Counter
    Case 2 ' SAME: Case
        For Counter As Long = 1 To 3
            ResultValue += Counter
        Next Counter
    End Select
End Sub

Sub IndexedArms(ByVal Selector As Long, Buffer() As Long)
    Select Case Selector
    Case 1
        Buffer(0) = 7
    Case 2 ' SAME: Case
        Buffer(0) = 7
    End Select
End Sub

Sub FixedIndexedArms(ByVal Selector As Long, ByVal Position As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        Dim As Long Buffer(0 To 3)
        Buffer(Position) = 7
        ResultValue = Buffer(Position)
    Case 2 ' SAME: Case
        Dim As Long Buffer(0 To 3)
        Buffer(Position) = 7
        ResultValue = Buffer(Position)
    End Select
End Sub

Sub PointerArms(ByVal Selector As Long, ByVal Value As Long Ptr)
    Select Case Selector
    Case 1
        *Value = 7
    Case 2 ' SAME: Case
        *Value = 7
    End Select
End Sub

Sub MultipleDimensions(ByVal Selector As Long, Buffer() As Long)
    Select Case Selector
    Case 1
        Buffer(0, 0) = 7
    Case 2 ' SAME: Case
        Buffer(0, 0) = 7
    End Select
End Sub

' end of same_case_arms.bas
