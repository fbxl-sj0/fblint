' Project: fb-linter regression tests
' File: test_shift_input_semantics.bas
' Purpose: Verify input identities and count bounds before shift normalization.
' Responsibilities: Writes, guards, branches, resets, source calls and overloads.
' This file intentionally does NOT execute unsafe shifts or read process input.
#lang "fb"

Sub UnboundedInput()
    Dim As ULongInt value = 1
    Dim As Integer count = ValInt(Command(1))
    Print value Shl count ' EXPECT: FBL430
End Sub

Sub BoundedInput()
    Dim As ULongInt value = 1
    Dim As Integer count = ValInt(Command(1))
    If count >= 0 AndAlso count < 64 Then Print value Shl count
    Print value Shl (count And 63)
    count And= 63
    Print value Shl count
End Sub

Sub IncompleteGuard()
    Dim As ULongInt value = 1
    Dim As Integer count = ValInt(Environ("SHIFT_COUNT"))
    If count < 64 Then Print value Shl count ' EXPECT: FBL430
End Sub

Sub GuardedReturn()
    Dim As ULongInt value = 1
    Dim As Integer count = ValInt(Command(1))
    If count < 0 Then Exit Sub
    If count >= 64 Then Exit Sub
    Print value Shl count
End Sub

Sub ResetInput()
    Dim As ULongInt value = 1
    Dim As Integer count = ValInt(Command(1))
    count = 2
    Print value Shl count
End Sub

Sub JoinedInput(ByVal chooseInput As Integer)
    Dim As ULongInt value = 1
    Dim As Integer count = 2
    If chooseInput Then count = ValInt(Command(1))
    Print value Shl count ' EXPECT: FBL430
End Sub

Sub DirectInput()
    Dim As ULongInt value = 1
    Print value Shr ValUInt(Command(1)) ' EXPECT: FBL430
    Print value Shl CInt(Val(Command(1))) ' EXPECT: FBL430
    Print value Shl (ValUInt(Command(1)) And 63)
    Print SizeOf(value Shl ValInt(Command(1)))
#if 0
    Print value Shl ValInt(Command(1))
#endif
End Sub

Sub UnsignedGuard()
    Dim As ULongInt value = 1
    Dim As UInteger count = ValUInt(Command(1))
    If count < 64 Then Print value Shl count
End Sub

Namespace ApplicationInput
    Function Command(ByVal index As Integer) As String
        Return Str(index)
    End Function
End Namespace

Sub UnrelatedInputs(ByVal count As Integer)
    Dim As ULongInt value = 1
    Print value Shl count
    count = ValInt(ApplicationInput.Command(1))
    Print value Shl count
End Sub

Declare Sub Modify(ByRef count As Integer)
Sub EscapedInput()
    Dim As ULongInt value = 1
    Dim As Integer count = ValInt(Command(1))
    Modify(count)
    Print value Shl count
End Sub

' end of test_shift_input_semantics.bas
