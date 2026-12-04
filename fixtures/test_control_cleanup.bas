' Project: fb-linter regression tests
' File: test_control_cleanup.bas
' Purpose: Check transfer tails around real lexical destruction.
' Responsibilities: Equivalent explicit/implicit cleanup and scoped CASE bodies.
' This file intentionally does NOT execute its opaque assembly control case.
#Lang "fb"

Dim Shared As Integer DestroyedControlValues
Type ControlCleanup
    StateValue As Integer
    Declare Destructor()
End Type

Destructor ControlCleanup()
    DestroyedControlValues += 1
End Destructor

Sub ExplicitCleanup()
    Scope
        Dim Value As ControlCleanup
        Return ' EXPECT-CONTROL: FBL-CF-011
    End Scope
End Sub

Sub ImplicitCleanup()
    Scope
        Dim Value As ControlCleanup
    End Scope
End Sub

Sub SelectWithLoops(ByVal FlagValue As Integer, ByVal OtherValue As Integer)
    If FlagValue Then ' EXPECT-REACH: 0
        Select Case As Const OtherValue
        Case 0
            For Counter As Integer = 0 To 1
                Print Counter
            Next Counter
            Return ' EXPECT-CONTROL: FBL-CF-011
        Case Else
            Scope
                Dim Value As ControlCleanup
                Return ' EXPECT-CONTROL: FBL-CF-011
            End Scope
        End Select
    Else ' EXPECT-CONTROL: FBL-CF-010
        Print "alternative"
    End If
End Sub

Sub OpaqueArm(ByVal FlagValue As Integer)
    If FlagValue Then
        Asm
            nop
        End Asm
        Return ' EXPECT-CONTROL: FBL-CF-011
    Else
        Print "opaque arm is not a no-fallthrough proof"
    End If
End Sub

ExplicitCleanup()
If DestroyedControlValues <> 1 Then End 1
ImplicitCleanup()
If DestroyedControlValues <> 2 Then End 2
Print "control cleanup fixture executed"
' end of test_control_cleanup.bas
