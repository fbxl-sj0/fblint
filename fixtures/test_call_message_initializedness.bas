' Project: fb-linter regression fixtures
' File: test_call_message_initializedness.bas
' Purpose: Exercise scalar CallAndMessage initializedness checks.
' Responsibilities: Delete inputs, const references, const pointers and flow.
' This file intentionally does NOT execute its deliberately unsafe operations.

#Lang "fb"

Private Sub ConsumeScalar(ByVal Value As Integer)
    If Value = -1 Then Print Value
End Sub

Private Sub ObserveReference(ByRef Value As Const Integer)
    If Value = -1 Then Print Value
End Sub

Private Sub ObservePointer(ByVal Value As Const Integer Ptr)
    If Value <> 0 AndAlso *Value = -1 Then Print *Value
End Sub

Private Sub MutatePointer(ByVal Value As Integer Ptr)
    If Value <> 0 Then *Value = 1
End Sub

Private Sub BasicCases()
    Dim ByValueInput As Integer = Any
    Dim ReferenceInput As Integer = Any
    Dim PointerInput As Integer = Any
    Dim InitializedInput As Integer = 1

    ConsumeScalar ByValueInput ' EXPECT: FBL-INIT-001 by-value argument
    ObserveReference ReferenceInput ' EXPECT: FBL-INIT-001 const reference
    ObservePointer @PointerInput ' EXPECT: FBL-INIT-001 const pointer
    ObserveReference InitializedInput
    ObservePointer @InitializedInput
End Sub

Private Sub DeleteCases()
    Dim DefaultNull As Integer Ptr
    Dim AnyPointer As Integer Ptr = Any
    Delete DefaultNull
    Delete AnyPointer ' EXPECT: FBL-INIT-001 delete argument
End Sub

Private Sub PartialJoin(ByVal ChooseWrite As Integer)
    Dim Value As Integer = Any
    If ChooseWrite Then Value = 1
    ObservePointer @Value ' EXPECT: FBL-INIT-001 const pointer
End Sub

Private Sub CompleteJoin(ByVal ChooseValue As Integer)
    Dim Value As Integer = Any
    If ChooseValue Then
        Value = 1
    Else
        Value = 2
    End If
    ObservePointer @Value
End Sub

Private Sub MutableOutputControl()
    Dim Value As Integer = Any
    MutatePointer @Value
End Sub

Private Sub DeleteArrayCase()
    Dim AnyArrayPointer As Integer Ptr = Any
    Delete[] AnyArrayPointer ' EXPECT: FBL-INIT-001 delete[] argument
End Sub

' These procedures are compile-only. The unsafe operations must never execute.
If Command(0) = "__fb_linter_never_execute__" Then
    BasicCases
    DeleteCases
    PartialJoin 0
    CompleteJoin 0
    MutableOutputControl
    DeleteArrayCase
End If

' end of test_call_message_initializedness.bas
