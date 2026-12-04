' Project: fb-linter regression tests
' File: test_control_transfers.bas
' Purpose: Exercise compiler-owned transfers and branch fallthrough.
' Responsibilities: Nested bodies, labels, loop targets and terminal tails.
' This file intentionally does NOT assume that every branch exits its parent.
#Lang "fb"

Sub DirectReturn(ByVal FlagValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 0
        Print "before return"
        Return ' EXPECT-CONTROL: FBL-CF-011
    Else ' EXPECT-CONTROL: FBL-CF-010
        Print "alternative"
    End If
End Sub

Sub InlineReturn(ByVal FlagValue As Integer)
    If FlagValue Then Return Else Print "alternative" ' EXPECT-CONTROL: FBL-CF-010 FBL-CF-011 EXPECT-COLUMN-FBL-CF-011: 23
End Sub

Sub AllPathsReturn(ByVal FlagValue As Integer, ByVal OtherValue As Integer)
    If FlagValue Then
        If OtherValue Then
            Return ' EXPECT-CONTROL: FBL-CF-011
        Else ' EXPECT-CONTROL: FBL-CF-010
            Exit Sub ' EXPECT-CONTROL: FBL-CF-011
        End If
    Else ' EXPECT-CONTROL: FBL-CF-010
        Print "alternative"
    End If
End Sub

Sub NotAllPathsReturn(ByVal FlagValue As Integer, ByVal OtherValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 1
        If OtherValue Then Return ' EXPECT-CONTROL: FBL-CF-011 EXPECT-COLUMN-FBL-CF-011: 28
    Else
        Print "alternative"
    End If
End Sub

Sub ScopedReturn(ByVal FlagValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 0
        Scope
            Dim StorageValue As String = "cleanup"
            Print StorageValue
            Return ' EXPECT-CONTROL: FBL-CF-011
        End Scope
    Else ' EXPECT-CONTROL: FBL-CF-010
        Print "alternative"
    End If
End Sub

Sub LoopReturn(ByVal FlagValue As Integer, ByVal OtherValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 1
        While OtherValue
            Return
        Wend
    Else
        Print "alternative"
    End If
End Sub

Sub InnerExitIsNotTerminal(ByVal FlagValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 1
        Do
            Exit Do
        Loop
    Else
        Print "alternative"
    End If
End Sub

Sub OuterLoopTransfer(ByVal FlagValue As Integer)
    For Counter As Integer = 0 To 1
        If FlagValue Then
            Print Counter
            Continue For ' EXPECT-CONTROL: FBL-CF-011
        Else ' EXPECT-CONTROL: FBL-CF-010
            Print "alternative"
        End If
    Next Counter
    Do
        If FlagValue Then Exit Do Else Print "alternative" ' EXPECT-CONTROL: FBL-CF-010
        Exit Do
    Loop
End Sub

Function ReturnValue(ByVal FlagValue As Integer) As Integer
    If FlagValue Then
        Return _
            17
    ElseIf FlagValue + 1 Then ' EXPECT-CONTROL: FBL-CF-010
        Return 23
    Else ' EXPECT-CONTROL: FBL-CF-010
        Return 31
    End If
End Function

Sub JumpToTail(ByVal FlagValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 1
        Goto StillInArm
StillInArm:
        Print "still in arm"
    Else
        Print "alternative"
    End If
End Sub

Sub LabelAfterReturn(ByVal FlagValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 0
        Return
StillInArm:
        Print "written after return"
    Else ' EXPECT-CONTROL: FBL-CF-010
        Print "alternative"
    End If
End Sub

Sub SelectReturns(ByVal FlagValue As Integer, ByVal OtherValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 0
        Select Case As Const OtherValue
        Case 0, 1
            Return ' EXPECT-CONTROL: FBL-CF-011
        Case 2 To 4
            Exit Sub ' EXPECT-CONTROL: FBL-CF-011
        Case Else
            Return ' EXPECT-CONTROL: FBL-CF-011
        End Select
    Else ' EXPECT-CONTROL: FBL-CF-010
        Print "alternative"
    End If
End Sub

Sub SelectCanFallThrough(ByVal FlagValue As Integer, ByVal OtherValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 1
        Select Case OtherValue
        Case 1
            Return ' EXPECT-CONTROL: FBL-CF-011
        End Select
    Else
        Print "alternative"
    End If
End Sub

Sub TailReturn()
    Print "tail"
    Return ' EXPECT-CONTROL: FBL-CF-011
End Sub

Sub TailExit()
    Print "tail"
    Exit _
        Sub ' EXPECT-CONTROL-HEADER: FBL-CF-011
End Sub

Function TailFunctionExit() As Integer
    Function = 42
    Exit Function ' EXPECT-CONTROL: FBL-CF-011
End Function

Function ValueReturnIsNotRedundant() As Integer
    Return 42
End Function

Sub TailContinues()
    For Counter As Integer = 0 To 1
        Print Counter
        Continue For ' EXPECT-CONTROL: FBL-CF-011
    Next Counter
    Do
        Continue Do ' EXPECT-CONTROL: FBL-CF-011
    Loop While 0
    While 0
        Continue While ' EXPECT-CONTROL: FBL-CF-011
    Wend
End Sub

#Macro TRANSFER_BRANCH(FlagValue)
    If FlagValue Then Return Else Print "alternative"
#EndMacro
Sub ExpandedReturn(ByVal FlagValue As Integer)
    TRANSFER_BRANCH(FlagValue) ' EXPECT-CONTROL: FBL-CF-010 FBL-CF-011
End Sub

Sub SelectedReturn(ByVal FlagValue As Integer)
#Ifdef __FB_LINUX__
    If FlagValue Then Exit Sub Else Print "linux" ' EXPECT-LINUX-CONTROL: FBL-CF-010 FBL-CF-011 EXPECT-COLUMN-FBL-CF-011: 23
#Else
    If FlagValue Then Return Else Print "windows" ' EXPECT-WINDOWS-CONTROL: FBL-CF-010 FBL-CF-011 EXPECT-COLUMN-FBL-CF-011: 23
#EndIf
End Sub

Sub MixedPrefix(ByVal FlagValue As Integer, ByVal OtherValue As Integer)
    If FlagValue Then
        Print "first arm can finish"
    ElseIf OtherValue Then
        Return ' EXPECT-CONTROL: FBL-CF-011
    Else
        Print "alternative is still necessary"
    End If
End Sub

Sub NestedContinue(ByVal FlagValue As Integer)
    For Counter As Integer = 0 To 1
        If FlagValue Then
            Continue For ' EXPECT-CONTROL: FBL-CF-011
        Else ' EXPECT-CONTROL: FBL-CF-010
            Print Counter
            Continue For ' EXPECT-CONTROL: FBL-CF-011
        End If
    Next Counter
    For Counter As Integer = 0 To 1
        If FlagValue Then Continue For
        Print "not a terminal continue"
    Next Counter
End Sub

Sub SparseSelect(ByVal FlagValue As Integer, ByVal OtherValue As LongInt)
    If FlagValue Then ' EXPECT-REACH: 0
        Select Case As Const OtherValue
        Case -10, -7
            Return ' EXPECT-CONTROL: FBL-CF-011
        Case Else
            Exit Sub ' EXPECT-CONTROL: FBL-CF-011
        End Select
    Else ' EXPECT-CONTROL: FBL-CF-010
        Print "sparse table alternative"
    End If
End Sub

Sub TerminatingProgram(ByVal FlagValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 0
        End 7
    Else ' EXPECT-CONTROL: FBL-CF-010
        Print "only nonterminating arm"
    End If
End Sub

If ReturnValue(1) <> 17 OrElse TailFunctionExit() <> 42 OrElse ValueReturnIsNotRedundant() <> 42 Then End 1
Print "control transfer fixture executed"
' end of test_control_transfers.bas
