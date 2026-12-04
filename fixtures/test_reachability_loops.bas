' Project: fb-linter regression tests
' File: test_reachability_loops.bas
' Purpose: Verify loop re-entry across compiler-selected counters and exits.
' Responsibilities: Pointer/UDT counters and resolved multi-level transfers.
' This file intentionally does NOT infer counter behavior from variable names.
#Lang "fb"

Type ReachIterator
    Value As Integer
    Declare Constructor(ByVal InitialValue As Integer)
    Declare Operator For()
    Declare Operator Step()
    Declare Operator Next(ByRef EndValue As ReachIterator) As Integer
End Type

Constructor ReachIterator(ByVal InitialValue As Integer)
    Value = InitialValue
End Constructor

Operator ReachIterator.For()
End Operator

Operator ReachIterator.Step()
    Value += 1
End Operator

Operator ReachIterator.Next(ByRef EndValue As ReachIterator) As Integer
    Return Value <= EndValue.Value
End Operator

Sub IteratorExit()
    For Item As ReachIterator = ReachIterator(0) To ReachIterator(2) ' EXPECT-ONCE
        Exit For
    Next
End Sub

Sub IteratorMayRepeat(ByVal Flag As Integer)
    For Item As ReachIterator = ReachIterator(0) To ReachIterator(2)
        If Flag Then Exit For
    Next
End Sub

Sub PointerExit(ByVal Flag As Integer)
    Dim Values(0 To 2) As Integer
    For Item As Integer Ptr = @Values(0) To @Values(2) ' EXPECT-ONCE
        If Flag Then
            Exit For
        Else
            Return
        End If
    Next
End Sub

Sub PointerMayRepeat(ByVal Flag As Integer)
    Dim Values(0 To 2) As Integer
    For Item As Integer Ptr = @Values(0) To @Values(2)
        If Flag Then Exit For
    Next
End Sub

Sub ContinueOuter()
    For Index As Integer = 0 To 2
        Do ' EXPECT-ONCE
            Continue For
        Loop
    Next
End Sub

Sub ExitBothLoops()
    Do ' EXPECT-ONCE
        Do ' EXPECT-ONCE
            Exit Do, Do
        Loop
    Loop
End Sub

Sub ReturnFromBottomLoop(ByVal Flag As Integer)
    Do ' EXPECT-ONCE
        If Flag Then
            Return
        Else
            Exit Do
        End If
    Loop While Flag
End Sub

IteratorExit()
IteratorMayRepeat(0)
PointerExit(1)
PointerMayRepeat(0)
ContinueOuter()
ExitBothLoops()
ReturnFromBottomLoop(1)
Print "loop reachability fixture executed"
' end of test_reachability_loops.bas
