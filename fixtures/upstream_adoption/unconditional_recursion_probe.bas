' Project: fb-linter unconditional-recursion qualification
' File: unconditional_recursion_probe.bas
' Purpose: Expose direct recursion and normal-exit control-flow facts.
' Responsibilities: Positive recursion, base cases, overloads and divergence.
' This file intentionally does NOT execute any recursive procedure.

#Lang "fb"

Function DirectRecursion(ByVal Value As Long) As Long
    Return DirectRecursion(Value)
End Function

Function BothBranchesRecurse(ByVal Value As Long) As Long
    If Value = 0 Then
        Return BothBranchesRecurse(1)
    End If
    Return BothBranchesRecurse(Value - 1)
End Function

Function BaseCaseExists(ByVal Value As Long) As Long
    If Value = 0 Then Return 0
    Return BaseCaseExists(Value - 1)
End Function

Function CallBeforeReturn(ByVal Value As Long) As Long
    Dim As Long Ignored = CallBeforeReturn(Value)
    Return Ignored
End Function

Function UnreachableRecursion(ByVal Value As Long) As Long
    If 0 Then Return UnreachableRecursion(Value)
    Return Value
End Function

Declare Function OverloadedTarget Overload() As Long
Declare Function OverloadedTarget Overload(ByVal Value As Long) As Long

Function OverloadedTarget Overload() As Long
    Return OverloadedTarget(1)
End Function

Function OverloadedTarget Overload(ByVal Value As Long) As Long
    Return Value
End Function

Declare Function MutualSecond(ByVal Value As Long) As Long

Function MutualFirst(ByVal Value As Long) As Long
    Return MutualSecond(Value)
End Function

Function MutualSecond(ByVal Value As Long) As Long
    Return MutualFirst(Value)
End Function

Sub DirectSubRecursion()
    DirectSubRecursion()
End Sub

Sub SubBaseCase(ByVal Value As Long)
    If Value = 0 Then Exit Sub
    SubBaseCase(Value - 1)
End Sub

Function RecurseOrLoopForever(ByVal Value As Long) As Long
    If Value = 0 Then
        Do
        Loop
    End If
    Return RecurseOrLoopForever(Value - 1)
End Function

Function RecurseOrEndProgram(ByVal Value As Long) As Long
    If Value = 0 Then End 0
    Return RecurseOrEndProgram(Value - 1)
End Function

Sub LoopWithoutRecursion()
    Do
    Loop
End Sub

' end of unconditional_recursion_probe.bas
