' Project: fb-linter regression tests
' File: test_reachability.bas
' Purpose: Exercise accepted statement and loop reachability, not line guesses.
' Responsibilities: Transfers, nested scopes, selected builds and negative controls.
' This file intentionally does NOT execute its deliberately unreachable operations.
#Lang "fb"

Sub ReturnTail()
    Return
    Print "dead return tail" ' EXPECT-DEAD
    Print "second dead statement" ' EXPECT-DEAD
End Sub

Sub BothArms(ByVal Flag As Integer)
    If Flag Then
        Return
    Else
        Return
    End If
    Print "dead after branches" ' EXPECT-DEAD
End Sub

Sub OneArm(ByVal Flag As Integer)
    If Flag Then Return
    Print "live fallthrough"
End Sub

Sub JumpOver()
    Goto Destination
    Print "dead before label" ' EXPECT-DEAD
Destination:
    Print "live destination"
End Sub

Sub JumpInside(ByVal Flag As Integer)
    If Flag Then Goto InnerEntry
    Return
    Scope
InnerEntry:
        Print "live through label"
    End Scope
End Sub

Sub ContinueTail()
    For Index As Integer = 0 To 2
        Continue For
        Print "dead continue tail" ' EXPECT-DEAD
    Next Index
End Sub

Sub ExitTail()
    Do ' EXPECT-ONCE
        Exit Do
        Print "dead exit tail" ' EXPECT-DEAD
    Loop
    Print "live after exit"
End Sub

Sub ConditionalExit(ByVal Flag As Integer)
    While Flag ' EXPECT-ONCE
        If Flag = 1 Then
            Exit While
        Else
            Return
        End If
    Wend
End Sub

Sub MayRepeat(ByVal Flag As Integer)
    For Index As Integer = 0 To 2
        If Flag Then Exit For
        Print Index
    Next Index
    Do
        If Flag Then Continue Do
        Exit Do
    Loop
End Sub

Sub NestedLoops(ByVal Flag As Integer)
    Do ' EXPECT-ONCE
        For Index As Integer = 0 To 2
            If Flag Then Exit For
        Next Index
        Exit Do
    Loop
    Do
        Do ' EXPECT-ONCE
            Exit Do
        Loop
        If Flag Then Exit Do
    Loop
End Sub

Sub MultiExit()
    For OuterIndex As Integer = 0 To 2 ' EXPECT-ONCE
        For InnerIndex As Integer = 0 To 2 ' EXPECT-ONCE
            Exit For, For
        Next InnerIndex, OuterIndex
End Sub

Sub ConstCases(ByVal Choice As Integer)
    Do ' EXPECT-ONCE
        Select Case As Const Choice
        Case 0
            Return
        Case 2
            Exit Do
        Case Else
            Return
        End Select
    Loop
End Sub

Sub NormalCases(ByVal Choice As Integer)
    Select Case Choice
    Case 0
        Return
    Case Else
        Return
    End Select
    Print "dead after cases" ' EXPECT-DEAD
End Sub

Function ContinuedReturn() As Integer
    Return _
        7
    Print "dead continued return" ' EXPECT-DEAD
End Function

Sub InlineTransfers(ByVal Flag As Integer)
    If Flag Then Return: Print "dead inline" ' EXPECT-DEAD-COLUMN: 26
    Print "live alternative"
End Sub

#Macro DeadExpansion()
    Return
    Print "dead expansion"
#EndMacro
Sub ExpandedTail()
    DeadExpansion() ' EXPECT-DEAD
End Sub

Sub TargetTail()
#Ifdef __FB_WIN32__
    Return
    Print "dead selected Windows" ' EXPECT-WINDOWS-DEAD
#Else
    Print "live selected Linux"
#EndIf
End Sub

Sub TerminatingLoop()
    Do ' EXPECT-ONCE
        End 0
    Loop
    Print "dead after END" ' EXPECT-DEAD
End Sub

Sub OpaqueFlow()
    Asm
        nop
    End Asm
    Return
    Print "unknown assembly flow"
End Sub

Sub NeverCalled()
    Print "uncalled is not unreachable"
End Sub

Sub QuitLocally()
    End 0
End Sub

Sub CallQuit()
    QuitLocally()
    Print "dead after local no-return call" ' EXPECT-DEAD
End Sub

Function QuitValue() As Integer
    End 0
End Function

Sub NestedQuit()
    Print QuitValue()
    Print "dead after always-evaluated argument" ' EXPECT-DEAD
End Sub

Sub ConditionalQuit(ByVal Flag As Integer)
    Print IIf(Flag, QuitValue(), 1)
    Print "live conditional call"
End Sub

Sub LoopCallsQuit()
    For Index As Integer = 0 To 2 ' EXPECT-ONCE
        CallQuit()
    Next Index
End Sub

Sub RecursiveUnknown(ByVal Flag As Integer)
    If Flag Then RecursiveUnknown(Flag - 1)
    Print "recursion is not a no-return proof"
End Sub

Sub GotoWithin(ByVal Flag As Integer)
    Do
        Goto BodyEntry
BodyEntry:
        Print "reachable body"
        If Flag Then Exit Do
    Loop
End Sub

Type EndingBase Extends Object
    Declare Virtual Sub Finish()
End Type

Type ReturningDerived Extends EndingBase
    Declare Sub Finish() Override
End Type

Sub EndingBase.Finish()
    End 0
End Sub

Sub ReturningDerived.Finish()
    Print "live override"
End Sub

Sub VirtualUnknown(ByRef Item As EndingBase)
    Item.Finish()
    Print "virtual override may return"
End Sub

Sub IndirectUnknown(ByVal Callback As Sub())
    Callback()
    Print "indirect callback may return"
End Sub

Print "reachability fixture executed"
' end of test_reachability.bas
