' Project: fb-linter common branch statements
' File: shared_branch_edges.bas
' Purpose: Exercise ordering, aliases, lifetimes, scopes and exit boundaries.
' Responsibilities: Positive boundary sites and observable quiet counterexamples.
' This file intentionally does NOT execute subject code or mutate caller state.
#lang "fb"

Private Function ChooseValue(ByRef Visits As Long) As Boolean
    Visits += 1
    Return True
End Function

Private Sub TouchValue(ByRef Value As Long)
    Value += 1
End Sub

Type PlainBlock
    ItemValue As Long
End Type

Type OwnedBlock
    ItemValue As Long
    Declare Destructor()
End Type

Destructor OwnedBlock()
    Print ItemValue
End Destructor

Sub ReferenceCondition(ByRef ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Print 10
        ResultValue = 1
        Print ResultValue
    Else
        Print 10
        ResultValue = 2
        Print ResultValue
    End If
End Sub

Sub CallingCondition(ByRef Visits As Long, ByRef ResultValue As Long)
    If ChooseValue(Visits) Then ' SHARED: If P0 T1
        Print 10
        ResultValue = 1
        Print ResultValue
    Else
        Print 10
        ResultValue = 2
        Print ResultValue
    End If
End Sub

Sub EscapedCondition(ByVal ChoiceValue As Long)
    Dim As Long Ptr AddressValue = @ChoiceValue
    If ChoiceValue = 1 Then
        TouchValue(*AddressValue)
        Print 1
    Else
        TouchValue(*AddressValue)
        Print 2
    End If
End Sub

Sub NestedTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        If ChoiceValue > 0 Then Print 1
        Print 9
    Else
        If ChoiceValue < 0 Then Print 2
        Print 9
    End If
End Sub

Sub DifferentLocalTypes(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Dim As Long BranchLocal = 5
        Print BranchLocal
        Print 9
    Else
        Dim As Single BranchLocal = 5
        Print BranchLocal
        Print 9
    End If
End Sub

Sub EscapedLocal(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Dim As Long BranchLocal = 5
        TouchValue(BranchLocal)
        Print 1
        Print 9
    Else
        Dim As Long BranchLocal = 5
        TouchValue(BranchLocal)
        Print 2
        Print 9
    End If
End Sub

Sub ManagedCleanup(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P1 T0
        Print 10
        Dim As String BranchText = "first"
        Print BranchText
        Print 9
    Else
        Print 10
        Dim As String BranchText = "second"
        Print BranchText
        Print 9
    End If
End Sub

Sub ScopedShadow(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P1 T0
        Dim As Long ChoiceValue = 7
        ResultValue = ChoiceValue + 1
    Else
        Dim As Long ChoiceValue = 7
        ResultValue = ChoiceValue + 2
    End If
End Sub

Sub SelectExitBoundary(ByVal ChoiceValue As Long)
    Select Case ChoiceValue ' SHARED: Select P1 T0
    Case 1
        Print 10
        If ChoiceValue = 1 Then Exit Select
        Print 9
    Case Else
        Print 10
        Print 2
        Print 9
    End Select
End Sub

Sub NestedLocalExit(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Select Case ChoiceValue
        Case 1
            Exit Select
        Case Else
            Print 1
        End Select
        Print 9
    Else
        Print 2
        Print 9
    End If
End Sub

Sub QualifiedOuterExit(ByVal ChoiceValue As Long)
    Select Case ChoiceValue
    Case 1
        Select Case ChoiceValue ' SHARED: Select P0 T1
        Case 1
            If ChoiceValue = 1 Then Exit Select, Select
            Print 1
            Print 9
        Case Else
            Print 2
            Print 9
        End Select
        Print 8
    Case Else
        Print 3
        Print 8
    End Select
End Sub

Sub LabelBoundary(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then
        Print 10
        GoTo FinishedBranch
    Else
        Print 10
        Print 2
    End If
FinishedBranch:
End Sub

#Macro MixedTail(Value)
    Print Value
    Print 9
#EndMacro

Sub PartialMacroTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then
        MixedTail(1)
    Else
        MixedTail(2)
    End If
End Sub

Sub WholeMacroTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T2
        Print 1
        MixedTail(10)
    Else
        Print 2
        MixedTail(10)
    End If
End Sub

Sub FixedBufferTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Dim As String * 16 BranchText = "first"
        Print BranchText
        Print 9
    Else
        Dim As String * 16 BranchText = "second"
        Print BranchText
        Print 9
    End If
End Sub

Sub PlainAggregateTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Dim As PlainBlock BranchValue
        BranchValue.ItemValue = 1
        Print 9
    Else
        Dim As PlainBlock BranchValue
        BranchValue.ItemValue = 2
        Print 9
    End If
End Sub

Sub FixedArrayTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Dim As Long BranchValues(0 To 1)
        BranchValues(0) = 1
        Print 9
    Else
        Dim As Long BranchValues(0 To 1)
        BranchValues(0) = 2
        Print 9
    End If
End Sub

Sub OwnedAggregateTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P1 T0
        Print 10
        Dim As OwnedBlock BranchValue
        BranchValue.ItemValue = 1
        Print 9
    Else
        Print 10
        Dim As OwnedBlock BranchValue
        BranchValue.ItemValue = 2
        Print 9
    End If
End Sub

Sub DynamicArrayTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then
        Dim As Long BranchValues()
        Print 1
        Print 9
    Else
        Dim As Long BranchValues()
        Print 2
        Print 9
    End If
End Sub

Sub StaticTextTail(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Static As String BranchText
        BranchText = "first"
        Print BranchText
        Print 9
    Else
        Static As String BranchText
        BranchText = "second"
        Print BranchText
        Print 9
    End If
End Sub

' end of shared_branch_edges.bas
