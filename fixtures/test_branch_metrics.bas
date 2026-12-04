' Project: fb-linter regression tests
' File: test_branch_metrics.bas
' Purpose: Verify compiler-owned routine branch counts.
' Responsibilities: Selected builds, expansions, inline arms and cleanup.
' This file intentionally does NOT approximate branches from generated jumps.
#Lang "fb"
#Include Once "test_branch_metrics.bi"

Type ScopedValue
    Value As Integer
    Declare Destructor()
End Type
Destructor ScopedValue() ' EXPECT-BRANCHES: 0
End Destructor

Sub InlineOne(ByVal Condition As Integer) ' EXPECT-BRANCHES: 1
    If Condition Then Print "one"
End Sub
Sub InlineTwo(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition Then Print "one" Else Print "two"
End Sub
Sub FoldedTwo() ' EXPECT-BRANCHES: 2
    If 0 Then Print "one" Else Print "two"
End Sub
Sub FoldedOne() ' EXPECT-BRANCHES: 1
    If 0 Then Print "one"
End Sub
Sub EmptyArms(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition Then Else
End Sub
Sub NestedArms(ByVal Condition As Integer) ' EXPECT-BRANCHES: 4
    If Condition Then If Condition + 1 Then Print "one" Else Print "two" Else Print "three"
End Sub
Sub CleanupOne(ByVal Condition As Integer) ' EXPECT-BRANCHES: 1
    If Condition Then Dim Values(1 To 2) As ScopedValue
End Sub
Sub CleanupTwo(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition Then Dim Values(1 To 2) As ScopedValue Else Dim OtherValues(1 To 2) As ScopedValue
End Sub
Sub ShortCircuitOne(ByVal Condition As Integer) ' EXPECT-BRANCHES: 1
    If Condition AndAlso Condition + 1 Then Print "one"
End Sub
Sub ShortCircuitTwo(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition AndAlso Condition + 1 Then Print "one" Else Print "two"
End Sub
Sub JumpOne(ByVal Condition As Integer) ' EXPECT-BRANCHES: 1
    If Condition Goto Finished
Finished:
End Sub
Sub JumpTwo(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition Goto Finished Else Print "two"
Finished:
End Sub
Sub JumpFolded(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If 0 Goto Finished Else Print Condition
Finished:
End Sub
Sub BlockChain(ByVal Condition As Integer) ' EXPECT-BRANCHES: 4
    If Condition Then
    ElseIf Condition + 1 Then
    ElseIf Condition + 2 Then
    Else
    End If
End Sub
Sub SelectBranches(ByVal Condition As Integer) ' EXPECT-BRANCHES: 3
    Select Case Condition
    Case 1, 2
    Case 3 To 5
    Case Else
    End Select
End Sub
Sub LoopBranches(ByVal Condition As Integer) ' EXPECT-BRANCHES: 3
    For Counter As Integer = 1 To 2
    Next Counter
    Do
        Exit Do
    Loop
    While Condition
        Exit While
    Wend
End Sub

#Macro TWO_ARMS(Condition)
    If Condition Then Print "macro one" Else Print "macro two"
#EndMacro
Sub ExpandedBody(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    TWO_ARMS(Condition)
End Sub
#Macro MAKE_BRANCH_ROUTINE(ProcName)
    Sub ProcName(ByVal Condition As Integer)
        TWO_ARMS(Condition)
    End Sub
#EndMacro
MAKE_BRANCH_ROUTINE(ExpandedRoutine) ' EXPECT-BRANCHES: 2

Sub SelectedBranches(ByVal Condition As Integer) ' EXPECT-SELECTED-BRANCHES: 1 3
#Ifdef __FB_LINUX__
    If Condition Then
    ElseIf Condition + 1 Then
    Else
    End If
#Else
    If Condition Then Print "selected"
#EndIf
#If 0
    Inactive source is not parsed. Else: If: While
#EndIf
End Sub
Private Sub UnusedBranches(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition Then Print "unused one" Else Print "unused two"
End Sub
Sub ContinuedBranches(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If _
        Condition Then _
        Print "continued one" Else _
        Print "continued two"
End Sub
Sub OtherStatements(ByVal Condition As Integer) ' EXPECT-BRANCHES: 0
    Scope
        Dim Value As ScopedValue
        With Value
            .Value = Condition
        End With
    End Scope
    Asm
        nop
    End Asm
    Goto Finished
Finished:
    Return
End Sub
Sub OnlySelect(ByVal Condition As Integer) ' EXPECT-BRANCHES: 1
    Select Case Condition
    Case Else
    End Select
End Sub
Sub ConstantSelect(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    Select Case As Const Condition
    Case 1, 2, 3
    Case Else
    End Select
End Sub
Sub LoopVariants(ByVal Condition As Integer) ' EXPECT-BRANCHES: 4
    Do While Condition
        Continue Do
    Loop
    Do Until Condition
        Exit Do
    Loop
    Do
        Exit Do
    Loop While Condition
    Do
        Exit Do
    Loop Until Condition
End Sub
Sub WrittenUnreachable() ' EXPECT-BRANCHES: 3
    Return
    If 0 Then Print "unreachable one" Else Print "unreachable two"
    While 0
    Wend
End Sub

Sub DefaultBoundary(ByVal Condition As Integer) ' EXPECT-BRANCHES: 13
    If Condition = 1 Then
    ElseIf Condition = 2 Then
    ElseIf Condition = 3 Then
    ElseIf Condition = 4 Then
    ElseIf Condition = 5 Then
    ElseIf Condition = 6 Then
    ElseIf Condition = 7 Then
    ElseIf Condition = 8 Then
    ElseIf Condition = 9 Then
    ElseIf Condition = 10 Then
    ElseIf Condition = 11 Then
    ElseIf Condition = 12 Then
    Else
    End If
End Sub

CleanupOne(1)
CleanupTwo(0)
Print "branch metrics fixture compiled"
' end of test_branch_metrics.bas
