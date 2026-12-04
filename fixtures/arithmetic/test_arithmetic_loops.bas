' Project: fb-linter regression fixtures
' File: test_arithmetic_loops.bas
' Purpose: Verify compiler-valued steps on actual numeric For counters.
' Responsibilities: Named/computed, floating, enum, continued and omitted steps.
' This file intentionally does NOT execute any zero-step loop.

Const UnitValue As Integer = 3 - 2
Const ZeroValue As Integer = UnitValue - 1
Enum CounterValues
    CounterZero
    CounterOne
    CounterTwo
End Enum

Sub CheckForSteps(ByVal DynamicStep As Integer, ByVal LimitValue As Integer)
    For IntegerCounter As Integer = 1 To 3 Step ZeroValue
        Exit For
    Next
    For FloatCounter As Double = 1 To 3 Step (1.0 - 1.0)
        Exit For
    Next
    For ContinuedCounter As Integer = _
        1 To _
        3 Step _
        (UnitValue - 1)
        Exit For
    Next
    For UnitCounter As Integer = 1 To 3 Step UnitValue
        Exit For
    Next
    For ComputedUnit As Double = 1 To 3 Step (2.0 - 1.0)
        Exit For
    Next
    For ContinuedUnit As Long = 1 _
        To 3 _
        Step _
        UnitValue
        Exit For
    Next
    For OmittedStep As Integer = 1 To LimitValue
        Exit For
    Next
    For ContinuedOmission As Double = _
        1 To _
        3
        Exit For
    Next
    For ChangingStep As Integer = 1 To 3 Step DynamicStep
        Exit For
    Next
    For SmallStep As Double = 0 To 1 Step 0.1
        Exit For
    Next
    For ZeroFloat As Single = 1 To 3 Step -0.0
        Exit For
    Next
    For EnumCounter As CounterValues = CounterOne To CounterTwo Step ZeroValue
        Exit For
    Next
    For AliasStep As Integer = 1 To 2 Step (UnitValue)
        Exit For
    Next
    For QuotedBound As Integer = 1 To Len("Step ( : )") Step UnitValue
        Exit For
    Next
End Sub

#define InjectedBound 2 Step 1
Sub CheckMacroHeader()
    For HiddenStep As Integer = 1 To InjectedBound
        Exit For
    Next
End Sub

' end of test_arithmetic_loops.bas
