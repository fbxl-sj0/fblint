' Project: fb-linter regression fixtures
' File: test_call_message_portable.bas
' Purpose: Exercise every portable CallAndMessage diagnostic family.
' Responsibilities: Compact target and source-encoding qualification.
' This file intentionally does NOT execute its deliberately unsafe calls.

#Lang "fb"

Type PortableAction As Sub()

Type PortableRecord
    FirstValue As Integer
    Declare Function ReadFirst() As Integer
End Type

Function PortableRecord.ReadFirst() As Integer
    Return This.FirstValue
End Function

Private Sub NeedsOne(ByVal Value As Integer)
    If Value = -1 Then Print Value
End Sub

Private Sub ObserveScalar(ByRef Value As Const Integer)
    If Value = -1 Then Print Value
End Sub

Private Sub ConsumeRecord(ByVal Value As PortableRecord)
    If Value.FirstValue = -1 Then Print Value.FirstValue
End Sub

Private Sub ExercisePortableChecks()
    Dim NullAction As PortableAction
    Dim BadArity As PortableAction = CPtr(PortableAction, @NeedsOne)
    Dim ScalarValue As Integer = Any
    Dim RecordValue As PortableRecord = Any
    Dim NullReceiver As PortableRecord Ptr

    NullAction() ' EXPECT: FBL-PTR-040 null
    BadArity() ' EXPECT: FBL-PTR-040 arity
    ObserveScalar ScalarValue ' EXPECT: FBL-INIT-001 const reference
    ConsumeRecord RecordValue ' EXPECT: FBL-INIT-003 FirstValue
    Print NullReceiver->ReadFirst() ' EXPECT: FBL-PTR-001 null receiver
End Sub

If Command(0) = "__fb_linter_never_execute__" Then
    ExercisePortableChecks
End If

' end of test_call_message_portable.bas
