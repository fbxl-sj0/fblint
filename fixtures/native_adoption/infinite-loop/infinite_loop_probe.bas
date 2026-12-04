' Project: fb-linter infinite-loop qualification
' File: infinite_loop_probe.bas
' Purpose: Exercise the semantic boundaries of FBL-LOOP-025.
' Responsibilities: Cover stable conditions, mutations, escapes and exits.
' This file intentionally does NOT contain production linter logic.

#Define ExpandedCondition(Value) ((Value) < 10)

Type ProbeBox
    Value As Integer
End Type

Dim Shared As Integer SharedFlag

Declare Sub Mutate(ByRef Value As Integer)
Declare Sub Observe(ByRef Value As Const Integer)
Declare Function ReadCondition() As Integer

Sub InvariantWhile()
    Dim As Integer Flag = 1
    While Flag < 10 ' EXPECT-INFINITE
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub InvariantTwoVariables()
    Dim As Integer LeftValue = 1
    Dim As Integer RightValue = 10
    While LeftValue < RightValue ' EXPECT-INFINITE
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub InvariantDoWhile()
    Dim As Integer Flag = 1
    Do While Flag < 10 ' EXPECT-INFINITE
        Dim As Integer Unrelated = 1
    Loop
End Sub

Sub InvariantDoUntil()
    Dim As Integer Flag = 1
    Do Until Flag >= 10 ' EXPECT-INFINITE
        Dim As Integer Unrelated = 1
    Loop
End Sub

Sub InvariantLoopWhile()
    Dim As Integer Flag = 1
    Do
        Dim As Integer Unrelated = 1
    Loop While Flag < 10 ' EXPECT-INFINITE
End Sub

Sub InvariantLoopUntil()
    Dim As Integer Flag = 1
    Do
        Dim As Integer Unrelated = 1
    Loop Until Flag >= 10 ' EXPECT-INFINITE
End Sub

Sub ContinueDoesNotExit()
    Dim As Integer Flag = 1
    While Flag < 10 ' EXPECT-INFINITE
        Continue While
    Wend
End Sub

Sub MutatedCondition()
    Dim As Integer Flag = 1
    While Flag < 10
        Flag += 1
    Wend
End Sub

Sub MutatedSecondCondition()
    Dim As Integer LeftValue = 1
    Dim As Integer RightValue = 10
    While LeftValue < RightValue
        RightValue -= 1
    Wend
End Sub

Sub ExitWhileLoop()
    Dim As Integer Flag = 1
    While Flag < 10
        Exit While
    Wend
End Sub

Sub ExitDoLoop()
    Dim As Integer Flag = 1
    Do While Flag < 10
        Exit Do
    Loop
End Sub

Sub GotoFromLoop()
    Dim As Integer Flag = 1
    While Flag < 10
        GoTo OutsideLoop
    Wend
OutsideLoop:
End Sub

Function ReturnFromLoop() As Integer
    Dim As Integer Flag = 1
    While Flag < 10
        Return 1
    Wend
    Return 0
End Function

Sub ByRefEscape()
    Dim As Integer Flag = 1
    Mutate Flag
    While Flag < 10
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub ConstByRefEscape()
    Dim As Integer Flag = 1
    Observe Flag
    While Flag < 10
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub AddressEscape()
    Dim As Integer Flag = 1
    Dim As Integer Pointer PointerValue = @Flag
    While Flag < 10
        Dim As Integer Unrelated = CInt(PointerValue <> 0)
    Wend
End Sub

Sub CallCondition()
    While ReadCondition()
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub MemberCondition()
    Dim As ProbeBox Value
    Value.Value = 1
    While Value.Value < 10
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub SharedCondition()
    While SharedFlag < 10
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub StaticCondition()
    Static As Integer Flag = 1
    While Flag < 10
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub PointerCondition()
    Dim As Integer Value = 1
    Dim As Integer Pointer PointerValue = @Value
    While *PointerValue < 10
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub FloatingCondition()
    Dim As Double Value = 1.0
    While Value < 10.0
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub BareBooleanCondition()
    Dim As Boolean Flag = True
    While Flag
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub KnownFalseCondition()
    Dim As Integer Flag = 1
    While Flag < Flag
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub KnownTrueUntilCondition()
    Dim As Integer Flag = 1
    Do Until Flag = Flag
        Dim As Integer Unrelated = 1
    Loop
End Sub

Sub MacroCondition()
    Dim As Integer Flag = 1
    While ExpandedCondition(Flag)
        Dim As Integer Unrelated = 1
    Wend
End Sub

Sub NestedExitIsConservative()
    Dim As Integer Flag = 1
    Dim As Integer IndexValue
    While Flag < 10
        For IndexValue = 0 To 2
            Exit For
        Next IndexValue
    Wend
End Sub

Sub ProgramTermination()
    Dim As Integer Flag = 1
    While Flag < 10
        End 0
    Wend
End Sub

Sub Mutate(ByRef Value As Integer)
    Value = 0
End Sub

Sub Observe(ByRef Value As Const Integer)
    If Value = -1 Then Print "unreachable"
End Sub

Function ReadCondition() As Integer
    Return 0
End Function

Print 23

' end of infinite_loop_probe.bas
