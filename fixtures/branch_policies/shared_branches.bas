' Project: fb-linter common branch statements
' File: shared_branches.bas
' Purpose: Define independent native prefix and suffix diagnostic expectations.
' Responsibilities: IF/SELECT forms, bound locals, calls and exact shared lengths.
' This file intentionally does NOT execute its subject procedures.
#lang "fb"

Private Sub ObserveValue(ByVal Value As Long)
    Print Value
End Sub

Sub BothEnds(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P1 T1
        Print 10
        ResultValue = 1
        Print ResultValue
    ElseIf ChoiceValue = 2 Then
        Print &hA
        ResultValue = 2
        Print ResultValue
    Else
        Print &b1010
        ResultValue = 3
        Print ResultValue
    End If
End Sub

Sub LongPrefix(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P2 T0
        Print 1
        ObserveValue(2)
        ResultValue = 3
    Else
        Print 1
        ObserveValue(2)
        ResultValue = 4
    End If
End Sub

Sub UnequalArms(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T2
        ResultValue = 1
        Print 8
        ObserveValue(ResultValue)
    ElseIf ChoiceValue = 2 Then
        ResultValue = 2
        Print 7
        Print 8
        ObserveValue(ResultValue)
    Else
        Print 8
        ObserveValue(ResultValue)
    End If
End Sub

Sub SharedDeclaration(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P2 T0
        Dim As Long BranchLocal = 5
        Print BranchLocal
        ResultValue = BranchLocal + 1
    Else
        Dim As Long BranchLocal = &h5
        Print BranchLocal
        ResultValue = BranchLocal + 2
    End If
End Sub

Sub TailDeclaration(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T2
        ResultValue = 1
        Dim As Long BranchLocal = 5
        Print BranchLocal
    Else
        ResultValue = 2
        Dim As Long BranchLocal = 5
        Print BranchLocal
    End If
End Sub

Sub DistinctEarlierValues(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P0 T1
        Dim As Long BranchLocal = 1
        Print BranchLocal
        Print ResultValue
    Else
        Dim As Long BranchLocal = 2
        Print BranchLocal
        Print ResultValue
    End If
End Sub

Sub NormalSelect(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    Select Case ChoiceValue ' SHARED: Select P1 T1
    Case 1
        ObserveValue(10)
        ResultValue = 1
        Print ResultValue
    Case 2, 3
        ObserveValue(&hA)
        ResultValue = 2
        Print ResultValue
    Case Else
        ObserveValue(10)
        ResultValue = 3
        Print ResultValue
    End Select
End Sub

Sub ConstantSelect(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    Select Case As Const ChoiceValue ' SHARED: Select P0 T1
    Case 1
        ResultValue = 1
        Print ResultValue
    Case Else
        ResultValue = 3
        Print ResultValue
    End Select
End Sub

Sub DeclarationSelect(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    Select Case ChoiceValue ' SHARED: Select P0 T2
    Case 1
        ResultValue = 1
        Dim As Long BranchLocal = 5
        Print BranchLocal
    Case Else
        ResultValue = 3
        Dim As Long BranchLocal = 5
        Print BranchLocal
    End Select
End Sub

Sub FullyShared(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P1 T0
        ObserveValue(10)
    Else
        ObserveValue(10)
    End If
End Sub

Sub InlineShared(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then Print 10 Else Print &hA ' SHARED: If P1 T0
End Sub

#Macro CommonPrefix()
    Print 10
    Print 20
#EndMacro

Sub WholeMacro(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then ' SHARED: If P2 T0
        CommonPrefix()
        ResultValue = 1
    Else
        CommonPrefix()
        ResultValue = 2
    End If
End Sub

#Macro MixedPrefix(Value)
    Print 10
    Print Value
#EndMacro

Sub PartialMacro(ByVal ChoiceValue As Long, ByRef ResultValue As Long)
    If ChoiceValue = 1 Then
        MixedPrefix(1)
        ResultValue = 1
    Else
        MixedPrefix(2)
        ResultValue = 2
    End If
End Sub

Sub NoElse(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then
        Print 10
    ElseIf ChoiceValue = 2 Then
        Print 10
    End If
End Sub

Sub NoCaseElse(ByVal ChoiceValue As Long)
    Select Case ChoiceValue
    Case 1
        Print 10
    Case 2
        Print 10
    End Select
End Sub

Sub DifferentOrder(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then
        Print 1
        Print 2
    Else
        Print 2
        Print 1
    End If
End Sub

Sub ConditionWrite(ByVal ChoiceValue As Long)
    If ChoiceValue = 1 Then
        ChoiceValue = 2
        Print 1
    ElseIf ChoiceValue = 2 Then
        ChoiceValue = 2
        Print 2
    Else
        ChoiceValue = 2
        Print 3
    End If
End Sub

' end of shared_branches.bas
