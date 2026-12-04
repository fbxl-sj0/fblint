' Project: fb-linter NonNullParamChecker qualification
' File: nonnull_probe.bas
' Purpose: Exercise compiler-selected ByRef calls with null and non-null inputs.
' Responsibilities: Provide direct, local-flow, guarded and counterexample calls.
' This file intentionally does NOT define or emulate Clang nonnull attributes.

Sub NeedInteger(ByRef Value As Integer)
    Value += 1
End Sub

Sub NeedPointer(ByRef Value As Integer Ptr)
    If Value <> 0 Then *Value += 1
End Sub

Sub NeedValue(ByVal Value As Integer)
    Print Value
End Sub

Function MaybePointer() As Integer Ptr
    Return 0
End Function

Sub DirectNullReference()
    NeedInteger *Cast(Integer Ptr, 0)
End Sub

Sub LocalNullReference()
    Dim PointerValue As Integer Ptr = 0
    NeedInteger *PointerValue
End Sub

Sub AssignedNullReference()
    Dim PointerValue As Integer Ptr
    PointerValue = 0
    NeedInteger *PointerValue
End Sub

Sub GuardedReference(ByVal PointerValue As Integer Ptr)
    If PointerValue = 0 Then Exit Sub
    NeedInteger *PointerValue
End Sub

Sub PossiblyNullReference()
    Dim PointerValue As Integer Ptr = MaybePointer()
    NeedInteger *PointerValue
End Sub

Sub OrdinaryReference()
    Dim Value As Integer
    NeedInteger Value
End Sub

Sub PointerVariableReference()
    Dim PointerValue As Integer Ptr = 0
    NeedPointer PointerValue
End Sub

Sub ByValNullDereference()
    Dim PointerValue As Integer Ptr = 0
    NeedValue *PointerValue
End Sub

' end of nonnull_probe.bas
