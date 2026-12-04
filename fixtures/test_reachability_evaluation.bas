' Project: fb-linter regression tests
' File: test_reachability_evaluation.bas
' Purpose: Test no-return evidence through actual evaluation contracts.
' Responsibilities: Indirect call targets and scoped destruction.
' This file intentionally does NOT infer foreign procedure behavior by name.
#Lang "fb"

Function MakeCallback() As Sub()
    End 0
End Function

Sub CallbackFactory()
    MakeCallback()()
    Print "dead after callback factory" ' EXPECT-DEAD
End Sub

Type EndingCleanup
    Payload As Integer
    Declare Destructor()
End Type

Destructor EndingCleanup()
    End 0
End Destructor

Sub CleanupStops()
    Scope
        Dim Item As EndingCleanup
        Item.Payload = 1
    End Scope
    Print "dead after scoped destruction" ' EXPECT-DEAD
End Sub

Sub FactoryLoop()
    Do ' EXPECT-ONCE
        MakeCallback()()
    Loop
End Sub

Sub ExplicitRecursion()
    ExplicitRecursion()
    Print "recursion alone is not a no-return contract"
End Sub

Print "evaluation reachability fixture executed"
' end of test_reachability_evaluation.bas
